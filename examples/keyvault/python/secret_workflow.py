#!/usr/bin/env python3
"""
Azure Key Vault SECRET workflow — set, get, list, delete.

Key Vault has no first-class local emulator in this lab, so this script runs in
one of two modes:

  REAL MODE   (KEYVAULT_URL is set)
    Talks to an actual Key Vault using azure-identity's DefaultAzureCredential.
    DefaultAzureCredential tries a chain of credential sources in order
    (environment variables, managed identity, Azure CLI `az login`, etc.), so
    the same code works locally (after `az login`) and in Azure (managed
    identity). This is the real SecretClient API and is exactly what you would
    ship.

  LOCAL STUB MODE   (KEYVAULT_URL is unset)
    There is no vault, so we fall back to a tiny in-process stand-in that stores
    "secrets" in a dict. It mimics the *shape* of the SecretClient API
    (set_secret / get_secret / list_properties_of_secrets / begin_delete_secret)
    so you can learn the calls without provisioning anything. It is CLEARLY
    LABELLED and is NOT secure — values live in memory only.

== REAL vs LOCAL boundary ==
Everything below the `build_client()` function is written against the
SecretClient *interface*. In real mode it is the genuine azure-keyvault-secrets
client; in local mode it is the stub. The business logic (run_workflow) does not
know or care which one it got — that is the whole point of programming to the
API shape.
"""

import os
import sys


SECRET_NAME = "demo-secret"
SECRET_VALUE = "s3cr3t-from-the-lab"


# --------------------------------------------------------------------------- #
# LOCAL STUB  (only used when KEYVAULT_URL is unset)
# --------------------------------------------------------------------------- #
class _StubSecret:
    """Mimics azure.keyvault.secrets.KeyVaultSecret / SecretProperties."""

    def __init__(self, name: str, value: str):
        self.name = name
        self.value = value
        # Real SecretProperties exposes `.name`; list returns properties only.


class _StubDeletePoller:
    """Mimics the LROPoller returned by begin_delete_secret()."""

    def __init__(self, name: str):
        self._name = name

    def wait(self):
        # Real poller blocks until the delete completes; nothing to do here.
        return None


class LocalSecretClientStub:
    """
    A clearly-labelled, in-memory stand-in for SecretClient.

    NOT a vault, NOT secure — values are kept in a plain dict in this process.
    It exists only so the SECRET workflow runs end to end without a real vault.
    Backed by environment variables as the "vault" seed so you can pre-load
    secrets via the shell (e.g. KV_STUB_demo-secret=...).
    """

    def __init__(self):
        print(
            "[LOCAL STUB] No KEYVAULT_URL set — using an in-memory fake vault. "
            "This is NOT secure and teaches the API shape only."
        )
        # Seed from env vars of the form KV_STUB_<name> so a "vault" can be
        # pre-populated from the shell.
        self._store = {}
        for key, val in os.environ.items():
            if key.startswith("KV_STUB_"):
                self._store[key[len("KV_STUB_"):]] = val

    def set_secret(self, name: str, value: str) -> _StubSecret:
        self._store[name] = value
        return _StubSecret(name, value)

    def get_secret(self, name: str) -> _StubSecret:
        if name not in self._store:
            raise KeyError(f"Secret not found in stub vault: {name}")
        return _StubSecret(name, self._store[name])

    def list_properties_of_secrets(self):
        for name in list(self._store):
            yield _StubSecret(name, self._store[name])

    def begin_delete_secret(self, name: str) -> _StubDeletePoller:
        self._store.pop(name, None)
        return _StubDeletePoller(name)


# --------------------------------------------------------------------------- #
# CLIENT FACTORY  — the REAL vs LOCAL boundary
# --------------------------------------------------------------------------- #
def build_client():
    """
    Return a SecretClient-shaped object.

    Real mode if KEYVAULT_URL is set; otherwise the local stub.
    """
    vault_url = os.environ.get("KEYVAULT_URL")
    if vault_url:
        # ---- REAL MODE ----
        # Imported lazily so the stub path works even without the SDK installed.
        from azure.identity import DefaultAzureCredential
        from azure.keyvault.secrets import SecretClient

        print(f"[REAL] Connecting to Key Vault at {vault_url}")
        # DefaultAzureCredential picks up `az login`, env vars, managed identity,
        # etc. — no secrets in code.
        credential = DefaultAzureCredential()
        return SecretClient(vault_url=vault_url, credential=credential)

    # ---- LOCAL STUB MODE ----
    return LocalSecretClientStub()


# --------------------------------------------------------------------------- #
# WORKFLOW  — identical code against either client
# --------------------------------------------------------------------------- #
def run_workflow(client) -> None:
    # 1. Set a secret.
    client.set_secret(SECRET_NAME, SECRET_VALUE)
    print(f"Set secret: {SECRET_NAME}")

    # 2. Get it back.
    fetched = client.get_secret(SECRET_NAME)
    print(f"Got secret: {fetched.name} = {fetched.value!r}")

    # 3. List secret names (real SDK returns SecretProperties, no values).
    print("Secrets in vault:")
    for props in client.list_properties_of_secrets():
        print(f"  - {props.name}")

    # 4. Delete it (real SDK returns a long-running-operation poller).
    poller = client.begin_delete_secret(SECRET_NAME)
    poller.wait()
    print(f"Deleted secret: {SECRET_NAME}")


def main() -> int:
    try:
        client = build_client()
        run_workflow(client)
    except Exception as exc:  # noqa: BLE001 - demo: surface any failure clearly
        print(f"ERROR: {exc}", file=sys.stderr)
        if os.environ.get("KEYVAULT_URL"):
            print(
                "In REAL mode this usually means auth failed. Run `az login` "
                "and ensure you have 'get/list/set/delete' secret permissions "
                "on the vault's access policy / RBAC.",
                file=sys.stderr,
            )
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
