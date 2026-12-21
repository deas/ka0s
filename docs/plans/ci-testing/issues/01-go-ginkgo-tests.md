# Add a make test - there is no test suite

Status: needs-triage
Blocked by: none

`tools/validate.sh` (`make validate`) is the closest thing to a test suite and it
only checks that manifests parse and conform to schemas. Nothing asserts the
cluster actually works.

argocd-conductr has `make test` / `make test-watch` running Go + Ginkgo specs
against a live cluster (`main.go`, `test/`, `go.mod`), plus `make test-prom-rules`
(promtool) and `make gator-verify` (OPA Gatekeeper). ka0s has none of these -
`.github/workflows/pr.yml` even has a commented-out `make test` step waiting for one.

Smallest useful first spec: all Flux Kustomizations reach Ready. That would have
caught the `dependsOn: infrastructure` typo in `envs/local-proxy/apps.yaml` that
survived until the layout rename.
