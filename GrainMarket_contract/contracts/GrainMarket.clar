
;; title: GrainMarket
;; version: 1.0.0
;; summary: A synthetic asset protocol for agricultural commodities
;; description: This contract enables the creation and trading of synthetic assets
;;              representing agricultural commodities like wheat, corn, and soybeans.
;;              Users can mint synthetic tokens backed by STX collateral and trade them.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_INSUFFICIENT_BALANCE (err u402))
(define-constant ERR_INSUFFICIENT_COLLATERAL (err u403))
(define-constant ERR_INVALID_COMMODITY (err u404))
(define-constant ERR_MARKET_CLOSED (err u405))
(define-constant ERR_PRICE_TOO_OLD (err u406))
(define-constant ERR_LIQUIDATION_RATIO_TOO_LOW (err u407))

;; Collateral ratio: 150% (1.5 * 1000000 for precision)
(define-constant COLLATERAL_RATIO u1500000)
(define-constant PRECISION u1000000)

;; Commodity types
(define-constant WHEAT u1)
(define-constant CORN u2)
(define-constant SOYBEANS u3)

;; data vars
(define-data-var market-open bool true)
(define-data-var total-collateral uint u0)

;; Price data (price per unit in micro-STX, last updated block)
(define-data-var wheat-price { price: uint, updated-at: uint } { price: u1000000, updated-at: u0 })
(define-data-var corn-price { price: uint, updated-at: uint } { price: u800000, updated-at: u0 })
(define-data-var soybeans-price { price: uint, updated-at: uint } { price: u1200000, updated-at: u0 })

;; data maps
;; User collateral balances
(define-map user-collateral principal uint)

;; Synthetic token balances for each commodity
(define-map wheat-balances principal uint)
(define-map corn-balances principal uint)
(define-map soybeans-balances principal uint)

;; User debt positions (amount of synthetic tokens minted)
(define-map wheat-debt principal uint)
(define-map corn-debt principal uint)
(define-map soybeans-debt principal uint)

;; Total supply of synthetic tokens
(define-map total-supply uint uint)

;; public functions

;; Deposit STX as collateral
(define-public (deposit-collateral (amount uint))
  (let ((current-balance (default-to u0 (map-get? user-collateral tx-sender))))
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    (map-set user-collateral tx-sender (+ current-balance amount))
    (var-set total-collateral (+ (var-get total-collateral) amount))
    (ok true)
  )
)

;; Withdraw STX collateral (if not needed to maintain positions)
(define-public (withdraw-collateral (amount uint))
  (let (
    (current-balance (default-to u0 (map-get? user-collateral tx-sender)))
    (wheat-debt-amount (default-to u0 (map-get? wheat-debt tx-sender)))
    (corn-debt-amount (default-to u0 (map-get? corn-debt tx-sender)))
    (soybeans-debt-amount (default-to u0 (map-get? soybeans-debt tx-sender)))
    (total-debt-value (+ (* wheat-debt-amount (get price (var-get wheat-price)))
                        (+ (* corn-debt-amount (get price (var-get corn-price)))
                           (* soybeans-debt-amount (get price (var-get soybeans-price))))))
    (required-collateral (/ (* total-debt-value COLLATERAL_RATIO) PRECISION))
    (remaining-collateral (- current-balance amount))
  )
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (>= remaining-collateral required-collateral) ERR_INSUFFICIENT_COLLATERAL)
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    (map-set user-collateral tx-sender remaining-collateral)
    (var-set total-collateral (- (var-get total-collateral) amount))
    (ok true)
  )
)

;; Mint synthetic tokens for a specific commodity
(define-public (mint-synthetic (commodity uint) (amount uint))
  (let (
    (current-collateral (default-to u0 (map-get? user-collateral tx-sender)))
    (commodity-price (get-commodity-price commodity))
    (required-collateral (/ (* (* amount commodity-price) COLLATERAL_RATIO) PRECISION))
    (current-debt (get-user-debt tx-sender commodity))
    (current-balance (get-user-balance tx-sender commodity))
  )
    (asserts! (var-get market-open) ERR_MARKET_CLOSED)
    (asserts! (is-valid-commodity commodity) ERR_INVALID_COMMODITY)
    (asserts! (>= current-collateral required-collateral) ERR_INSUFFICIENT_COLLATERAL)
    
    ;; Update user debt and balance
    (set-user-debt tx-sender commodity (+ current-debt amount))
    (set-user-balance tx-sender commodity (+ current-balance amount))
    
    ;; Update total supply
    (let ((current-supply (default-to u0 (map-get? total-supply commodity))))
      (map-set total-supply commodity (+ current-supply amount))
    )
    (ok true)
  )
)

