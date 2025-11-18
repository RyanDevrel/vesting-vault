;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-cliff-not-reached (err u103))
(define-constant err-no-tokens-available (err u104))
(define-constant err-invalid-parameters (err u105))
(define-constant err-unauthorized (err u106))

;; Data Variables
(define-data-var vault-nonce uint u0)

;; Data Maps
(define-map vesting-schedules
    uint
    {
        beneficiary: principal,
        total-amount: uint,
        released-amount: uint,
        start-block: uint,
        cliff-duration: uint,
        vesting-duration: uint,
        revocable: bool,
        revoked: bool
    }
)

(define-map beneficiary-vaults
    principal
    (list 50 uint)
)

;; Private Functions
(define-private (calculate-vested-amount (schedule-id uint))
    (let
        (
            (schedule (unwrap! (map-get? vesting-schedules schedule-id) u0))
            (current-block stacks-block-height)
            (start (get start-block schedule))
            (cliff (get cliff-duration schedule))
            (duration (get vesting-duration schedule))
            (total (get total-amount schedule))
        )
        (if (< current-block (+ start cliff))
            u0
            (if (>= current-block (+ start duration))
                total
                (let
                    (
                        (elapsed (- current-block start))
                        (vested (/ (* total elapsed) duration))
                    )
                    vested
                )
            )
        )
    )
)

;; Public Functions
(define-public (create-vesting-schedule
    (beneficiary principal)
    (total-amount uint)
    (cliff-duration uint)
    (vesting-duration uint)
    (revocable bool)
)
    (let
        (
            (schedule-id (var-get vault-nonce))
            (current-vaults (default-to (list) (map-get? beneficiary-vaults beneficiary)))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> total-amount u0) err-invalid-parameters)
        (asserts! (<= cliff-duration vesting-duration) err-invalid-parameters)
        (asserts! (> vesting-duration u0) err-invalid-parameters)
        
        (map-set vesting-schedules schedule-id
            {
                beneficiary: beneficiary,
                total-amount: total-amount,
                released-amount: u0,
                start-block: stacks-block-height,
                cliff-duration: cliff-duration,
                vesting-duration: vesting-duration,
                revocable: revocable,
                revoked: false
            }
        )
        
        (map-set beneficiary-vaults beneficiary (unwrap-panic (as-max-len? (append current-vaults schedule-id) u50)))
        (var-set vault-nonce (+ schedule-id u1))
        (ok schedule-id)
    )
)

(define-public (release-tokens (schedule-id uint))
    (let
        (
            (schedule (unwrap! (map-get? vesting-schedules schedule-id) err-not-found))
            (vested (calculate-vested-amount schedule-id))
            (releasable (- vested (get released-amount schedule)))
        )
        (asserts! (is-eq tx-sender (get beneficiary schedule)) err-unauthorized)
        (asserts! (not (get revoked schedule)) err-unauthorized)
        (asserts! (>= stacks-block-height (+ (get start-block schedule) (get cliff-duration schedule))) err-cliff-not-reached)
        (asserts! (> releasable u0) err-no-tokens-available)
        
        (map-set vesting-schedules schedule-id
            (merge schedule { released-amount: (+ (get released-amount schedule) releasable) })
        )
        
        (ok releasable)
    )
)

(define-public (revoke-schedule (schedule-id uint))
    (let
        (
            (schedule (unwrap! (map-get? vesting-schedules schedule-id) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (get revocable schedule) err-unauthorized)
        (asserts! (not (get revoked schedule)) err-already-exists)
        
        (map-set vesting-schedules schedule-id
            (merge schedule { revoked: true })
        )
        
        (ok true)
    )
)

;; Read-only Functions
(define-read-only (get-vesting-schedule (schedule-id uint))
    (map-get? vesting-schedules schedule-id)
)

(define-read-only (get-releasable-amount (schedule-id uint))
    (let
        (
            (schedule (unwrap! (map-get? vesting-schedules schedule-id) (err u0)))
            (vested (calculate-vested-amount schedule-id))
        )
        (ok (- vested (get released-amount schedule)))
    )
)

(define-read-only (get-beneficiary-vaults (beneficiary principal))
    (map-get? beneficiary-vaults beneficiary)
)
