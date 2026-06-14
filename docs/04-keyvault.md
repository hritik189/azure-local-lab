# 04 - Key Vault (secrets)

## What it is

Azure Key Vault stores secrets, keys, and certificates and gates access with Azure AD
(Entra) identity + RBAC. In this lab you practice the **SDK shape** (`SecretClient`) for
secrets, because **full local Key Vault emulation is limited** — there is no faithful,
widely-available KV emulator that reproduces its identity model. We are honest about this:
what you learn here is the **client code pattern**, backed by a local stub / environment
variables rather than a real vault.

> **REAL vs LOCAL boundary**
> - **Local (this lab):** secret values come from environment variables or a tiny local stub.
>   No Azure AD, no access policies, no RBAC, no key/cert operations.
> - **Real Azure:** secrets live in a managed HSM-backed vault, accessed via Managed Identity
>   or service principal, audited, versioned, and access-controlled.
> The `SecretClient` code below is identical in both worlds — only the credential and endpoint
> change.

## How to start it

```bash
./scripts/lab-up.sh
```

No dedicated vault container is started; the example reads from env vars / a local stub. Set
the secrets you want to practice with:

```bash
export DEMO_SECRET="s3cr3t-value"
```

## CLI: create / read / delete

Against real Azure you would use:

```bash
az keyvault secret set    --vault-name myvault --name demo --value "s3cr3t-value"
az keyvault secret show   --vault-name myvault --name demo
az keyvault secret delete --vault-name myvault --name demo
```

These require a real vault + login (`az login`). **They do not work against a local stub** —
they are shown so you recognize the real command surface. Locally, `set`/`get`/`delete` map to
env vars or the stub in `examples/keyvault`.

## SDK snippet (Python)

```python
import os
from azure.identity import DefaultAzureCredential
from azure.keyvault.secrets import SecretClient

# REAL Azure path:
# client = SecretClient(vault_url=os.environ["KV_URL"], credential=DefaultAzureCredential())
# client.set_secret("demo", "s3cr3t-value")
# print(client.get_secret("demo").value)

# LOCAL path used by the example: fall back to env var when no vault is configured
value = os.environ.get("DEMO_SECRET")
print(value)
```

Full runnable versions: **`examples/keyvault/python`** and **`examples/keyvault/node`** —
they show the `SecretClient` API shape and the env-driven local-stub fallback side by side.

## How to inspect

- Locally: inspect the env var / stub file directly (there is no UI).
- Real Azure: the Key Vault blade in the portal, or `az keyvault secret list`.

## Gotchas

- Do not expect `DefaultAzureCredential` to work locally without `az login` against a real
  tenant — that is why the example falls back to env vars.
- Treat the local stub as a teaching aid only; never commit real secret values.

## How it differs from real Azure

- Real Key Vault provides identity-based access (Managed Identity / RBAC), secret versioning,
  soft-delete + purge protection, HSM-backed keys, certificate management, and audit logging —
  **none** of which the local stub reproduces. Only the secret-retrieval client code carries
  over unchanged.
