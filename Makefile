KUBECTL=kubectl --context kind-$(KIND_CLUSTER)
HELM=helm
CA_CERTS_FILE=/etc/ssl/certs/ca-certificates.crt
SSH_PUB_KEY=keys/id_rsa-ka0s.pub
LITMUS_NS=litmus
APP_FLAVOR=weak

# Which env under envs/ to bring up. `local` (default) or `local-proxy`.
ENV ?= local

# The Git Server Flux syncs from: gitea (in-cluster, the default), github, or a repo URL
GIT_SERVER ?= gitea
FLUX_INSTANCE=envs/$(ENV)/flux-system/flux-instance.yaml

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
cluster-up: ## Bring up the ENV cluster (kind -> cilium -> flux, plus cloud-provider-kind), reading GIT_SERVER (gitea by default, once HEAD's Sync Rehearsal passes; github or a repo URL)
	if [ "$(GIT_SERVER)" = gitea ] ; then tools/rehearse-commit ; fi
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
cluster-down: ## Tear down the ENV cluster (kind node, that workspace's tofu state, kube context)
	cd tf && tofu workspace select $(TF_WORKSPACE_FOR_ENV) && $(MAKE) quick-destroy TFVARS=$(ENV).tfvars
	@tools/forget-kube-context "kind-$(KIND_CLUSTER)"

.PHONY: cluster-urls
cluster-urls: ## Show the UIs behind the Gateway, one listener each, with their logins
	@KIND_CLUSTER=$(KIND_CLUSTER) tools/gateway-urls

.PHONY: open-app
open-app: ## Open the Litmus portal (the Gateway's litmus listener) in your browser
	@url=$$(KIND_CLUSTER=$(KIND_CLUSTER) tools/gateway-urls | awk '$$1 == "litmus:" {print $$2}') ; \
	echo "$$url" ; \
	(xdg-open "$$url" || open "$$url") 2>/dev/null || true

.PHONY: all-loadbalancer-services
all-loadbalancer-services: ## Show the LoadBalancer services and their IP:port (from cloud-provider-kind)
	@$(KUBECTL) get svc -A -o jsonpath='{range .items[?(@.spec.type=="LoadBalancer")]}{.metadata.namespace}/{.metadata.name} {.status.loadBalancer.ingress[0].ip}:{.spec.ports[0].port}{"\n"}{end}'

##@ Git Server

.PHONY: gitea-push
gitea-push: ## Push the current branch to the in-cluster Gitea, URLs rewritten to read it, once its Sync Rehearsal passes (REHEARSAL=skip overrides)
	tools/rehearse-commit
	tools/gitea push

.PHONY: gitops-push
gitops-push: ## Push the current branch to PUSH_URL, URLs rewritten to read REPO_URL (another Git Server)
	tools/gitops-push "$(PUSH_URL)" "$(REPO_URL)"

.PHONY: set-gitops-repo
set-gitops-repo: ## Set gitops repo to NEW_URL (every file naming the current one)
	if [ -z "$(NEW_URL)" ] ; then echo "NEW_URL must not be empty"; exit 1; fi
	old_url=$$(yq '.spec.sync.url' $(FLUX_INSTANCE)); grep -rlF --include='*.yaml' "$${old_url}" envs apps experiments | while read f ; do sed -i "s,$${old_url},$(NEW_URL),g" "$${f}"; done

##@ Chaos (Litmus execution plane + scenarios)

# Flux connects the Chaos Infrastructure and the ChaosHub (apps/apps/litmus-connect,
# ADR 0001); the admin password it generated lives in the litmus-admin Secret.
.PHONY: litmus-login
litmus-login: ## Print the ChaosCenter admin user and its generated password, one per line
	@$(KUBECTL) -n $(LITMUS_NS) get secret litmus-admin -o jsonpath='{.data.username}' | base64 -d; echo
	@$(KUBECTL) -n $(LITMUS_NS) get secret litmus-admin -o jsonpath='{.data.password}' | base64 -d; echo

