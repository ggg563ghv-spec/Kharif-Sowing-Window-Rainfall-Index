;; Crop Calendar Oracle
;; Manages district-level sowing windows by crop and variety

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-INVALID-INPUT (err u201))
(define-constant ERR-NOT-FOUND (err u202))
(define-constant ERR-ALREADY-EXISTS (err u203))
(define-constant ERR-INVALID-DATES (err u204))
(define-constant ERR-INVALID-DISTRICT (err u205))
(define-constant ERR-INVALID-CROP (err u206))

;; Data Variables
(define-data-var contract-active bool true)
(define-data-var authorized-officials-count uint u0)
(define-data-var total-crop-entries uint u0)

;; Data Maps
;; Store authorized agricultural officials
(define-map authorized-officials principal bool)

;; Store sowing window information by district, crop, and variety
(define-map sowing-windows
    {
        district: (string-ascii 50),
        crop: (string-ascii 30),
        variety: (string-ascii 30)
    }
    {
        window-start-day: uint,  ;; day of year (1-365)
        window-end-day: uint,    ;; day of year (1-365)
        optimal-start: uint,
        optimal-end: uint,
        min-rainfall-required: uint,  ;; in millimeters
        critical-period-days: uint,
        last-updated: uint,
        updated-by: principal
    }
)

;; Store rainfall thresholds for different percentiles
(define-map rainfall-thresholds
    {
        district: (string-ascii 50),
        crop: (string-ascii 30)
    }
    {
        percentile-10: uint,  ;; 10th percentile rainfall
        percentile-25: uint,  ;; 25th percentile rainfall
        percentile-50: uint,  ;; median rainfall
        normal-rainfall: uint,
        excess-threshold: uint
    }
)

;; Store crop characteristics
(define-map crop-characteristics
    {
        crop: (string-ascii 30),
        variety: (string-ascii 30)
    }
    {
        growth-duration: uint,  ;; in days
        water-requirement: uint,  ;; in mm
        drought-tolerance: uint,  ;; 1-10 scale
        season-type: (string-ascii 20),  ;; Kharif, Rabi, Zaid
        is-active: bool
    }
)

;; Store district climate zones
(define-map district-climate
    {
        district: (string-ascii 50)
    }
    {
        zone: (string-ascii 30),
        avg-annual-rainfall: uint,
        monsoon-months: uint,
        risk-category: (string-ascii 20)
    }
)

;; Authorization Functions

;; Add authorized agricultural official
(define-public (add-official (official principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? authorized-officials official)) ERR-ALREADY-EXISTS)
        (map-set authorized-officials official true)
        (var-set authorized-officials-count (+ (var-get authorized-officials-count) u1))
        (ok true)
    )
)

;; Remove official authorization
(define-public (remove-official (official principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-delete authorized-officials official)
        (ok true)
    )
)

;; Check if caller is authorized official
(define-private (is-authorized-official (caller principal))
    (default-to false (map-get? authorized-officials caller))
)

;; Sowing Window Management Functions

;; Set or update sowing window for a crop
(define-public (set-sowing-window
    (district (string-ascii 50))
    (crop (string-ascii 30))
    (variety (string-ascii 30))
    (window-start uint)
    (window-end uint)
    (optimal-start uint)
    (optimal-end uint)
    (min-rainfall uint)
    (critical-days uint)
)
    (begin
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-official tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        (asserts! (> (len crop) u0) ERR-INVALID-CROP)
        (asserts! (> window-end window-start) ERR-INVALID-DATES)
        (asserts! (> optimal-end optimal-start) ERR-INVALID-DATES)
        (asserts! (<= window-start u365) ERR-INVALID-DATES)
        (asserts! (<= window-end u365) ERR-INVALID-DATES)
        
        (map-set sowing-windows
            {district: district, crop: crop, variety: variety}
            {
                window-start-day: window-start,
                window-end-day: window-end,
                optimal-start: optimal-start,
                optimal-end: optimal-end,
                min-rainfall-required: min-rainfall,
                critical-period-days: critical-days,
                last-updated: stacks-block-height,
                updated-by: tx-sender
            }
        )
        (var-set total-crop-entries (+ (var-get total-crop-entries) u1))
        (ok true)
    )
)

