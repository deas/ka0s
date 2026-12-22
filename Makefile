KUBECTL=kubectl --context kind-$(KIND_CLUSTER)
HELM=helm
KUBECTL_PATCH=$(KUBECTL) -n $(LITMUS_NS) patch --type=json
CA_CERTS_FILE=/etc/ssl/certs/ca-certificates.crt
SSH_PUB_KEY=keys/id_rsa-ka0s.pub
LITMUS_NS=litmus
LITMUS_SERVER_DEPLOYMENT=litmus-server
PATCH_LITMUS_CA_CERTS=assets/patch-litmus-ca-certs.yaml
PATCH_LITMUS_SERVER_PROXY=assets/patch-litmus-server-proxy.yaml
APP_FLAVOR=weak

# Which env under envs/ to bring up. `local` (default) or `local-proxy`.
ENV ?= local

# The Git Server Flux syncs from: gitea (in-cluster, the default), github, or a repo URL
GIT_SERVER ?= gitea
FLUX_INSTANCE=envs/local/flux-system/flux-instance.yaml

# The `local` env stays on the default tofu workspace so pre-existing state keeps
# working; every other env gets its own. Each also has its own kind_cluster_name,
# so they can coexist as separate docker containers.
TF_WORKSPACE_FOR_ENV = $(if $(filter local,$(ENV)),default,$(ENV))

# The kind cluster `make test` acts on, whatever the current kubeconfig context
# is: the ENV's kind_cluster_name from tf/$(ENV).tfvars (ka0s, ka0s-proxy).
export KIND_CLUSTER ?= $(shell awk -F'"' '/^[[:space:]]*kind_cluster_name[[:space:]]*=/ {print $$2}' tf/$(ENV).tfvars)

.DEFAULT_GOAL := help

##@ General

.PHONY: help
help:  ## Display this help
	@awk 'BEGIN {FS = ":.*##"; printf "\nUsage:\n  make \033[36m<target>\033[0m\n"} /^[a-zA-Z_0-9-]+:.*?##/ { printf "  \033[36m%-32s\033[0m %s\n", $$1, $$2 } /^##@/ { printf "\n\033[1m%s\033[0m\n", substr($$0, 5) } ' $(MAKEFILE_LIST)
	@printf "\nKey variables (override like \033[36mmake cluster-up ENV=local-proxy\033[0m):\n"
	@printf "  ENV=%s (envs/<ENV>, tofu workspace '%s')  APP_FLAVOR=%s (weak|resilient)\n\n" "$(ENV)" "$(TF_WORKSPACE_FOR_ENV)" "$(APP_FLAVOR)"

.PHONY: install-tools
install-tools: ## Install the pinned tools from .tool-versions via mise
	mise install

target:
	mkdir target

##@ Clusters (kind + Flux, provisioned by OpenTofu in tf/)

# These are the entrypoints for humans. They wrap the OpenTofu module in tf/ -
# which does the actual kind + cilium + Flux bring-up - and pick the
# right workspace and tfvars per env, so you never touch `tofu workspace`
# directly. See tf/Makefile for the underlying apply/quick-destroy engine.

.PHONY: cluster-up
cluster-up: ## Bring up the ENV cluster (kind -> cilium -> flux, plus cloud-provider-kind), reading GIT_SERVER (gitea by default, github or a repo URL)
	cd tf && $(MAKE) .terraform && tofu workspace select -or-create $(TF_WORKSPACE_FOR_ENV) && TF_VAR_git_server="$(GIT_SERVER)" $(MAKE) apply TFVARS=$(ENV).tfvars
	$(MAKE) cloud-provider-kind
	if [ "$(GIT_SERVER)" = gitea ] ; then tools/gitea hook ; fi

.PHONY: cloud-provider-kind
cloud-provider-kind: ## Ensure the host-side LoadBalancer helper runs (shared by every kind cluster here)
	./tools/cloud-provider-kind $(KIND_CLUSTER)

.PHONY: cluster-proxy-up
cluster-proxy-up: ## Bring up the proxy/custom-CA variant (envs/local-proxy)
	$(MAKE) cluster-up ENV=local-proxy

.PHONY: cluster-down
cluster-down: ## Tear down the ENV cluster (kind node + that workspace's tofu state)
	cd tf && tofu workspace select $(TF_WORKSPACE_FOR_ENV) && $(MAKE) quick-destroy TFVARS=$(ENV).tfvars

.PHONY: open-app
open-app: ## Open the Litmus portal (its LoadBalancer IP, from cloud-provider-kind) in your browser
	@url="http://$$($(KUBECTL) -n $(LITMUS_NS) get svc litmus-frontend-service --output jsonpath='{.status.loadBalancer.ingress[0].ip}'):9091" ; \
	echo "$$url" ; \
	(xdg-open "$$url" || open "$$url") 2>/dev/null || true

