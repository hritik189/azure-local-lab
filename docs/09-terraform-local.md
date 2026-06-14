# 09 - Terraform / OpenTofu against local

## What it is

Infrastructure-as-Code practice with **real state**, targeting your local k3d cluster and
Docker rather than Azure. `examples/terraform-local/` uses the **kubernetes**, **helm**, and
**docker** providers to declaratively manage local resources.

> **The `terraform` shim:** the environment installs **OpenTofu** plus a `terraform` shim, so
> `terraform <cmd>` actually runs **`tofu`** under the hood. They are command-compatible for
> everything here. (Also noted in [00-setup.md](./00-setup.md).) `tflint` is installed for
> linting.

## How to start it

```bash
./scripts/k3d-up.sh      # the kubernetes/helm providers target this cluster
cd examples/terraform-local
terraform init           # downloads providers, sets up the backend (local state)
```

## CLI: create / read / delete

This is the genuine Terraform lifecycle with **real local state** (`terraform.tfstate`):

```bash
terraform init        # one-time / after provider changes
terraform plan         # preview changes
terraform apply        # create/update resources (asks to confirm)
terraform show         # read current state
terraform state list   # list managed resources
terraform destroy      # tear everything down
```

Because the kubernetes/helm/docker providers talk to your local cluster and Docker daemon,
`apply` really creates Deployments/Services/containers — you can see them with `kubectl`/`k9s`.

## SDK snippet (lint)

```bash
# Lint the configuration
tflint --chdir=examples/terraform-local

# Format check
terraform fmt -check -recursive
```

For an **Azure plan-only** experience (no apply, no credentials), see
`examples/terraform-azure-planonly/` — it uses the `azurerm` provider and stops at
`terraform plan` so you can read the proposed cloud resources without an Azure account.

## How to inspect

- `kubectl get all` / **`k9s`** to see resources Terraform created in the cluster.
- `docker ps` for container resources created via the docker provider.
- `terraform state list` and `terraform show` to inspect what Terraform believes it owns.

## Gotchas

- State is **real and local** — don't hand-edit `terraform.tfstate`, and `destroy` before
  tearing down the cluster, or state will reference resources that no longer exist.
- The kubernetes/helm providers need a working kubeconfig for the `azlab` cluster; run
  `k3d-up.sh` first and confirm `kubectl get nodes`.
- It's `tofu` under the hood — if you ever see OpenTofu branding in output, that's expected.

## How it differs from real Azure

- Here providers target a local cluster/Docker; against Azure you'd use `azurerm` with real
  credentials, remote state in an Azure Storage backend, and resources that cost money. The
  `examples/terraform-azure-planonly/` directory lets you read Azure-shaped config and plans
  without provisioning anything.
