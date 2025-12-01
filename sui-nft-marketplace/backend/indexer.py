import asyncio
from sui_sdk import SuiClient, SyncClient
from typing import List, Dict
import json

client = SyncClient("https://fullnode.testnet.sui.io:443")
PACKAGE_ID = "YOUR_PACKAGE_ID_HERE"  # ← UPDATE AFTER PUBLISH

listings_db = {}
nfts_db = {}

async def start_indexer():
    print("Indexer started...")
    while True:
        try:
            events = client.get_events(
                event_type=f"{PACKAGE_ID}::mini_marketplace::NFTListed",
                limit=50
            )
            for ev in events.data:
                obj_id = ev.parsed_json["object_id"]
                price = ev.parsed_json["price"]
                seller = ev.parsed_json["seller"]
                if obj_id not in listings_db:
                    listings_db[obj_id] = {"price": price, "seller": seller, "object_id": obj_id}
                    print(f"Indexed listing: {obj_id}")

            sold_events = client.get_events(
                event_type=f"{PACKAGE_ID}::mini_marketplace::NFTSold",
                limit=50
            )
            for ev in sold_events.data:
                obj_id = ev.parsed_json["object_id"]
                listings_db.pop(obj_id, None)
                print(f"Removed sold: {obj_id}")

        except Exception as e:
            print("Indexer error:", e)
        await asyncio.sleep(15)

async def get_listings() -> List[dict]:
    result = []
    for nft_id, data in listings_db.items():
        # Fetch NFT metadata on-chain (optional)
        try:
            obj = client.get_object(nft_id)
            if obj.data:
                content = obj.data.content.fields
                result.append({
                    "id": nft_id,
                    "name": content.get("name", "Unknown"),
                    "url": content.get("url", ""),
                    "price": data["price"],
                    "seller": data["seller"]
                })
        except:
            pass
    return result