;; Shortfall Payouts
;; Automated payout calculation when rainfall falls below percentile thresholds

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u300))
(define-constant ERR-INVALID-POLICY (err u301))
(define-constant ERR-POLICY-NOT-FOUND (err u302))
(define-constant ERR-POLICY-EXISTS (err u303))
(define-constant ERR-INSUFFICIENT-FUNDS (err u304))
(define-constant ERR-INVALID-AMOUNT (err u305))
(define-constant ERR-CLAIM-PROCESSED (err u306))
(define-constant ERR-NO-SHORTFALL (err u307))
(define-constant ERR-INVALID-DISTRICT (err u308))
(define-constant ERR-TRANSFER-FAILED (err u309))

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var policy-counter uint u0)
(define-data-var total-premiums-collected uint u0)
(define-data-var total-payouts-made uint u0)
(define-data-var fund-balance uint u0)

;; Data Maps
;; Store policy information
(define-map policies
    {policy-id: uint}
    {
        farmer: principal,
        district: (string-ascii 50),
        crop: (string-ascii 30),
        variety: (string-ascii 30),
        coverage-amount: uint,
        premium-paid: uint,
        start-day: uint,
        end-day: uint,
        year: uint,
        is-active: bool,
        created-at: uint
    }
)

;; Track farmer policies
(define-map farmer-policies
    {farmer: principal, index: uint}
    {policy-id: uint}
)

(define-map farmer-policy-count
    {farmer: principal}
    {count: uint}
)

;; Store claim records
(define-map claims
    {policy-id: uint}
    {
        rainfall-recorded: uint,
        threshold-value: uint,
        shortfall-percentage: uint,
        payout-amount: uint,
        claimed-at: uint,
        is-processed: bool
    }
)

;; Store payout calculations
(define-map payout-history
    {farmer: principal, claim-number: uint}
    {
        policy-id: uint,
        amount: uint,
        timestamp: uint,
        reason: (string-ascii 100)
    }
)

;; Premium rate configuration (per 1000 units of coverage)
(define-map premium-rates
    {district: (string-ascii 50), crop: (string-ascii 30)}
    {rate: uint}  ;; basis points (e.g., 500 = 5%)
)

;; Policy Management Functions

;; Purchase a new policy
(define-public (purchase-policy
    (district (string-ascii 50))
    (crop (string-ascii 30))
    (variety (string-ascii 30))
    (coverage-amount uint)
    (start-day uint)
    (end-day uint)
    (year uint)
)
    (let
        (
            (new-policy-id (+ (var-get policy-counter) u1))
            (premium (calculate-premium coverage-amount district crop))
        )
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (> coverage-amount u0) ERR-INVALID-AMOUNT)
        (asserts! (> end-day start-day) ERR-INVALID-POLICY)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        
        ;; Store policy
        (map-set policies
            {policy-id: new-policy-id}
            {
                farmer: tx-sender,
                district: district,
                crop: crop,
                variety: variety,
                coverage-amount: coverage-amount,
                premium-paid: premium,
                start-day: start-day,
                end-day: end-day,
                year: year,
                is-active: true,
                created-at: stacks-block-height
            }
        )
        
        ;; Update farmer policy tracking
        (let
            (
                (current-count (default-to u0 (get count (map-get? farmer-policy-count {farmer: tx-sender}))))
            )
            (map-set farmer-policies
                {farmer: tx-sender, index: current-count}
                {policy-id: new-policy-id}
            )
            (map-set farmer-policy-count
                {farmer: tx-sender}
                {count: (+ current-count u1)}
            )
        )
        
        ;; Update contract state
        (var-set policy-counter new-policy-id)
        (var-set total-premiums-collected (+ (var-get total-premiums-collected) premium))
        (var-set fund-balance (+ (var-get fund-balance) premium))
        
        (ok new-policy-id)
    )
)

;; Calculate premium based on coverage and rates
(define-private (calculate-premium
    (coverage uint)
    (district (string-ascii 50))
    (crop (string-ascii 30))
)
    (let
        (
            (rate (default-to u500 (get rate (map-get? premium-rates {district: district, crop: crop}))))
        )
        ;; Premium = (coverage * rate) / 10000
        (/ (* coverage rate) u10000)
    )
)

