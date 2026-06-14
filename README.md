# Azure Local Lab

Learn Azure data services and Kubernetes patterns **entirely on your laptop** — no
cloud subscription, no bill, no risk of touching production. A local emulator stands
in for Azure Storage / Service Bus / Event Hubs, real Kubernetes runs via k3d, and a
built-in **Claude Code tutor harness** turns the repo into a guided course that
reviews your work, quizzes you, and refuses to do the learning for you.

> **New here?** Do the three [Quickstart](#quickstart) steps, then open
> [`docs/00-setup.md`](docs/00-setup.md).

---

## What's inside

```
                         ┌─────────────────────────────────────────┐
                         │  floci-az emulator (docker-compose)      │
   az CLI / SDK ───────► │  • Blob/Queue/Table   http://localhost:4577
   $CONN_STR             │  • Service Bus/Event Hubs  AMQP 5672/5673 │
                         │  • floci-ui  (inspect state)              │
                         └─────────────────────────────────────────┘
   kubectl / helm ─────► ┌─────────────────────────────────────────┐
   argocd                │  k3d cluster "azlab" (real Kubernetes)   │
                         │  • ArgoCD (ns: argocd)                    │
                         │  • Prometheus/Grafana (ns: monitoring, opt)
                         └─────────────────────────────────────────┘
   docker push ────────► registry:2 on :5000  (local image registry)
```

- **Azure data services** → the **floci-az** emulator. Storage speaks HTTP at
  `http://localhost:4577`; Service Bus / Event Hubs speak AMQP on `5672`/`5673`.
  Inspect everything in **`floci-ui`**.
- **Kubernetes** → a real local cluster via **k3d** (cluster `azlab`), with **ArgoCD**
  for GitOps and optional **Prometheus + Grafana**.
- **Container images** → a local **`registry:2`** on `:5000`.
- **Infrastructure as code** → **OpenTofu** (with a `terraform` shim, so the
  `terraform` command works), validated by `tflint` and `kubeconform`.

## Local vs. real Azure

**Everything in this lab runs locally.** The *only* things tied to a real Azure
subscription are deliberately read-only:

- The **AKS control-plane concepts** in [`docs/12-aks-concepts.md`](docs/12-aks-concepts.md)
  — Workload Identity, Azure CNI, AGIC, Key Vault CSI, node pools/autoscaler, the
  `az aks` lifecycle — taught as *concepts*; there is no real cluster.
- **`terraform plan`** in [`examples/terraform-azure-planonly`](examples/terraform-azure-planonly)
  — real `azurerm` HCL you can validate and plan against, to practice reading a plan.
  **Plan/validate only — never `apply`.**

A **guard hook blocks real `az` control-plane calls** (and `apply`/`destroy` in the
plan-only example), so you can't drift into the cloud by accident.

---

## Prerequisites

This lab is built for **Firebase Studio / Project IDX**. The entire toolchain —
Docker, the Azure CLI, OpenTofu, `kubectl`, `helm`, `k3d`, `k9s`, `argocd`,
`tflint`, `kubeconform` — is declared in [`.idx/dev.nix`](.idx/dev.nix) and installs
when you rebuild the environment. You don't install anything by hand.

## Quickstart

**1. Rebuild the environment** so the toolchain installs from `.idx/dev.nix`:

> Click **"Rebuild Environment"** in Firebase Studio. (Tools won't exist until you do.)

**2. Start the emulator:**

```bash
./scripts/lab-up.sh        # start floci-az + the local registry
./scripts/lab-status.sh    # check what's running
# ./scripts/lab-down.sh    # stop it again
```

The storage connection string is exported for you as `$CONN_STR` (and
`$AZURE_STORAGE_CONNECTION_STRING`). Your first real command:

```bash
az storage container create --name demo --connection-string "$CONN_STR"
# → { "created": true }
```

**3. Start learning** — open [`docs/00-setup.md`](docs/00-setup.md), then
[`docs/01-blob.md`](docs/01-blob.md).

**Need Kubernetes?** (heavier — only when a topic calls for it)

```bash
./scripts/k3d-up.sh                  # create cluster "azlab" + install ArgoCD
./scripts/k3d-up.sh --observability  # ...and Prometheus/Grafana in ns "monitoring"
kubectl get nodes                    # → one Ready node
# ./scripts/k3d-down.sh              # delete the cluster
```

---

## Curriculum

Follow the docs **in order** — each builds on the previous. Track where you are in
[`PROGRESS.md`](PROGRESS.md) (or just run `/progress`).

| Doc | Topic |
| --- | --- |
| [`00-setup`](docs/00-setup.md) | Set up the lab: rebuild the env, start floci, verify the connection string. |
| [`01-blob`](docs/01-blob.md) | Azure Blob (object) storage — containers, upload/download, CLI + SDK. |
| [`02-queue-table`](docs/02-queue-table.md) | Queue & Table storage — messages, entities, partition/row keys. |
| [`03-cosmos`](docs/03-cosmos.md) | Cosmos DB — databases, containers, items, queries (local emulator). |
| [`04-keyvault`](docs/04-keyvault.md) | Key Vault secrets — the `SecretClient` workflow and the local-vs-real boundary. |
| [`05-servicebus-eventhubs`](docs/05-servicebus-eventhubs.md) | Service Bus & Event Hubs — queues, topics, event streaming over AMQP. |
| [`06-functions`](docs/06-functions.md) | Azure Functions — scaffold and run with the Core Tools, bound to local storage. |
| [`07-k3d`](docs/07-k3d.md) | Stand up the k3d `azlab` cluster and the basics of `kubectl`. |
| [`08-helm`](docs/08-helm.md) | Package and deploy with Helm using `helm/azlab-app`. |
| [`09-terraform-local`](docs/09-terraform-local.md) | Terraform/OpenTofu against local k3d/Docker — real apply/destroy. |
| [`10-argocd-gitops`](docs/10-argocd-gitops.md) | GitOps with ArgoCD on the local cluster. |
| [`11-observability`](docs/11-observability.md) | Prometheus + Grafana monitoring (`--observability`). |
| [`12-aks-concepts`](docs/12-aks-concepts.md) | Real-Azure AKS concepts (concept-only — needs a real subscription). |

Each topic has runnable code under [`examples/`](examples/) (Python + Node), and the
Helm chart lives in [`helm/azlab-app`](helm/azlab-app).

---

## The learning harness

This repo is a **guided tutor, not just a sandbox**. The house rules
(in [`CLAUDE.md`](CLAUDE.md)) tell Claude Code to hand you scaffolding and hints —
not finished answers — until you've genuinely tried, to review your work instead of
silently fixing it, and to quiz you when you finish a service.

**Slash commands**

| Command | What it does |
| --- | --- |
| `/explain <service>` | Teach a service as it works *in this lab* (e.g. `/explain blob`), then offer a hands-on walkthrough. |
| `/review` | Critique your current `.tf` / Helm / k8s / compose changes (via `git diff`), with the concept and the fix — you apply it. |
| `/plan <goal>` | An ordered, command-by-command plan for a goal. It plans; it doesn't execute. |
| `/quiz` | Quiz you on what you just practiced, one question at a time. |
| `/progress` | Show curriculum progress, mark a service done, suggest the next item. |

**Always-on safety & validation**

- **Validation hooks** — saving a `.tf` runs `tofu validate` + `tflint`; saving k8s/Helm
  YAML runs `kubeconform` (and `helm template` for charts). Failures are explained in
  plain terms; hooks stay silent if a tool isn't installed yet.
- **Guard hook** — blocks commands that would hit **real Azure**, blocks `apply`/`destroy`
  in the plan-only example, blocks catastrophic filesystem wipes, and warns (but allows)
  on routine destructive ops (`kubectl delete`, `k3d cluster delete`, `helm uninstall`,
  `docker-compose down --volumes`).
- **`reviewer` subagent** — an isolated, read-only reviewer for a rigorous critique of a
  single config or design decision, without editing your files.

See [`docs/HARNESS.md`](docs/HARNESS.md) for the full write-up.

---

## Repository layout

```
.idx/dev.nix         # the entire toolchain (rebuild the env to install it)
docker-compose.yml   # floci-az emulator + local registry:2
scripts/             # lab-up/down/status (emulator) · k3d-up/down (Kubernetes)
docs/                # 00–12 curriculum + HARNESS.md
examples/            # runnable Python/Node + Terraform examples per topic
helm/azlab-app/      # the lab's Helm chart (deployment + service + HPA)
.claude/             # skills (slash commands), reviewer agent, hooks config
CLAUDE.md            # tutor house rules + the local-vs-real boundary
PROGRESS.md          # your curriculum progress tracker
```

## Troubleshooting

- **`command not found` (az, kubectl, terraform, …)** — you haven't rebuilt the
  environment yet. The toolchain only exists after **"Rebuild Environment"**.
- **`$CONN_STR` is empty** — it's set by `.idx/dev.nix`; open a fresh shell after the
  rebuild, or re-source your shell profile.
- **A command got blocked** — that's the guard hook keeping you local. If you meant a
  local data-plane operation, target the emulator (e.g. add `--connection-string "$CONN_STR"`).
- **`terraform` is actually OpenTofu** — the `terraform` command is a shim over `tofu`;
  this is expected and works for the lab's `validate`/`plan`/`apply` flows.
