;; title: topic-safezone-navigator
;; version: 1.0.0
;; summary: Keeps conversation away from sports teams you don't follow
;; description: Smart contract for managing safe conversation topics and filtering awkward subjects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-topic-locked (err u105))
(define-constant err-invalid-risk-level (err u106))

;; Risk level constants
(define-constant risk-safe u0)
(define-constant risk-low u1)
(define-constant risk-medium u2)
(define-constant risk-high u3)
(define-constant risk-critical u4)

;; Data Variables
(define-data-var topic-counter uint u0)
(define-data-var global-safezone-enabled bool true)
(define-data-var default-risk-threshold uint u2)
(define-data-var total-topics-registered uint u0)
(define-data-var total-topics-flagged uint u0)

;; Data Maps
;; Store topic information with risk assessment
(define-map topics
  { topic-id: uint }
  {
    topic-name: (string-ascii 100),
    risk-level: uint,
    is-safe: bool,
    registered-by: principal,
    registered-at: uint,
    flag-count: uint,
    is-locked: bool
  }
)

;; Map topic names to IDs for quick lookup
(define-map topic-name-to-id
  { topic-name: (string-ascii 100) }
  { topic-id: uint }
)

;; Store user preferences for topic safety
(define-map user-topic-preferences
  { user: principal, topic-id: uint }
  {
    is-safe-for-user: bool,
    custom-risk-level: uint,
    last-updated: uint
  }
)

;; Track user's safe zone configuration
(define-map user-safezone-config
  { user: principal }
  {
    enabled: bool,
    risk-threshold: uint,
    topics-avoided: uint,
    last-config-update: uint
  }
)

;; Store topic categories
(define-map topic-categories
  { category-name: (string-ascii 50) }
  {
    category-id: uint,
    default-risk: uint,
    topic-count: uint
  }
)

;; Map topics to categories
(define-map topic-to-category
  { topic-id: uint }
  { category-name: (string-ascii 50) }
)

;; Track topic flags from users
(define-map topic-flags
  { topic-id: uint, flagger: principal }
  {
    flagged-at: uint,
    reason: (string-ascii 200)
  }
)

;; Public Functions

;; Register a new topic with risk assessment
(define-public (register-topic (topic-name (string-ascii 100)) (risk-level uint))
  (let
    (
      (topic-id (+ (var-get topic-counter) u1))
      (current-block stacks-block-height)
    )
    ;; Validate risk level
    (asserts! (<= risk-level risk-critical) err-invalid-risk-level)
    ;; Check topic doesn't already exist
    (asserts! (is-none (map-get? topic-name-to-id { topic-name: topic-name })) err-already-exists)
    
    ;; Store topic information
    (map-set topics
      { topic-id: topic-id }
      {
        topic-name: topic-name,
        risk-level: risk-level,
        is-safe: (<= risk-level (var-get default-risk-threshold)),
        registered-by: tx-sender,
        registered-at: current-block,
        flag-count: u0,
        is-locked: false
      }
    )
    
    ;; Map topic name to ID
    (map-set topic-name-to-id
      { topic-name: topic-name }
      { topic-id: topic-id }
    )
    
    ;; Update counters
    (var-set topic-counter topic-id)
    (var-set total-topics-registered (+ (var-get total-topics-registered) u1))
    
    (ok topic-id)
  )
)

