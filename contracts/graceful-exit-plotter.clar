;; title: graceful-exit-plotter
;; version: 1.0.0
;; summary: Finds the nearest 'anyway, I should...' escape ramp
;; description: Smart contract for providing intelligent exit strategies from conversations

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))
(define-constant err-invalid-urgency (err u205))
(define-constant err-cooldown-active (err u206))

;; Exit urgency levels
(define-constant urgency-casual u0)
(define-constant urgency-moderate u1)
(define-constant urgency-high u2)
(define-constant urgency-emergency u3)

;; Exit context types
(define-constant context-general u0)
(define-constant context-work u1)
(define-constant context-social u2)
(define-constant context-family u3)

;; Data Variables
(define-data-var exit-phrase-counter uint u0)
(define-data-var total-exits-recorded uint u0)
(define-data-var total-exits-successful uint u0)
(define-data-var exit-cooldown-blocks uint u10)
(define-data-var emergency-exits-available uint u3)

;; Data Maps
;; Store exit phrase templates
(define-map exit-phrases
  { phrase-id: uint }
  {
    phrase-template: (string-ascii 200),
    urgency-level: uint,
    context-type: uint,
    success-rate: uint,
    usage-count: uint,
    created-by: principal,
    created-at: uint,
    is-active: bool
  }
)

;; Map context and urgency to recommended phrase IDs
(define-map context-urgency-phrases
  { context: uint, urgency: uint }
  { phrase-ids: (list 10 uint) }
)

;; Track user's exit history
(define-map user-exit-history
  { user: principal, exit-id: uint }
  {
    phrase-id: uint,
    executed-at: uint,
    success: bool,
    context: uint,
    urgency: uint,
    notes: (string-ascii 100)
  }
)

;; User exit counter for unique exit IDs per user
(define-map user-exit-counter
  { user: principal }
  { count: uint }
)

;; Track user's exit preferences and stats
(define-map user-exit-profile
  { user: principal }
  {
    total-exits: uint,
    successful-exits: uint,
    preferred-urgency: uint,
    last-exit-block: uint,
    emergency-exits-remaining: uint,
    favorite-phrase-id: uint
  }
)

;; Exit cooldown tracker
(define-map user-cooldowns
  { user: principal }
  {
    last-exit-block: uint,
    cooldown-active: bool
  }
)

;; Phrase ratings by users
(define-map phrase-ratings
  { phrase-id: uint, user: principal }
  {
    rating: uint,
    rated-at: uint
  }
)

;; Exit strategy recommendations
(define-map exit-strategies
  { strategy-id: uint }
  {
    strategy-name: (string-ascii 50),
    recommended-phrases: (list 5 uint),
    context-type: uint,
    description: (string-ascii 200)
  }
)

;; Public Functions

;; Register a new exit phrase
(define-public (register-exit-phrase 
    (phrase-template (string-ascii 200)) 
    (urgency-level uint) 
    (context-type uint))
  (let
    (
      (phrase-id (+ (var-get exit-phrase-counter) u1))
    )
    ;; Validate urgency and context
    (asserts! (<= urgency-level urgency-emergency) err-invalid-urgency)
    (asserts! (<= context-type context-family) err-invalid-input)
    
    ;; Store exit phrase
    (map-set exit-phrases
      { phrase-id: phrase-id }
      {
        phrase-template: phrase-template,
        urgency-level: urgency-level,
        context-type: context-type,
        success-rate: u50,
        usage-count: u0,
        created-by: tx-sender,
        created-at: stacks-block-height,
        is-active: true
      }
    )
    
    ;; Update counter
    (var-set exit-phrase-counter phrase-id)
    
    (ok phrase-id)
  )
)

