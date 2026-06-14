#!/usr/bin/env bash
set -euo pipefail
# PreToolUse hook (matcher: Bash). This is the lab's SAFETY RAIL.
#
# Goals:
#   1. NEVER let a command reach a REAL Azure subscription. This lab is local
#      only (floci emulator + k3d). Any `az` call that isn't clearly aimed at
#      the local emulator is BLOCKED.
#   2. Protect the plan-only Terraform example from apply/destroy.
#   3. Block catastrophic filesystem wipes, and WARN on routine destructive ops.
#
# Blocking mechanism: exit code 2. For PreToolUse, exit 2 blocks the tool call
# and feeds stderr back to Claude as the reason.
#   (Alternative, equivalent: print to STDOUT a JSON object
#      {"hookSpecificOutput":{"hookEventName":"PreToolUse",
#       "permissionDecision":"deny","permissionDecisionReason":"..."}}
#    and exit 0. We use exit 2 here as it is the most reliable.)

command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"
CMD="$(printf '%s' "$input" | jq -r '.tool_input.command // empty')"
CWD="$(printf '%s' "$input" | jq -r '.cwd // empty')"

[[ -n "$CMD" ]] || exit 0

block() {
  echo "BLOCKED by guard hook (local-only Azure lab):" >&2
  echo "" >&2
  echo "$1" >&2
  exit 2
}

warn() {
  echo "CAUTION (allowed, but destructive):" >&2
  echo "$1" >&2
  exit 0
}

# ---------------------------------------------------------------------------
# 1. Catastrophic filesystem wipes -> BLOCK
# ---------------------------------------------------------------------------
if printf '%s' "$CMD" | grep -Eq 'rm[[:space:]]+(-[a-zA-Z]*f[a-zA-Z]*[[:space:]]+|-[a-zA-Z]*r[a-zA-Z]*[[:space:]]+|-rf[[:space:]]+|-fr[[:space:]]+).*(/|~|/home)([[:space:]]|$)'; then
  # Narrow to the truly dangerous targets: /, ~, /home
  if printf '%s' "$CMD" | grep -Eq 'rm[[:space:]]+-[a-zA-Z]*[[:space:]]*(/|~|/home)([[:space:]/]|$)' \
     || printf '%s' "$CMD" | grep -Eq 'rm[[:space:]]+-rf[[:space:]]+(/|~|/home)([[:space:]/]|$)' \
     || printf '%s' "$CMD" | grep -Eq 'rm[[:space:]]+-fr[[:space:]]+(/|~|/home)([[:space:]/]|$)'; then
    block "This looks like a root/home filesystem wipe (rm -rf on / , ~ or /home).
That would destroy your workspace. Refusing. If you really meant to remove a
specific project subdirectory, name that path explicitly instead."
  fi
fi

# ---------------------------------------------------------------------------
# 2. Real Azure: any `az` invocation not clearly local -> BLOCK
# ---------------------------------------------------------------------------
# Match `az` as a word (start of command or after ;, |, &&, etc.), so we don't
# false-positive on words like "size" or "amazing".
if printf '%s' "$CMD" | grep -Eq '(^|[;&|]|[[:space:]])az[[:space:]]'; then
  # Allow ONLY if the command clearly targets the local emulator / data plane.
  if printf '%s' "$CMD" | grep -Eq -- '--connection-string|\$CONN_STR|CONN_STR|AZURE_STORAGE_CONNECTION_STRING|--blob-endpoint|--queue-endpoint|--table-endpoint|localhost|127\.0\.0\.1|devstoreaccount1'; then
    : # local data-plane call -> allow through
  else
    block "This invokes the real Azure CLI (\`az\`) without targeting the local
emulator, so it could hit a REAL Azure subscription. This lab is LOCAL ONLY:
all storage/queues/topics live in the floci emulator and all Kubernetes runs in
k3d. Real control-plane operations (az group/aks/vm/network/keyvault/deployment,
az login/account/ad/role, az storage account create) are off-limits here.

If you meant a local data-plane operation, re-run it against the emulator, e.g.:
  - add  --connection-string \"\$CONN_STR\"  (or \$AZURE_STORAGE_CONNECTION_STRING)
  - or point at the local endpoint with --blob-endpoint http://localhost:4577/devstoreaccount1
The only places real Azure is in scope are the *concepts* in docs/12-aks-concepts.md
and \`terraform plan\` in examples/terraform-azure-planonly -- both read-only."
  fi
fi

# ---------------------------------------------------------------------------
# 3. Plan-only Terraform example: apply/destroy -> BLOCK
# ---------------------------------------------------------------------------
# Detect whether we are operating inside examples/terraform-azure-planonly,
# either because the session cwd is in it, or the command cd's into it.
in_planonly=0
case "$CWD" in
  *terraform-azure-planonly*) in_planonly=1 ;;
esac
if printf '%s' "$CMD" | grep -Eq 'cd[[:space:]]+[^;&|]*terraform-azure-planonly'; then
  in_planonly=1
fi

if [[ "$in_planonly" == "1" ]]; then
  if printf '%s' "$CMD" | grep -Eq '\b(terraform|tofu)\b[^;&|]*\b(apply|destroy)\b'; then
    block "examples/terraform-azure-planonly is VALIDATE/PLAN ONLY. It models
real Azure resources purely to practice reading a plan -- running \`apply\` or
\`destroy\` there would attempt to create/delete real cloud infrastructure.
Use \`terraform init\` and \`terraform plan\` only. For changes you actually
apply, use the local examples that target floci/k3d instead."
  fi
fi

# ---------------------------------------------------------------------------
# 4. Routine destructive ops -> WARN but ALLOW
# ---------------------------------------------------------------------------
if printf '%s' "$CMD" | grep -Eq '\b(terraform|tofu)\b[^;&|]*\bdestroy\b'; then
  warn "\`destroy\` will tear down the resources tracked in this state. Fine for
a local teardown, just be sure you meant this directory. Proceeding."
fi
if printf '%s' "$CMD" | grep -Eq 'k3d[[:space:]]+cluster[[:space:]]+delete'; then
  warn "This deletes the k3d cluster (likely \"azlab\"), including ArgoCD and any
monitoring namespace. Your manifests on disk are safe; the running cluster is
not. Use ./scripts/k3d-up.sh to recreate it. Proceeding."
fi
if printf '%s' "$CMD" | grep -Eq 'kubectl[[:space:]]+delete'; then
  warn "\`kubectl delete\` removes live objects from the cluster. Confirm the
namespace/selector is what you intend. Proceeding."
fi
if printf '%s' "$CMD" | grep -Eq 'docker-compose[[:space:]].*down[[:space:]].*--volumes' \
   || printf '%s' "$CMD" | grep -Eq 'docker[[:space:]]+compose[[:space:]].*down[[:space:]].*--volumes'; then
  warn "\`down --volumes\` deletes the emulator's data volumes -- all blobs,
queues, and topics in floci will be LOST. Use plain \`down\` to stop without
wiping data. Proceeding."
fi
if printf '%s' "$CMD" | grep -Eq 'helm[[:space:]]+uninstall'; then
  warn "\`helm uninstall\` removes the release and its objects from the cluster.
The chart source on disk is untouched. Proceeding."
fi

exit 0
