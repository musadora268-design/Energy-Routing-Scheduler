;; chronotype-curator
;; Learns your peak hours from typing cadence and yawns
;; This contract analyzes behavioral patterns to determine user chronotype

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Chronotype categories
(define-constant chronotype-morning u1)
(define-constant chronotype-intermediate u2)
(define-constant chronotype-evening u3)

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var global-metrics-enabled bool true)

;; Data Maps
;; User profile storing chronotype and preferences
(define-map user-profiles
    principal
    {
        chronotype: uint,
        peak-start-hour: uint,
        peak-end-hour: uint,
        registered-at: uint,
        last-updated: uint,
        total-sessions: uint,
        active: bool
    }
)

;; Behavioral metrics tracking typing patterns
(define-map behavioral-metrics
    { user: principal, timestamp: uint }
    {
        typing-speed: uint,
        error-rate: uint,
        session-duration: uint,
        hour-of-day: uint,
        energy-score: uint
    }
)

;; Aggregated hourly performance data
(define-map hourly-performance
    { user: principal, hour: uint }
    {
        avg-typing-speed: uint,
        avg-energy-score: uint,
        session-count: uint,
        total-duration: uint,
        last-recorded: uint
    }
)

;; User permissions for data sharing
(define-map data-permissions
    { owner: principal, viewer: principal }
    { can-view: bool, granted-at: uint }
)

;; Read-only functions

;; Get user profile
(define-read-only (get-user-profile (user principal))
    (ok (map-get? user-profiles user))
)

;; Get chronotype classification
(define-read-only (get-chronotype (user principal))
    (match (map-get? user-profiles user)
        profile (ok (get chronotype profile))
        (err err-not-found)
    )
)

;; Get peak hours for a user
(define-read-only (get-peak-hours (user principal))
    (match (map-get? user-profiles user)
        profile (ok {
            start: (get peak-start-hour profile),
            end: (get peak-end-hour profile)
        })
        (err err-not-found)
    )
)

;; Get hourly performance for specific hour
(define-read-only (get-hourly-stats (user principal) (hour uint))
    (ok (map-get? hourly-performance { user: user, hour: hour }))
)

;; Check if viewer has permission to access user's data
(define-read-only (has-permission (owner principal) (viewer principal))
    (match (map-get? data-permissions { owner: owner, viewer: viewer })
        permission (ok (get can-view permission))
        (ok false)
    )
)

;; Get total registered users
(define-read-only (get-total-users)
    (ok (var-get total-users))
)

;; Public functions

;; Register a new user profile
(define-public (register-user)
    (begin
        (asserts! (is-none (map-get? user-profiles tx-sender)) err-already-exists)
        (map-set user-profiles
            tx-sender
            {
                chronotype: chronotype-intermediate,
                peak-start-hour: u9,
                peak-end-hour: u17,
                registered-at: burn-block-height,
                last-updated: burn-block-height,
                total-sessions: u0,
                active: true
            }
        )
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
    )
)

;; Log behavioral metrics for analysis
(define-public (log-metrics 
    (typing-speed uint) 
    (error-rate uint) 
    (session-duration uint)
    (hour-of-day uint)
    (energy-score uint))
    (begin
        ;; Validate inputs
        (asserts! (<= hour-of-day u23) err-invalid-input)
        (asserts! (<= error-rate u100) err-invalid-input)
        (asserts! (<= energy-score u100) err-invalid-input)
        (asserts! (is-some (map-get? user-profiles tx-sender)) err-not-found)
        
        ;; Store behavioral metrics
        (map-set behavioral-metrics
            { user: tx-sender, timestamp: burn-block-height }
            {
                typing-speed: typing-speed,
                error-rate: error-rate,
                session-duration: session-duration,
                hour-of-day: hour-of-day,
                energy-score: energy-score
            }
        )
        
        ;; Update hourly performance aggregation
        (match (map-get? hourly-performance { user: tx-sender, hour: hour-of-day })
            existing-stats
                (map-set hourly-performance
                    { user: tx-sender, hour: hour-of-day }
                    {
                        avg-typing-speed: (/ (+ (* (get avg-typing-speed existing-stats) (get session-count existing-stats)) typing-speed) 
                                             (+ (get session-count existing-stats) u1)),
                        avg-energy-score: (/ (+ (* (get avg-energy-score existing-stats) (get session-count existing-stats)) energy-score)
                                            (+ (get session-count existing-stats) u1)),
                        session-count: (+ (get session-count existing-stats) u1),
                        total-duration: (+ (get total-duration existing-stats) session-duration),
                        last-recorded: burn-block-height
                    }
                )
            ;; First entry for this hour
            (map-set hourly-performance
                { user: tx-sender, hour: hour-of-day }
                {
                    avg-typing-speed: typing-speed,
                    avg-energy-score: energy-score,
                    session-count: u1,
                    total-duration: session-duration,
                    last-recorded: burn-block-height
                }
            )
        )
        
        ;; Increment total sessions
        (begin
            (match (map-get? user-profiles tx-sender)
                profile
                    (map-set user-profiles
                        tx-sender
                        (merge profile {
                            total-sessions: (+ (get total-sessions profile) u1),
                            last-updated: burn-block-height
                        })
                    )
                true
            )
            (ok true)
        )
    )
)

;; Update chronotype classification
(define-public (update-chronotype (new-chronotype uint) (peak-start uint) (peak-end uint))
    (let
        (
            (user tx-sender)
        )
        (asserts! (or (is-eq new-chronotype chronotype-morning)
                     (or (is-eq new-chronotype chronotype-intermediate)
                         (is-eq new-chronotype chronotype-evening))) err-invalid-input)
        (asserts! (<= peak-start u23) err-invalid-input)
        (asserts! (<= peak-end u23) err-invalid-input)
        (asserts! (< peak-start peak-end) err-invalid-input)
        
        (match (map-get? user-profiles user)
            profile
                (begin
                    (map-set user-profiles
                        user
                        (merge profile {
                            chronotype: new-chronotype,
                            peak-start-hour: peak-start,
                            peak-end-hour: peak-end,
                            last-updated: burn-block-height
                        })
                    )
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

;; Grant data access permission to another user
(define-public (grant-permission (viewer principal))
    (let
        (
            (owner tx-sender)
        )
        (asserts! (is-some (map-get? user-profiles owner)) err-not-found)
        (map-set data-permissions
            { owner: owner, viewer: viewer }
            { can-view: true, granted-at: burn-block-height }
        )
        (ok true)
    )
)

;; Revoke data access permission
(define-public (revoke-permission (viewer principal))
    (let
        (
            (owner tx-sender)
        )
        (map-set data-permissions
            { owner: owner, viewer: viewer }
            { can-view: false, granted-at: burn-block-height }
        )
        (ok true)
    )
)

;; Deactivate user profile
(define-public (deactivate-profile)
    (let
        (
            (user tx-sender)
        )
        (match (map-get? user-profiles user)
            profile
                (begin
                    (map-set user-profiles
                        user
                        (merge profile { active: false })
                    )
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

;; Reactivate user profile
(define-public (reactivate-profile)
    (let
        (
            (user tx-sender)
        )
        (match (map-get? user-profiles user)
            profile
                (begin
                    (map-set user-profiles
                        user
                        (merge profile { active: true, last-updated: burn-block-height })
                    )
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

