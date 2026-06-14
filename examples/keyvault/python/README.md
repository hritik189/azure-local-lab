# Key Vault — Python example (secret workflow)

Demonstrates the Key Vault **secret** workflow: set, get, list, delete — using
`azure-keyvault-secrets` + `azure-identity`'s `DefaultAzureCredential`.

## Why there are two modes

There is no first-class Key Vault emulator in this lab, so the script is
**endpoint-driven** and has a clearly-labelled local fallback:

- **REAL MODE** — set `KEYVAULT_URL` (e.g. `https://my-vault.vault.azure.net`).
  The script uses `DefaultAzureCredential`, which authenticates via `az login`,
  environment credentials, or managed identity. This is the genuine
  `SecretClient` API — exactly what you would ship.

- **LOCAL STUB MODE** — leave `KEYVAULT_URL` unset. The script falls back to an
  in-memory fake "vault" that mimics the `SecretClient` method shapes
  (`set_secret`, `get_secret`, `list_properties_of_secrets`,
  `begin_delete_secret`). It is **not secure** and teaches the API only. You can
  pre-seed it with env vars named `KV_STUB_<name>`.

The business logic is written against the `SecretClient` *interface*, so the
same code runs in either mode — that's the lesson.

## Run — local stub (no setup, always works)

```bash
cd examples/keyvault/python
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt   # optional for stub mode
python secret_workflow.py
```

## Run — real vault

```bash
az login
export KEYVAULT_URL="https://<your-vault>.vault.azure.net"
python secret_workflow.py
```

If auth fails in real mode that's expected without `az login` and the right
secret permissions (get/list/set/delete) on the vault.

## Referenced by

- Secrets section of the lab docs (Key Vault quickstart).
- SDK reference: https://learn.microsoft.com/python/api/overview/azure/keyvault-secrets-readme
