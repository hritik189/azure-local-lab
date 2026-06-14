// Azure Key Vault SECRET workflow — set, get, list, delete (Node.js).
//
// Key Vault has no first-class local emulator in this lab, so this script runs
// in one of two modes:
//
//   REAL MODE   (KEYVAULT_URL is set)
//     Talks to an actual Key Vault using @azure/identity's
//     DefaultAzureCredential, which tries a chain of credential sources
//     (environment vars, managed identity, Azure CLI `az login`, etc.). Same
//     code works locally (after `az login`) and in Azure. This is the genuine
//     SecretClient API and is what you would ship.
//
//   LOCAL STUB MODE   (KEYVAULT_URL is unset)
//     No vault exists, so we fall back to a tiny in-process stand-in that
//     stores "secrets" in a Map. It mimics the SHAPE of the SecretClient API
//     (setSecret / getSecret / listPropertiesOfSecrets / beginDeleteSecret) so
//     you can learn the calls without provisioning anything. CLEARLY LABELLED
//     and NOT secure — values live in memory only.
//
// == REAL vs LOCAL boundary ==
// Everything below buildClient() is written against the SecretClient interface.
// In real mode it is the genuine @azure/keyvault-secrets client; in local mode
// it is the stub. runWorkflow() does not know which it got — that's the point.
//
// Runs directly with `node index.js` (CommonJS).

const SECRET_NAME = "demo-secret";
const SECRET_VALUE = "s3cr3t-from-the-lab";

// --------------------------------------------------------------------------- //
// LOCAL STUB  (only used when KEYVAULT_URL is unset)
// --------------------------------------------------------------------------- //
class LocalSecretClientStub {
  // A clearly-labelled, in-memory stand-in for SecretClient.
  // NOT a vault, NOT secure — values are kept in a plain Map in this process.
  // Seeded from env vars of the form KV_STUB_<name> so a "vault" can be
  // pre-populated from the shell.
  constructor() {
    console.log(
      "[LOCAL STUB] No KEYVAULT_URL set — using an in-memory fake vault. " +
        "This is NOT secure and teaches the API shape only."
    );
    this._store = new Map();
    for (const [key, val] of Object.entries(process.env)) {
      if (key.startsWith("KV_STUB_")) {
        this._store.set(key.slice("KV_STUB_".length), val);
      }
    }
  }

  async setSecret(name, value) {
    this._store.set(name, value);
    return { name, value };
  }

  async getSecret(name) {
    if (!this._store.has(name)) {
      throw new Error(`Secret not found in stub vault: ${name}`);
    }
    return { name, value: this._store.get(name) };
  }

  // Real SDK returns an async iterator of SecretProperties (no values).
  async *listPropertiesOfSecrets() {
    for (const name of this._store.keys()) {
      yield { name };
    }
  }

  // Real SDK returns a poller; we mimic .pollUntilDone().
  async beginDeleteSecret(name) {
    this._store.delete(name);
    return { pollUntilDone: async () => ({ name }) };
  }
}

// --------------------------------------------------------------------------- //
// CLIENT FACTORY  — the REAL vs LOCAL boundary
// --------------------------------------------------------------------------- //
function buildClient() {
  const vaultUrl = process.env.KEYVAULT_URL;
  if (vaultUrl) {
    // ---- REAL MODE ----
    // Required lazily so stub mode works even without the SDKs installed.
    const { DefaultAzureCredential } = require("@azure/identity");
    const { SecretClient } = require("@azure/keyvault-secrets");

    console.log(`[REAL] Connecting to Key Vault at ${vaultUrl}`);
    // DefaultAzureCredential picks up `az login`, env vars, managed identity,
    // etc. — no secrets in code.
    const credential = new DefaultAzureCredential();
    return new SecretClient(vaultUrl, credential);
  }
  // ---- LOCAL STUB MODE ----
  return new LocalSecretClientStub();
}

// --------------------------------------------------------------------------- //
// WORKFLOW  — identical code against either client
// --------------------------------------------------------------------------- //
async function runWorkflow(client) {
  // 1. Set a secret.
  await client.setSecret(SECRET_NAME, SECRET_VALUE);
  console.log(`Set secret: ${SECRET_NAME}`);

  // 2. Get it back.
  const fetched = await client.getSecret(SECRET_NAME);
  console.log(`Got secret: ${fetched.name} = ${JSON.stringify(fetched.value)}`);

  // 3. List secret names (real SDK returns SecretProperties, no values).
  console.log("Secrets in vault:");
  for await (const props of client.listPropertiesOfSecrets()) {
    console.log(`  - ${props.name}`);
  }

  // 4. Delete it (real SDK returns a long-running-operation poller).
  const poller = await client.beginDeleteSecret(SECRET_NAME);
  await poller.pollUntilDone();
  console.log(`Deleted secret: ${SECRET_NAME}`);
}

async function main() {
  const client = buildClient();
  await runWorkflow(client);
}

main().catch((err) => {
  console.error(`ERROR: ${err.message}`);
  if (process.env.KEYVAULT_URL) {
    console.error(
      "In REAL mode this usually means auth failed. Run `az login` and ensure " +
        "you have get/list/set/delete secret permissions on the vault."
    );
  }
  process.exit(1);
});
