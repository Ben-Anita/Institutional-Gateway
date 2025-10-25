;; Institutional Gateway - Regulated Bitcoin Options Exposure
;; A compliance-first gateway for traditional finance institutions

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-not-whitelisted (err u102))
(define-constant err-kyc-required (err u103))
(define-constant err-insufficient-collateral (err u104))
(define-constant err-position-not-found (err u105))
(define-constant err-invalid-amount (err u106))

;; Data Variables
(define-data-var min-collateral-ratio uint u150) ;; 150% collateralization
(define-data-var platform-fee-bps uint u10) ;; 0.10% fee (10 basis points)

;; Data Maps
(define-map whitelisted-institutions principal bool)
(define-map kyc-status principal 
  {
    verified: bool,
    jurisdiction: (string-ascii 3),
    tier: uint
  }
)

(define-map option-positions uint
  {
    institution: principal,
    option-type: (string-ascii 4), ;; "CALL" or "PUT"
    strike-price: uint,
    expiry: uint,
    collateral: uint,
    size: uint,
    premium-paid: uint,
    active: bool
  }
)

(define-data-var next-position-id uint u1)

;; Position tracking
(define-map institution-positions principal (list 100 uint))

;; Read-only functions
(define-read-only (get-min-collateral-ratio)
  (ok (var-get min-collateral-ratio))
)

(define-read-only (get-platform-fee)
  (ok (var-get platform-fee-bps))
)

(define-read-only (is-whitelisted (institution principal))
  (default-to false (map-get? whitelisted-institutions institution))
)

(define-read-only (get-kyc-status (institution principal))
  (ok (map-get? kyc-status institution))
)

(define-read-only (get-position (position-id uint))
  (ok (map-get? option-positions position-id))
)

(define-read-only (get-institution-positions (institution principal))
  (ok (default-to (list) (map-get? institution-positions institution)))
)

;; Administrative functions
(define-public (add-to-whitelist (institution principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set whitelisted-institutions institution true))
  )
)

(define-public (remove-from-whitelist (institution principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set whitelisted-institutions institution false))
  )
)

(define-public (update-kyc (institution principal) (jurisdiction (string-ascii 3)) (tier uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set kyc-status institution {
      verified: true,
      jurisdiction: jurisdiction,
      tier: tier
    }))
  )
)

(define-public (set-min-collateral-ratio (new-ratio uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set min-collateral-ratio new-ratio))
  )
)

(define-public (set-platform-fee (new-fee-bps uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (var-set platform-fee-bps new-fee-bps))
  )
)

;; Core functions
(define-public (open-option-position 
    (option-type (string-ascii 4))
    (strike-price uint)
    (expiry uint)
    (size uint)
    (premium uint))
  (let
    (
      (position-id (var-get next-position-id))
      (required-collateral (* size (var-get min-collateral-ratio)))
      (kyc-data (unwrap! (map-get? kyc-status tx-sender) err-kyc-required))
    )
    ;; Verify institution is whitelisted
    (asserts! (is-whitelisted tx-sender) err-not-whitelisted)
    
    ;; Verify KYC
    (asserts! (get verified kyc-data) err-kyc-required)
    
    ;; Verify valid amounts
    (asserts! (> size u0) err-invalid-amount)
    (asserts! (>= premium required-collateral) err-insufficient-collateral)
    
    ;; Create position
    (map-set option-positions position-id {
      institution: tx-sender,
      option-type: option-type,
      strike-price: strike-price,
      expiry: expiry,
      collateral: premium,
      size: size,
      premium-paid: premium,
      active: true
    })
    
    ;; Update institution positions list
    (let
      (
        (current-positions (default-to (list) (map-get? institution-positions tx-sender)))
      )
      (map-set institution-positions tx-sender 
        (unwrap-panic (as-max-len? (append current-positions position-id) u100)))
    )
    
    ;; Increment position counter
    (var-set next-position-id (+ position-id u1))
    
    (ok position-id)
  )
)

(define-public (close-position (position-id uint))
  (let
    (
      (position (unwrap! (map-get? option-positions position-id) err-position-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get institution position)) err-not-authorized)
    
    ;; Verify position is active
    (asserts! (get active position) err-position-not-found)
    
    ;; Mark position as inactive
    (ok (map-set option-positions position-id 
      (merge position { active: false })))
  )
)

(define-public (add-collateral (position-id uint) (amount uint))
  (let
    (
      (position (unwrap! (map-get? option-positions position-id) err-position-not-found))
    )
    ;; Verify ownership
    (asserts! (is-eq tx-sender (get institution position)) err-not-authorized)
    
    ;; Verify position is active
    (asserts! (get active position) err-position-not-found)
    
    ;; Verify valid amount
    (asserts! (> amount u0) err-invalid-amount)
    
    ;; Update collateral
    (ok (map-set option-positions position-id 
      (merge position { collateral: (+ (get collateral position) amount) })))
  )
)

;; Helper function to calculate collateral health
(define-read-only (get-collateral-ratio (position-id uint))
  (match (map-get? option-positions position-id)
    position 
      (ok (/ (* (get collateral position) u100) (get size position)))
    err-position-not-found
  )
)

;; Initialize
(map-set whitelisted-institutions contract-owner true)
(map-set kyc-status contract-owner {
  verified: true,
  jurisdiction: "USA",
  tier: u1
})