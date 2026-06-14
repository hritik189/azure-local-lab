# Key Vault — Node.js example (secret workflow)

Demonstrates the Key Vault **secret** workflow: set, get, list, delete — using
`@azure/keyvault-secrets` + `@azure/identity`'s `DefaultAzureCredential`.
Mirrors the Python example.

## Why there are two modes

There is no first-class Key Vault emulator in this lab, so the script is
**endpoint-driven** with a clearly-labelled local fallback:

- **REAL MODE** — set `KEYVAULT_URL` (e.g. `https://my-vault.vault.azure.net`).
  Uses `DefaultAzureCredential` (authenticates via `az login`, env credentials,
  or managed identity). This is the genuine `SecretClient` API.

- **LOCAL STUB MODE** — leave `KEYVAULT_URL` unset. Falls back to an in-memory
  fake "vault" mimicking the `SecretClient` method shapes (`setSecret`,
  `getSecret`, `listPropertiesOfSecrets`, `beginDeleteSecret`). **Not secure** —
  teaches the API only. Pre-seed it with env vars named `KV_STUB_<name>`.

The workflow code is written against the `SecretClient` interface, so the same
code runs in either mode.

## Run — local stub (no setup, always works)

```bash
cd examples/keyvault/node
npm install        # optional for stub mode
node index.js
```

## Run — real vault

```bash
az login
export KEYVAULT_URL="https://<your-vault>.vault.azure.net"
node index.js
```

Auth failure in real mode is expected without `az login` and get/list/set/delete
secret permissions on the vault.

## Referenced by

- Secrets section of the lab docs (Key Vault quickstart).
- SDK reference: https://learn.microsoft.com/javascript/api/overview/azure/keyvault-secrets-readme
