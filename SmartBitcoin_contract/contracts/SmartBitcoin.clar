
;; title: SmartBitcoin
;; version: 1.0.0
;; summary: Cross-chain AMM liquidity pool bringing smart contract functionality to Bitcoin
;; description: A decentralized automated market maker that enables Bitcoin-based liquidity provision and trading

;; traits
;;

;; token definitions
(define-fungible-token smart-bitcoin)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-insufficient-balance (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-liquidity (err u104))
(define-constant err-slippage-too-high (err u105))
(define-constant err-pool-not-exists (err u106))
(define-constant err-already-initialized (err u107))

;; Minimum liquidity to prevent division by zero
(define-constant minimum-liquidity u1000)

;; Fee basis points (0.3% = 30 basis points)
(define-constant fee-basis-points u30)
(define-constant basis-points-scale u10000)

;; data vars
(define-data-var contract-initialized bool false)
(define-data-var total-supply-sbtc uint u0)

;; data maps
;; Liquidity pools: token-a -> token-b -> pool info
(define-map liquidity-pools
  { token-a: principal, token-b: principal }
  {
    reserve-a: uint,
    reserve-b: uint,
    total-liquidity: uint,
    last-block: uint
  }
)

;; User liquidity positions
(define-map user-liquidity-positions
  { user: principal, token-a: principal, token-b: principal }
  { liquidity-tokens: uint }
)

;; Authorized tokens for cross-chain functionality
(define-map authorized-tokens principal bool)

;; Cross-chain bridge mappings
(define-map bitcoin-addresses
  { stacks-address: principal }
  { bitcoin-address: (string-ascii 64) }
)

;; private functions (defined first to avoid interdependency issues)

;; Integer square root implementation (for initial liquidity calculation)
;; Using a simple approximation to avoid recursion
(define-private (sqrt (x uint))
  (if (< x u4)
    x
    (let ((approx (/ x u2)))
      (let ((refined (/ (+ approx (/ x approx)) u2)))
        (let ((final (/ (+ refined (/ x refined)) u2)))
          final
        )
      )
    )
  )
)

;; Get standardized pool key
(define-private (get-pool-key (token-a principal) (token-b principal))
  { token-a: token-a, token-b: token-b }
)

;; Swap token A for token B
(define-private (swap-a-for-b (pool-key { token-a: principal, token-b: principal }) (pool-data { reserve-a: uint, reserve-b: uint, total-liquidity: uint, last-block: uint }) (amount-in uint) (min-amount-out uint))
  (let
    (
      (reserve-a (get reserve-a pool-data))
      (reserve-b (get reserve-b pool-data))
      (amount-out (get-amount-out amount-in reserve-a reserve-b))
    )
    (asserts! (>= amount-out min-amount-out) err-slippage-too-high)
    (asserts! (< amount-out reserve-b) err-insufficient-liquidity)

    ;; Update pool reserves
    (map-set liquidity-pools pool-key {
      reserve-a: (+ reserve-a amount-in),
      reserve-b: (- reserve-b amount-out),
      total-liquidity: (get total-liquidity pool-data),
      last-block: block-height
    })

    (ok amount-out)
  )
)

;; Swap token B for token A
(define-private (swap-b-for-a (pool-key { token-a: principal, token-b: principal }) (pool-data { reserve-a: uint, reserve-b: uint, total-liquidity: uint, last-block: uint }) (amount-in uint) (min-amount-out uint))
  (let
    (
      (reserve-a (get reserve-a pool-data))
      (reserve-b (get reserve-b pool-data))
      (amount-out (get-amount-out amount-in reserve-b reserve-a))
    )
    (asserts! (>= amount-out min-amount-out) err-slippage-too-high)
    (asserts! (< amount-out reserve-a) err-insufficient-liquidity)

    ;; Update pool reserves
    (map-set liquidity-pools pool-key {
      reserve-a: (- reserve-a amount-out),
      reserve-b: (+ reserve-b amount-in),
      total-liquidity: (get total-liquidity pool-data),
      last-block: block-height
    })

    (ok amount-out)
  )
)

;; public functions

;; Initialize the contract
(define-public (initialize)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-initialized)
    (var-set contract-initialized true)
    (ok true)
  )
)

