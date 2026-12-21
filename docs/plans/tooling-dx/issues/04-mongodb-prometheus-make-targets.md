# Add mongodb/prometheus convenience make targets

Status: needs-triage
Blocked by: none

Getting at the litmus MongoDB (credentials, a shell) and at Prometheus (a quick
query without the UI) is currently a matter of remembering the right
`kubectl exec` / `port-forward` incantation.

The Makefile already has this kind of ergonomics elsewhere
(`show-kiali-token`, `all-loadbalancer-services`, `workload-labels`) - add the
`##@ Misc` equivalents.