;; Set premium rate for district-crop combination (owner only)
(define-public (set-premium-rate
    (district (string-ascii 50))
    (crop (string-ascii 30))
    (rate uint)
)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set premium-rates
            {district: district, crop: crop}
            {rate: rate}
        )
        (ok true)
    )
)

;; Claim Processing Functions

;; Process claim based on rainfall shortfall
(define-public (process-claim
    (policy-id uint)
    (recorded-rainfall uint)
    (threshold uint)
)
    (let
        (
            (policy (unwrap! (map-get? policies {policy-id: policy-id}) ERR-POLICY-NOT-FOUND))
            (existing-claim (map-get? claims {policy-id: policy-id}))
        )
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active policy) ERR-INVALID-POLICY)
        (asserts! (is-none existing-claim) ERR-CLAIM-PROCESSED)
        
        ;; Check if there's a shortfall
        (if (< recorded-rainfall threshold)
            (let
                (
                    (shortfall-pct (calculate-shortfall-percentage recorded-rainfall threshold))
                    (payout (calculate-payout (get coverage-amount policy) shortfall-pct))
                )
                (asserts! (<= payout (var-get fund-balance)) ERR-INSUFFICIENT-FUNDS)
                
                ;; Record claim
                (map-set claims
                    {policy-id: policy-id}
                    {
                        rainfall-recorded: recorded-rainfall,
                        threshold-value: threshold,
                        shortfall-percentage: shortfall-pct,
                        payout-amount: payout,
                        claimed-at: stacks-block-height,
                        is-processed: true
                    }
                )
                
                ;; Update fund balance
                (var-set fund-balance (- (var-get fund-balance) payout))
                (var-set total-payouts-made (+ (var-get total-payouts-made) payout))
                
                ;; Mark policy as processed
                (map-set policies
                    {policy-id: policy-id}
                    (merge policy {is-active: false})
                )
                
                (ok payout)
            )
            ERR-NO-SHORTFALL
        )
    )
)

;; Calculate shortfall percentage
(define-private (calculate-shortfall-percentage
    (actual uint)
    (threshold uint)
)
    (if (is-eq threshold u0)
        u0
        ;; Returns percentage * 100 (e.g., 2500 = 25%)
        (/ (* (- threshold actual) u10000) threshold)
    )
)

;; Calculate payout based on coverage and shortfall
(define-private (calculate-payout
    (coverage uint)
    (shortfall-pct uint)
)
    ;; Payout scales with shortfall percentage
    ;; Max payout = coverage amount when shortfall >= 50%
    (if (>= shortfall-pct u5000)
        coverage
        (/ (* coverage shortfall-pct) u5000)
    )
)

;; Query Functions

;; Get policy details
(define-read-only (get-policy (policy-id uint))
    (map-get? policies {policy-id: policy-id})
)

;; Get claim details
(define-read-only (get-claim (policy-id uint))
    (map-get? claims {policy-id: policy-id})
)

;; Get farmer policy by index
(define-read-only (get-farmer-policy (farmer principal) (index uint))
    (map-get? farmer-policies {farmer: farmer, index: index})
)

;; Get farmer policy count
(define-read-only (get-farmer-policy-count (farmer principal))
    (ok (default-to u0 (get count (map-get? farmer-policy-count {farmer: farmer}))))
)

;; Get premium rate
(define-read-only (get-premium-rate (district (string-ascii 50)) (crop (string-ascii 30)))
    (map-get? premium-rates {district: district, crop: crop})
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    (ok {
        total-policies: (var-get policy-counter),
        total-premiums: (var-get total-premiums-collected),
        total-payouts: (var-get total-payouts-made),
        fund-balance: (var-get fund-balance),
        is-active: (var-get contract-active)
    })
)

;; Administrative Functions

;; Add funds to contract (for subsidies or reserves)
(define-public (add-funds (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (var-set fund-balance (+ (var-get fund-balance) amount))
        (ok true)
    )
)

;; Toggle contract status
(define-public (set-contract-status (active bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set contract-active active)
        (ok true)
    )
)

;; Emergency withdrawal (owner only)
(define-public (emergency-withdraw (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (<= amount (var-get fund-balance)) ERR-INSUFFICIENT-FUNDS)
        (var-set fund-balance (- (var-get fund-balance) amount))
        (ok true)
    )
)