.PHONY: run-experiment
run-experiment: ## Start the sock-shop Experiment (APP_FLAVOR), without ChaosCenter; about 15 minutes
	@KIND_CLUSTER=$(KIND_CLUSTER) tools/run-experiment $(APP_FLAVOR)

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
	kubectl -n monitoring create configmap dashboards-sock-shop --from-file=./apps/infra/observability/dashboards/sock-shop -o yaml --dry-run=client > ./apps/infra/observability/configmap-dashboards-sock-shop.yaml
	@echo
	@echo "Make sure to add label for grafana sidecar"
	@echo

# app-manifest/ is pre-rendered because the litmus runner image has no kustomize
# or git - experiments/sock-shop/experiment.yaml applies these files directly.
.PHONY: render-app-manifests
render-app-manifests: ## Re-render app-manifest/ from the sock-shop flavour overlays
	kustomize build apps/apps/sock-shop/flavours/weak      > app-manifest/weak-sock-shop.yaml
	kustomize build apps/apps/sock-shop/flavours/resilient > app-manifest/resilient-sock-shop.yaml

.PHONY: generate-docs
generate-docs: ## Regenerate tf/README.md's inputs/outputs tables (terraform-docs, tf/.terraform-docs.yml)
	terraform-docs tf

##@ Test & lint (CI entrypoints)

.PHONY: fmt
fmt: ## Format check (tofu)
	tofu fmt --check --recursive

.PHONY: lint
lint: ## Lint go/opentofu (go vet, tflint)
	go vet ./...
	tflint --recursive

.PHONY: check-tickets
check-tickets: ## Refuse a Ticket that could run a shell command, or one in the old place
	tools/check-tickets

.PHONY: test-prom-rules
test-prom-rules: ## Unit test the PrometheusRules with promtool (no cluster; CI gate)
	yq '.spec' apps/apps/sock-shop/base/prometheusrule.yaml > test/prom-rules/sock-shop.rules.yaml
	promtool test rules test/prom-rules/sock-shop.yaml

.PHONY: test
test: ## The Baseline check against kind-$(KIND_CLUSTER) (BASELINE_SETTLE_TIMEOUT, default 20m)
	go test ./... -count=1 -timeout 1h -coverprofile cover.out -ginkgo.label-filter='!rehearsal'

.PHONY: test-unit
test-unit: ## The Baseline check's unit tests only (no cluster)
	go test ./... -count=1 --ginkgo.label-filter=unit

.PHONY: rehearsal
rehearsal: ## Sync Rehearsal: apply everything Flux would deploy, per Env, to a throwaway API server (no cluster)
	go test ./test -v -count=1 -timeout 35m -ginkgo.label-filter=rehearsal

.PHONY: validate
validate: ## Validate YAML (yq, kustomize build)
	./tools/validate.sh

##@ Recordings (assets/*.cast, the README's GIFs)

.PHONY: record-bring-up
record-bring-up: ## Record a cold bring-up into assets/bring-up.cast; refuses while the cluster exists, even stopped
	@nodes=$$(docker ps -aq --filter "label=io.x-k8s.kind.cluster=$(KIND_CLUSTER)") || exit 1 ; \
	if [ -n "$$nodes" ] ; then \
		echo "The cluster $(KIND_CLUSTER) exists; recording needs a cold start. Run 'make cluster-down' first (it discards the cluster's Gitea and Litmus's runs)."; exit 1; fi
	tools/record-session bring-up

.PHONY: record-change-loop
record-change-loop: ## Record the Change loop on the running cluster into assets/change-loop.cast; pushes a demo commit to its Gitea, then HEAD again
	tools/record-from-clone change-loop

.PHONY: record-refused-push
record-refused-push: ## Record a push the Sync Rehearsal refuses into assets/refused-push.cast (needs the running cluster, pushes HEAD to its Gitea)
	tools/record-from-clone refused-push

.PHONY: record-experiment
record-experiment: ## Record a run of the sock-shop Experiment on the running cluster into assets/experiment.cast
	tools/record-session experiment

