---
id: KAOS-6
title: 'ci-testing 01: Add a make test - there is no test suite'
status: done
assignee: []
created_date: '2027-01-01T12:32:15Z'
updated_date: '2027-01-01T12:32:19Z'
field_updated_at:
  content: '2027-01-01T12:32:19.009Z'
labels: []
milestone: m-2
dependencies: []
type: task
ordinal: 6000
workflow_history:
  - at: '2027-01-01T12:32:15Z'
    status: done
---

## Description

<!-- SECTION:DESCRIPTION:BEGIN -->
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
<!-- SECTION:DESCRIPTION:END -->

## Comments

<!-- COMMENTS:BEGIN -->
author: before the conversion
created: 2027-01-01T12:32:19Z

---

2026-12-22: Superseded by sibling-alignment 04: `make test` is flux-conductr's Baseline check, ported (every Flux object Ready, only Watchdog firing), with `make test-unit` in `pr.yml`.

---
<!-- COMMENTS:END -->
