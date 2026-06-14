# Cosmos DB — Python example

CRUD against a local Cosmos emulator using `azure-cosmos`: create database +
container, upsert, point-read, query, delete, clean up.

See [`../README.md`](../README.md) for the shared endpoint/credential and the
**LOCAL-ONLY TLS** notes (this script sets `connection_verify=False` because the
emulator uses a self-signed certificate — never do this against real Azure).

## Run

```bash
cd examples/cosmos/python
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
python cosmos_crud.py
```

Override the endpoint/key if your emulator differs:

```bash
COSMOS_ENDPOINT=https://localhost:8081 COSMOS_KEY=... python cosmos_crud.py
```

## Referenced by

- `examples/cosmos/README.md`
- https://learn.microsoft.com/python/api/overview/azure/cosmos-readme
