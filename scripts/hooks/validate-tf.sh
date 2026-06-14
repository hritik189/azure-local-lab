#!/usr/bin/env bash
set -euo pipefail
# PostToolUse hook (matcher: Edit|Write). The matcher only filters on the TOOL
# NAME, not the file path, so we inspect the event JSON ourselves and only act
# when an actual Terraform (.tf) file was just written/edited.
#
# Contract: degrade gracefully. If OpenTofu (`tofu`) is not installed yet (the
# IDX environment may not have been rebuilt), exit 0 silently so saving a file
# is never blocked just because the toolchain is missing.
#
# Exit codes (PostToolUse semantics):
#   0  -> success / not applicable; nothing surfaced to Claude
#   2  -> validation failed; stderr is surfaced back to Claude as context so it
#         can explain the mistake to the learner (PostToolUse does NOT undo the
#         write, it just feeds the message back).

# jq is required to parse the event; without it we cannot decide -> exit quietly.
command -v jq >/dev/null 2>&1 || exit 0

input="$(cat)"
FILE="$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty')"

# Only care about Terraform files.
[[ "$FILE" == *.tf ]] || exit 0

# Graceful: no OpenTofu, no validation.
command -v tofu >/dev/null 2>&1 || exit 0

# File may have been removed between the event and now.
[[ -f "$FILE" ]] || exit 0

DIR="$(dirname "$FILE")"
cd "$DIR"

errors=""
warnings=""

# --- formatting (warn only; never blocks) ---
if ! tofu fmt -check >/dev/null 2>&1; then
  warnings+=$'\n  - Formatting: this file is not `tofu fmt` clean. Run `tofu fmt` to tidy indentation/alignment (style only, not a real error).'
fi

# --- init (best effort; provider downloads may fail offline) ---
# Only init when there is no local provider cache yet.
if [[ ! -d ".terraform" ]]; then
  # -backend=false: never touch real remote state. -input=false: no prompts.
  # Provider download can fail with no network; we tolerate that and still try
  # to validate (validate works for syntax even if providers are absent-ish).
  tofu init -backend=false -input=false >/dev/null 2>&1 || true
fi

# --- validate (the real gate) ---
if ! validate_out="$(tofu validate -no-color 2>&1)"; then
  errors+=$'\n'"$validate_out"
fi

# --- tflint (lint; treat as warnings so we never block on style/lint alone) ---
if command -v tflint >/dev/null 2>&1; then
  if ! lint_out="$(tflint --no-color 2>&1)"; then
    warnings+=$'\n  - tflint flagged issues:\n'"$lint_out"
  fi
fi

if [[ -n "$errors" ]]; then
  {
    echo "Terraform validation FAILED for: $FILE"
    echo "(directory: $DIR)"
    echo "$errors"
    echo ""
    echo "What this means (learner note): \`tofu validate\` checks that your"
    echo "configuration is internally consistent BEFORE any plan/apply -- correct"
    echo "syntax, known resource/argument names, valid references and types,"
    echo "and that required arguments are present. Read the error above: it"
    echo "usually points at the exact block, attribute, or reference. Fix it in"
    echo "$FILE and save again. This is a LOCAL check only; nothing was applied"
    echo "and no real Azure resources were touched."
    if [[ -n "$warnings" ]]; then
      echo ""
      echo "Also noticed (non-blocking):$warnings"
    fi
  } >&2
  exit 2
fi

# Success path: brief OK, plus any non-blocking warnings for the learner.
if [[ -n "$warnings" ]]; then
  {
    echo "Terraform OK: $FILE validates. Non-blocking suggestions:$warnings"
  } >&2
else
  echo "Terraform OK: $FILE passed \`tofu validate\`."
fi
exit 0
