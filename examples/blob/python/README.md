# Blob Storage — Python example

Creates a container, uploads a blob, lists blobs, downloads and verifies the
content, then cleans up — against the local `floci/floci-az` storage emulator.

## What it shows

- `BlobServiceClient.from_connection_string(...)`
- Creating a container (idempotent)
- Uploading a blob from an in-memory string
- Listing blobs
- Downloading + verifying a blob round-trip
- Cleanup (delete container)

## Prerequisites

- The local emulator running, storage HTTP reachable on `http://localhost:4577`.
- `CONN_STR` (or `AZURE_STORAGE_CONNECTION_STRING`) exported for
  `devstoreaccount1`. The lab env / `./scripts/lab-up.sh` sets these for you.

## Run

```bash
cd examples/blob/python
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python upload_download.py
```

## Referenced by

- Storage section of the lab docs (blob quickstart) and `examples/blob/README.md`.
- SDK reference: https://learn.microsoft.com/python/api/overview/azure/storage-blob-readme
