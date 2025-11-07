;; try-then-commit
;; Requests explicit commit after trial data
;; Enables safe decision testing with manual approval before permanence

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u200))
(define-constant ERR-TRIAL-NOT-FOUND (err u201))
(define-constant ERR-TRIAL-ALREADY-COMMITTED (err u202))
(define-constant ERR-TRIAL-CANCELLED (err u203))
(define-constant ERR-TRIAL-EXPIRED (err u204))
(define-constant ERR-MINIMUM-DURATION-NOT-MET (err u205))
(define-constant ERR-INVALID-STATE (err u206))
(define-constant ERR-INVALID-DATA (err u207))
(define-constant ERR-TOO-EARLY-TO-COMMIT (err u208))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MIN-TRIAL-BLOCKS u20) ;; Minimum 20 blocks for trial
(define-constant MAX-TRIAL-BLOCKS u2000) ;; Maximum 2000 blocks
(define-constant MAX-DATA-SIZE u1000000)
(define-constant COMMITMENT-COOLDOWN u5) ;; Blocks before commit allowed

;; Trial status types
(define-constant STATUS-ACTIVE "active")
(define-constant STATUS-COMMITTED "committed")
(define-constant STATUS-CANCELLED "cancelled")
(define-constant STATUS-EXPIRED "expired")

;; Data structures
(define-map trials
  { trial-id: uint }
  {
    owner: principal,
    original-data: uint,
    trial-data: uint,
    start-block: uint,
    end-block: uint,
    min-duration: uint,
    status: (string-ascii 20),
    commit-block: uint,
    metadata: (string-ascii 512)
  }
)

(define-map trial-metrics
  { trial-id: uint }
  {
    data-points: uint,
    success-count: uint,
    failure-count: uint,
    last-updated: uint
  }
)

(define-map commitments
  { owner: principal, commit-index: uint }
  {
    trial-id: uint,
    committed-at: uint,
    committed-value: uint,
    notes: (string-ascii 256)
  }
)

;; Data variables
(define-data-var trial-counter uint u0)
(define-data-var total-commitments uint u0)
(define-data-var total-cancellations uint u0)
(define-data-var commitment-index uint u0)

;; Read-only functions

(define-read-only (get-trial-info (trial-id uint))
  (map-get? trials { trial-id: trial-id })
)

(define-read-only (get-trial-metrics (trial-id uint))
  (map-get? trial-metrics { trial-id: trial-id })
)

(define-read-only (get-commitment (owner principal) (commit-index uint))
  (map-get? commitments { owner: owner, commit-index: commit-index })
)

