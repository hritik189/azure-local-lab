# Cosmos DB examples (local emulator)

These samples create a database + container, upsert an item, point-read it,
query it, delete it, then clean up — against a **local** Cosmos emulator.

## Endpoint and credentials

Both samples are endpoint-driven via environment variables, with defaults that
match the standard local Cosmos emulator:

| Variable          | Default                                            |
| ----------------- | -------------------------------------------------- |
| `COSMOS_ENDPOINT` | `https://localhost:8081`                           |
| `COSMOS_KEY`      | the well-known public emulator key (not a secret)  |

> **Note on `floci` / the local emulator:** Cosmos emulation is HTTPS on
> `https://localhost:8081` by default. If your local emulator exposes a
> different host/port, set `COSMOS_ENDPOINT` (and `COSMOS_KEY` if it differs).

## LOCAL-ONLY: TLS verification is disabled

The Cosmos emulator serves a **self-signed certificate**. To let the SDK talk
to it, the samples disable TLS certificate verification:

- Python: `connection_verify=False` on the `CosmosClient`.
- Node: `NODE_TLS_REJECT_UNAUTHORIZED="0"` (only when the endpoint is localhost).

**This is for the local emulator only.** Never disable TLS verification against
a real Azure Cosmos endpoint — it defeats transport security entirely.

## Run — Python

```bash
cd examples/cosmos/python
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python cosmos_crud.py
```

## Run — Node

```bash
cd examples/cosmos/node
npm install
node cosmosCrud.js
```

## Referenced by

- Data section of the lab docs (Cosmos quickstart).
- SDK references:
  - https://learn.microsoft.com/python/api/overview/azure/cosmos-readme
  - https://learn.microsoft.com/javascript/api/overview/azure/cosmos-readme