.PHONY: all-loadbalancer-services
all-loadbalancer-services: ## Show the LoadBalancer services and their IP:port (from cloud-provider-kind)
	@$(KUBECTL) get svc -A -o jsonpath='{range .items[?(@.spec.type=="LoadBalancer")]}{.metadata.namespace}/{.metadata.name} {.status.loadBalancer.ingress[0].ip}:{.spec.ports[0].port}{"\n"}{end}'

##@ Git Server

.PHONY: gitea-push
gitea-push: ## Push the current branch to the in-cluster Gitea, URLs rewritten to read it (the fast loop)
	tools/gitea push

.PHONY: gitops-push
gitops-push: ## Push the current branch to PUSH_URL, URLs rewritten to read REPO_URL (another Git Server)
	tools/gitops-push "$(PUSH_URL)" "$(REPO_URL)"

.PHONY: set-gitops-repo
set-gitops-repo: ## Set gitops repo to NEW_URL (every file naming the current one)
	if [ -z "$(NEW_URL)" ] ; then echo "NEW_URL must not be empty"; exit 1; fi
	old_url=$$(yq '.spec.sync.url' $(FLUX_INSTANCE)); grep -rlF --include='*.yaml' "$${old_url}" envs apps | while read f ; do sed -i "s,$${old_url},$(NEW_URL),g" "$${f}"; done

##@ Chaos (Litmus execution plane + scenarios)

LITMUS_VERSION=3.30.0
LITMUS_CRDS_URL=https://raw.githubusercontent.com/litmuschaos/litmus/$(LITMUS_VERSION)/chaoscenter/manifests/litmus-portal-crds.yml

.PHONY: connect-chaos-infra
connect-chaos-infra: ## Connect a Chaos Infrastructure (3.x execution plane). Needs LITMUS_PASSWORD.
	./tools/connect-chaos-infra.sh

.PHONY: apply-litmus-crds
apply-litmus-crds: ## Apply litmus crds only. This is needed for litmusctl to deploy.
	$(KUBECTL) apply --server-side -f $(LITMUS_CRDS_URL)

.PHONY: apply-mesh-sock-shop
apply-mesh-sock-shop: ## Apply istio meshed sock shop (APP_FLAVOR: weak or resilient)
	kustomize build apps/apps/sock-shop/flavours/$(APP_FLAVOR) | istioctl kube-inject -f - | $(KUBECTL) apply -f -

.PHONY: remove-sock-shop-probes
remove-sock-shop-probes: ## Remove liveness probes from all sock-shop deployments
	$(KUBECTL) -n sock-shop get deployments -l app=sock-shop -o name | xargs -I{} $(KUBECTL) -n sock-shop patch {} --type=json -p="[{'op': 'remove', 'path': '/spec/template/spec/containers/0/readinessProbe'}]" || true
	$(KUBECTL) -n sock-shop get deployments -l app=sock-shop -o name | xargs -I{} $(KUBECTL) -n sock-shop patch {} --type=json -p="[{'op': 'remove', 'path': '/spec/template/spec/containers/0/livenessProbe'}]" || true

.PHONY: workload-labels
workload-labels: ## Show litmus workload kinds/names/labels (for targeting faults)
	$(KUBECTL) -n $(LITMUS_NS) get deployments -o=json | jq '.items[] | {kind: .kind, name: .metadata.name, labels: .metadata.labels}'
	$(KUBECTL) -n $(LITMUS_NS) get sts -o=json | jq '.items[] | {kind: .kind, name: .metadata.name, labels: .metadata.labels}'

##@ Generated manifests (edit the source, re-run the target, commit the result)

.PHONY: create-dashboard-configmaps
create-dashboard-configmaps: ## Create dashboard ConfigMaps
#	$(KUBECTL) -n monitoring create configmap dashboards-istio --from-file=./apps/infra/observability/dashboards/istio -o yaml --dry-run=client > ./apps/infra/observability/configmap-dashboards-istio.yaml
	$(KUBECTL) -n monitoring create configmap dashboards-sock-shop --from-file=./apps/infra/observability/dashboards/sock-shop -o yaml --dry-run=client > ./apps/infra/observability/configmap-dashboards-sock-shop.yaml
	@echo
	@echo "Make sure to add label for grafana sidecar"
	@echo

.PHONY: create-litmus-server-rbac-configmaps
create-litmus-server-rbac-configmaps: ## Create litmus server rbac ConfigMaps
	$(KUBECTL) -n litmus create configmap ka0s-manifests --from-file=./apps/apps/litmus/manifests -o yaml --dry-run=client > ./apps/apps/litmus/configmap-manifests.yaml

.PHONY: create-locust-configmap
create-locust-configmap: ## Create locust ConfigMap (prints to stdout)
	@$(KUBECTL) -n loadtest create configmap locust --from-file=locustfile.py=./apps/apps/loadtest/locustfile.py -o yaml --dry-run=client