(define-read-only (can-commit (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (let
        (
          (elapsed (- stacks-block-height (get start-block trial-data)))
          (status (get status trial-data))
        )
        (ok (and 
          (is-eq status STATUS-ACTIVE)
          (>= elapsed (get min-duration trial-data))
          (>= elapsed COMMITMENT-COOLDOWN)
          (<= stacks-block-height (get end-block trial-data))
        ))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-read-only (get-trial-progress (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (let
        (
          (elapsed (- stacks-block-height (get start-block trial-data)))
          (min-dur (get min-duration trial-data))
          (total-dur (- (get end-block trial-data) (get start-block trial-data)))
        )
        (ok {
          elapsed: elapsed,
          min-duration: min-dur,
          total-duration: total-dur,
          can-commit: (>= elapsed min-dur),
          blocks-remaining: (- (get end-block trial-data) stacks-block-height)
        })
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-read-only (get-contract-stats)
  (ok {
    total-trials: (var-get trial-counter),
    total-commitments: (var-get total-commitments),
    total-cancellations: (var-get total-cancellations),
    current-block: stacks-block-height
  })
)

;; Public functions

(define-public (start-trial (original-data uint) (trial-data uint) (duration uint) (min-duration uint) (metadata (string-ascii 512)))
  (let
    (
      (trial-id (+ (var-get trial-counter) u1))
      (end-block (+ stacks-block-height duration))
    )
    ;; Validate inputs
    (asserts! (and (>= duration MIN-TRIAL-BLOCKS) (<= duration MAX-TRIAL-BLOCKS)) ERR-INVALID-DATA)
    (asserts! (>= duration min-duration) ERR-INVALID-DATA)
    (asserts! (>= min-duration COMMITMENT-COOLDOWN) ERR-MINIMUM-DURATION-NOT-MET)
    (asserts! (and (<= original-data MAX-DATA-SIZE) (<= trial-data MAX-DATA-SIZE)) ERR-INVALID-DATA)
    
    ;; Create trial
    (map-set trials
      { trial-id: trial-id }
      {
        owner: tx-sender,
        original-data: original-data,
        trial-data: trial-data,
        start-block: stacks-block-height,
        end-block: end-block,
        min-duration: min-duration,
        status: STATUS-ACTIVE,
        commit-block: u0,
        metadata: metadata
      }
    )
    
    ;; Initialize metrics
    (map-set trial-metrics
      { trial-id: trial-id }
      {
        data-points: u0,
        success-count: u0,
        failure-count: u0,
        last-updated: stacks-block-height
      }
    )
    
    ;; Update counter
    (var-set trial-counter trial-id)
    
    (ok trial-id)
  )
)

(define-public (commit-trial (trial-id uint) (notes (string-ascii 256)))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (begin
        ;; Validate authorization and state
        (asserts! (is-eq tx-sender (get owner trial-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status trial-data) STATUS-ACTIVE) ERR-INVALID-STATE)
        
        ;; Check timing constraints
        (let
          (
            (elapsed (- stacks-block-height (get start-block trial-data)))
          )
          (asserts! (>= elapsed (get min-duration trial-data)) ERR-TOO-EARLY-TO-COMMIT)
          (asserts! (>= elapsed COMMITMENT-COOLDOWN) ERR-TOO-EARLY-TO-COMMIT)
          (asserts! (<= stacks-block-height (get end-block trial-data)) ERR-TRIAL-EXPIRED)
        )
        
        ;; Update trial status
        (map-set trials
          { trial-id: trial-id }
          (merge trial-data {
            status: STATUS-COMMITTED,
            commit-block: stacks-block-height
          })
        )
        
        ;; Record commitment
        (let
          (
            (commit-idx (+ (var-get commitment-index) u1))
          )
          (map-set commitments
            { owner: tx-sender, commit-index: commit-idx }
            {
              trial-id: trial-id,
              committed-at: stacks-block-height,
              committed-value: (get trial-data trial-data),
              notes: notes
            }
          )
          (var-set commitment-index commit-idx)
        )
        
        ;; Update stats
        (var-set total-commitments (+ (var-get total-commitments) u1))
        
        (ok (get trial-data trial-data))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-public (cancel-trial (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (begin
        ;; Validate authorization and state
        (asserts! (is-eq tx-sender (get owner trial-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status trial-data) STATUS-ACTIVE) ERR-INVALID-STATE)
        
        ;; Update status
        (map-set trials
          { trial-id: trial-id }
          (merge trial-data { status: STATUS-CANCELLED })
        )
        
        ;; Update stats
        (var-set total-cancellations (+ (var-get total-cancellations) u1))
        
        (ok (get original-data trial-data))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-public (record-trial-result (trial-id uint) (success bool))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (begin
        (asserts! (is-eq tx-sender (get owner trial-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status trial-data) STATUS-ACTIVE) ERR-INVALID-STATE)
        
        ;; Update metrics
        (match (map-get? trial-metrics { trial-id: trial-id })
          metrics
            (begin
              (map-set trial-metrics
                { trial-id: trial-id }
                {
                  data-points: (+ (get data-points metrics) u1),
                  success-count: (if success (+ (get success-count metrics) u1) (get success-count metrics)),
                  failure-count: (if success (get failure-count metrics) (+ (get failure-count metrics) u1)),
                  last-updated: stacks-block-height
                }
              )
              (ok true)
            )
          ERR-TRIAL-NOT-FOUND
        )
      )
    ERR-TRIAL-NOT-FOUND
  )
)

(define-public (get-final-value (trial-id uint))
  (match (map-get? trials { trial-id: trial-id })
    trial-data
      (if (is-eq (get status trial-data) STATUS-COMMITTED)
        (ok (get trial-data trial-data))
        (ok (get original-data trial-data))
      )
    ERR-TRIAL-NOT-FOUND
  )
)

