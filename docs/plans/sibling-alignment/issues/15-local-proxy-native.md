# 15 — local-proxy uses the chart-native proxy settings

Status: ready-for-agent
Blocked by: 05

`local-proxy` configures litmus with the litmus chart's own `proxy:` block
instead of runtime patches, so the legacy patch targets and their patch files
go. The Env is documented as having no Baseline until networking 02 gives
`make test` a proxy to run against.

## Acceptance

- [ ] `local-proxy` renders with litmus's `proxy:` values; `make validate` passes
- [ ] The `patch-litmus-*` targets and their patch files are gone
- [ ] AGENTS.md's proxy section reflects this; networking 02 links here
