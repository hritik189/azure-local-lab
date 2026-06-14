// Cosmos DB (SQL/Core API) CRUD against a LOCAL emulator.
//
// Endpoint and key are read from the environment:
//   COSMOS_ENDPOINT  default https://localhost:8081
//   COSMOS_KEY       default the well-known emulator key
//
// Flow: create database + container -> upsert -> point-read -> query ->
// delete -> clean up container.
//
// !!! LOCAL-ONLY WARNING !!!
// The Cosmos emulator serves a self-signed TLS certificate. We set
// NODE_TLS_REJECT_UNAUTHORIZED="0" so Node accepts it. This disables TLS
// certificate validation for the WHOLE process. NEVER do this against a real
// Azure Cosmos endpoint or in production — it defeats TLS entirely.
import { CosmosClient } from "@azure/cosmos";

const DEFAULT_ENDPOINT = "https://localhost:8081";
// Well-known public Cosmos emulator key (not a secret; documented by Microsoft).
const DEFAULT_KEY =
  "C2y6yDjf5/R+ob0N8A7Cgv30VRDJIWEHLM+4QDU5DE2nQ9nDuVTqobD4b8mGGyPMbIZnqyMsEcaGQy67XIw/Jw==";

const DATABASE_NAME = "labdb";
const CONTAINER_NAME = "items";

const endpoint = process.env.COSMOS_ENDPOINT || DEFAULT_ENDPOINT;
const key = process.env.COSMOS_KEY || DEFAULT_KEY;

// LOCAL-ONLY: accept the emulator's self-signed cert. See warning above.
if (endpoint.includes("localhost") || endpoint.includes("127.0.0.1")) {
  process.env.NODE_TLS_REJECT_UNAUTHORIZED = "0";
  console.warn(
    "[LOCAL-ONLY] TLS certificate validation disabled for the local Cosmos " +
      "emulator. Do NOT use this setting against real Azure Cosmos."
  );
}

async function main() {
  const client = new CosmosClient({ endpoint, key });

  try {
    const { database } = await client.databases.createIfNotExists({
      id: DATABASE_NAME,
    });
    console.log(`Database ready: ${DATABASE_NAME}`);

    const { container } = await database.containers.createIfNotExists({
      id: CONTAINER_NAME,
      partitionKey: { paths: ["/category"] },
    });
    console.log(`Container ready: ${CONTAINER_NAME}`);

    const item = {
      id: "item-1",
      category: "demo",
      name: "widget",
      quantity: 42,
    };

    // Upsert.
    await container.items.upsert(item);
    console.log(`Upserted item: ${item.id}`);

    // Point-read (id + partition key value).
    const { resource: read } = await container
      .item("item-1", "demo")
      .read();
    console.log(`Point-read: ${read.name} qty=${read.quantity}`);

    // Query.
    const querySpec = {
      query: "SELECT * FROM c WHERE c.category = @cat",
      parameters: [{ name: "@cat", value: "demo" }],
    };
    const { resources } = await container.items.query(querySpec).fetchAll();
    console.log(
      `Query returned ${resources.length} item(s): ` +
        JSON.stringify(resources.map((r) => r.id))
    );

    // Delete the item.
    await container.item("item-1", "demo").delete();
    console.log("Deleted item: item-1");
  } finally {
    try {
      await client.database(DATABASE_NAME).container(CONTAINER_NAME).delete();
      console.log(`Cleaned up container: ${CONTAINER_NAME}`);
    } catch {
      /* best-effort cleanup */
    }
  }
}

main().catch((err) => {
  console.error(
    `Cosmos request failed: ${err.message}\n` +
      `Is the local Cosmos emulator running and reachable at ${endpoint}? ` +
      "See examples/cosmos/README.md."
  );
  process.exit(1);
});
