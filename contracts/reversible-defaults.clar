;; reversible-defaults
;; Applies changes with auto-rollback timers
;; Enables safe testing of decisions with automatic rollback mechanisms

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TRIAL-NOT-FOUND (err u101))
(define-constant ERR-TRIAL-ALREADY-EXISTS (err u102))
(define-constant ERR-TRIAL-EXPIRED (err u103))
(define-constant ERR-TRIAL-NOT-EXPIRED (err u104))
(define-constant ERR-INVALID-DURATION (err u105))
(define-constant ERR-ROLLBACK-FAILED (err u106))
(define-constant ERR-INVALID-VALUE (err u107))
(define-constant ERR-TRIAL-ACTIVE (err u108))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-TRIAL-DURATION u10) ;; Minimum 10 blocks
(define-constant MAX-TRIAL-DURATION u1000) ;; Maximum 1000 blocks
(define-constant MAX-VALUE u1000000)

;; Data structures
(define-map trials 
  { trial-id: uint }
  {
    owner: principal,
    original-value: uint,
    trial-value: uint,
    start-block: uint,
    expiry-block: uint,
    is-active: bool,
    rollback-count: uint,
    description: (string-ascii 256)
  }
)

(define-map trial-history
  { owner: principal, index: uint }
  {
    trial-id: uint,
    timestamp: uint,
    outcome: (string-ascii 50)
  }
)

;; Data variables
(define-data-var trial-counter uint u0)
(define-data-var total-trials uint u0)
(define-data-var total-rollbacks uint u0)

;; Read-only functions

(define-read-only (get-trial-info (trial-id uint))
  (map-get? trials { trial-id: trial-id })
)

(define-read-only (get-trial-status (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (if (> stacks-block-height (get expiry-block trial-data))
        (ok "expired")
        (if (get is-active trial-data)
          (ok "active")
          (ok "inactive")
        )
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-read-only (is-trial-expired (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (ok (> stacks-block-height (get expiry-block trial-data)))
    ERR-TRIAL-NOT-FOUND
  )
)

(define-read-only (get-remaining-blocks (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (let ((expiry (get expiry-block trial-data)))
        (if (> stacks-block-height expiry)
          (ok u0)
          (ok (- expiry stacks-block-height))
        )
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-trials: (var-get total-trials),
    total-rollbacks: (var-get total-rollbacks),
    current-block: stacks-block-height
  })
)

(define-read-only (get-trial-history (owner principal) (index uint))
  (map-get? trial-history { owner: owner, index: index })
)

;; Public functions

(define-public (create-trial (original-value uint) (trial-value uint) (duration uint) (description (string-ascii 256)))
  (let
    (
      (trial-id (+ (var-get trial-counter) u1))
      (expiry-block (+ stacks-block-height duration))
    )
    ;; Validate inputs
    (asserts! (and (>= duration MIN-TRIAL-DURATION) (<= duration MAX-TRIAL-DURATION)) ERR-INVALID-DURATION)
    (asserts! (and (<= original-value MAX-VALUE) (<= trial-value MAX-VALUE)) ERR-INVALID-VALUE)
    
    ;; Create trial entry
    (map-set trials
      { trial-id: trial-id }
      {
        owner: tx-sender,
        original-value: original-value,
        trial-value: trial-value,
        start-block: stacks-block-height,
        expiry-block: expiry-block,
        is-active: true,
        rollback-count: u0,
        description: description
      }
    )
    
    ;; Update counters
    (var-set trial-counter trial-id)
    (var-set total-trials (+ (var-get total-trials) u1))
    
    ;; Record in history
    (map-set trial-history
      { owner: tx-sender, index: (var-get total-trials) }
      {
        trial-id: trial-id,
        timestamp: stacks-block-height,
        outcome: "created"
      }
    )
    
    (ok trial-id)
  )
)

(define-public (check-and-rollback (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (begin
        ;; Check if trial has expired
        (asserts! (> stacks-block-height (get expiry-block trial-data)) ERR-TRIAL-NOT-EXPIRED)
        (asserts! (get is-active trial-data) ERR-TRIAL-ACTIVE)
        
        ;; Perform rollback
        (map-set trials
          { trial-id: trial-id }
          (merge trial-data {
            is-active: false,
            rollback-count: (+ (get rollback-count trial-data) u1)
          })
        )
        
        ;; Update rollback counter
        (var-set total-rollbacks (+ (var-get total-rollbacks) u1))
        
        ;; Record rollback in history
        (map-set trial-history
          { owner: (get owner trial-data), index: trial-id }
          {
            trial-id: trial-id,
            timestamp: stacks-block-height,
            outcome: "auto-rollback"
          }
        )
        
        (ok (get original-value trial-data))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-public (force-rollback (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (begin
        ;; Only owner can force rollback
        (asserts! (is-eq tx-sender (get owner trial-data)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active trial-data) ERR-TRIAL-ACTIVE)
        
        ;; Perform rollback
        (map-set trials
          { trial-id: trial-id }
          (merge trial-data {
            is-active: false,
            rollback-count: (+ (get rollback-count trial-data) u1)
          })
        )
        
        ;; Update counter
        (var-set total-rollbacks (+ (var-get total-rollbacks) u1))
        
        ;; Record in history
        (map-set trial-history
          { owner: tx-sender, index: trial-id }
          {
            trial-id: trial-id,
            timestamp: stacks-block-height,
            outcome: "forced-rollback"
          }
        )
        
        (ok (get original-value trial-data))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-public (extend-trial (trial-id uint) (additional-blocks uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (begin
        ;; Only owner can extend
        (asserts! (is-eq tx-sender (get owner trial-data)) ERR-NOT-AUTHORIZED)
        (asserts! (get is-active trial-data) ERR-TRIAL-ACTIVE)
        (asserts! (not (> stacks-block-height (get expiry-block trial-data))) ERR-TRIAL-EXPIRED)
        
        ;; Calculate new expiry
        (let ((new-expiry (+ (get expiry-block trial-data) additional-blocks)))
          (asserts! (<= (- new-expiry (get start-block trial-data)) MAX-TRIAL-DURATION) ERR-INVALID-DURATION)
          
          ;; Update trial
          (map-set trials
            { trial-id: trial-id }
            (merge trial-data { expiry-block: new-expiry })
          )
          
          (ok new-expiry)
        )
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-public (get-current-value (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (if (and (get is-active trial-data) (<= stacks-block-height (get expiry-block trial-data)))
        (ok (get trial-value trial-data))
        (ok (get original-value trial-data))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

;; Administrative functions

(define-public (cleanup-expired-trials (trial-ids (list 10 uint)))
  (ok (map check-and-rollback trial-ids))
)

