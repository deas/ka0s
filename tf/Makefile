# Copyright 2019 Google LLC
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     https://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# Please note that this file was generated from [terraform-google-module-template](https://github.com/terraform-google-modules/terraform-google-module-template).
# Please make sure to contribute relevant changes upstream!

# Make will use bash instead of sh
SHELL := /usr/bin/env bash

DOCKER_TAG_VERSION_DEVELOPER_TOOLS := 1.3
DOCKER_IMAGE_DEVELOPER_TOOLS := cft/developer-tools
REGISTRY_URL := gcr.io/cloud-foundation-cicd
DOCKER_RESTART = no

TF_PLUGINS_NAME := tf-plugins-ka0s
TF_PLUGINS_IMAGE := deas/$(TF_PLUGINS_NAME):latest

# Var-file fed to every `tofu apply`. The root Makefile's cluster-* targets set
# this per env (local.tfvars, local-proxy.tfvars) and select the matching tofu
# workspace, so you should not need to pass it by hand.
# Note: terraform.tfvars is auto-loaded first; TFVARS overrides on top of it.
TFVARS ?= local.tfvars

# Derived from TFVARS rather than hardcoded: each env gets its own tofu workspace
# AND its own kind_cluster_name, so a hardcoded name would make quick-destroy stop
# the wrong container (silently, thanks to the `|| true`). kind appends
# "-control-plane" to the cluster name for the single node this module creates.
KIND_CLUSTER_NAME ?= $(shell awk -F'"' '/^[[:space:]]*kind_cluster_name[[:space:]]*=/ {print $$2}' $(TFVARS))
CLUSTER_NAME = $(KIND_CLUSTER_NAME)-control-plane

# This directory is the ENGINE. The human front door is the root Makefile
# (`make cluster-up` / `cluster-down`), which selects the workspace and tfvars for
# you. `make -C tf apply` still works if you know what you are doing.
DEFAULT_GOAL := help

.PHONY: help
help:  ## Display this help
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)

# Enter docker container for local development
#.PHONY: docker_run
#docker_run:
#	docker run --rm -it \

# Execute prepare tests within the docker container
#		-e TF_VAR_folder_id \
#		-e TF_VAR_billing_account \

#.PHONY: docker_test_prepare
#docker_test_prepare:
#	docker run --rm -it \

# Clean up test environment within the docker container
#.PHONY: docker_test_cleanup
#docker_test_cleanup:
#	docker run --rm -it \

# Execute integration tests within the docker container
#.PHONY: docker_test_integration
#docker_test_integration:
#	docker run --rm -it \

.PHONY: docker-build-tf-plugins
docker-build-tf-plugins: ## Build terraform plugin image for restricted environments
	docker build --tag $(TF_PLUGINS_IMAGE) .

.PHONY: docker-import-tf-plugins
docker-import-tf-plugins: ## Pull and extract terraform plugins
	docker pull $(TF_PLUGINS_IMAGE)
	docker rm $(TF_PLUGINS_NAME) || true
	docker create --name $(TF_PLUGINS_NAME) $(TF_PLUGINS_IMAGE)
	rm -rf plugin-cache
	docker cp $(TF_PLUGINS_NAME):/plugin-cache .
	docker rm $(TF_PLUGINS_NAME)

.PHONY: docker-test-lint
docker-test-lint: ## Lint within docker container
	docker run --rm -it \
		-v $(CURDIR):/workspace \
		$(REGISTRY_URL)/${DOCKER_IMAGE_DEVELOPER_TOOLS}:${DOCKER_TAG_VERSION_DEVELOPER_TOOLS} \
		/usr/local/bin/test_lint.sh

.PHONY: docker-generate-docs
docker-generate-docs: ## Generate documentation
	docker run --rm -it \
		-v $(CURDIR):/workspace \
		$(REGISTRY_URL)/${DOCKER_IMAGE_DEVELOPER_TOOLS}:${DOCKER_TAG_VERSION_DEVELOPER_TOOLS} \
		/bin/bash -c 'source /usr/local/bin/task_helper_functions.sh && generate_docs'

.terraform:
	tofu init

# The kubectl/kubernetes/helm/kustomization providers derive their connection from
# the kind_cluster resource, and gavinbunney/kubectl needs a usable kube config at
# plan time - so a single cold apply can fail before the cluster exists. Create the
# cluster first (a no-op if it is already there), then reconcile the rest in one go.
.PHONY: apply
apply: .terraform ## Reconcile everything (creates the kind cluster first if needed)
	tofu apply -target=kind_cluster.default -var-file=$(TFVARS) -auto-approve
	tofu apply -var-file=$(TFVARS) -auto-approve

.PHONY: apply-raw
apply-raw: ## Plain single-pass apply (assumes cluster/kubeconfig already exists)
	tofu apply -var-file=$(TFVARS) -auto-approve

# Workspace-scoped on purpose. `rm -rf terraform.tfstate*` would also match the
# terraform.tfstate.d/ directory and take out EVERY workspace's state, not just the
# selected one - fine when there was a single cluster, not fine now that the root
# Makefile puts each env in its own workspace.
.PHONY: quick-destroy
quick-destroy: ## Quick destruction of the current-workspace cluster
	docker stop $(CLUSTER_NAME) || true
	docker rm $(CLUSTER_NAME) || true
	tofu state list | cut -f 1 -d '[' | sort | uniq | xargs -r tofu state rm

.PHONY: quick-destroy
docker-update-restart: ## Update Docker Restart Policy
	docker update --restart=$(DOCKER_RESTART) $(CLUSTER_NAME)

# open-app moved to the root Makefile - it is a human front-door concern, and this
# directory is the engine.
