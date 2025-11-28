module nft_marketplace::marketplace {
    use sui::object::{Self, UID};
    use sui::transfer;
    use sui::tx_context::{Self, TxContext};
    use sui::coin::{Self, Coin};
    use sui::sui::SUI;
    use sui::event;
    use std::option::{Self, Option};
    use sui::package;
    use sui::display;

    // === Errors ===
    const ENotOwner: u64 = 1;
    const EIncorrectAmount: u64 = 2;
    const ENotForSale: u64 = 3;
    const EAlreadyForSale: u64 = 4;

    // === Events ===
    struct NFTMinted has copy, drop {
        object_id: address,
        creator: address,
        name: std::string::String,
    }

    struct NFTListed has copy, drop {
        object_id: address,
        seller: address,
        price: u64,
    }

    struct NFTSold has copy, drop {
        object_id: address,
        seller: address,
        buyer: address,
        price: u64,
    }

    // === NFT Object ===
    struct MyNFT has key, store {
        id: UID,
        name: std::string::String,
        description: std::string::String,
        url: std::string::String,
        creator: address,
    }

    // === Listing Object ===
    struct Listing has key {
        id: UID,
        price: u64,
        seller: address,
    }

    // One-time witness for package
    struct MARKETPLACE has drop {}

    fun init(otw: MARKETPLACE, ctx: &mut TxContext) {
        let publisher = package::claim(otw, ctx);
        let display = display::new<MyNFT>(&publisher, ctx);

        display::add(&mut display, std::string::utf8(b"name"), std::string::utf8(b"{name}"));
        display::add(&mut display, std::string::utf8(b"image_url"), std::string::utf8(b"{url}"));
        display::add(&mut display, std::string::utf8(b"description"), std::string::utf8(b"{description}"));

        transfer::public_transfer(publisher, tx_context::sender(ctx));
        transfer::public_transfer(display, tx_context::sender(ctx));
    }

    // Mint NFT
    public entry fun mint(
        name: std::string::String,
        description: std::string::String,
        url: std::string::String,
        ctx: &mut TxContext
    ) {
        let sender = tx_context::sender(ctx);
        let nft = MyNFT {
            id: object::new(ctx),
            name,
            description,
            url,
            creator: sender,
        };

        let nft_id = object::id_address(&nft);

        event::emit(NFTMinted {
            object_id: nft_id,
            creator: sender,
            name,
        });

        transfer::transfer(nft, sender);
    }

    // List NFT for sale
    public entry fun list(
        nft: MyNFT,
        price: u64,
        ctx: &mut TxContext
    ) {
        let nft_id = object::id(&nft);
        assert!(option::is_none(&object::uid_to_inner(&nft_id).borrow_global<Listing>(nft_id)), EAlreadyForSale);

        let seller = tx_context::sender(ctx);

        let listing = Listing {
            id: object::new(ctx),
            price,
            seller,
        };

        event::emit(NFTListed {
            object_id: object::id_address(&nft),
            seller,
            price,
        });

        transfer::share_object(listing);
        transfer::public_transfer(nft, object::id_address(&listing));
    }

    // Buy NFT
    public entry fun buy(
        listing: &mut Listing,
        nft: MyNFT,
        payment: Coin<SUI>,
        ctx: &mut TxContext
    ) {
        let buyer = tx_context::sender(ctx);
        assert!(coin::value(&payment) == listing.price, EIncorrectAmount);

        let nft_id = object::id_address(&nft);

        // Transfer payment to seller
        transfer::public_transfer(payment, listing.seller);

        // Transfer NFT to buyer
        transfer::public_transfer(nft, buyer);

        event::emit(NFTSold {
            object_id: nft_id,
            seller: listing.seller,
            buyer,
            price: listing.price,
        });

        // Destroy listing
        let Listing { id, price: _, seller: _ } = listing;
        object::delete(id);
    }
}