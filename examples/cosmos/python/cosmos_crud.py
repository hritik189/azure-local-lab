#!/usr/bin/env python3
"""Cosmos DB (SQL/Core API) CRUD against a LOCAL emulator.

Endpoint and key are read from the environment so this works against any
emulator (the Microsoft Cosmos emulator, or a compatible local stand-in):
  COSMOS_ENDPOINT  default https://localhost:8081
  COSMOS_KEY       default the well-known emulator key

Flow: create database + container -> upsert item -> point-read -> query ->
delete -> clean up container.

LOCAL-ONLY: the Cosmos emulator serves a self-signed certificate, so TLS
verification is disabled here via connection_verify=False. NEVER do this against
a real Azure Cosmos endpoint.
"""
import os
import sys

from azure.cosmos import CosmosClient, PartitionKey, exceptions

DEFAULT_ENDPOINT = "https://localhost:8081"
# Well-known public Cosmos emulator key (not a secret; documented by Microsoft).
DEFAULT_KEY = (
    "C2y6yDjf5/R+ob0N8A7Cgv30VRDJIWEHLM+4QDU5DE2nQ9nDuVTqobD4b8mGGyPMbIZ"
    "nqyMsEcaGQy67XIw/Jw=="
)

DATABASE_NAME = "labdb"
CONTAINER_NAME = "items"


def main() -> None:
    endpoint = os.environ.get("COSMOS_ENDPOINT", DEFAULT_ENDPOINT)
    key = os.environ.get("COSMOS_KEY", DEFAULT_KEY)

    # LOCAL-ONLY: emulator uses a self-signed cert. Do not disable TLS
    # verification against real Azure Cosmos.
    client = CosmosClient(endpoint, credential=key, connection_verify=False)

    try:
        db = client.create_database_if_not_exists(id=DATABASE_NAME)
        print(f"Database ready: {DATABASE_NAME}")

        container = db.create_container_if_not_exists(
            id=CONTAINER_NAME,
            partition_key=PartitionKey(path="/category"),
        )
        print(f"Container ready: {CONTAINER_NAME}")

        item = {
            "id": "item-1",
            "category": "demo",
            "name": "widget",
            "quantity": 42,
        }

        # Upsert.
        container.upsert_item(item)
        print(f"Upserted item: {item['id']}")

        # Point-read (needs id + partition key value).
        read = container.read_item(item="item-1", partition_key="demo")
        print(f"Point-read: {read['name']} qty={read['quantity']}")

        # Query.
        query = "SELECT * FROM c WHERE c.category = @cat"
        results = list(
            container.query_items(
                query=query,
                parameters=[{"name": "@cat", "value": "demo"}],
                enable_cross_partition_query=True,
            )
        )
        print(f"Query returned {len(results)} item(s): "
              f"{[r['id'] for r in results]}")

        # Delete the item.
        container.delete_item(item="item-1", partition_key="demo")
        print("Deleted item: item-1")
    except exceptions.CosmosHttpResponseError as exc:
        sys.exit(
            f"Cosmos request failed ({exc.status_code}): {exc.message}\n"
            "Is the local Cosmos emulator running and reachable at "
            f"{endpoint}? See examples/cosmos/README.md."
        )
    finally:
        try:
            client.get_database_client(DATABASE_NAME).delete_container(
                CONTAINER_NAME
            )
            print(f"Cleaned up container: {CONTAINER_NAME}")
        except exceptions.CosmosHttpResponseError:
            pass


if __name__ == "__main__":
    # Silence the urllib3 InsecureRequestWarning that connection_verify=False
    # triggers — expected for the local emulator only.
    import warnings

    warnings.filterwarnings("ignore", message="Unverified HTTPS request")
    main()
