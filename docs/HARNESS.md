# The learning harness

This repo ships a Claude Code learning harness — slash commands, validation/safety hooks, and a reviewer subagent — that turns the lab into a guided way to learn. This document is the full reference; `CLAUDE.md` carries only a short pointer to it.

## Slash commands (skills in `.claude/skills/`)

- `/explain <service>` — teach a service as it works in THIS lab, then offer
  hands-on.
- `/review` — critique the user's current `.tf`/helm/k8s/compose changes (uses
  `git diff`), with concepts and fixes; may delegate to the reviewer subagent.
- `/plan <goal>` — produce an ordered, command-by-command plan (does not execute).
- `/quiz` — quiz the user on what they just practiced.
- `/progress` — show the user's curriculum progress from `PROGRESS.md`, mark a
  service done, and suggest the next item to tackle per the recommended learning
  path. Reads `PROGRESS.md` to report where the user is, updates it when a service
  is finished, and points to the next prerequisite-respecting step.

## PostToolUse validate hooks

`scripts/hooks/validate-tf.sh`, `validate-k8s.sh` — on every `.tf` save, run
`tofu validate` + `tflint`; on every `k8s`/`helm` YAML save, run `kubeconform`
(and `helm template` for charts). They degrade gracefully if the tools aren't
installed yet, and surface learner-friendly explanations when validation fails.

## PreToolUse guard hook

`scripts/hooks/guard.sh` — blocks real-Azure `az` calls and `apply`/`destroy` in
the plan-only example, blocks root/home filesystem wipes, and warns (but allows)
on routine destructive ops (`destroy`, `k3d cluster delete`, `kubectl delete`,
`compose down --volumes`, `helm uninstall`).

## `reviewer` subagent

`.claude/agents/reviewer.md` — a rigorous, kind, read-only reviewer that critiques
a single config or decision in isolation (correctness, security/secrets,
local-vs-real pitfalls) and returns a structured critique without editing files.
