#
# This GNU/Makefile contains a number of the targets and built-in documentation
# for working with the infra repository. In almost all cases the targets
# defined should be used rather than manual invocations of Terraform.
#
# This ensures a consistent development experience and these targets are
# re-used by the deployment pipeline!
#
SHELL=/bin/bash
PLAN_FILE=output.plan
TF:=$(shell which terraform)

.PHONY: help
help: ## Show this help
	@egrep -h '\s##\s' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

.PHONY: all format apply setup clean check

all: check apply ## Format and run the infrastructure

check: setup ## Run all defined checks/validations
	$(TF) fmt -check -recursive
	$(TF) validate

format: setup ## Format the code to adhere to standards
	$(TF) fmt -recursive

.ONESHELL:
apply: setup check ## Apply the ifnra changes
	# Set the prefix to the current user if it has not otherwise been defined
	if [ ! -v TF_VAR_prefix ]; then export TF_VAR_prefix=$$USER; fi;

	if [ "$${TF_VAR_env}" = "production" ]; then \
		$(TF) apply -auto-approve; \
	else \
		$(TF) apply; \
	fi;

.ONESHELL:
plan: setup check ## Produce a output.plan file with the plan 
	# Set the prefix to the current user if it has not otherwise been defined
	if [ ! -v TF_VAR_prefix ]; then export TF_VAR_prefix=$$USER; fi;
	# 0 diff is empty, 2 plan succeeded but there is a diff
	terraform plan -out=$(PLAN_FILE) -detailed-exitcode

clean: ## Clean up intermediate state
	rm -f .terraform/initialized $(PLAN_FILE)
	rm -rf target/

setup: init ## Initialize the infra tooling
	mkdir -p target/

.PHONY: destroy
destroy: ## Destroy the terraform stack (non-production only)
	# Set the prefix to the current user if it has not otherwise been defined
	if [ ! -v TF_VAR_prefix ]; then export TF_VAR_prefix=$$USER; fi;
	if [ "$${TF_VAR_env}" != "production" ]; then \
		$(TF) destroy; \
	fi;

.PHONY: init
init: .terraform/initialized ## Run terraform init correctly
.terraform/initialized: terraform.tf
	$(TF) init \
		-backend-config="key=databricks-infra/users/$$USER/terraform.tfstate" \
		$(ARGS)
	touch .terraform/initialized

.PHONY: reinit
reinit: ## Re-trigger the initialization of terraform
	rm .terraform/initialized
	$(MAKE) init

.PHONY: setup-pr
# This target sets up the state and does other things to give the pull request
# its own environment
setup-pr:
	$(TF) init \
		-backend-config="key=databricks-infra/pull_requests/$$GITHUB_REF_NAME/terraform.tfstate"
	touch .terraform/initialized

.PHONY: setup-production
# This sets up the production state reference and can be used in pull requests 
# for planning, and for production
setup-production:
	$(TF) init \
		-backend-config="key=databricks-infra/production/terraform.tfstate"
	touch .terraform/initialized