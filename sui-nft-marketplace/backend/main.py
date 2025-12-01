from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
from typing import List, Optional
import asyncio
from indexer import start_indexer, get_listings, add_listing, get_nft, update_nft_owner

app = FastAPI(title="Mini Sui NFT Marketplace API")

class MintRequest(BaseModel):
    name: str
    description: str
    url: str

class BuyRequest(BaseModel):
    object_id: str
    price: u64  # just for validation

@app.get("/listings", response_model=List[dict])
async def list_nfts():
    return await get_listings()

@app.post("/mint")
async def mint_endpoint(req: MintRequest):
    # In real dApp you'd sign & send tx from frontend
    return {"status": "mint_via_frontend", "name": req.name, "tip": "Use /docs to test"}

@app.post("/buy")
async def buy_endpoint(req: BuyRequest):
    return {"status": "buy_via_frontend", "object_id": req.object_id}

# Start indexer on startup
@app.on_event("startup")
async def startup_event():
    asyncio.create_task(start_indexer())