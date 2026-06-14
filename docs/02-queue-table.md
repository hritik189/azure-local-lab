# 02 - Azure Queue + Table Storage (floci)

## What it is

Two more storage services from the same account, both on `http://localhost:4577`:

- **Queue storage** — a simple message queue (enqueue/dequeue strings, up to 64 KB each).
- **Table storage** — a schemaless NoSQL key/value store keyed by `PartitionKey` + `RowKey`.

Both are emulated by `floci/floci-az` and use `$CONN_STR`.

## How to start it

```bash
./scripts/lab-up.sh
./scripts/lab-status.sh
```

## CLI: create / read / delete

### Queue

```bash
# Create a queue
az storage queue create --name jobs --connection-string "$CONN_STR"

# Put (create) a message
az storage message put --queue-name jobs --content "process order 42" \
  --connection-string "$CONN_STR"

# Peek / read messages
az storage message peek --queue-name jobs --connection-string "$CONN_STR" -o json

# Receive (get) then delete a message
az storage message get --queue-name jobs --connection-string "$CONN_STR" -o json
# use the returned id + popReceipt to delete:
az storage message delete --queue-name jobs \
  --id <messageId> --pop-receipt <popReceipt> \
  --connection-string "$CONN_STR"

az storage queue delete --name jobs --connection-string "$CONN_STR"
```

### Table

```bash
# Create a table
az storage table create --name people --connection-string "$CONN_STR"

# Insert (create) an entity
az storage entity insert --table-name people \
  --entity PartitionKey=eng RowKey=ada Name=Ada Role=Engineer \
  --connection-string "$CONN_STR"

# Read an entity
az storage entity show --table-name people \
  --partition-key eng --row-key ada \
  --connection-string "$CONN_STR" -o json

# Delete the entity, then the table
az storage entity delete --table-name people \
  --partition-key eng --row-key ada --connection-string "$CONN_STR"
az storage table delete --name people --connection-string "$CONN_STR"
```

## SDK snippet (Python)

```python
import os
from azure.storage.queue import QueueClient
from azure.data.tables import TableServiceClient

q = QueueClient.from_connection_string(os.environ["CONN_STR"], "jobs")
q.create_queue()
q.send_message("process order 42")

tables = TableServiceClient.from_connection_string(os.environ["CONN_STR"])
t = tables.create_table_if_not_exists("people")
t.create_entity({"PartitionKey": "eng", "RowKey": "ada", "Name": "Ada"})
```

The blob examples in **`examples/blob/python`** and **`examples/blob/node`** show the same
connection-string client pattern; queue/table clients are constructed identically.

## How to inspect

- **`floci-ui`** to browse queues (message counts) and tables (entities).
- Azure Storage Explorer can attach with the same connection string.
- CLI: `az storage message peek` and `az storage entity query`.

## Gotchas

- `az storage message get` (receive) makes a message **invisible** for a visibility timeout
  rather than deleting it; you must `message delete` with the `id` + `popReceipt` to remove it.
  `message peek` does not consume.
- Table entities are schemaless, but every entity **must** have `PartitionKey` and `RowKey`,
  and that pair must be unique.
- Same well-known dev key / HTTP-on-localhost caveats as [01-blob.md](./01-blob.md).

## How it differs from real Azure

- Real Queue storage integrates with Functions triggers, and supports larger throughput and
  Azure AD auth; Table storage in real Azure shares an API with Cosmos DB's Table API and
  supports geo-redundancy. The emulator gives you the core API for local development only.
