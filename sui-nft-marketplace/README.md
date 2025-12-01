# Mini Sui NFT Marketplace (Testnet)

A minimal but fully functional NFT marketplace built in <48 hours.

## Features

- Mint NFTs
- List for sale
- Buy with SUI
- On-chain events
- FastAPI backend indexing live listings

## How to Run

### 1. Publish Contract (Testnet)

```bash
sui client switch --env testnet
sui client publish ./contract --gas-budget 100000000
# Copy the PACKAGE_ID
```
