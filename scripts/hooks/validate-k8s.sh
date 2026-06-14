#!/usr/bin/env bash
set -euo pipefail
# PostToolUse hook (matcher: Edit|Write). Validates Kubernetes / Helm YAML that
# the learner just wrote. The matcher only filters on the TOOL NAME, so we read
# the event JSON and decide based on the file path.
#
# Contract: degrade gracefully. If the relevant tool (helm / kubeconform /
# kubectl) is not installed yet, exit 0 silently -- the IDX environment may not
# have been rebuilt and we must never block a plain file save.
#
# Exit codes (PostToolUse semantics):
#   0  -> success / not applicable
#   2  -> validation failed; stderr is surfaced back to Claude so it can explain
#         the problem to the learner (the write itself is not undone).

command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"
FILE="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"

# Only YAML.
case "$FILE" in
  *.yaml|*.yml) ;;
  *) exit 0 ;;
esac

# Only act on files that are actually k8s/helm manifests. We key off the path:
# anywhere under a helm/ tree, a k8s/ tree, or a top-level k8s dir.
case "$FILE" in
  */helm/*|*/k8s/*|k8s/*|helm/*) ;;
  *) exit 0 ;;
esac

[[ -f "$FILE" ]] || exit 0

fail() {
  # $1 = human explanation block already built by caller
  echo "$1" >&2
  exit 2
}

# --- Helm chart path: render the template, then validate the rendered output ---
# Detect "under helm/" by walking up to find a Chart.yaml.
is_helm=0
case "$FILE" in
  */helm/*|helm/*) is_helm=1 ;;
esac

if [[ "$is_helm" == "1" ]]; then
  # Walk up from the file's directory to find the chart root (has Chart.yaml).
  chartdir="$(dirname "$FILE")"
  while [[ "$chartdir" != "/" && "$chartdir" != "." ]]; do
    if [[ -f "$chartdir/Chart.yaml" ]]; then break; fi
    parent="$(dirname "$chartdir")"
    [[ "$parent" == "$chartdir" ]] && break
    chartdir="$parent"
  done

  # No chart root found, or helm/kubeconform missing -> nothing we can do.
  [[ -f "$chartdir/Chart.yaml" ]] || exit 0
  command -v helm >/dev/null 2>&1 || exit 0
  command -v kubeconform >/dev/null 2>&1 || exit 0

  if ! rendered="$(helm template "$chartdir" 2>&1)"; then
    fail "$(cat <<EOF
Helm template FAILED for chart: $chartdir
(triggered by editing $FILE)

$rendered

Learner note: \`helm template\` renders your chart's templates with the values
into plain Kubernetes manifests WITHOUT contacting any cluster. A failure here
is almost always a Go-template problem in templates/ or a missing/!malformed
value: an unclosed {{ }}, a reference to a value that isn't in values.yaml, or
bad indentation in the YAML the template emits. Fix it and save again.
EOF
)"
  fi

  if ! out="$(printf '%s' "$rendered" | kubeconform -ignore-missing-schemas -summary 2>&1)"; then
    fail "$(cat <<EOF
kubeconform FAILED on the rendered chart: $chartdir
(triggered by editing $FILE)

$out

Learner note: the chart rendered fine, but the resulting Kubernetes objects do
not match the API schemas. Common causes: a wrong \`apiVersion\`/\`kind\` pair,
a misspelled or misplaced field (e.g. spec.template.spec vs spec.spec), or a
required field left out. \`-ignore-missing-schemas\` means CRDs it doesn't know
about are skipped, so a real error here is about core/built-in resources.
EOF
)"
  fi

  echo "Kubernetes/Helm OK: chart $chartdir renders and passes kubeconform."
  exit 0
fi

# --- Plain manifest path (under k8s/) ---
if command -v kubeconform >/dev/null 2>&1; then
  if ! out="$(kubeconform -ignore-missing-schemas -summary "$FILE" 2>&1)"; then
    fail "$(cat <<EOF
kubeconform FAILED for manifest: $FILE

$out

Learner note: kubeconform checks your manifest against the Kubernetes API
schemas (offline, no cluster needed). Look for a wrong \`apiVersion\`/\`kind\`
combo, a misspelled or misplaced field, or a missing required field. CRDs the
tool doesn't recognize are skipped (\`-ignore-missing-schemas\`), so a failure
here points at a core resource you can fix directly.
EOF
)"
  fi
  echo "Kubernetes OK: $FILE passed kubeconform."
  exit 0
fi

# Fallback to a client-side dry run if kubeconform isn't around.
if command -v kubectl >/dev/null 2>&1; then
  if ! out="$(kubectl apply --dry-run=client -f "$FILE" 2>&1)"; then
    fail "$(cat <<EOF
kubectl client dry-run FAILED for manifest: $FILE

$out

Learner note: \`--dry-run=client\` validates the manifest locally without
sending anything to a cluster. The message above usually names the bad field
or the invalid value. Fix it and save again.
EOF
)"
  fi
  echo "Kubernetes OK: $FILE passed kubectl client dry-run."
  exit 0
fi

# No validation tool installed yet -> stay quiet.
exit 0
