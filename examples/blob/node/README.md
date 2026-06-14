# Blob Storage — Node.js example

Creates a container, uploads a blob, lists blobs, downloads and verifies the
content, then cleans up — against the local `floci/floci-az` storage emulator.
Mirrors the Python example.

## What it shows

- `BlobServiceClient.fromConnectionString(...)`
- Creating a container (`createIfNotExists`)
- Uploading a blob from a string
- Listing blobs (`listBlobsFlat`)
- Downloading + verifying a blob stream
- Cleanup (delete container)

## Prerequisites

- The local emulator running, storage HTTP reachable on `http://localhost:4577`.
- `CONN_STR` (or `AZURE_STORAGE_CONNECTION_STRING`) exported for
  `devstoreaccount1`. The lab env / `./scripts/lab-up.sh` sets these for you.

## Run

```bash
cd examples/blob/node
npm install
node uploadDownload.js
```

## Referenced by

- Storage section of the lab docs (blob quickstart) and `examples/blob/README.md`.
- SDK reference: https://learn.microsoft.com/javascript/api/overview/azure/storage-blob-readme
