# Blob examples (Azurite)

These samples create a container, upload a blob, list blobs, download and verify
the content, then clean up — all against the local **Azurite** storage emulator.

> **Prerequisite:** start the lab first so Azurite is running and the connection
> string is exported:
>
> ```bash
> ./scripts/lab-up.sh
> ```
>
> The samples read the connection string from `CONN_STR` (falling back to
> `AZURE_STORAGE_CONNECTION_STRING`). They never hardcode credentials.

## Python

```bash
cd examples/blob/python
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python upload_download.py
```

## Node

```bash
cd examples/blob/node
npm install
node uploadDownload.js
```

## Expected output (both)

```
Created container: example-xxxxxxxx
Uploaded blob: hello.txt (... bytes)
Blobs in container:
  - hello.txt (... bytes)
Downloaded content: Hello from Azurite via the Azure Blob ... SDK!
Round-trip verified.
Deleted container: example-xxxxxxxx
```
