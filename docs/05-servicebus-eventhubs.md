# 05 - Service Bus + Event Hubs (AMQP)

## What it is

- **Azure Service Bus** — enterprise messaging with queues and topics/subscriptions
  (at-least-once delivery, ordering, dead-lettering).
- **Azure Event Hubs** — high-throughput event streaming (partitions, consumer groups),
  Kafka-like.

`floci/floci-az` exposes both over **AMQP**: Service Bus on **5672**, Event Hubs on **5673**.

## How to start it

```bash
./scripts/lab-up.sh
./scripts/lab-status.sh    # confirm AMQP listeners on 5672 / 5673
```

## CLI: create / read / delete

The `az servicebus` / `az eventhubs` CLIs manage **control-plane** resources (namespaces,
queues, hubs) in real Azure and require a subscription, so against the emulator we send/receive
with the SDK. The emulator-style connection strings look like:

```bash
# Service Bus (AMQP 5672)
export SB_CONN_STR="Endpoint=sb://localhost:5672/;SharedAccessKeyName=local;SharedAccessKey=local;UseDevelopmentEmulator=true"

# Event Hubs (AMQP 5673)
export EH_CONN_STR="Endpoint=sb://localhost:5673/;SharedAccessKeyName=local;SharedAccessKey=local;UseDevelopmentEmulator=true"
```

(Exact key/name values follow your floci config; the shape is what matters.)

## SDK snippet (Python)

```python
import os
from azure.servicebus import ServiceBusClient, ServiceBusMessage

conn = os.environ["SB_CONN_STR"]
with ServiceBusClient.from_connection_string(conn) as client:
    # send
    with client.get_queue_sender("jobs") as sender:
        sender.send_messages(ServiceBusMessage("process order 42"))
    # receive
    with client.get_queue_receiver("jobs", max_wait_time=5) as receiver:
        for msg in receiver:
            print(str(msg))
            receiver.complete_message(msg)
```

Event Hubs uses `EventHubProducerClient` / `EventHubConsumerClient` against `EH_CONN_STR` with
the same connection-string-from-emulator pattern.

## How to inspect

- **`floci-ui`** to view queues/topics and pending message counts.
- CLI peeking is limited against the emulator; rely on the SDK receiver or `floci-ui`.

## Gotchas

- These are **AMQP**, not HTTP — you cannot `curl` them. Use the SDK.
- Service Bus receive is lock-based: you must `complete_message` (or it reappears after the
  lock expires), much like the Queue storage popReceipt model in [02-queue-table.md](./02-queue-table.md).
- The emulator typically supports a fixed/limited set of pre-declared entities; create the
  queue/hub names your floci config expects.

## How it differs from real Azure

- Real Service Bus adds topics/subscriptions with filters, sessions, scheduled & deferred
  messages, and dead-letter queues; real Event Hubs adds partition scaling, capture to storage,
  and Kafka protocol support. The emulator covers core send/receive for local development.
- Real namespaces authenticate via SAS or Azure AD over TLS; local uses the dev emulator flag.