.PHONY: render-recordings
render-recordings: ## Render every assets/*.cast to its GIF and print the speed for its caption (needs no cluster, but render-recordings from the maintainer's dotfiles)
	@command -v render-recordings >/dev/null || { echo "render-recordings is not installed; it comes from https://github.com/deas/dotfiles"; exit 1; }
	render-recordings

##@ Keys & secrets

.PHONY: gen-keys
gen-keys: ## Generate ssh and gpg keys (keys/)
	./tools/gen-keys.sh

.PHONY: import-keys
import-keys: ## Import the gpg keys from keys/
	./tools/import-keys.sh

.PHONY: gh-add-deploy-key
gh-add-deploy-key: ## Add Deployment key to github
	gh repo deploy-key add $(SSH_PUB_KEY) --title ka0s

##@ Proxy & custom CA

# /usr/local/share/ca-certificates/extra/mitmproxy-ca-cert.crt
.PHONY: create-ca-res
create-ca-res: target/manifest-ca-certs.yaml ## Create the ca-certs manifest (feed it to tofu as bootstrap_path)

target/manifest-ca-certs.yaml: target
	cat $(CA_CERTS_FILE) | kubectl create configmap ca-certs --from-file=ca-certificates.crt=/dev/stdin --dry-run=client -o yaml > target/manifest-ca-certs.yaml

.PHONY: recreate-litmus-ca-res
recreate-litmus-ca-res: target/manifest-ca-certs.yaml ## Re-create litmus ca certs
	$(KUBECTL) -n $(LITMUS_NS) delete configmap ca-certs || true
	$(KUBECTL) -n $(LITMUS_NS) create -f target/manifest-ca-certs.yaml
#	$(KUBECTL) -n $(LITMUS_NS) delete secret ca-certs || true
#	cat $(CA_CERTS_FILE) | $(KUBECTL) -n $(LITMUS_NS) create secret generic ca-certs --from-file=ca-certificates.crt=/dev/stdin

##@ Misc

.PHONY: image-summary
image-summary: ## Show deployed images
	$(KUBECTL) get pods --all-namespaces -o jsonpath="{.items[*].spec.containers[*].image}" | tr -s '[[:space:]]' '\n' | sort | uniq -c | sort -n | tac

.PHONY: show-kiali-token
show-kiali-token: ## Print a fresh Kiali login token
	@$(KUBECTL) -n istio-system create token kiali

.PHONY: litmus-mongo-login
litmus-mongo-login: ## Print the litmus MongoDB root user and password, one per line
	@echo root
	@$(KUBECTL) -n $(LITMUS_NS) get secret litmus-mongodb -o jsonpath='{.data.mongodb-root-password}' | base64 -d; echo

# The replica-set URI finds the primary, so writes work whichever pod holds it.
.PHONY: litmus-mongo-shell
litmus-mongo-shell: ## Open mongosh on the litmus MongoDB replica set (as root)
	$(KUBECTL) -n $(LITMUS_NS) exec -it litmus-mongodb-0 -c mongodb -- sh -c \
	  'mongosh --quiet "mongodb://root:$$MONGODB_ROOT_PASSWORD@litmus-mongodb-headless:27017/admin?replicaSet=$$MONGODB_REPLICA_SET_NAME"'

# Through the apiserver's service proxy: no port-forward to start or stop.
.PHONY: prom-query
prom-query: ## Run one PromQL query, e.g. make prom-query Q='up{namespace="litmus"}'
	@test -n "$(Q)" || { echo "usage: make prom-query Q='<PromQL>'" >&2; exit 1; }
	@$(KUBECTL) get --raw "/api/v1/namespaces/monitoring/services/prometheus-operated:9090/proxy/api/v1/query?query=$$(jq -rn --arg q '$(Q)' '$$q|@uri')" \
	  | jq -r '.data.result[] | "\(.metric | del(.__name__) | to_entries | map("\(.key)=\(.value)") | join(","))\t\(.value[1])"'

