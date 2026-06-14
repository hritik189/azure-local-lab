# 00 - Orientation & Setup

Welcome to the **Azure Local Lab** — a self-contained environment for practicing Azure
service patterns without an Azure subscription. You run emulators and a real local
Kubernetes cluster on your machine, and a tutor (Claude Code) walks you through each piece.

## First thing: Rebuild the Environment

This workspace is a **Firebase Studio / Project IDX** workspace. The toolchain (`az`, `func`,
`terraform`/`tofu`, `helm`, `kubectl`, `k3d`, `k9s`, `tflint`, `kubeconform`, Docker, etc.) is
declared in `.idx/dev.nix`. **None of those tools exist until you click "Rebuild Environment"**
(command palette → "Project IDX: Rebuild Environment", or the prompt that appears after a
`dev.nix` change). If `az: command not found`, you almost certainly skipped this step.

Any time you edit `.idx/dev.nix`, you must rebuild again for the change to take effect.

## What `floci-az` is

`floci/floci-az:latest` is a **local Azure emulator** image. It stands in for several Azure
data-plane services so you can develop against Azure-shaped APIs offline:

- **Storage** (Blob / Queue / Table) over HTTP at `http://localhost:4577`.
- **Service Bus / Event Hubs** over AMQP on ports **5672** (Service Bus) and **5673** (Event Hubs).
- A web inspector, **`floci-ui`**, for poking at what's inside.

It is started by `./scripts/lab-up.sh` (see Quickstart below). A local container registry
(`registry:2` on `:5000`) is also part of the stack for pushing images you build.

### Storage account & connection string

The emulator uses the well-known Azurite-style dev account:

- Account name: `devstoreaccount1`
- Account key: `Eby8vdM02xNOcqFlqUwJPLlmEtlCDXJ1OUzFT50uSRZ6IFsuFq2UVErCz4I6tq/K1SZFPTOtr/KBHBeksoGMGw==`

Two environment variables are exported for you (identical value):

- `CONN_STR`
- `AZURE_STORAGE_CONNECTION_STRING`

They point `BlobEndpoint`, `QueueEndpoint`, and `TableEndpoint` at `http://localhost:4577/devstoreaccount1`.
Use `"$CONN_STR"` in every `az storage ...` command in these docs.

## The `terraform` / OpenTofu shim

The environment installs **OpenTofu** plus a `terraform` shim, so when you type `terraform`
you are actually running **`tofu` under the hood**. The two are command-compatible for
everything in this lab. We mention this here and again in
[09-terraform-local.md](./09-terraform-local.md); elsewhere we just say "terraform".
`tflint` and `kubeconform` are also installed for linting/validation.

## The Python venv pattern

Python examples use a **per-example virtual environment** — do not install globally. In each
`examples/.../python` directory:

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

Node examples just use `npm install` in the matching `node` directory.

## VS Code extensions (open-vsx caveat)

IDX installs extensions from the **Open VSX Registry** (`publisher.id`), not the Microsoft
Marketplace. The following ARE installed:

- `hashicorp.terraform`
- `ms-kubernetes-tools.vscode-kubernetes-tools`
- `redhat.vscode-yaml`
- `ms-azuretools.vscode-docker`

The **Azure Account**, **AKS**, and **Bicep** extensions are **not published on open-vsx.org**,
so they are **omitted on purpose**. This is expected — it does not affect any lab exercise,
since we drive Azure-shaped tooling from the `az` CLI and emulators rather than from IDE
extensions.

## Quickstart

```bash
./scripts/lab-up.sh      # start the floci data-plane stack + registry
./scripts/lab-status.sh  # confirm everything is healthy
# then open docs/01-blob.md and start creating containers
```

Stop everything with `./scripts/lab-down.sh`.

## Table of contents

| Doc | Topic |
|-----|-------|
| [01-blob.md](./01-blob.md) | Azure Blob Storage (floci) |
| [02-queue-table.md](./02-queue-table.md) | Azure Queue + Table storage |
| [03-cosmos.md](./03-cosmos.md) | Cosmos DB (local emulator) |
| [04-keyvault.md](./04-keyvault.md) | Key Vault secrets |
| [05-servicebus-eventhubs.md](./05-servicebus-eventhubs.md) | Service Bus + Event Hubs (AMQP) |
| [06-functions.md](./06-functions.md) | Azure Functions (`func`) locally |
| [07-k3d.md](./07-k3d.md) | Local Kubernetes via k3d |
| [08-helm.md](./08-helm.md) | Deploy the Helm chart `azlab-app` |
| [09-terraform-local.md](./09-terraform-local.md) | Terraform/OpenTofu against local |
| [10-argocd-gitops.md](./10-argocd-gitops.md) | ArgoCD GitOps |
| [11-observability.md](./11-observability.md) | Prometheus + Grafana |
| [12-aks-concepts.md](./12-aks-concepts.md) | AKS concepts: local vs real Azure |