;; Set rainfall thresholds for a district-crop combination
(define-public (set-rainfall-thresholds
    (district (string-ascii 50))
    (crop (string-ascii 30))
    (p10 uint)
    (p25 uint)
    (p50 uint)
    (normal uint)
    (excess uint)
)
    (begin
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-official tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        (asserts! (> (len crop) u0) ERR-INVALID-CROP)
        (asserts! (< p10 p25) ERR-INVALID-INPUT)
        (asserts! (< p25 p50) ERR-INVALID-INPUT)
        (asserts! (< p50 normal) ERR-INVALID-INPUT)
        
        (map-set rainfall-thresholds
            {district: district, crop: crop}
            {
                percentile-10: p10,
                percentile-25: p25,
                percentile-50: p50,
                normal-rainfall: normal,
                excess-threshold: excess
            }
        )
        (ok true)
    )
)

;; Register crop characteristics
(define-public (register-crop
    (crop (string-ascii 30))
    (variety (string-ascii 30))
    (duration uint)
    (water-req uint)
    (drought-tol uint)
    (season (string-ascii 20))
)
    (begin
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-official tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> (len crop) u0) ERR-INVALID-CROP)
        (asserts! (<= drought-tol u10) ERR-INVALID-INPUT)
        
        (map-set crop-characteristics
            {crop: crop, variety: variety}
            {
                growth-duration: duration,
                water-requirement: water-req,
                drought-tolerance: drought-tol,
                season-type: season,
                is-active: true
            }
        )
        (ok true)
    )
)

;; Set district climate information
(define-public (set-district-climate
    (district (string-ascii 50))
    (zone (string-ascii 30))
    (avg-rainfall uint)
    (monsoon-months uint)
    (risk (string-ascii 20))
)
    (begin
        (asserts! (var-get contract-active) ERR-NOT-AUTHORIZED)
        (asserts! (is-authorized-official tx-sender) ERR-NOT-AUTHORIZED)
        (asserts! (> (len district) u0) ERR-INVALID-DISTRICT)
        (asserts! (<= monsoon-months u12) ERR-INVALID-INPUT)
        
        (map-set district-climate
            {district: district}
            {
                zone: zone,
                avg-annual-rainfall: avg-rainfall,
                monsoon-months: monsoon-months,
                risk-category: risk
            }
        )
        (ok true)
    )
)

;; Query Functions

;; Get sowing window for a specific crop
(define-read-only (get-sowing-window
    (district (string-ascii 50))
    (crop (string-ascii 30))
    (variety (string-ascii 30))
)
    (map-get? sowing-windows {district: district, crop: crop, variety: variety})
)

;; Get rainfall thresholds
(define-read-only (get-thresholds
    (district (string-ascii 50))
    (crop (string-ascii 30))
)
    (map-get? rainfall-thresholds {district: district, crop: crop})
)

;; Get crop characteristics
(define-read-only (get-crop-info
    (crop (string-ascii 30))
    (variety (string-ascii 30))
)
    (map-get? crop-characteristics {crop: crop, variety: variety})
)

;; Get district climate information
(define-read-only (get-district-climate (district (string-ascii 50)))
    (map-get? district-climate {district: district})
)

;; Check if official is authorized
(define-read-only (is-official-authorized (official principal))
    (is-authorized-official official)
)

;; Get total crop entries
(define-read-only (get-total-entries)
    (ok (var-get total-crop-entries))
)

;; Get officials count
(define-read-only (get-officials-count)
    (ok (var-get authorized-officials-count))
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

;; Initialize contract owner as first official
(begin
    (map-set authorized-officials CONTRACT-OWNER true)
    (var-set authorized-officials-count u1)
)

