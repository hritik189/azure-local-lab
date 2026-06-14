# 03 - Cosmos DB (local emulator)

## What it is

Azure Cosmos DB is a globally distributed multi-model NoSQL database. Locally you practice
against the **Cosmos DB emulator**, which exposes the SQL (Core) API at a TLS endpoint with a
well-known key.

- Endpoint: `https://localhost:8081`
- Well-known key: `C2y6yDjf5/R+ob0N8A7Cgv30VRDJIWEHLM+4QDU5DE2nQ9nDuVTqobD4b8mGGyPMbIZnqyMsEcaGQy67XIw/Jw==`
- TLS verification is **disabled** for local use (self-signed cert — see Gotchas).

## How to start it

`floci` focuses on Storage and Service Bus/Event Hubs. **If your `floci` build does not provide
Cosmos**, run the standalone Cosmos DB emulator separately (its own container/binary) on
`https://localhost:8081`. Check first:

```bash
./scripts/lab-up.sh
./scripts/lab-status.sh      # look for a cosmos endpoint
curl -k https://localhost:8081/_explorer/emulator.pem -o /dev/null -s -w "%{http_code}\n"
```

If `8081` does not answer, start the standalone emulator and point examples at it.

## CLI: create / read / delete

The `az cosmosdb` CLI targets the **control plane** (accounts) in real Azure and is awkward
against the local emulator, so for data we use the SDK. Conceptually you create:

```
database "labdb"  ->  container "items" (partition key /id)  ->  documents
```

## SDK snippet (Python)

```python
import os
from azure.cosmos import CosmosClient, PartitionKey

client = CosmosClient(
    url=os.environ.get("COSMOS_ENDPOINT", "https://localhost:8081"),
    credential=os.environ.get("COSMOS_KEY"),
    connection_verify=False,   # local self-signed cert; do NOT do this in prod
)
db = client.create_database_if_not_exists("labdb")
items = db.create_container_if_not_exists("items", PartitionKey(path="/id"))

items.upsert_item({"id": "1", "name": "ada"})        # create
print(items.read_item("1", partition_key="1"))        # read
items.delete_item("1", partition_key="1")             # delete
```

Full runnable versions: **`examples/cosmos/python`** and **`examples/cosmos/node`**.

## How to inspect

- The emulator ships a **Data Explorer** web UI at `https://localhost:8081/_explorer/index.html`
  (accept the self-signed cert warning).
- `floci-ui` covers storage/messaging, not Cosmos.

## Gotchas

- **Self-signed TLS**: the emulator's certificate is not trusted by default. For local dev you
  either import its cert or set `connection_verify=False` (Python) / `NODE_TLS_REJECT_UNAUTHORIZED=0`
  (Node). Never disable TLS verification against a real Cosmos account.
- The emulator runs on a single partition by default and has lower throughput than real Cosmos.
- Cosmos may **not be part of floci** — confirm with `lab-status.sh`; if absent use the
  standalone Cosmos DB emulator.

## How it differs from real Azure

- Real Cosmos DB offers multi-region writes, multiple consistency levels, autoscale RU/s,
  and several APIs (SQL, MongoDB, Cassandra, Gremlin, Table). The emulator approximates the
  SQL API on one machine with no global distribution.
