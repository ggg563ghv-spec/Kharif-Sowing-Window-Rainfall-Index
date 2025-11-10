;; Sowing Rain Oracle
;; Manages rainfall data collection for 7-15 day sowing windows and spell distribution

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-RAINFALL (err u101))
(define-constant ERR-INVALID-PERIOD (err u102))
(define-constant ERR-DATA-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-INVALID-DISTRICT (err u105))

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var data-providers-count uint u0)

;; Data Maps
;; Store authorized data providers
(define-map authorized-providers principal bool)

;; Store rainfall measurements: district -> period -> rainfall data
(define-map rainfall-records
    {
        district: (string-ascii 50),
        start-day: uint,
        end-day: uint,
        year: uint
    }
    {
        total-rainfall: uint,  ;; in millimeters
        spell-count: uint,     ;; number of rainfall spells
        max-continuous-days: uint,  ;; longest continuous rainfall period
        recorded-by: principal,
        timestamp: uint,
        is-verified: bool
    }
)

;; Store district rainfall history for percentile calculations
(define-map rainfall-history
    {
        district: (string-ascii 50),
        year: uint
    }
    {
        annual-rainfall: uint,
        sowing-period-rainfall: uint,
        data-quality-score: uint  ;; 1-100
    }
)

;; Store spell distribution data
(define-map spell-distribution
    {
        district: (string-ascii 50),
        period-start: uint,
        period-end: uint
    }
    {
        spell-1-to-3-days: uint,
        spell-4-to-7-days: uint,
        spell-8-plus-days: uint,
        dry-spell-days: uint
    }
)

;; Authorization Functions

;; Add authorized data provider
(define-public (add-data-provider (provider principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? authorized-providers provider)) ERR-ALREADY-EXISTS)
        (map-set authorized-providers provider true)
        (var-set data-providers-count (+ (var-get data-providers-count) u1))
        (ok true)
    )
)

;; Remove data provider authorization
(define-public (remove-data-provider (provider principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete authorized-providers provider)
        (ok true)
    )
)

;; Check if caller is authorized provider
(define-private (is-authorized-provider (caller principal))
    (default-to false (map-get? authorized-providers caller))
)

;; Rainfall Data Submission Functions

;; Submit rainfall data for a specific period
(define-public (submit-rainfall-data
    (district (string-ascii 50))
    (start-day uint)
    (end-day uint)
    (year uint)
    (total-rainfall uint)
    (spell-count uint)
    (max-continuous-days uint)
)
    (let
        (
            (record-key {district: district, start-day: start-day, end-day: end-day, year: year})
        )
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-provider tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> end-day start-day) ERR-INVALID-PERIOD)
        (asserts! (<= (- end-day start-day) u15) ERR-INVALID-PERIOD)
        (asserts! (>= (- end-day start-day) u7) ERR-INVALID-PERIOD)
        (asserts! (> total-rainfall u0) ERR-INVALID-RAINFALL)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        
        (map-set rainfall-records
            record-key
            {
                total-rainfall: total-rainfall,
                spell-count: spell-count,
                max-continuous-days: max-continuous-days,
                recorded-by: tx-sender,
                timestamp: stacks-block-height,
                is-verified: true
            }
        )
        (ok true)
    )
)

;; Submit spell distribution data
(define-public (submit-spell-distribution
    (district (string-ascii 50))
    (period-start uint)
    (period-end uint)
    (spell-1-to-3 uint)
    (spell-4-to-7 uint)
    (spell-8-plus uint)
    (dry-spell uint)
)
    (begin
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-provider tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> period-end period-start) ERR-INVALID-PERIOD)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        
        (map-set spell-distribution
            {district: district, period-start: period-start, period-end: period-end}
            {
                spell-1-to-3-days: spell-1-to-3,
                spell-4-to-7-days: spell-4-to-7,
                spell-8-plus-days: spell-8-plus,
                dry-spell-days: dry-spell
            }
        )
        (ok true)
    )
)

;; Submit historical rainfall data for a year
(define-public (submit-historical-data
    (district (string-ascii 50))
    (year uint)
    (annual-rainfall uint)
    (sowing-rainfall uint)
    (quality-score uint)
)
    (begin
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-provider tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> annual-rainfall u0) ERR-INVALID-RAINFALL)
        (asserts! (<= quality-score u100) ERR-INVALID-RAINFALL)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        
        (map-set rainfall-history
            {district: district, year: year}
            {
                annual-rainfall: annual-rainfall,
                sowing-period-rainfall: sowing-rainfall,
                data-quality-score: quality-score
            }
        )
        (ok true)
    )
)

;; Query Functions

;; Get rainfall data for a specific period
(define-read-only (get-rainfall-data
    (district (string-ascii 50))
    (start-day uint)
    (end-day uint)
    (year uint)
)
    (map-get? rainfall-records {district: district, start-day: start-day, end-day: end-day, year: year})
)

;; Get spell distribution for a period
(define-read-only (get-spell-distribution
    (district (string-ascii 50))
    (period-start uint)
    (period-end uint)
)
    (map-get? spell-distribution {district: district, period-start: period-start, period-end: period-end})
)

;; Get historical rainfall for a year
(define-read-only (get-historical-data
    (district (string-ascii 50))
    (year uint)
)
    (map-get? rainfall-history {district: district, year: year})
)

;; Check if provider is authorized
(define-read-only (is-provider-authorized (provider principal))
    (is-authorized-provider provider)
)

;; Get total number of authorized providers
(define-read-only (get-providers-count)
    (ok (var-get data-providers-count))
)

;; Check if contract is active
(define-read-only (is-contract-active)
    (ok (var-get contract-active))
)

;; Administrative Functions

;; Toggle contract active status
(define-public (set-contract-status (active bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set contract-active active)
        (ok true)
    )
)

;; Initialize contract owner as first data provider
(begin
    (map-set authorized-providers CONTRACT-OWNER true)
    (var-set data-providers-count u1)
)

