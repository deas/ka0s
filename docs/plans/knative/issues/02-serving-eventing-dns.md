# Add knative serving/eventing DNS (nip.io?)

Status: wontfix — Knative is removed, 2026-12-23
Blocked by: none
Type: Trial

Only `KnativeEventing` is deployed (`apps/apps/knative/eventing.yaml`);
`KnativeServing` is not, and there is no DNS wiring for it.
`apps/infra/knative/serving-default-domain.yaml` exists but is unreferenced, and
`apps/infra/knative-istio/` is a dormant component.

`nip.io` is the usual trick for giving Knative real-looking hostnames on a local
cluster without touching DNS.

## Comments

2026-12-23 — A human chose to remove Knative: nothing used it: no Broker, Trigger, Source or Knative Service, Serving never enabled, and no Experiment touched it, for 11 pods and about 850 MiB on the node.
