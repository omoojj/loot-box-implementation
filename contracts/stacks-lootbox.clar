;; Loot Box Smart Contract
;; A secure and transparent loot box implementation on Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-enough-stx (err u101))
(define-constant err-box-not-found (err u102))
(define-constant err-insufficient-balance (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-box-sold-out (err u105))

;; Data Variables
(define-data-var next-box-id uint u1)
(define-data-var contract-balance uint u0)

;; Data Maps
(define-map loot-boxes 
    uint 
    {
        name: (string-ascii 64),
        price: uint,
        max-supply: uint,
        current-supply: uint,
        rarity-common: uint,
        rarity-rare: uint,
        rarity-epic: uint,
        rarity-legendary: uint,
        is-active: bool
    }
)

(define-map user-inventory 
    principal 
    {
        total-boxes-opened: uint,
        common-items: uint,
        rare-items: uint,
        epic-items: uint,
        legendary-items: uint
    }
)

(define-map box-purchases
    {box-id: uint, user: principal}
    {
        purchase-block: uint,
        items-received: (list 10 {rarity: (string-ascii 16), item-name: (string-ascii 32)})
    }
)

;; Private Functions
(define-private (get-random-seed)
    (+ 
        (unwrap-panic (get-block-info? time (- block-height u1)))
        block-height
        (var-get next-box-id)
        u12345
    )
)

(define-private (determine-rarity (seed uint) (box-id uint))
    (let 
        (
            (box-data (unwrap-panic (map-get? loot-boxes box-id)))
            (random-num (mod seed u10000))
        )
        (if (< random-num (get rarity-legendary box-data))
            "legendary"
            (if (< random-num (+ (get rarity-legendary box-data) (get rarity-epic box-data)))
                "epic"
                (if (< random-num (+ (get rarity-legendary box-data) (get rarity-epic box-data) (get rarity-rare box-data)))
                    "rare"
                    "common"
                )
            )
        )
    )
)

(define-private (generate-item-name (rarity (string-ascii 16)) (seed uint))
    (let ((item-num (mod seed u20)))
        (if (is-eq rarity "legendary")
            (if (< item-num u5) "Dragon Sword" 
                (if (< item-num u10) "Phoenix Wing" 
                    (if (< item-num u15) "Void Crystal" "Celestial Orb")))
            (if (is-eq rarity "epic")
                (if (< item-num u5) "Magic Staff" 
                    (if (< item-num u10) "Steel Armor" 
                        (if (< item-num u15) "Fire Gem" "Ice Shield")))
                (if (is-eq rarity "rare")
                    (if (< item-num u5) "Silver Ring" 
                        (if (< item-num u10) "Gold Coin" 
                            (if (< item-num u15) "Ruby Stone" "Emerald Dust")))
                    (if (< item-num u5) "Iron Sword" 
                        (if (< item-num u10) "Leather Boots" 
                            (if (< item-num u15) "Health Potion" "Bread Loaf")))
                )
            )
        )
    )
)

(define-private (update-user-inventory (user principal) (rarity (string-ascii 16)))
    (let 
        (
            (current-inventory (default-to 
                {total-boxes-opened: u0, common-items: u0, rare-items: u0, epic-items: u0, legendary-items: u0}
                (map-get? user-inventory user)
            ))
        )
        (map-set user-inventory user
            (merge current-inventory 
                {
                    total-boxes-opened: (+ (get total-boxes-opened current-inventory) u1),
                    common-items: (if (is-eq rarity "common") 
                        (+ (get common-items current-inventory) u1) 
                        (get common-items current-inventory)),
                    rare-items: (if (is-eq rarity "rare") 
                        (+ (get rare-items current-inventory) u1) 
                        (get rare-items current-inventory)),
                    epic-items: (if (is-eq rarity "epic") 
                        (+ (get epic-items current-inventory) u1) 
                        (get epic-items current-inventory)),
                    legendary-items: (if (is-eq rarity "legendary") 
                        (+ (get legendary-items current-inventory) u1) 
                        (get legendary-items current-inventory))
                }
            )
        )
    )
)

;; Public Functions

;; Create a new loot box type (owner only)
(define-public (create-loot-box 
    (name (string-ascii 64))
    (price uint)
    (max-supply uint)
    (rarity-common uint)
    (rarity-rare uint)
    (rarity-epic uint)
    (rarity-legendary uint)
)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> price u0) err-invalid-price)
        (asserts! (is-eq (+ rarity-common rarity-rare rarity-epic rarity-legendary) u10000) err-invalid-price)
        
        (let ((box-id (var-get next-box-id)))
            (map-set loot-boxes box-id
                {
                    name: name,
                    price: price,
                    max-supply: max-supply,
                    current-supply: u0,
                    rarity-common: rarity-common,
                    rarity-rare: rarity-rare,
                    rarity-epic: rarity-epic,
                    rarity-legendary: rarity-legendary,
                    is-active: true
                }
            )
            (var-set next-box-id (+ box-id u1))
            (ok box-id)
        )
    )
)