;; Add a new authorized token
(define-public (add-authorized-token (token principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set authorized-tokens token true)
    (ok true)
  )
)

;; Create a new liquidity pool
(define-public (create-pool (token-a principal) (token-b principal) (amount-a uint) (amount-b uint))
  (let
    (
      (pool-key (get-pool-key token-a token-b))
      (pool-exists (is-some (map-get? liquidity-pools pool-key)))
    )
    (asserts! (var-get contract-initialized) err-not-authorized)
    (asserts! (not pool-exists) err-already-initialized)
    (asserts! (> amount-a u0) err-invalid-amount)
    (asserts! (> amount-b u0) err-invalid-amount)

    ;; Calculate initial liquidity tokens
    (let ((initial-liquidity (sqrt (* amount-a amount-b))))
      (asserts! (>= initial-liquidity minimum-liquidity) err-insufficient-liquidity)

      ;; Create the pool
      (map-set liquidity-pools pool-key {
        reserve-a: amount-a,
        reserve-b: amount-b,
        total-liquidity: initial-liquidity,
        last-block: block-height
      })

      ;; Give liquidity tokens to the creator
      (map-set user-liquidity-positions
        { user: tx-sender, token-a: (get token-a pool-key), token-b: (get token-b pool-key) }
        { liquidity-tokens: initial-liquidity }
      )

      (ok initial-liquidity)
    )
  )
)

;; Add liquidity to an existing pool
(define-public (add-liquidity (token-a principal) (token-b principal) (amount-a uint) (amount-b uint) (min-liquidity uint))
  (let
    (
      (pool-key (get-pool-key token-a token-b))
      (pool-data (unwrap! (map-get? liquidity-pools pool-key) err-pool-not-exists))
      (reserve-a (get reserve-a pool-data))
      (reserve-b (get reserve-b pool-data))
      (total-liquidity (get total-liquidity pool-data))
    )
    (asserts! (> amount-a u0) err-invalid-amount)
    (asserts! (> amount-b u0) err-invalid-amount)

    ;; Calculate optimal amounts and liquidity tokens
    (let
      (
        (liquidity-a (/ (* amount-a total-liquidity) reserve-a))
        (liquidity-b (/ (* amount-b total-liquidity) reserve-b))
        (liquidity-tokens (if (<= liquidity-a liquidity-b) liquidity-a liquidity-b))
        (optimal-amount-a (/ (* liquidity-tokens reserve-a) total-liquidity))
        (optimal-amount-b (/ (* liquidity-tokens reserve-b) total-liquidity))
      )
      (asserts! (>= liquidity-tokens min-liquidity) err-slippage-too-high)

      ;; Update pool reserves
      (map-set liquidity-pools pool-key {
        reserve-a: (+ reserve-a optimal-amount-a),
        reserve-b: (+ reserve-b optimal-amount-b),
        total-liquidity: (+ total-liquidity liquidity-tokens),
        last-block: block-height
      })

      ;; Update user liquidity position
      (let ((current-liquidity (default-to { liquidity-tokens: u0 }
                                (map-get? user-liquidity-positions
                                  { user: tx-sender, token-a: (get token-a pool-key), token-b: (get token-b pool-key) }))))
        (map-set user-liquidity-positions
          { user: tx-sender, token-a: (get token-a pool-key), token-b: (get token-b pool-key) }
          { liquidity-tokens: (+ (get liquidity-tokens current-liquidity) liquidity-tokens) }
        )
      )

      (ok { liquidity-tokens: liquidity-tokens, amount-a: optimal-amount-a, amount-b: optimal-amount-b })
    )
  )
)

