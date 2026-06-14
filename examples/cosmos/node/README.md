# Cosmos DB — Node.js example

CRUD against a local Cosmos emulator using `@azure/cosmos`: create database +
container, upsert, point-read, query, delete, clean up. Mirrors the Python
example.

See [`../README.md`](../README.md) for the shared endpoint/credential and the
**LOCAL-ONLY TLS** notes (this script sets `NODE_TLS_REJECT_UNAUTHORIZED="0"` for
localhost because the emulator uses a self-signed certificate — never do this
against real Azure).

## Run

```bash
cd examples/cosmos/node
npm install
node cosmosCrud.js
```

Override the endpoint/key if your emulator differs:

```bash
COSMOS_ENDPOINT=https://localhost:8081 COSMOS_KEY=... node cosmosCrud.js
```

## Referenced by

- `examples/cosmos/README.md`
- https://learn.microsoft.com/javascript/api/overview/azure/cosmos-readme