;; Set user's preference for a specific topic
(define-public (set-user-topic-preference (topic-id uint) (is-safe-for-user bool) (custom-risk-level uint))
  (let
    (
      (topic-data (unwrap! (map-get? topics { topic-id: topic-id }) err-not-found))
    )
    ;; Validate risk level
    (asserts! (<= custom-risk-level risk-critical) err-invalid-risk-level)
    
    ;; Store user preference
    (map-set user-topic-preferences
      { user: tx-sender, topic-id: topic-id }
      {
        is-safe-for-user: is-safe-for-user,
        custom-risk-level: custom-risk-level,
        last-updated: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Configure user's safe zone settings
(define-public (configure-safezone (enabled bool) (risk-threshold uint))
  (begin
    ;; Validate risk threshold
    (asserts! (<= risk-threshold risk-critical) err-invalid-risk-level)
    
    ;; Update user configuration
    (map-set user-safezone-config
      { user: tx-sender }
      {
        enabled: enabled,
        risk-threshold: risk-threshold,
        topics-avoided: u0,
        last-config-update: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Flag a topic as uncomfortable
(define-public (flag-topic (topic-id uint) (reason (string-ascii 200)))
  (let
    (
      (topic-data (unwrap! (map-get? topics { topic-id: topic-id }) err-not-found))
      (current-flags (get flag-count topic-data))
    )
    ;; Check if topic is locked
    (asserts! (not (get is-locked topic-data)) err-topic-locked)
    
    ;; Record the flag
    (map-set topic-flags
      { topic-id: topic-id, flagger: tx-sender }
      {
        flagged-at: stacks-block-height,
        reason: reason
      }
    )
    
    ;; Update topic flag count
    (map-set topics
      { topic-id: topic-id }
      (merge topic-data { flag-count: (+ current-flags u1) })
    )
    
    ;; Update global counter
    (var-set total-topics-flagged (+ (var-get total-topics-flagged) u1))
    
    (ok true)
  )
)

;; Update topic risk level (owner only)
(define-public (update-topic-risk (topic-id uint) (new-risk-level uint))
  (let
    (
      (topic-data (unwrap! (map-get? topics { topic-id: topic-id }) err-not-found))
    )
    ;; Only contract owner can update
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    ;; Validate risk level
    (asserts! (<= new-risk-level risk-critical) err-invalid-risk-level)
    ;; Check if topic is locked
    (asserts! (not (get is-locked topic-data)) err-topic-locked)
    
    ;; Update risk level
    (map-set topics
      { topic-id: topic-id }
      (merge topic-data {
        risk-level: new-risk-level,
        is-safe: (<= new-risk-level (var-get default-risk-threshold))
      })
    )
    
    (ok true)
  )
)

;; Lock a topic to prevent further modifications
(define-public (lock-topic (topic-id uint))
  (let
    (
      (topic-data (unwrap! (map-get? topics { topic-id: topic-id }) err-not-found))
    )
    ;; Only contract owner can lock
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    ;; Lock the topic
    (map-set topics
      { topic-id: topic-id }
      (merge topic-data { is-locked: true })
    )
    
    (ok true)
  )
)

;; Toggle global safezone
(define-public (toggle-global-safezone (enabled bool))
  (begin
    ;; Only contract owner can toggle
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set global-safezone-enabled enabled)
    (ok true)
  )
)

;; Read-Only Functions

;; Check if a topic is safe for a specific user
(define-read-only (is-topic-safe-for-user (topic-id uint) (user principal))
  (let
    (
      (topic-data (unwrap! (map-get? topics { topic-id: topic-id }) err-not-found))
      (user-pref (map-get? user-topic-preferences { user: user, topic-id: topic-id }))
      (user-config (map-get? user-safezone-config { user: user }))
    )
    (if (is-some user-pref)
      ;; Use user's custom preference
      (ok (get is-safe-for-user (unwrap-panic user-pref)))
      ;; Use global settings with user's threshold if configured
      (if (is-some user-config)
        (ok (<= (get risk-level topic-data) (get risk-threshold (unwrap-panic user-config))))
        (ok (get is-safe topic-data))
      )
    )
  )
)

;; Get topic information by ID
(define-read-only (get-topic-info (topic-id uint))
  (ok (map-get? topics { topic-id: topic-id }))
)

;; Get topic ID by name
(define-read-only (get-topic-id-by-name (topic-name (string-ascii 100)))
  (ok (map-get? topic-name-to-id { topic-name: topic-name }))
)

;; Get user's safezone configuration
(define-read-only (get-user-safezone-config (user principal))
  (ok (map-get? user-safezone-config { user: user }))
)

;; Get total topics registered
(define-read-only (get-total-topics)
  (ok (var-get total-topics-registered))
)

;; Get total topics flagged
(define-read-only (get-total-flags)
  (ok (var-get total-topics-flagged))
)

;; Check if global safezone is enabled
(define-read-only (is-global-safezone-enabled)
  (ok (var-get global-safezone-enabled))
)

;; Get default risk threshold
(define-read-only (get-default-risk-threshold)
  (ok (var-get default-risk-threshold))
)

;; Check if user has custom preference for topic
(define-read-only (get-user-topic-preference (user principal) (topic-id uint))
  (ok (map-get? user-topic-preferences { user: user, topic-id: topic-id }))
)

;; Get topic flag information
(define-read-only (get-topic-flag (topic-id uint) (flagger principal))
  (ok (map-get? topic-flags { topic-id: topic-id, flagger: flagger }))
)