;; Record an exit execution
(define-public (record-exit 
    (phrase-id uint) 
    (success bool) 
    (context uint) 
    (urgency uint)
    (notes (string-ascii 100)))
  (let
    (
      (phrase-data (unwrap! (map-get? exit-phrases { phrase-id: phrase-id }) err-not-found))
      (user-counter (default-to { count: u0 } (map-get? user-exit-counter { user: tx-sender })))
      (exit-id (+ (get count user-counter) u1))
      (user-profile (default-to 
        { 
          total-exits: u0, 
          successful-exits: u0, 
          preferred-urgency: urgency-moderate,
          last-exit-block: u0,
          emergency-exits-remaining: u3,
          favorite-phrase-id: u0
        } 
        (map-get? user-exit-profile { user: tx-sender })))
      (cooldown-data (map-get? user-cooldowns { user: tx-sender }))
    )
    ;; Check cooldown for non-emergency exits
    (if (and (< urgency urgency-emergency) (is-some cooldown-data))
      (asserts! 
        (>= (- stacks-block-height (get last-exit-block (unwrap-panic cooldown-data))) 
            (var-get exit-cooldown-blocks))
        err-cooldown-active)
      true
    )
    
    ;; Record exit in history
    (map-set user-exit-history
      { user: tx-sender, exit-id: exit-id }
      {
        phrase-id: phrase-id,
        executed-at: stacks-block-height,
        success: success,
        context: context,
        urgency: urgency,
        notes: notes
      }
    )
    
    ;; Update user counter
    (map-set user-exit-counter
      { user: tx-sender }
      { count: exit-id }
    )
    
    ;; Update user profile
    (map-set user-exit-profile
      { user: tx-sender }
      (merge user-profile {
        total-exits: (+ (get total-exits user-profile) u1),
        successful-exits: (if success (+ (get successful-exits user-profile) u1) (get successful-exits user-profile)),
        last-exit-block: stacks-block-height
      })
    )
    
    ;; Update cooldown
    (map-set user-cooldowns
      { user: tx-sender }
      {
        last-exit-block: stacks-block-height,
        cooldown-active: true
      }
    )
    
    ;; Update phrase statistics
    (map-set exit-phrases
      { phrase-id: phrase-id }
      (merge phrase-data {
        usage-count: (+ (get usage-count phrase-data) u1),
        success-rate: (if success 
          (/ (+ (* (get success-rate phrase-data) (get usage-count phrase-data)) u100) (+ (get usage-count phrase-data) u1))
          (/ (* (get success-rate phrase-data) (get usage-count phrase-data)) (+ (get usage-count phrase-data) u1))
        )
      })
    )
    
    ;; Update global stats
    (var-set total-exits-recorded (+ (var-get total-exits-recorded) u1))
    (if success
      (var-set total-exits-successful (+ (var-get total-exits-successful) u1))
      true
    )
    
    (ok exit-id)
  )
)

