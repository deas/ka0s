# Add first-class mitmproxy support

Status: needs-triage
Blocked by: none

The proxy/custom-CA path is a deliberate design point (`envs/local-proxy`,
`make create-ca-res`, the `ca-certs` ConfigMap overlay) but `mitmproxy` itself is
run out of band on the host.

Shipping a deployment would make the proxy scenario reproducible instead of
"works on my machine". Note the chicken-and-egg comment in
`envs/local-proxy/flux-system/kustomization.yaml`: the proxy cannot be patched at
bootstrap when the initial repo fetch is already over HTTPS.
