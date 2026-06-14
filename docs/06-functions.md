# 06 - Azure Functions (local with `func`)

## What it is

Azure Functions is serverless compute: small functions triggered by HTTP, timers, queues,
blobs, etc. Locally you use **`azure-functions-core-tools`** (the `func` CLI) to scaffold and
run functions on your machine, binding them to the floci storage emulator.

## How to start it

```bash
./scripts/lab-up.sh     # storage emulator that AzureWebJobsStorage points at

# scaffold a new functions project (Python example)
func init myfuncs --python
cd myfuncs
func new --name HttpHello --template "HTTP trigger"

# run the host
func start
```

`func start` serves on `http://localhost:7071` by default (e.g. `GET http://localhost:7071/api/HttpHello`).

## CLI: create / read / delete

`func` is project-scaffolding, not CRUD, but the relevant commands are:

```bash
func init <name> --python|--node      # create a project
func new --name <FnName> --template "Queue trigger"   # add a function
func start                            # run all functions locally
func templates list                   # see available trigger/binding templates
```

To delete a function, remove its folder (or the entry in `function_app.py` for the v2 Python model).

## Binding to local storage

The Functions host reads **`AzureWebJobsStorage`** for its internal state and for storage
triggers/bindings. Point it at the floci emulator. In `local.settings.json`:

```json
{
  "IsEncrypted": false,
  "Values": {
    "FUNCTIONS_WORKER_RUNTIME": "python",
    "AzureWebJobsStorage": "UseDevelopmentEmulator=true;BlobEndpoint=http://localhost:4577/devstoreaccount1;QueueEndpoint=http://localhost:4577/devstoreaccount1;TableEndpoint=http://localhost:4577/devstoreaccount1"
  }
}
```

`"UseDevelopmentEmulator=true"` is the standard Azurite shorthand; because floci listens on
`:4577` rather than Azurite's default `:10000-10002`, set the explicit `*Endpoint` values (the
same host as `$CONN_STR`). You can also paste `$CONN_STR` directly as the `AzureWebJobsStorage`
value. A queue-triggered function then fires when you `az storage message put` (see
[02-queue-table.md](./02-queue-table.md)).

## SDK snippet (Python, v2 model)

```python
import azure.functions as func

app = func.FunctionApp()

@app.queue_trigger(arg_name="msg", queue_name="jobs",
                   connection="AzureWebJobsStorage")
def handle_job(msg: func.QueueMessage):
    print("got:", msg.get_body().decode())
```

## How to inspect

- The `func start` console prints each function's URL and live invocation logs.
- For storage triggers, watch queue depth in **`floci-ui`** while you enqueue messages.

## Gotchas

- floci uses port **4577** (one combined endpoint), not Azurite's `10000/10001/10002` — so
  `"UseDevelopmentEmulator=true"` alone may point at the wrong ports; include explicit endpoints.
- `func` runtime version must match your worker (Python/Node). Run `func --version` after the
  environment rebuild to confirm it installed.
- Bindings reference the **setting name** (`AzureWebJobsStorage`), not the literal connection
  string, in the `connection=` field.

## How it differs from real Azure

- Locally there is no consumption-plan autoscale, no Application Insights wiring by default,
  no managed identity, and no real triggers from cloud events (Event Grid, etc.). You're
  running the same runtime, but on one machine against emulated storage.
