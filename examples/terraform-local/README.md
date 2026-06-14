# Terraform — LOCAL infra (k3d + Helm + Docker)

**Real** local infrastructure you can `apply` and `destroy`. No Azure, no
azurerm. Uses the `kubernetes`, `helm`, and `docker` providers against:

- the local **k3d** cluster named `azlab` (via `~/.kube/config`, context
  `k3d-azlab`), and
- the local **Docker** daemon.

State is stored with the default **local backend** (`./terraform.tfstate`).

## What it creates

1. A Kubernetes namespace (`azlab-demo` by default).
2. A small Helm release (Bitnami `nginx`, pinned version) into that namespace.
3. A local Docker container running `nginx`, exposed on a host port.

## Prerequisites

- A running k3d cluster named `azlab` (the lab creates this), with its context
  in your kubeconfig. Check with:

  ```bash
  kubectl config get-contexts
  kubectl --context k3d-azlab get nodes
  ```

- A reachable local Docker daemon.

## Use

```bash
cd examples/terraform-local
cp terraform.tfvars.example terraform.tfvars   # optional; defaults are fine

terraform init        # downloads pinned providers
terraform validate    # static checks
terraform plan         # shows what will be created (needs the running cluster)
terraform apply        # creates the namespace, Helm release, Docker container
terraform destroy      # tears it all back down
```

`terraform validate` works without a cluster. `plan`/`apply`/`destroy` need the
`azlab` cluster and Docker daemon running.

## Notes

- This is the LOCAL example — it is safe to `apply`. (The Azure plan-only
  example, by contrast, must never be applied.)
- Provider versions are pinned in `versions.tf` for reproducibility.

## Referenced by

- Infrastructure section of the lab docs (local Terraform walkthrough).
