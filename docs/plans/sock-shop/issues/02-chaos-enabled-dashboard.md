# Recover the chaos 'enabled' panel in the sock-shop dashboard

Status: needs-triage
Blocked by: none

The sock-shop dashboard used to surface whether chaos was currently active. That
panel no longer works and needs re-wiring - most likely against the
chaos-exporter metrics, which are scraped via
`apps/apps/litmus/service-monitor-chaos-exporter.yaml`.
