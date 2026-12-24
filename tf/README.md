# Terraform Infra for ka0s

## Usage

See [main documentation](../README.md). Drive it through the root `Makefile`
(`make cluster-up` / `cluster-down`), which picks the tofu workspace and tfvars per env.
The tables below are generated: after changing a variable or output, run
`make generate-docs` from the repo root.

<!-- BEGINNING OF PRE-COMMIT-TERRAFORM DOCS HOOK -->
## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| bootstrap\_path | Bootstrap path to yaml we apply before flux | `string` | `null` | no |
| cilium\_helmrelease\_path | n/a | `string` | `"../apps/infra/cilium/release-cilium.yaml"` | no |
| dns\_hosts | n/a | `map(string)` | `null` | no |
| extra\_mounts | n/a | `list(map(string))` | `[]` | no |
| extra\_port\_mappings | n/a | `list(map(string))` | `[]` | no |
| flux\_system\_path | Repo-relative directory holding the Env's flux-operator.yaml and flux-instance.yaml | `string` | `"envs/local/flux-system"` | no |
| git\_server | Where Flux syncs from: gitea (the in-cluster Git Server, pushed the current branch), github, or a repo URL | `string` | `"gitea"` | no |
| kind\_cluster\_image | The kind node image, a Shared Component: keep it at flux-conductr's | `string` | `"kindest/node:v1.36.4"` | no |
| kind\_cluster\_name | Cluster name | `string` | `null` | no |
| sops\_gpg\_key\_path | The SOPS GPG private key (an Out-of-git Input). Without the file the sops-gpg Secret is empty. | `string` | `"../keys/ka0s-priv.asc"` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| cluster | Object describing the whole created project |
<!-- END OF PRE-COMMIT-TERRAFORM DOCS HOOK -->