# app-manifest/ is pre-rendered because the litmus runner image has no kustomize
# or git - experiments/sock-shop/experiment.yaml applies these files directly.
.PHONY: render-app-manifests
render-app-manifests: ## Re-render app-manifest/ from the sock-shop flavour overlays
	kustomize build apps/apps/sock-shop/flavours/weak      > app-manifest/weak-sock-shop.yaml
	kustomize build apps/apps/sock-shop/flavours/resilient > app-manifest/resilient-sock-shop.yaml
	@echo
	@echo "Committed files were rendered with an older kustomize - expect a large"
	@echo "but semantically empty reordering diff."
	@echo

##@ Test & lint (CI entrypoints)

.PHONY: fmt
fmt: ## Format check (tofu)
	tofu fmt --check --recursive

.PHONY: lint
lint: ## Lint (tflint)
	tflint --recursive

.PHONY: test
test: ## The Baseline check against kind-$(KIND_CLUSTER) (BASELINE_SETTLE_TIMEOUT, default 20m)
	go test ./... -count=1 -timeout 1h -coverprofile cover.out

.PHONY: test-unit
test-unit: ## The Baseline check's unit tests only (no cluster)
	go test ./... -count=1 --ginkgo.label-filter=unit

.PHONY: validate
validate: ## Validate YAML - kubeconform every manifest + kustomize overlay
	./tools/validate.sh

##@ Keys & secrets

.PHONY: gen-keys
gen-keys: ## Generate ssh keys
	./tools/gen-keys.sh

.PHONY: gh-add-deploy-key
gh-add-deploy-key: ## Add Deployment key to github
	gh repo deploy-key add keys $(SSH_PUB_KEY)

##@ Proxy & custom CA

# /usr/local/share/ca-certificates/extra/mitmproxy-ca-cert.crt
.PHONY: create-ca-res
create-ca-res: target/manifest-ca-certs.yaml ## Create the ca-certs manifest (feed it to tofu as bootstrap_path)

target/manifest-ca-certs.yaml: target
	cat $(CA_CERTS_FILE) | $(KUBECTL) create configmap ca-certs --from-file=ca-certificates.crt=/dev/stdin --dry-run=client -o yaml > target/manifest-ca-certs.yaml

.PHONY: recreate-litmus-ca-res
recreate-litmus-ca-res: target/manifest-ca-certs.yaml ## Re-create litmus ca certs
	$(KUBECTL) -n $(LITMUS_NS) delete configmap ca-certs || true
	$(KUBECTL) -n $(LITMUS_NS) create -f target/manifest-ca-certs.yaml
#	$(KUBECTL) -n $(LITMUS_NS) delete secret ca-certs || true
#	cat $(CA_CERTS_FILE) | $(KUBECTL) -n $(LITMUS_NS) create secret generic ca-certs --from-file=ca-certificates.crt=/dev/stdin

# LEGACY: the 3.x chart has a native top-level proxy.{httpProxy,httpsProxy,noProxy,
# components} block, stubbed out in apps/apps/litmus/release.yaml. Prefer that.
.PHONY: patch-litmus-ca-certs
patch-litmus-ca-certs: ## [LEGACY] Patch litmus ca certs at runtime
	$(KUBECTL_PATCH) deployment $(LITMUS_SERVER_DEPLOYMENT) --patch-file $(PATCH_LITMUS_CA_CERTS)

.PHONY: patch-litmus-proxy-env
patch-litmus-proxy-env: ## [LEGACY] Patch litmus proxy env at runtime
	$(KUBECTL_PATCH) deployment $(LITMUS_SERVER_DEPLOYMENT) --patch-file $(PATCH_LITMUS_SERVER_PROXY)

##@ Misc

.PHONY: image-summary
image-summary: ## Show deployed images
	$(KUBECTL) get pods --all-namespaces -o jsonpath="{.items[*].spec.containers[*].image}" | tr -s '[[:space:]]' '\n' | grep -v quay.io/openshift/okd-content | sort | uniq -c | sort -n | tac

.PHONY: show-kiali-token
show-kiali-token: ## Show kiali token
	@$(KUBECTL) -n istio-system get $$($(KUBECTL) -n istio-system get secret -o name | grep secret/kiali) --template={{.data.token}} | base64 --decode; echo

# helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server
.PHONY: install-metrics-server
install-metrics-server: ## Install metrics server
	echo 'defaultArgs: ["--cert-dir=/tmp", "--kubelet-preferred-address-types=InternalIP,ExternalIP,Hostname", "--kubelet-use-node-status-port", "--metric-resolution=15s", "--kubelet-insecure-tls"]' | \
	$(HELM) upgrade --install -n monitoring --create-namespace metrics-server metrics-server/metrics-server -f -
# --kubelet-insecure-tls # Needed for at least kind