;; Purchase and open a loot box
(define-public (open-loot-box (box-id uint))
    (let 
        (
            (box-data (unwrap! (map-get? loot-boxes box-id) err-box-not-found))
            (box-price (get price box-data))
        )
        (begin
            (asserts! (get is-active box-data) err-box-not-found)
            (asserts! (< (get current-supply box-data) (get max-supply box-data)) err-box-sold-out)
            (asserts! (>= (stx-get-balance tx-sender) box-price) err-not-enough-stx)
            
            ;; Transfer STX to contract
            (try! (stx-transfer? box-price tx-sender (as-contract tx-sender)))
            
            ;; Update contract balance
            (var-set contract-balance (+ (var-get contract-balance) box-price))
            
            ;; Generate random item
            (let 
                (
                    (seed (get-random-seed))
                    (rarity (determine-rarity seed box-id))
                    (item-name (generate-item-name rarity (+ seed u12345)))
                )
                
                ;; Update box supply
                (map-set loot-boxes box-id
                    (merge box-data {current-supply: (+ (get current-supply box-data) u1)})
                )
                
                ;; Update user inventory
                (update-user-inventory tx-sender rarity)
                
                ;; Record purchase
                (map-set box-purchases {box-id: box-id, user: tx-sender}
                    {
                        purchase-block: block-height,
                        items-received: (list {rarity: rarity, item-name: item-name})
                    }
                )
                
                (ok {rarity: rarity, item: item-name, block: block-height})
            )
        )
    )
)

;; Toggle loot box active status (owner only)
(define-public (toggle-box-status (box-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((box-data (unwrap! (map-get? loot-boxes box-id) err-box-not-found)))
            (map-set loot-boxes box-id
                (merge box-data {is-active: (not (get is-active box-data))})
            )
            (ok (not (get is-active box-data)))
        )
    )
)

;; Withdraw contract balance (owner only)
(define-public (withdraw-balance (amount uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= amount (var-get contract-balance)) err-insufficient-balance)
        
        (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
        (var-set contract-balance (- (var-get contract-balance) amount))
        (ok amount)
    )
)

;; Read-only functions

;; Get loot box details
(define-read-only (get-loot-box (box-id uint))
    (map-get? loot-boxes box-id)
)

;; Get user inventory
(define-read-only (get-user-inventory (user principal))
    (map-get? user-inventory user)
)

;; Get user's purchase history for a specific box
(define-read-only (get-purchase-history (box-id uint) (user principal))
    (map-get? box-purchases {box-id: box-id, user: user})
)

;; Get contract balance
(define-read-only (get-contract-balance)
    (var-get contract-balance)
)

;; Get total number of loot boxes created
(define-read-only (get-total-boxes)
    (- (var-get next-box-id) u1)
)