#
# Customer-managed VPC for the workspace (Premium -> no PrivateLink, so internet
# egress via NAT). Follows the Databricks aws-workspace guide pattern: subnets
# derived from one CIDR, the VPC module's managed default SG as the Databricks SG.
#
# Cost: the single NAT gateway is ~$32/mo + data. STS/Kinesis interface endpoints
# are optional with NAT (~$15/mo each) and gated behind enable_interface_endpoints;
# the S3 gateway endpoint is free and always created.
#

data "aws_availability_zones" "available" {
  state = "available"
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "~> 5.0"

  name = "${var.prefix}-${var.workspace_name}-vpc"
  cidr = var.cidr_block
  azs  = data.aws_availability_zones.available.names

  enable_dns_hostnames = true
  enable_nat_gateway   = true
  single_nat_gateway   = true
  create_igw           = true

  public_subnets = [cidrsubnet(var.cidr_block, 3, 0)]
  private_subnets = [
    cidrsubnet(var.cidr_block, 3, 1),
    cidrsubnet(var.cidr_block, 3, 2),
  ]

  # Databricks workspace security group: internode all-traffic to self, egress open
  # (clusters reach the control plane / S3 / APIs over NAT).
  manage_default_security_group = true
  default_security_group_name   = "${var.prefix}-${var.workspace_name}-sg"
  default_security_group_egress = [{
    cidr_blocks = "0.0.0.0/0"
  }]
  default_security_group_ingress = [{
    description = "Allow all internal TCP and UDP"
    self        = true
  }]
}

module "vpc_endpoints" {
  source  = "terraform-aws-modules/vpc/aws//modules/vpc-endpoints"
  version = "~> 5.0"

  vpc_id             = module.vpc.vpc_id
  security_group_ids = [module.vpc.default_security_group_id]

  endpoints = merge(
    {
      s3 = {
        service      = "s3"
        service_type = "Gateway"
        route_table_ids = flatten([
          module.vpc.private_route_table_ids,
          module.vpc.public_route_table_ids,
        ])
        tags = { Name = "${var.prefix}-${var.workspace_name}-s3-endpoint" }
      }
    },
    var.enable_interface_endpoints ? {
      sts = {
        service             = "sts"
        private_dns_enabled = true
        subnet_ids          = module.vpc.private_subnets
        tags                = { Name = "${var.prefix}-${var.workspace_name}-sts-endpoint" }
      }
      kinesis-streams = {
        service             = "kinesis-streams"
        private_dns_enabled = true
        subnet_ids          = module.vpc.private_subnets
        tags                = { Name = "${var.prefix}-${var.workspace_name}-kinesis-endpoint" }
      }
    } : {}
  )
}

# Register the customer-managed VPC with Databricks.
resource "databricks_mws_networks" "this" {
  account_id         = var.databricks_account_id
  network_name       = "${var.prefix}-${var.workspace_name}-network"
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnets
  security_group_ids = [module.vpc.default_security_group_id]
}

# vim: ft=tf sw=2 ts=2 et
