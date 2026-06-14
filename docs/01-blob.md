# 01 - Azure Blob Storage (floci)

## What it is

Azure Blob Storage is object storage: you put **blobs** (files) into **containers**. Here it is
emulated by `floci/floci-az` over HTTP at `http://localhost:4577/devstoreaccount1`. The `az`
CLI and the Azure Storage SDKs talk to it exactly as they would talk to real Azure, just at a
local endpoint and with the well-known dev account key.

## How to start it

```bash
./scripts/lab-up.sh       # brings up floci (blob/queue/table on :4577)
./scripts/lab-status.sh   # confirm it's healthy
```

`$CONN_STR` / `$AZURE_STORAGE_CONNECTION_STRING` are already exported (see
[00-setup.md](./00-setup.md)).

## CLI: create / read / delete

```bash
# Create a container
az storage container create --name demo --connection-string "$CONN_STR"

# Upload (create) a blob
echo "hello lab" > hello.txt
az storage blob upload \
  --container-name demo --name hello.txt --file hello.txt \
  --connection-string "$CONN_STR"

# List blobs
az storage blob list --container-name demo \
  --connection-string "$CONN_STR" -o table

# Read (download) a blob
az storage blob download \
  --container-name demo --name hello.txt --file downloaded.txt \
  --connection-string "$CONN_STR"

# Delete a blob, then the container
az storage blob delete --container-name demo --name hello.txt \
  --connection-string "$CONN_STR"
az storage container delete --name demo --connection-string "$CONN_STR"
```

## SDK snippet (Python)

```python
import os
from azure.storage.blob import BlobServiceClient

svc = BlobServiceClient.from_connection_string(os.environ["CONN_STR"])
container = svc.get_container_client("demo")
container.create_container()
container.upload_blob(name="hello.txt", data=b"hello lab", overwrite=True)
print(container.download_blob("hello.txt").readall())
```

Full runnable versions: **`examples/blob/python`** (venv + `requirements.txt`) and
**`examples/blob/node`** (`npm install`).

## How to inspect

- **`floci-ui`** — open the web inspector to browse containers and blobs visually.
- Azure Storage Explorer can also attach using the same connection string (treat it like an
  Azurite connection) if you prefer a desktop tool.
- CLI: `az storage blob list ... -o table`.

## Gotchas

- The endpoint uses the **account-in-path** style (`.../devstoreaccount1/container`), not the
  `account.blob.core.windows.net` host style. The SDK handles this automatically when you build
  the client from the connection string — build clients from `$CONN_STR`, don't hand-craft URLs.
- The dev account key is **public and well-known**. Never reuse this pattern for real data.
- No real RBAC / SAS-scoped identity here — auth is the shared key only.

## How it differs from real Azure

- Real Azure offers access tiers (Hot/Cool/Archive), lifecycle policies, geo-redundancy,
  soft delete/versioning, and Azure AD (Entra) RBAC + Managed Identity auth. The emulator
  implements the core API surface, not these data-management/identity features.
- Real endpoints are HTTPS on `*.blob.core.windows.net`; here it's plain HTTP on localhost.
