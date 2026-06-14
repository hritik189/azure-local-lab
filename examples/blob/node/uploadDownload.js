// Upload/download a blob against the local Azurite emulator.
//
// Reads the connection string from the environment (CONN_STR, falling back to
// AZURE_STORAGE_CONNECTION_STRING). Never hardcodes credentials.
//
// Flow: create container (idempotent) -> upload -> list -> download -> cleanup.
//
// Run ./scripts/lab-up.sh first so Azurite is reachable.
import { randomBytes } from "node:crypto";
import { BlobServiceClient } from "@azure/storage-blob";

function getConnectionString() {
  const conn =
    process.env.CONN_STR || process.env.AZURE_STORAGE_CONNECTION_STRING;
  if (!conn) {
    console.error(
      "ERROR: set CONN_STR or AZURE_STORAGE_CONNECTION_STRING " +
        "(run ./scripts/lab-up.sh first)."
    );
    process.exit(1);
  }
  return conn;
}

async function streamToString(readable) {
  const chunks = [];
  for await (const chunk of readable) {
    chunks.push(Buffer.isBuffer(chunk) ? chunk : Buffer.from(chunk));
  }
  return Buffer.concat(chunks).toString("utf-8");
}

async function main() {
  const connStr = getConnectionString();
  const containerName = `example-${randomBytes(4).toString("hex")}`;
  const blobName = "hello.txt";
  const content = "Hello from Azurite via the Azure Blob Node SDK!";

  const service = BlobServiceClient.fromConnectionString(connStr);
  const container = service.getContainerClient(containerName);

  // 1. Create container (robust to "already exists").
  const createResp = await container.createIfNotExists();
  if (createResp.succeeded) {
    console.log(`Created container: ${containerName}`);
  } else {
    console.log(`Container already exists: ${containerName}`);
  }

  try {
    // 2. Upload.
    const blob = container.getBlockBlobClient(blobName);
    await blob.upload(content, Buffer.byteLength(content));
    console.log(`Uploaded blob: ${blobName} (${Buffer.byteLength(content)} bytes)`);

    // 3. List.
    console.log("Blobs in container:");
    for await (const item of container.listBlobsFlat()) {
      console.log(`  - ${item.name} (${item.properties.contentLength} bytes)`);
    }

    // 4. Download.
    const download = await blob.download();
    const downloaded = await streamToString(download.readableStreamBody);
    console.log(`Downloaded content: ${downloaded}`);

    if (downloaded !== content) {
      throw new Error("Downloaded content does not match!");
    }
    console.log("Round-trip verified.");
  } finally {
    // 5. Clean up.
    await container.delete();
    console.log(`Deleted container: ${containerName}`);
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
