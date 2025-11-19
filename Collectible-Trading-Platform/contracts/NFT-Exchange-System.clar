;; Gaming NFT Marketplace with Player Progression Smart Contract
;; A decentralized marketplace enabling the creation, trading, and management of gaming NFTs
;; Features include batch minting, transferable/non-transferable assets, marketplace listings, and player stats tracking

;; Error constants for access control and validation
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-ASSET-NOT-FOUND (err u101))
(define-constant ERR-OPERATION-FORBIDDEN (err u102))
(define-constant ERR-INVALID-PARAMETER (err u103))
(define-constant ERR-INVALID-PRICE-VALUE (err u104))
(define-constant ERR-LISTING-NOT-FOUND (err u105))

;; Contract owner and operational limits
(define-constant deployer-address tx-sender)
(define-constant maximum-player-level u100)
(define-constant maximum-experience-points u10000)
(define-constant maximum-metadata-uri-length u256)
(define-constant maximum-batch-operation-size u10)

;; NFT ownership registry storing asset metadata and transfer permissions
(define-map digital-asset-registry 
    { token-id: uint }
    { 
        current-owner: principal, 
        token-metadata-uri: (string-utf8 256), 
        is-transferable: bool 
    })

;; Player progression tracking for gaming ecosystem
(define-map player-progression-data
    { player-address: principal }
    { 
        total-experience: uint, 
        current-level: uint 
    })

;; Active marketplace listings for asset sales
(define-map marketplace-listings
    { token-id: uint }
    { 
        listing-seller: principal, 
        listing-price: uint, 
        listing-block-height: uint 
    })

;; Global counter for tracking total minted assets
(define-data-var next-token-id uint u0)

;; Validates that a digital asset exists and returns its data
(define-private (fetch-asset-data-or-fail (token-id uint))
    (let ((asset-record (map-get? digital-asset-registry { token-id: token-id })))
        (asserts! (and 
                (is-some asset-record)
                (<= token-id (var-get next-token-id)))
            ERR-ASSET-NOT-FOUND)
        (ok (unwrap-panic asset-record))))

;; Validates metadata URI format and length requirements
(define-private (is-valid-metadata-uri? (metadata-uri (string-utf8 256)))
    (let ((uri-character-length (len metadata-uri)))
        (and 
            (> uri-character-length u0)
            (<= uri-character-length maximum-metadata-uri-length))))

;; Ensures batch operation parameters are valid and synchronized
(define-private (are-batch-parameters-valid? (first-list-length uint) (second-list-length uint))
    (and 
        (> first-list-length u0)
        (<= first-list-length maximum-batch-operation-size)
        (is-eq first-list-length second-list-length)))

;; Creates a new digital asset with specified metadata and transferability
(define-public (create-digital-asset (metadata-uri (string-utf8 256)) (is-transferable bool))
    (let ((new-token-id (+ (var-get next-token-id) u1)))
        (asserts! (is-eq tx-sender deployer-address) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-valid-metadata-uri? metadata-uri) ERR-INVALID-PARAMETER)
        (map-set digital-asset-registry
            { token-id: new-token-id }
            { 
                current-owner: tx-sender,
                token-metadata-uri: metadata-uri,
                is-transferable: is-transferable 
            })
        (var-set next-token-id new-token-id)
        (ok new-token-id)))

;; Helper function for creating individual assets during batch operations
(define-private (create-single-asset-in-batch 
    (metadata-uri (string-utf8 256))
    (is-transferable bool))
    (let ((new-token-id (+ (var-get next-token-id) u1)))
        (asserts! (is-valid-metadata-uri? metadata-uri) ERR-INVALID-PARAMETER)
        (map-set digital-asset-registry
            { token-id: new-token-id }
            { 
                current-owner: deployer-address,
                token-metadata-uri: metadata-uri,
                is-transferable: is-transferable 
            })
        (var-set next-token-id new-token-id)
        (ok new-token-id)))

;; Creates multiple digital assets in a single transaction
(define-public (create-multiple-assets 
    (metadata-uri-list (list 10 (string-utf8 256))) 
    (transferable-status-list (list 10 bool)))
    (begin
        (asserts! (is-eq tx-sender deployer-address) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (are-batch-parameters-valid? 
            (len metadata-uri-list) 
            (len transferable-status-list)) 
            ERR-INVALID-PARAMETER)
        (ok (map create-single-asset-in-batch metadata-uri-list transferable-status-list))))

;; Transfers ownership of a digital asset to a new recipient
(define-public (transfer-asset-ownership (token-id uint) (new-owner principal))
    (begin
        (asserts! (<= token-id (var-get next-token-id)) ERR-INVALID-PARAMETER)
        (let ((asset-data (try! (fetch-asset-data-or-fail token-id))))
            (asserts! (and
                    (is-eq (get current-owner asset-data) tx-sender)
                    (get is-transferable asset-data)
                    (not (is-eq new-owner tx-sender)))
                ERR-OPERATION-FORBIDDEN)
            (map-set digital-asset-registry
                { token-id: token-id }
                { 
                    current-owner: new-owner,
                    token-metadata-uri: (get token-metadata-uri asset-data),
                    is-transferable: (get is-transferable asset-data) 
                })
            (ok true))))