;; Rate an exit phrase
(define-public (rate-exit-phrase (phrase-id uint) (rating uint))
  (let
    (
      (phrase-data (unwrap! (map-get? exit-phrases { phrase-id: phrase-id }) err-not-found))
    )
    ;; Validate rating (0-100)
    (asserts! (<= rating u100) err-invalid-input)
    
    ;; Store rating
    (map-set phrase-ratings
      { phrase-id: phrase-id, user: tx-sender }
      {
        rating: rating,
        rated-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Set user's preferred urgency level
(define-public (set-preferred-urgency (urgency uint))
  (let
    (
      (user-profile (default-to 
        { 
          total-exits: u0, 
          successful-exits: u0, 
          preferred-urgency: urgency-moderate,
          last-exit-block: u0,
          emergency-exits-remaining: u3,
          favorite-phrase-id: u0
        } 
        (map-get? user-exit-profile { user: tx-sender })))
    )
    ;; Validate urgency
    (asserts! (<= urgency urgency-emergency) err-invalid-urgency)
    
    ;; Update profile
    (map-set user-exit-profile
      { user: tx-sender }
      (merge user-profile { preferred-urgency: urgency })
    )
    
    (ok true)
  )
)

;; Use emergency exit (limited uses)
(define-public (use-emergency-exit (phrase-id uint) (notes (string-ascii 100)))
  (let
    (
      (user-profile (default-to 
        { 
          total-exits: u0, 
          successful-exits: u0, 
          preferred-urgency: urgency-moderate,
          last-exit-block: u0,
          emergency-exits-remaining: u3,
          favorite-phrase-id: u0
        } 
        (map-get? user-exit-profile { user: tx-sender })))
    )
    ;; Check if emergency exits available
    (asserts! (> (get emergency-exits-remaining user-profile) u0) err-unauthorized)
    
    ;; Update profile - deduct emergency exit
    (map-set user-exit-profile
      { user: tx-sender }
      (merge user-profile {
        emergency-exits-remaining: (- (get emergency-exits-remaining user-profile) u1)
      })
    )
    
    ;; Record the exit with emergency urgency
    (try! (record-exit phrase-id true context-general urgency-emergency notes))
    
    (ok true)
  )
)

;; Deactivate an exit phrase (owner only)
(define-public (deactivate-phrase (phrase-id uint))
  (let
    (
      (phrase-data (unwrap! (map-get? exit-phrases { phrase-id: phrase-id }) err-not-found))
    )
    ;; Only owner can deactivate
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Deactivate phrase
    (map-set exit-phrases
      { phrase-id: phrase-id }
      (merge phrase-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Update exit cooldown period (owner only)
(define-public (set-cooldown-blocks (blocks uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set exit-cooldown-blocks blocks)
    (ok true)
  )
)

;; Read-Only Functions

;; Get exit phrase by ID
(define-read-only (get-exit-phrase (phrase-id uint))
  (ok (map-get? exit-phrases { phrase-id: phrase-id }))
)

;; Get recommended exit phrase based on context and urgency
(define-read-only (get-recommended-phrase (context uint) (urgency uint))
  (let
    (
      (recommendations (map-get? context-urgency-phrases { context: context, urgency: urgency }))
    )
    (ok recommendations)
  )
)

;; Get user's exit profile
(define-read-only (get-user-profile (user principal))
  (ok (map-get? user-exit-profile { user: user }))
)

;; Get user's exit history entry
(define-read-only (get-exit-history (user principal) (exit-id uint))
  (ok (map-get? user-exit-history { user: user, exit-id: exit-id }))
)

;; Get phrase rating by user
(define-read-only (get-phrase-rating (phrase-id uint) (user principal))
  (ok (map-get? phrase-ratings { phrase-id: phrase-id, user: user }))
)

;; Check if user is in cooldown
(define-read-only (is-user-in-cooldown (user principal))
  (let
    (
      (cooldown-data (map-get? user-cooldowns { user: user }))
    )
    (if (is-some cooldown-data)
      (ok (< (- stacks-block-height (get last-exit-block (unwrap-panic cooldown-data))) (var-get exit-cooldown-blocks)))
      (ok false)
    )
  )
)

;; Get total exits recorded
(define-read-only (get-total-exits)
  (ok (var-get total-exits-recorded))
)

;; Get total successful exits
(define-read-only (get-successful-exits)
  (ok (var-get total-exits-successful))
)

;; Calculate user's success rate
(define-read-only (get-user-success-rate (user principal))
  (let
    (
      (profile (map-get? user-exit-profile { user: user }))
    )
    (if (is-some profile)
      (let
        (
          (total (get total-exits (unwrap-panic profile)))
          (successful (get successful-exits (unwrap-panic profile)))
        )
        (if (> total u0)
          (ok (/ (* successful u100) total))
          (ok u0)
        )
      )
      (ok u0)
    )
  )
)

;; Get current cooldown period
(define-read-only (get-cooldown-blocks)
  (ok (var-get exit-cooldown-blocks))
)

;; Get total registered phrases
(define-read-only (get-total-phrases)
  (ok (var-get exit-phrase-counter))
)

