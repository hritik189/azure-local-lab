# Terraform — AZURE, PLAN-ONLY (azurerm)

> # ⛔ PLAN-ONLY — NEVER `terraform apply` ⛔
>
> This config models **real Azure resources** purely so you can learn the
> `azurerm` HCL/resource schema. It is meant **only** for `terraform validate`
> and `terraform plan`. There is **no subscription wired up**, and the lab
> **guard hook blocks `apply`** for this directory.

## What it models

Real `azurerm` resources (defined, not deployed):

- `azurerm_resource_group`
- `azurerm_storage_account` (StorageV2, Standard/LRS, TLS 1.2, no public blobs)
- `azurerm_kubernetes_cluster` (AKS, single node pool, system-assigned identity,
  Azure CNI)

These mirror what you would write for real Azure, so the schema you learn here
transfers directly.

## Use

```bash
cd examples/terraform-azure-planonly
cp terraform.tfvars.example terraform.tfvars   # edit names as needed

terraform init       # downloads the azurerm provider
terraform validate   # static schema checks — works with NO Azure access
terraform plan       # see below
```

### About `terraform plan`

`plan` talks to the Azure management API, so it requires credentials:

```bash
az login   # authenticate to a real subscription
terraform plan
```

If you are **not** logged in, `plan` will **fail at provider authentication** —
**that is expected**. The value of this example is reading the resource schema
and the planned changes, not provisioning anything.

## Why no apply

- No subscription / billing is set up for the lab.
- `apply` would create billable cloud resources.
- A project guard hook blocks `apply` in this directory as a safety net.

Use [`../terraform-local`](../terraform-local) when you want infra you can
actually `apply` and `destroy` locally.

## Referenced by

- Infrastructure section of the lab docs (Azure schema / plan-only walkthrough).
