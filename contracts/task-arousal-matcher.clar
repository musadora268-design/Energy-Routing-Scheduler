;; task-arousal-matcher
;; Pairs low-energy chores with ambient beats, not algorithms
;; This contract intelligently matches tasks with appropriate energy levels

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-task-completed (err u205))

;; Task priority levels
(define-constant priority-low u1)
(define-constant priority-medium u2)
(define-constant priority-high u3)
(define-constant priority-critical u4)

;; Task energy requirement levels
(define-constant energy-low u1)
(define-constant energy-medium u2)
(define-constant energy-high u3)

;; Task status
(define-constant status-pending u1)
(define-constant status-scheduled u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Data Variables
(define-data-var total-tasks uint u0)
(define-data-var total-matches uint u0)
(define-data-var matching-algorithm-version uint u1)

;; Data Maps

;; Task definitions with energy requirements
(define-map tasks
    { task-id: uint }
    {
        owner: principal,
        title: (string-ascii 100),
        description: (string-ascii 500),
        energy-required: uint,
        priority: uint,
        estimated-duration: uint,
        cognitive-load: uint,
        status: uint,
        created-at: uint,
        scheduled-hour: (optional uint),
        completed-at: (optional uint)
    }
)

;; Task schedules matching tasks to optimal hours
(define-map task-schedules
    { user: principal, hour: uint }
    {
        task-ids: (list 20 uint),
        total-duration: uint,
        total-cognitive-load: uint,
        last-updated: uint
    }
)

;; User task preferences and patterns
(define-map user-task-preferences
    principal
    {
        preferred-task-duration: uint,
        max-daily-tasks: uint,
        break-frequency: uint,
        focus-mode-enabled: bool,
        registered-at: uint,
        total-tasks-created: uint,
        total-tasks-completed: uint
    }
)

;; Energy-hour mappings for optimal scheduling
(define-map user-energy-map
    { user: principal, hour: uint }
    {
        energy-level: uint,
        focus-capacity: uint,
        recommended-task-types: (list 5 uint),
        last-updated: uint
    }
)

;; Task completion feedback for learning
(define-map task-feedback
    { task-id: uint }
    {
        actual-duration: uint,
        actual-energy-used: uint,
        difficulty-rating: uint,
        satisfaction-score: uint,
        would-reschedule: bool,
        feedback-timestamp: uint
    }
)

;; Read-only functions

;; Get task details
(define-read-only (get-task (task-id uint))
    (ok (map-get? tasks { task-id: task-id }))
)

;; Get user task preferences
(define-read-only (get-user-preferences (user principal))
    (ok (map-get? user-task-preferences user))
)

;; Get scheduled tasks for a specific hour
(define-read-only (get-hourly-schedule (user principal) (hour uint))
    (ok (map-get? task-schedules { user: user, hour: hour }))
)

;; Get energy mapping for a user at specific hour
(define-read-only (get-energy-mapping (user principal) (hour uint))
    (ok (map-get? user-energy-map { user: user, hour: hour }))
)

;; Get task feedback
(define-read-only (get-task-feedback (task-id uint))
    (ok (map-get? task-feedback { task-id: task-id }))
)

;; Get total tasks in system
(define-read-only (get-total-tasks)
    (ok (var-get total-tasks))
)

;; Get total successful matches
(define-read-only (get-total-matches)
    (ok (var-get total-matches))
)

;; Check if task belongs to user
(define-read-only (is-task-owner (task-id uint) (user principal))
    (match (map-get? tasks { task-id: task-id })
        task (ok (is-eq (get owner task) user))
        (err err-not-found)
    )
)

;; Public functions

;; Initialize user task preferences
(define-public (initialize-preferences 
    (preferred-duration uint)
    (max-tasks uint)
    (break-freq uint))
    (begin
        (asserts! (is-none (map-get? user-task-preferences tx-sender)) err-already-exists)
        (asserts! (> preferred-duration u0) err-invalid-input)
        (asserts! (> max-tasks u0) err-invalid-input)
        
        (map-set user-task-preferences
            tx-sender
            {
                preferred-task-duration: preferred-duration,
                max-daily-tasks: max-tasks,
                break-frequency: break-freq,
                focus-mode-enabled: false,
                registered-at: burn-block-height,
                total-tasks-created: u0,
                total-tasks-completed: u0
            }
        )
        (ok true)
    )
)

;; Create a new task
(define-public (create-task
    (title (string-ascii 100))
    (description (string-ascii 500))
    (energy-required uint)
    (priority uint)
    (estimated-duration uint)
    (cognitive-load uint))
    (let
        (
            (task-id (+ (var-get total-tasks) u1))
            (user tx-sender)
        )
        ;; Validate inputs
        (asserts! (and (>= energy-required energy-low) (<= energy-required energy-high)) err-invalid-input)
        (asserts! (and (>= priority priority-low) (<= priority priority-critical)) err-invalid-input)
        (asserts! (> estimated-duration u0) err-invalid-input)
        (asserts! (<= cognitive-load u100) err-invalid-input)
        
        ;; Create task
        (map-set tasks
            { task-id: task-id }
            {
                owner: user,
                title: title,
                description: description,
                energy-required: energy-required,
                priority: priority,
                estimated-duration: estimated-duration,
                cognitive-load: cognitive-load,
                status: status-pending,
                created-at: burn-block-height,
                scheduled-hour: none,
                completed-at: none
            }
        )
        
        ;; Update counters
        (var-set total-tasks task-id)
        
        ;; Update user preferences
        (begin
            (match (map-get? user-task-preferences user)
                prefs
                    (map-set user-task-preferences
                        user
                        (merge prefs {
                            total-tasks-created: (+ (get total-tasks-created prefs) u1)
                        })
                    )
                true
            )
        )
        
        (ok task-id)
    )
)

;; Schedule task to optimal hour
(define-public (schedule-task (task-id uint) (hour uint))
    (let
        (
            (user tx-sender)
        )
        ;; Validate hour
        (asserts! (<= hour u23) err-invalid-input)
        
        ;; Get task and verify ownership
        (match (map-get? tasks { task-id: task-id })
            task
                (begin
                    (asserts! (is-eq (get owner task) user) err-unauthorized)
                    (asserts! (is-eq (get status task) status-pending) err-invalid-input)
                    
                    ;; Update task with scheduled hour
                    (map-set tasks
                        { task-id: task-id }
                        (merge task {
                            scheduled-hour: (some hour),
                            status: status-scheduled
                        })
                    )
                    
                    ;; Add to hourly schedule
                    (begin
                        (match (map-get? task-schedules { user: user, hour: hour })
                            existing-schedule
                                (map-set task-schedules
                                    { user: user, hour: hour }
                                    {
                                        task-ids: (default-to (get task-ids existing-schedule) 
                                            (as-max-len? (append (get task-ids existing-schedule) task-id) u20)),
                                        total-duration: (+ (get total-duration existing-schedule) 
                                            (get estimated-duration task)),
                                        total-cognitive-load: (+ (get total-cognitive-load existing-schedule) 
                                            (get cognitive-load task)),
                                        last-updated: burn-block-height
                                    }
                                )
                            ;; Create new schedule entry
                            (map-set task-schedules
                                { user: user, hour: hour }
                                {
                                    task-ids: (list task-id),
                                    total-duration: (get estimated-duration task),
                                    total-cognitive-load: (get cognitive-load task),
                                    last-updated: burn-block-height
                                }
                            )
                        )
                    )
                    
                    (var-set total-matches (+ (var-get total-matches) u1))
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

;; Complete a task
(define-public (complete-task (task-id uint))
    (let
        (
            (user tx-sender)
        )
        (match (map-get? tasks { task-id: task-id })
            task
                (begin
                    (asserts! (is-eq (get owner task) user) err-unauthorized)
                    (asserts! (not (is-eq (get status task) status-completed)) err-task-completed)
                    
                    ;; Mark as completed
                    (map-set tasks
                        { task-id: task-id }
                        (merge task {
                            status: status-completed,
                            completed-at: (some burn-block-height)
                        })
                    )
                    
                    ;; Update user stats
                    (begin
                        (match (map-get? user-task-preferences user)
                            prefs
                                (map-set user-task-preferences
                                    user
                                    (merge prefs {
                                        total-tasks-completed: (+ (get total-tasks-completed prefs) u1)
                                    })
                                )
                            true
                        )
                    )
                    
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

;; Submit task feedback for learning
(define-public (submit-feedback
    (task-id uint)
    (actual-duration uint)
    (actual-energy uint)
    (difficulty uint)
    (satisfaction uint)
    (would-reschedule bool))
    (let
        (
            (user tx-sender)
        )
        ;; Validate inputs
        (asserts! (<= difficulty u10) err-invalid-input)
        (asserts! (<= satisfaction u10) err-invalid-input)
        (asserts! (<= actual-energy u100) err-invalid-input)
        
        ;; Verify task ownership
        (match (map-get? tasks { task-id: task-id })
            task
                (begin
                    (asserts! (is-eq (get owner task) user) err-unauthorized)
                    
                    (map-set task-feedback
                        { task-id: task-id }
                        {
                            actual-duration: actual-duration,
                            actual-energy-used: actual-energy,
                            difficulty-rating: difficulty,
                            satisfaction-score: satisfaction,
                            would-reschedule: would-reschedule,
                            feedback-timestamp: burn-block-height
                        }
                    )
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

;; Update energy mapping for a specific hour
(define-public (update-energy-map
    (hour uint)
    (energy-level uint)
    (focus-capacity uint)
    (recommended-types (list 5 uint)))
    (let
        (
            (user tx-sender)
        )
        (asserts! (<= hour u23) err-invalid-input)
        (asserts! (and (>= energy-level energy-low) (<= energy-level energy-high)) err-invalid-input)
        (asserts! (<= focus-capacity u100) err-invalid-input)
        
        (map-set user-energy-map
            { user: user, hour: hour }
            {
                energy-level: energy-level,
                focus-capacity: focus-capacity,
                recommended-task-types: recommended-types,
                last-updated: burn-block-height
            }
        )
        (ok true)
    )
)

;; Cancel a task
(define-public (cancel-task (task-id uint))
    (let
        (
            (user tx-sender)
        )
        (match (map-get? tasks { task-id: task-id })
            task
                (begin
                    (asserts! (is-eq (get owner task) user) err-unauthorized)
                    (asserts! (not (is-eq (get status task) status-completed)) err-task-completed)
                    
                    (map-set tasks
                        { task-id: task-id }
                        (merge task { status: status-cancelled })
                    )
                    (ok true)
                )
            (err err-not-found)
        )
    )
)

;; Toggle focus mode
(define-public (toggle-focus-mode)
    (let
        (
            (user tx-sender)
        )
        (match (map-get? user-task-preferences user)
            prefs
                (begin
                    (map-set user-task-preferences
                        user
                        (merge prefs {
                            focus-mode-enabled: (not (get focus-mode-enabled prefs))
                        })
                    )
                    (ok (not (get focus-mode-enabled prefs)))
                )
            (err err-not-found)
        )
    )
)