;; Helper function for transferring individual assets during batch operations
(define-private (transfer-single-asset-in-batch 
    (token-id uint)
    (new-owner principal))
    (let ((asset-data (unwrap-panic (fetch-asset-data-or-fail token-id))))
        (asserts! (and
                (is-eq (get current-owner asset-data) tx-sender)
                (get is-transferable asset-data)
                (not (is-eq new-owner tx-sender)))
            ERR-OPERATION-FORBIDDEN)
        (map-set digital-asset-registry
            { token-id: token-id }
            { 
                current-owner: new-owner,
                token-metadata-uri: (get token-metadata-uri asset-data),
                is-transferable: (get is-transferable asset-data) 
            })
        (ok true)))

;; Transfers multiple digital assets to different recipients in one transaction
(define-public (transfer-multiple-assets 
    (token-id-list (list 10 uint)) 
    (recipient-address-list (list 10 principal)))
    (begin
        (asserts! (are-batch-parameters-valid? 
            (len token-id-list) 
            (len recipient-address-list)) 
            ERR-INVALID-PARAMETER)
        (ok (map transfer-single-asset-in-batch token-id-list recipient-address-list))))

;; Creates a marketplace listing for a digital asset
(define-public (create-marketplace-listing (token-id uint) (sale-price uint))
    (begin
        (asserts! (<= token-id (var-get next-token-id)) ERR-INVALID-PARAMETER)
        (let ((asset-data (try! (fetch-asset-data-or-fail token-id))))
            (asserts! (and 
                    (is-eq (get current-owner asset-data) tx-sender)
                    (> sale-price u0)
                    (get is-transferable asset-data))
                ERR-INVALID-PRICE-VALUE)
            (map-set marketplace-listings
                { token-id: token-id }
                { 
                    listing-seller: tx-sender, 
                    listing-price: sale-price, 
                    listing-block-height: block-height 
                })
            (ok true))))

;; Purchases a listed digital asset from the marketplace
(define-public (purchase-listed-asset (token-id uint))
    (begin
        (asserts! (<= token-id (var-get next-token-id)) ERR-INVALID-PARAMETER)
        (let
            ((asset-data (try! (fetch-asset-data-or-fail token-id)))
             (listing-data (unwrap! (map-get? marketplace-listings { token-id: token-id }) ERR-LISTING-NOT-FOUND)))
            (asserts! (and
                    (not (is-eq (get listing-seller listing-data) tx-sender))
                    (get is-transferable asset-data))
                ERR-OPERATION-FORBIDDEN)
            (try! (stx-transfer? (get listing-price listing-data) tx-sender (get listing-seller listing-data)))
            (map-set digital-asset-registry
                { token-id: token-id }
                { 
                    current-owner: tx-sender,
                    token-metadata-uri: (get token-metadata-uri asset-data),
                    is-transferable: (get is-transferable asset-data) 
                })
            (map-delete marketplace-listings { token-id: token-id })
            (ok true))))

;; Removes a marketplace listing without completing a sale
(define-public (remove-marketplace-listing (token-id uint))
    (begin
        (asserts! (<= token-id (var-get next-token-id)) ERR-INVALID-PARAMETER)
        (let ((listing-data (unwrap! (map-get? marketplace-listings { token-id: token-id }) ERR-LISTING-NOT-FOUND)))
            (asserts! (is-eq tx-sender (get listing-seller listing-data)) ERR-OPERATION-FORBIDDEN)
            (map-delete marketplace-listings { token-id: token-id })
            (ok true))))

;; Updates player progression statistics in the gaming system
(define-public (record-player-progression (experience-points uint) (player-level uint))
    (begin
        (asserts! (<= experience-points maximum-experience-points) ERR-INVALID-PARAMETER)
        (asserts! (<= player-level maximum-player-level) ERR-INVALID-PARAMETER)
        (map-set player-progression-data
            { player-address: tx-sender }
            { 
                total-experience: experience-points, 
                current-level: player-level 
            })
        (ok true)))

;; Retrieves digital asset data including owner, metadata, and transfer status
(define-read-only (get-asset-details (token-id uint))
    (if (<= token-id (var-get next-token-id))
        (map-get? digital-asset-registry { token-id: token-id })
        none))

;; Retrieves marketplace listing information for a specific asset
(define-read-only (get-listing-details (token-id uint))
    (map-get? marketplace-listings { token-id: token-id }))

;; Retrieves player progression data including experience and level
(define-read-only (get-player-progression (player-address principal))
    (map-get? player-progression-data { player-address: player-address }))

;; Returns the total number of digital assets created in the contract
(define-read-only (get-total-assets-created)
    (var-get next-token-id))