;; Remove liquidity from a pool
(define-public (remove-liquidity (token-a principal) (token-b principal) (liquidity-tokens uint) (min-amount-a uint) (min-amount-b uint))
  (let
    (
      (pool-key (get-pool-key token-a token-b))
      (pool-data (unwrap! (map-get? liquidity-pools pool-key) err-pool-not-exists))
      (user-position (unwrap! (map-get? user-liquidity-positions
                                { user: tx-sender, token-a: (get token-a pool-key), token-b: (get token-b pool-key) })
                              err-insufficient-balance))
      (reserve-a (get reserve-a pool-data))
      (reserve-b (get reserve-b pool-data))
      (total-liquidity (get total-liquidity pool-data))
      (user-liquidity (get liquidity-tokens user-position))
    )
    (asserts! (>= user-liquidity liquidity-tokens) err-insufficient-balance)
    (asserts! (> liquidity-tokens u0) err-invalid-amount)

    ;; Calculate amounts to return
    (let
      (
        (amount-a (/ (* liquidity-tokens reserve-a) total-liquidity))
        (amount-b (/ (* liquidity-tokens reserve-b) total-liquidity))
      )
      (asserts! (>= amount-a min-amount-a) err-slippage-too-high)
      (asserts! (>= amount-b min-amount-b) err-slippage-too-high)

      ;; Update pool reserves
      (map-set liquidity-pools pool-key {
        reserve-a: (- reserve-a amount-a),
        reserve-b: (- reserve-b amount-b),
        total-liquidity: (- total-liquidity liquidity-tokens),
        last-block: block-height
      })

      ;; Update user liquidity position
      (map-set user-liquidity-positions
        { user: tx-sender, token-a: (get token-a pool-key), token-b: (get token-b pool-key) }
        { liquidity-tokens: (- user-liquidity liquidity-tokens) }
      )

      (ok { amount-a: amount-a, amount-b: amount-b })
    )
  )
)

;; Swap tokens
(define-public (swap (token-in principal) (token-out principal) (amount-in uint) (min-amount-out uint))
  (let
    (
      (pool-key (get-pool-key token-in token-out))
      (pool-data (unwrap! (map-get? liquidity-pools pool-key) err-pool-not-exists))
      (is-a-to-b (is-eq token-in (get token-a pool-key)))
    )
    (asserts! (> amount-in u0) err-invalid-amount)

    (if is-a-to-b
      (swap-a-for-b pool-key pool-data amount-in min-amount-out)
      (swap-b-for-a pool-key pool-data amount-in min-amount-out)
    )
  )
)

;; Register Bitcoin address for cross-chain functionality
(define-public (register-bitcoin-address (bitcoin-addr (string-ascii 64)))
  (begin
    (map-set bitcoin-addresses { stacks-address: tx-sender } { bitcoin-address: bitcoin-addr })
    (ok true)
  )
)

;; Mint SmartBitcoin tokens (for authorized cross-chain bridges)
(define-public (mint-smart-bitcoin (recipient principal) (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ft-mint? smart-bitcoin amount recipient)
  )
)

;; Burn SmartBitcoin tokens
(define-public (burn-smart-bitcoin (amount uint))
  (begin
    (ft-burn? smart-bitcoin amount tx-sender)
  )
)

;; read only functions

;; Get pool information
(define-read-only (get-pool-info (token-a principal) (token-b principal))
  (map-get? liquidity-pools (get-pool-key token-a token-b))
)

;; Get user liquidity position
(define-read-only (get-user-liquidity (user principal) (token-a principal) (token-b principal))
  (map-get? user-liquidity-positions { user: user, token-a: token-a, token-b: token-b })
)

;; Calculate swap output amount
(define-read-only (get-amount-out (amount-in uint) (reserve-in uint) (reserve-out uint))
  (if (or (is-eq amount-in u0) (is-eq reserve-in u0) (is-eq reserve-out u0))
    u0
    (let
      (
        (amount-in-with-fee (- (* amount-in (- basis-points-scale fee-basis-points)) u0))
        (numerator (* amount-in-with-fee reserve-out))
        (denominator (+ (* reserve-in basis-points-scale) amount-in-with-fee))
      )
      (/ numerator denominator)
    )
  )
)

;; Get Bitcoin address for a Stacks address
(define-read-only (get-bitcoin-address (stacks-addr principal))
  (map-get? bitcoin-addresses { stacks-address: stacks-addr })
)

;; Check if token is authorized
(define-read-only (is-authorized-token (token principal))
  (default-to false (map-get? authorized-tokens token))
)

;; Get SmartBitcoin balance
(define-read-only (get-smart-bitcoin-balance (user principal))
  (ft-get-balance smart-bitcoin user)
)

;; Get total SmartBitcoin supply
(define-read-only (get-smart-bitcoin-total-supply)
  (ft-get-supply smart-bitcoin)
)

