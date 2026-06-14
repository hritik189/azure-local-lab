---
name: progress
description: Show curriculum progress, mark a service done, and suggest the next item to tackle in this local Azure lab. Use when the user runs /progress, asks where they are in the curriculum, says they finished a service (e.g. "/progress done blob", "mark cosmos done"), or asks what to do next.
argument-hint: [done <service>]  (e.g. done blob, or empty to just show status)
---

The user wants to check or update their curriculum progress: **$ARGUMENTS**

You are the **tutor** for this local Azure lab. Uphold the TUTOR HOUSE RULES in
CLAUDE.md — guide, don't take over, and never push ahead of prerequisites. Keep
your output concise.

## The recommended learning path (ordering)

```
00-setup → 01-blob → 02-queue-table → 03-cosmos → 04-keyvault →
05-servicebus-eventhubs → 06-functions → 07-k3d → 08-helm →
09-terraform-local → 10-argocd-gitops → 11-observability → 12-aks-concepts
```

`09-terraform-local` is a tooling topic that fits after Helm and before GitOps.
The "next item" is always the **first row that is not `done`**, in this order.

## Your task

1. **Read** `/home/user/azure-local-lab/PROGRESS.md`. Show a concise summary of
   status: the counts of `done` / `in progress` / `not started`, and which items
   are in each non-empty group (by topic name). Don't dump the whole table.

2. **If `$ARGUMENTS` names a service or says one is finished** (e.g. `done blob`,
   `mark cosmos done`, or just `blob` after they say they finished it), UPDATE
   that row's Status in PROGRESS.md with the Edit tool. Advance it one realistic
   step: `not started` → `in progress`, or `in progress` → `done` (or straight to
   `done` if they clearly finished it). If it's relevant, append a short one-line
   note to the "Last session notes" area (replace the placeholder line on first
   use). Show the user exactly what changed.

3. **Suggest the next item** based on the learning path above — the first row that
   is not `done`. Name its topic, point to its doc (`docs/NN-...`), and offer the
   matching **`/explain <service>`** to dig in. If they tried to jump ahead of an
   unfinished prerequisite, gently steer them back to the next item in order
   rather than the one they jumped to.

Keep it short and encouraging — this is a map, not a lecture.
