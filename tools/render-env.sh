#!/usr/bin/env bash
#
# Render what an Env's Flux objects deploy - the way Flux would render it, from
# the working tree - into a directory, for the Sync Rehearsal (make rehearsal,
# test/rehearsal_test.go). Ported from flux-conductr.
#
# Usage: tools/render-env.sh <env> <render-dir>     (env: a directory in envs/)
#
# render-dir must be missing or empty. It gets one directory per applier: each
# Flux Kustomization and HelmRelease, the FluxInstance (Flux itself), and each
# app-manifest/ file, which the sock-shop Experiment applies, not Flux.
#
#   <render-dir>/<kind>.<namespace>.<name>/manifests.yaml  what it applies
#   <render-dir>/<kind>.<namespace>.<name>/applier.json
#     {"name", "namespace", "createNamespace"}
#
# "namespace" is where an object without one goes ("" when nothing says) and
# "createNamespace" whether the applier creates it (install.createNamespace).
# It starts at envs/<env> and follows every Flux object it finds. Sources that
# read this repo are rendered from the working tree. It stops at what it cannot
# render the way Flux would.
#
# Needs the tools pinned in .tool-versions, and network access for the charts
# and Flux's manifests.

set -o errexit -o nounset -o pipefail

[[ $# -eq 2 ]] || {
  echo "Usage: tools/render-env.sh <env> <render-dir>" >&2
  exit 1
}

# Capabilities the running cluster has, so charts render their monitoring objects.
readonly API_VERSIONS=(
  monitoring.coreos.com/v1
  monitoring.coreos.com/v1/ServiceMonitor
  monitoring.coreos.com/v1/PodMonitor
  monitoring.coreos.com/v1/PrometheusRule
)

readonly PARALLEL_CHARTS=4

fail() {
  echo "ERROR - $*" >&2
  exit 1
}

log() { echo "INFO - $*" >&2; }

env=$1
[[ -z $(ls -A "$2" 2>/dev/null) ]] || fail "render dir $2 is not empty"
mkdir -p "$2"
render_dir=$(cd "$2" && pwd)
cd "$(dirname "$0")/.."
[[ -d envs/$env ]] || fail "no Env envs/$env"

kube_version=$(sed -n 's|.*"kindest/node:v\([0-9.]*\)".*|\1|p' tf/variables.tf)
work_dir=$(mktemp -d)
trap 'rm -rf "$work_dir"' EXIT
tree="$work_dir/tree" # a copy, since flux build edits kustomization files
mkdir "$tree"
cp -r apps envs "$tree"
sync_url=$(yq '.spec.sync.url' "envs/$env/flux-system/flux-instance.yaml")

field() { jq -r "$2 // empty" <<<"$1"; } # object, jq path

key_of() { jq -r '"\(.kind | ascii_downcase).\(.metadata.namespace).\(.metadata.name)"' <<<"$1"; }

# manifests file, API group, kind -> its objects of that kind, one JSON per line
objects_of() {
  group=$2 kind=$3 yq -o=json -I=0 \
    'select(.kind == strenv(kind) and (.apiVersion | test("^" + strenv(group) + "/")))' "$1"
}

# API group, kind, namespace, name -> that object, from any render
find_object() {
  local found
  found=$(cat "$work_dir/$2.jsonl" 2>/dev/null |
    jq -c --arg namespace "$3" --arg name "$4" \
      'select(.metadata.namespace == $namespace and .metadata.name == $name)' | head -n 1)
  [[ -n $found ]] || fail "no $2 $3/$4 in any render"
  echo "$found"
}

index_objects() { # API group, kind - remember the kind's objects for find_object
  local manifests
  for manifests in "$render_dir"/*/manifests.yaml; do objects_of "$manifests" "$1" "$2"; done >"$work_dir/$2.jsonl"
}

describe_applier() { # object, namespace, createNamespace
  jq --arg namespace "$2" --argjson create "$3" \
    '{name: "\(.kind) \(.metadata.namespace)/\(.metadata.name)", namespace: $namespace, createNamespace: $create}' \
    <<<"$1" >"$render_dir/$(key_of "$1")/applier.json"
}

start_render() { # object -> the manifests file to write
  local dir
  dir="$render_dir/$(key_of "$1")"
  [[ ! -e $dir ]] || fail "$(key_of "$1") is deployed twice"
  mkdir "$dir"
  echo "$dir/manifests.yaml"
}

require_this_repo() { # Kustomization - its source must be this repo
  local kind namespace name url
  kind=$(field "$1" .spec.sourceRef.kind)
  name=$(field "$1" .spec.sourceRef.name)
  namespace=$(jq -r '.spec.sourceRef.namespace // .metadata.namespace' <<<"$1")
  [[ $kind == GitRepository ]] || fail "$(key_of "$1"): unsupported source $kind"
  [[ $namespace/$name != flux-system/flux-system ]] || return 0 # the FluxInstance's own
  index_objects source.toolkit.fluxcd.io GitRepository
  url=$(find_object source.toolkit.fluxcd.io GitRepository "$namespace" "$name")
  url=$(field "$url" .spec.url)
  [[ $url == "$sync_url" ]] || fail "$(key_of "$1"): unsupported source $url"
}

render_kustomization() { # Kustomization
  local manifests object_file
  require_this_repo "$1"
  log "Building $(key_of "$1")"
  manifests=$(start_render "$1")
  object_file="$work_dir/kustomization.json"
  echo "$1" >"$object_file"
  (cd "$tree" && flux build kustomization "$(field "$1" .metadata.name)" \
    --namespace "$(field "$1" .metadata.namespace)" --path "$(field "$1" .spec.path)" \
    --kustomization-file "$object_file" --dry-run) >"$manifests"
  describe_applier "$1" "$(field "$1" .spec.targetNamespace)" false
  follow "$manifests"
}

render_flux() { # FluxInstance
  local manifests
  log "Building $(key_of "$1")"
  manifests=$(start_render "$1")
  flux-operator build instance -f - <<<"$1" >"$manifests"
  describe_applier "$1" "$(field "$1" .metadata.namespace)" false
}

each() { # manifests file, API group, kind, render function
  local objects object
  objects=$(objects_of "$1" "$2" "$3")
  while IFS= read -r object <&3; do
    [[ -z $object ]] || "$4" "$object"
  done 3<<<"$objects"
}

follow() { # manifests file - render what its Flux objects deploy, but the charts
  each "$1" fluxcd.controlplane.io FluxInstance render_flux
  each "$1" kustomize.toolkit.fluxcd.io Kustomization render_kustomization
}

render_root() { # what the FluxInstance's sync applies
  local root manifests
  root='{"kind": "Kustomization", "metadata": {"namespace": "flux-system", "name": "flux-system"}}'
  manifests=$(start_render "$root")
  kustomize build --load-restrictor=LoadRestrictionsNone "$tree/envs/$env" >"$manifests"
  describe_applier "$root" "" false
  follow "$manifests"
}

render_app_manifests() { # what the sock-shop Experiment applies, per flavour
  local app_manifest name object manifests
  for app_manifest in app-manifest/*.yaml; do
    name=$(basename "$app_manifest" .yaml)
    object='{"kind": "Experiment", "metadata": {"namespace": "sock-shop", "name": "'$name'"}}'
    manifests=$(start_render "$object")
    cp "$app_manifest" "$manifests"
    describe_applier "$object" "" false
  done
}

chart_from_repository() { # HelmRelease -> chart reference flags
  local namespace repository url chart
  namespace=$(jq -r '.spec.chart.spec.sourceRef.namespace // .metadata.namespace' <<<"$1")
  [[ $(field "$1" .spec.chart.spec.sourceRef.kind) == HelmRepository ]] ||
    fail "$(key_of "$1"): unsupported chart source"
  repository=$(find_object source.toolkit.fluxcd.io HelmRepository "$namespace" "$(field "$1" .spec.chart.spec.sourceRef.name)")
  url=$(field "$repository" .spec.url)
  chart=$(field "$1" .spec.chart.spec.chart)
  if [[ $url == oci://* ]]; then echo "$url/$chart"; else printf -- '%s\n--repo\n%s\n' "$chart" "$url"; fi
  printf -- '--version\n%s\n' "$(jq -r '.spec.chart.spec.version // "*"' <<<"$1")"
}

chart_from_artifact() { # HelmRelease -> chart reference flags
  local namespace artifact tag
  namespace=$(jq -r '.spec.chartRef.namespace // .metadata.namespace' <<<"$1")
  [[ $(field "$1" .spec.chartRef.kind) == OCIRepository ]] || fail "$(key_of "$1"): unsupported chartRef"
  artifact=$(find_object source.toolkit.fluxcd.io OCIRepository "$namespace" "$(field "$1" .spec.chartRef.name)")
  tag=$(field "$artifact" .spec.ref.tag)
  [[ -n $tag ]] || fail "$(key_of "$1"): its OCIRepository names no tag"
  printf -- '%s\n--version\n%s\n' "$(field "$artifact" .spec.url)" "$tag"
}

chart_args() { # HelmRelease -> chart reference flags
  if [[ -n $(field "$1" .spec.chartRef) ]]; then chart_from_artifact "$1"; else chart_from_repository "$1"; fi
}

values_from_config_map() { # HelmRelease, valuesFrom entry -> the values
  local config_map
  [[ $(jq -r '.kind + (.targetPath // "")' <<<"$2") == ConfigMap ]] ||
    fail "$(key_of "$1"): unsupported valuesFrom $2"
  config_map=$(find_object v1 ConfigMap "$(field "$1" .metadata.namespace)" "$(field "$2" .name)")
  jq -r --arg key "$(jq -r '.valuesKey // "values.yaml"' <<<"$2")" '.data[$key]' <<<"$config_map"
}

write_values() { # HelmRelease, dir - one file per source, in Flux's order
  local entries entry i=10
  entries=$(jq -c '.spec.valuesFrom // [] | .[]' <<<"$1")
  while IFS= read -r entry <&4; do
    [[ -z $entry ]] || values_from_config_map "$1" "$entry" >"$2/$((i++)).yaml"
  done 4<<<"$entries"
  jq '.spec.values // {}' <<<"$1" >"$2/99.yaml"
}

release_name() { # HelmRelease - Flux prefixes the target namespace by default
  jq -r '.spec.releaseName // ([.spec.targetNamespace // empty, .metadata.name] | join("-"))' <<<"$1"
}

render_helm_release() { # HelmRelease
  local manifests namespace values_dir chart crds=--include-crds
  local -a source values
  [[ -z $(field "$1" .spec.postRenderers) ]] || fail "$(key_of "$1"): unsupported postRenderers"
  [[ $(field "$1" .spec.install.crds) != Skip ]] || crds=--skip-crds
  log "Rendering $(key_of "$1")"
  manifests=$(start_render "$1")
  namespace=$(jq -r '.spec.targetNamespace // .metadata.namespace' <<<"$1")
  values_dir=$(mktemp -d -p "$work_dir")
  write_values "$1" "$values_dir"
  chart=$(chart_args "$1")
  mapfile -t source <<<"$chart"
  values=("$values_dir"/*.yaml)
  helm template "$(release_name "$1")" "${source[@]}" "$crds" --skip-tests \
    --namespace "$namespace" --kube-version "$kube_version" \
    "${API_VERSIONS[@]/#/--api-versions=}" \
    "${values[@]/#/--values=}" >"$manifests" || fail "$(key_of "$1") did not render"
  describe_applier "$1" "$namespace" "$(jq '.spec.install.createNamespace // false' <<<"$1")"
}

render_helm_releases() { # in any render, a few charts at a time
  local manifests releases release
  index_objects source.toolkit.fluxcd.io HelmRepository
  index_objects source.toolkit.fluxcd.io OCIRepository
  index_config_maps
  releases=$(for manifests in "$render_dir"/*/manifests.yaml; do
    objects_of "$manifests" helm.toolkit.fluxcd.io HelmRelease
  done)
  while IFS= read -r release <&3; do
    [[ $(jobs -rp | wc -l) -lt $PARALLEL_CHARTS ]] || wait -n || true # failures are counted below
    [[ -z $release ]] || render_in_background "$release" 3<&-
  done 3<<<"$releases"
  wait
  [[ ! -e $work_dir/failed ]] || fail "not every HelmRelease rendered"
}

render_in_background() { # HelmRelease - leaves $work_dir/failed when it fails
  (
    trap '[[ $? -eq 0 ]] || touch "$work_dir/failed"' EXIT
    render_helm_release "$1"
  ) &
}

index_config_maps() { # the core group has no name for objects_of
  local manifests
  for manifests in "$render_dir"/*/manifests.yaml; do
    yq -o=json -I=0 'select(.kind == "ConfigMap")' "$manifests"
  done >"$work_dir/ConfigMap.jsonl"
}

render_root
render_helm_releases
render_app_manifests
