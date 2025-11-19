# Gaming NFT Marketplace Smart Contract

## Overview

A decentralized marketplace smart contract built on the Stacks blockchain that enables the creation, trading, and management of gaming NFTs. The contract supports both transferable and non-transferable assets, batch operations, marketplace functionality, and player progression tracking.

## Features

- **NFT Creation**: Mint individual or multiple NFTs with custom metadata
- **Transfer Control**: Support for both transferable and soul-bound (non-transferable) assets
- **Batch Operations**: Create and transfer multiple assets in a single transaction
- **Marketplace**: List, purchase, and delist NFTs with STX payments
- **Player Progression**: Track player experience points and levels within the gaming ecosystem

## Contract Constants

### Error Codes
- `ERR-UNAUTHORIZED-ACCESS (u100)`: Caller lacks required permissions
- `ERR-ASSET-NOT-FOUND (u101)`: Requested asset does not exist
- `ERR-OPERATION-FORBIDDEN (u102)`: Operation not allowed for this asset
- `ERR-INVALID-PARAMETER (u103)`: Invalid input parameters
- `ERR-INVALID-PRICE-VALUE (u104)`: Invalid listing price
- `ERR-LISTING-NOT-FOUND (u105)`: Marketplace listing does not exist

### Operational Limits
- **Maximum Player Level**: 100
- **Maximum Experience Points**: 10,000
- **Maximum Metadata URI Length**: 256 characters
- **Maximum Batch Size**: 10 operations per transaction

## Data Structures

### Digital Asset Registry
Stores NFT ownership and metadata information:
- `current-owner`: Principal address of the asset owner
- `token-metadata-uri`: URI pointing to asset metadata (up to 256 characters)
- `is-transferable`: Boolean flag indicating if the asset can be transferred

### Player Progression Data
Tracks player statistics:
- `total-experience`: Cumulative experience points earned
- `current-level`: Current player level

### Marketplace Listings
Active marketplace sales data:
- `listing-seller`: Principal address of the seller
- `listing-price`: Sale price in microSTX
- `listing-block-height`: Block height when listing was created

## Public Functions

### Asset Creation

#### `create-digital-asset`
Creates a single NFT with specified metadata and transferability.

**Parameters:**
- `metadata-uri` (string-utf8 256): URI for asset metadata
- `is-transferable` (bool): Whether the asset can be transferred

**Returns:** Token ID of the newly created asset

**Access:** Contract deployer only

#### `create-multiple-assets`
Creates multiple NFTs in a single transaction.

**Parameters:**
- `metadata-uri-list` (list of string-utf8 256): List of metadata URIs
- `transferable-status-list` (list of bool): Corresponding transferability flags

**Returns:** List of newly created token IDs

**Access:** Contract deployer only

### Asset Transfer

#### `transfer-asset-ownership`
Transfers a single NFT to a new owner.

**Parameters:**
- `token-id` (uint): ID of the asset to transfer
- `new-owner` (principal): Address of the recipient

**Returns:** Success boolean

**Requirements:**
- Caller must be current owner
- Asset must be transferable
- Recipient cannot be the sender

#### `transfer-multiple-assets`
Transfers multiple NFTs to different recipients.

**Parameters:**
- `token-id-list` (list of uint): List of token IDs to transfer
- `recipient-address-list` (list of principal): Corresponding recipient addresses

**Returns:** List of transfer results

### Marketplace Functions

#### `create-marketplace-listing`
Lists an NFT for sale on the marketplace.

**Parameters:**
- `token-id` (uint): ID of the asset to list
- `sale-price` (uint): Price in microSTX

**Returns:** Success boolean

**Requirements:**
- Caller must own the asset
- Price must be greater than zero
- Asset must be transferable

#### `purchase-listed-asset`
Purchases a listed NFT from the marketplace.

**Parameters:**
- `token-id` (uint): ID of the asset to purchase

**Returns:** Success boolean

**Process:**
1. Transfers STX from buyer to seller
2. Transfers asset ownership to buyer
3. Removes marketplace listing

#### `remove-marketplace-listing`
Cancels an active marketplace listing.

**Parameters:**
- `token-id` (uint): ID of the listed asset

**Returns:** Success boolean

**Access:** Listing creator only

### Player Progression

#### `record-player-progression`
Updates player experience and level statistics.

**Parameters:**
- `experience-points` (uint): Total experience points (max 10,000)
- `player-level` (uint): Current level (max 100)

**Returns:** Success boolean

## Read-Only Functions

### `get-asset-details`
Retrieves complete information about a specific NFT.

**Parameters:**
- `token-id` (uint): ID of the asset

**Returns:** Asset data or none if not found

### `get-listing-details`
Retrieves marketplace listing information.

**Parameters:**
- `token-id` (uint): ID of the listed asset

**Returns:** Listing data or none if not listed

### `get-player-progression`
Retrieves player progression statistics.

**Parameters:**
- `player-address` (principal): Address of the player

**Returns:** Progression data or none if no data exists

### `get-total-assets-created`
Returns the total number of NFTs created by the contract.

**Returns:** Total asset count

## Usage Examples

### Creating an NFT
```clarity
(contract-call? .gaming-nft-marketplace create-digital-asset 
  "ipfs://QmXxxx..." 
  true)
```

### Listing on Marketplace
```clarity
(contract-call? .gaming-nft-marketplace create-marketplace-listing 
  u1 
  u1000000)
```

### Purchasing an NFT
```clarity
(contract-call? .gaming-nft-marketplace purchase-listed-asset u1)
```

### Recording Player Progress
```clarity
(contract-call? .gaming-nft-marketplace record-player-progression 
  u500 
  u5)
```