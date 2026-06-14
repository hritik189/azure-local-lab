#!/usr/bin/env python3
"""Upload/download a blob against the local Azurite emulator.

Reads the connection string from the environment (CONN_STR, falling back to
AZURE_STORAGE_CONNECTION_STRING). Never hardcodes credentials.

Flow:
  1. Create a container (idempotent — tolerates "already exists").
  2. Upload a blob.
  3. List blobs in the container.
  4. Download the blob and print its content.
  5. Clean up (delete the container).

Run ./scripts/lab-up.sh first so Azurite is reachable.
"""
import os
import sys
import uuid

from azure.core.exceptions import ResourceExistsError
from azure.storage.blob import BlobServiceClient


def get_connection_string() -> str:
    conn = os.environ.get("CONN_STR") or os.environ.get(
        "AZURE_STORAGE_CONNECTION_STRING"
    )
    if not conn:
        sys.exit(
            "ERROR: set CONN_STR or AZURE_STORAGE_CONNECTION_STRING "
            "(run ./scripts/lab-up.sh first)."
        )
    return conn


def main() -> None:
    conn_str = get_connection_string()
    container_name = f"example-{uuid.uuid4().hex[:8]}"
    blob_name = "hello.txt"
    content = b"Hello from Azurite via the Azure Blob Python SDK!"

    service = BlobServiceClient.from_connection_string(conn_str)

    # 1. Create container (robust to "already exists").
    container = service.get_container_client(container_name)
    try:
        container.create_container()
        print(f"Created container: {container_name}")
    except ResourceExistsError:
        print(f"Container already exists: {container_name}")

    try:
        # 2. Upload.
        blob = container.get_blob_client(blob_name)
        blob.upload_blob(content, overwrite=True)
        print(f"Uploaded blob: {blob_name} ({len(content)} bytes)")

        # 3. List.
        print("Blobs in container:")
        for item in container.list_blobs():
            print(f"  - {item.name} ({item.size} bytes)")

        # 4. Download.
        downloaded = blob.download_blob().readall()
        print(f"Downloaded content: {downloaded.decode('utf-8')}")

        assert downloaded == content, "Downloaded content does not match!"
        print("Round-trip verified.")
    finally:
        # 5. Clean up.
        container.delete_container()
        print(f"Deleted container: {container_name}")


if __name__ == "__main__":
    main()
