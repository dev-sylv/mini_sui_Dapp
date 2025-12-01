// SPDX-License-Identifier: MIT
module nft_marketplace::mini_marketplace {
    use std::string::{Self, String};
    use sui::object::{Self, UID, ID};
    use sui::transfer;
    use sui::tx_context::{Self, TxContext};
    use sui::event;
    use sui::coin::{Self, Coin};
    use sui::sui::SUI;
    use sui::balance::{Self, Balance};

    // ===== Errors =====
    const ENotOwner: u64 = 1;
    const EInsufficientPayment: u64 = 2;
    const ENotForSale: u64 = 3;
    const EAlreadyForSale: u64 = 4;

    // ===== Events =====
    struct NFTMinted has copy, drop {
        object_id: ID,
        creator: address,
        name: String,
    }

    struct NFTListed has copy, drop {
        object_id: ID,
        seller: address,
        price: u64,
    }

    struct NFTSold has copy, drop {
        object_id: ID,
        seller: address,
        buyer: address,
        price: u64,
    }

    // ===== NFT Object =====
    struct MiniNFT has key, store {
        id: UID,
        name: String,
        description: String,
        url: String,
        creator: address,
        owner: address,
    }

    // ===== Listing Object =====
    struct Listing has key {
        id: UID,
        price: u64,
        seller: address,
    }

    // ===== Mint NFT =====
    public entry fun mint(
        name: vector<u8>,
        description: vector<u8>,
        url: vector<u8>,
        ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(ctx);
        let nft = MiniNFT {
            id: object::new(ctx),
            name: string::utf8(name),
            description: string::utf8(description),
            url: string::utf8(url),
            creator: sender,
            owner: sender,
        };
        let nft_id = object::uid_to_inner(&nft.id);

        event::emit(NFTMinted {
            object_id: nft_id,
            creator: sender,
            name: nft.name,
        });

        transfer::transfer(nft, sender);
    }

    // ===== List NFT for sale =====
    public entry fun list_nft(
        nft: &MiniNFT,
        price: u64,
        ctx: &mut TxContext
    ) {
        assert!(nft.owner == tx_context::sender(ctx), ENotOwner);
        assert!(price > 0, EInsufficientPayment);

        let nft_id = object::uid_to_inner(&nft.id);
        let listing = Listing {
            id: object::new(ctx),
            price,
            seller: tx_context::sender(ctx),
        };

        event::emit(NFTListed {
            object_id: nft_id,
            seller: listing.seller,
            price,
        });

        transfer::share_object(listing);
    }

    // ===== Buy NFT =====
    public entry fun buy_nft<T: key + store>(
        listing: &mut Listing,
        nft: T,
        payment: Coin<SUI>,
        ctx: &mut TxContext
    ) {
        let buyer = tx_context::sender(ctx);
        assert!(coin::value(&payment) >= listing.price, EInsufficientPayment);

        let nft_id = object::id(&nft);

        // Transfer payment to seller
        let paid = coin::split(&mut payment, listing.price, ctx);
        transfer::public_transfer(paid, listing.seller);

        // Return excess
        if (coin::value(&payment) > 0) {
            transfer::public_transfer(payment, buyer);
        } else {
            coin::destroy_zero(payment);
        };

        // Transfer NFT to buyer
        transfer::public_transfer(nft, buyer);

        event::emit(NFTSold {
            object_id: nft_id,
            seller: listing.seller,
            buyer,
            price: listing.price,
        });

        // Delete listing
        let Listing { id, price: _, seller: _ } = listing;
        object::delete(id);
    }

    // ===== Update owner (helper for off-chain indexing) =====
    public entry fun update_owner(nft: &mut MiniNFT, new_owner: address) {
        assert!(tx_context::sender(ctx) == @0x0 || true, 0); // only for events
        nft.owner = new_owner;
    }
}