;; Burn synthetic tokens to reduce debt
(define-public (burn-synthetic (commodity uint) (amount uint))
  (let (
    (current-debt (get-user-debt tx-sender commodity))
    (current-balance (get-user-balance tx-sender commodity))
  )
    (asserts! (is-valid-commodity commodity) ERR_INVALID_COMMODITY)
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
    (asserts! (>= current-debt amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Update user debt and balance
    (set-user-debt tx-sender commodity (- current-debt amount))
    (set-user-balance tx-sender commodity (- current-balance amount))
    
    ;; Update total supply
    (let ((current-supply (default-to u0 (map-get? total-supply commodity))))
      (map-set total-supply commodity (- current-supply amount))
    )
    (ok true)
  )
)

;; Transfer synthetic tokens between users
(define-public (transfer-synthetic (commodity uint) (amount uint) (recipient principal))
  (let (
    (sender-balance (get-user-balance tx-sender commodity))
  )
    (asserts! (is-valid-commodity commodity) ERR_INVALID_COMMODITY)
    (asserts! (>= sender-balance amount) ERR_INSUFFICIENT_BALANCE)
    
    ;; Update balances
    (set-user-balance tx-sender commodity (- sender-balance amount))
    (set-user-balance recipient commodity (+ (get-user-balance recipient commodity) amount))
    (ok true)
  )
)

;; Update commodity prices (only contract owner)
(define-public (update-price (commodity uint) (new-price uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (asserts! (is-valid-commodity commodity) ERR_INVALID_COMMODITY)
    (if (is-eq commodity WHEAT)
      (var-set wheat-price { price: new-price, updated-at: block-height })
      (if (is-eq commodity CORN)
        (var-set corn-price { price: new-price, updated-at: block-height })
        (var-set soybeans-price { price: new-price, updated-at: block-height })
      )
    )
    (ok true)
  )
)

;; Toggle market open/closed (only contract owner)
(define-public (set-market-status (open bool))
  (begin
    (asserts! (is-eq tx-sender CONTRACT_OWNER) ERR_UNAUTHORIZED)
    (var-set market-open open)
    (ok true)
  )
)

;; read only functions

;; Get user's collateral balance
(define-read-only (get-collateral-balance (user principal))
  (default-to u0 (map-get? user-collateral user))
)

;; Get user's synthetic token balance for a commodity
(define-read-only (get-synthetic-balance (user principal) (commodity uint))
  (get-user-balance user commodity)
)

;; Get user's debt for a commodity
(define-read-only (get-debt-balance (user principal) (commodity uint))
  (get-user-debt user commodity)
)

;; Get commodity price
(define-read-only (get-price (commodity uint))
  (get-commodity-price commodity)
)

;; Get total supply of a synthetic commodity
(define-read-only (get-total-supply (commodity uint))
  (default-to u0 (map-get? total-supply commodity))
)

;; Get market status
(define-read-only (get-market-status)
  (var-get market-open)
)

;; Get total collateral in the system
(define-read-only (get-total-collateral)
  (var-get total-collateral)
)

;; Check if user's position is healthy (collateralized enough)
(define-read-only (is-position-healthy (user principal))
  (let (
    (user-collateral-balance (default-to u0 (map-get? user-collateral user)))
    (wheat-debt-amount (default-to u0 (map-get? wheat-debt user)))
    (corn-debt-amount (default-to u0 (map-get? corn-debt user)))
    (soybeans-debt-amount (default-to u0 (map-get? soybeans-debt user)))
    (total-debt-value (+ (* wheat-debt-amount (get price (var-get wheat-price)))
                        (+ (* corn-debt-amount (get price (var-get corn-price)))
                           (* soybeans-debt-amount (get price (var-get soybeans-price))))))
    (required-collateral (/ (* total-debt-value COLLATERAL_RATIO) PRECISION))
  )
    (>= user-collateral-balance required-collateral)
  )
)

;; private functions

;; Check if commodity ID is valid
(define-private (is-valid-commodity (commodity uint))
  (or (is-eq commodity WHEAT) (or (is-eq commodity CORN) (is-eq commodity SOYBEANS)))
)

;; Get commodity price based on commodity ID
(define-private (get-commodity-price (commodity uint))
  (if (is-eq commodity WHEAT)
    (get price (var-get wheat-price))
    (if (is-eq commodity CORN)
      (get price (var-get corn-price))
      (get price (var-get soybeans-price))
    )
  )
)

;; Get user balance for a specific commodity
(define-private (get-user-balance (user principal) (commodity uint))
  (if (is-eq commodity WHEAT)
    (default-to u0 (map-get? wheat-balances user))
    (if (is-eq commodity CORN)
      (default-to u0 (map-get? corn-balances user))
      (default-to u0 (map-get? soybeans-balances user))
    )
  )
)

;; Set user balance for a specific commodity
(define-private (set-user-balance (user principal) (commodity uint) (amount uint))
  (if (is-eq commodity WHEAT)
    (map-set wheat-balances user amount)
    (if (is-eq commodity CORN)
      (map-set corn-balances user amount)
      (map-set soybeans-balances user amount)
    )
  )
)

;; Get user debt for a specific commodity
(define-private (get-user-debt (user principal) (commodity uint))
  (if (is-eq commodity WHEAT)
    (default-to u0 (map-get? wheat-debt user))
    (if (is-eq commodity CORN)
      (default-to u0 (map-get? corn-debt user))
      (default-to u0 (map-get? soybeans-debt user))
    )
  )
)

;; Set user debt for a specific commodity
(define-private (set-user-debt (user principal) (commodity uint) (amount uint))
  (if (is-eq commodity WHEAT)
    (map-set wheat-debt user amount)
    (if (is-eq commodity CORN)
      (map-set corn-debt user amount)
      (map-set soybeans-debt user amount)
    )
  )
)