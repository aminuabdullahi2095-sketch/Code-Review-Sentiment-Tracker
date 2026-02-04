;; Code Review Sentiment Tracker - Appreciation Metrics Contract
;; Tracks positive feedback frequency per contributor and team health metrics

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-invalid-category (err u202))
(define-constant err-already-exists (err u203))
(define-constant err-invalid-input (err u204))
(define-constant err-self-appreciation (err u205))

;; Appreciation Categories
(define-constant category-helpful u1)
(define-constant category-thorough u2)
(define-constant category-creative u3)
(define-constant category-mentor u4)
(define-constant category-collaborative u5)

;; Data Variables
(define-data-var total-appreciations uint u0)
(define-data-var total-contributors uint u0)
(define-data-var system-enabled bool true)
(define-data-var minimum-team-score uint u50)

;; Data Maps

;; Store individual appreciation records
(define-map appreciation-records
  { appreciation-id: uint }
  {
    giver: principal,
    receiver: principal,
    category: uint,
    timestamp: uint,
    comment-hash: (string-ascii 64),
    weight: uint
  }
)

;; Track contributor statistics
(define-map contributor-stats
  { contributor: principal }
  {
    total-received: uint,
    total-given: uint,
    helpful-received: uint,
    thorough-received: uint,
    creative-received: uint,
    mentor-received: uint,
    collaborative-received: uint,
    first-activity: uint,
    last-activity: uint,
    reputation-score: uint
  }
)

;; Track leaderboard positions
(define-map leaderboard-received
  { rank: uint }
  { contributor: principal, score: uint }
)

(define-map leaderboard-given
  { rank: uint }
  { contributor: principal, score: uint }
)

;; Track team metrics by time period (block height ranges)
(define-map team-metrics
  { period-start: uint }
  {
    period-end: uint,
    total-appreciations: uint,
    active-contributors: uint,
    team-health-score: uint,
    average-per-contributor: uint
  }
)

;; Category definitions with weights
(define-map category-definitions
  { category-id: uint }
  {
    name: (string-ascii 32),
    weight: uint,
    active: bool
  }
)

;; User appreciation history
(define-map user-appreciation-history
  { user: principal, index: uint }
  { appreciation-id: uint }
)

(define-map user-appreciation-count
  { user: principal }
  { given-count: uint, received-count: uint }
)

;; Private Functions

(define-private (is-valid-category (category uint))
  (or
    (is-eq category category-helpful)
    (or
      (is-eq category category-thorough)
      (or
        (is-eq category category-creative)
        (or
          (is-eq category category-mentor)
          (is-eq category category-collaborative)
        )
      )
    )
  )
)

(define-private (get-category-weight (category uint))
  (if (is-eq category category-mentor)
    u3
    (if (is-eq category category-creative)
      u2
      u1
    )
  )
)

(define-private (calculate-reputation-boost (category uint) (weight uint))
  (* (get-category-weight category) weight)
)

(define-private (increment-category-count (receiver principal) (category uint))
  (let
    (
      (stats (default-to
        {
          total-received: u0,
          total-given: u0,
          helpful-received: u0,
          thorough-received: u0,
          creative-received: u0,
          mentor-received: u0,
          collaborative-received: u0,
          first-activity: stacks-block-height,
          last-activity: stacks-block-height,
          reputation-score: u0
        }
        (map-get? contributor-stats { contributor: receiver })
      ))
    )
    (map-set contributor-stats
      { contributor: receiver }
      {
        total-received: (+ (get total-received stats) u1),
        total-given: (get total-given stats),
        helpful-received: (if (is-eq category category-helpful)
          (+ (get helpful-received stats) u1)
          (get helpful-received stats)
        ),
        thorough-received: (if (is-eq category category-thorough)
          (+ (get thorough-received stats) u1)
          (get thorough-received stats)
        ),
        creative-received: (if (is-eq category category-creative)
          (+ (get creative-received stats) u1)
          (get creative-received stats)
        ),
        mentor-received: (if (is-eq category category-mentor)
          (+ (get mentor-received stats) u1)
          (get mentor-received stats)
        ),
        collaborative-received: (if (is-eq category category-collaborative)
          (+ (get collaborative-received stats) u1)
          (get collaborative-received stats)
        ),
        first-activity: (get first-activity stats),
        last-activity: stacks-block-height,
        reputation-score: (+ (get reputation-score stats) (calculate-reputation-boost category u1))
      }
    )
  )
)

(define-private (increment-giver-stats (giver principal))
  (let
    (
      (stats (default-to
        {
          total-received: u0,
          total-given: u0,
          helpful-received: u0,
          thorough-received: u0,
          creative-received: u0,
          mentor-received: u0,
          collaborative-received: u0,
          first-activity: stacks-block-height,
          last-activity: stacks-block-height,
          reputation-score: u0
        }
        (map-get? contributor-stats { contributor: giver })
      ))
    )
    (map-set contributor-stats
      { contributor: giver }
      (merge stats {
        total-given: (+ (get total-given stats) u1),
        last-activity: stacks-block-height
      })
    )
  )
)

;; Public Functions

;; Record an appreciation
(define-public (record-appreciation
    (receiver principal)
    (category uint)
    (comment-hash (string-ascii 64))
  )
  (let
    (
      (appreciation-id (+ (var-get total-appreciations) u1))
      (receiver-counts (default-to { given-count: u0, received-count: u0 }
        (map-get? user-appreciation-count { user: receiver })
      ))
    )
    (asserts! (var-get system-enabled) (err u206))
    (asserts! (not (is-eq tx-sender receiver)) err-self-appreciation)
    (asserts! (is-valid-category category) err-invalid-category)
    (asserts! (> (len comment-hash) u0) err-invalid-input)
    
    (map-set appreciation-records
      { appreciation-id: appreciation-id }
      {
        giver: tx-sender,
        receiver: receiver,
        category: category,
        timestamp: stacks-block-height,
        comment-hash: comment-hash,
        weight: u1
      }
    )
    
    (increment-category-count receiver category)
    (increment-giver-stats tx-sender)
    
    ;; Update appreciation history
    (map-set user-appreciation-history
      { user: receiver, index: (get received-count receiver-counts) }
      { appreciation-id: appreciation-id }
    )
    
    (map-set user-appreciation-count
      { user: receiver }
      (merge receiver-counts {
        received-count: (+ (get received-count receiver-counts) u1)
      })
    )
    
    (var-set total-appreciations appreciation-id)
    (ok appreciation-id)
  )
)

;; Update appreciation weight (for important contributions)
(define-public (update-appreciation-weight (appreciation-id uint) (new-weight uint))
  (let
    (
      (record (unwrap! (map-get? appreciation-records { appreciation-id: appreciation-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-weight u1) (<= new-weight u5)) err-invalid-input)
    
    (map-set appreciation-records
      { appreciation-id: appreciation-id }
      (merge record { weight: new-weight })
    )
    (ok true)
  )
)

;; Calculate and store team metrics for a period
(define-public (calculate-period-metrics (period-start uint) (period-end uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (< period-start period-end) err-invalid-input)
    
    ;; This is a simplified version - in production would need to iterate through records
    (map-set team-metrics
      { period-start: period-start }
      {
        period-end: period-end,
        total-appreciations: (var-get total-appreciations),
        active-contributors: (var-get total-contributors),
        team-health-score: u75,
        average-per-contributor: u5
      }
    )
    (ok true)
  )
)

;; Define or update a category
(define-public (define-category (category-id uint) (name (string-ascii 32)) (weight uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= weight u1) (<= weight u5)) err-invalid-input)
    
    (map-set category-definitions
      { category-id: category-id }
      {
        name: name,
        weight: weight,
        active: true
      }
    )
    (ok true)
  )
)

;; Toggle system status
(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set system-enabled (not (var-get system-enabled)))
    (ok (var-get system-enabled))
  )
)

;; Update minimum team score threshold
(define-public (update-min-team-score (new-score uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (and (>= new-score u0) (<= new-score u100)) err-invalid-input)
    (var-set minimum-team-score new-score)
    (ok true)
  )
)

;; Read-Only Functions

;; Get appreciation record details
(define-read-only (get-appreciation-details (appreciation-id uint))
  (map-get? appreciation-records { appreciation-id: appreciation-id })
)

;; Get contributor statistics
(define-read-only (get-contributor-stats (contributor principal))
  (map-get? contributor-stats { contributor: contributor })
)

;; Get team metrics for a period
(define-read-only (get-period-metrics (period-start uint))
  (map-get? team-metrics { period-start: period-start })
)

;; Get category definition
(define-read-only (get-category-info (category-id uint))
  (map-get? category-definitions { category-id: category-id })
)

;; Get total appreciations
(define-read-only (get-total-appreciations)
  (ok (var-get total-appreciations))
)

;; Get system status
(define-read-only (get-system-status)
  (ok (var-get system-enabled))
)

;; Get user appreciation by index
(define-read-only (get-user-appreciation-by-index (user principal) (index uint))
  (map-get? user-appreciation-history { user: user, index: index })
)

;; Get user appreciation counts
(define-read-only (get-user-appreciation-counts (user principal))
  (ok (default-to { given-count: u0, received-count: u0 }
    (map-get? user-appreciation-count { user: user })
  ))
)

;; Calculate contributor engagement level
(define-read-only (calculate-engagement-level (contributor principal))
  (let
    (
      (stats (map-get? contributor-stats { contributor: contributor }))
    )
    (match stats
      data
        (let
          (
            (total-interactions (+ (get total-given data) (get total-received data)))
          )
          (ok (if (<= total-interactions u5)
            "new"
            (if (<= total-interactions u20)
              "active"
              (if (<= total-interactions u50)
                "engaged"
                "champion"
              )
            )
          ))
        )
      (ok "inactive")
    )
  )
)

;; Check if team health is above threshold
(define-read-only (is-team-healthy (period-start uint))
  (let
    (
      (metrics (map-get? team-metrics { period-start: period-start }))
    )
    (match metrics
      data
        (ok (>= (get team-health-score data) (var-get minimum-team-score)))
      (ok false)
    )
  )
)

;; Get leaderboard entry
(define-read-only (get-leaderboard-received (rank uint))
  (map-get? leaderboard-received { rank: rank })
)

(define-read-only (get-leaderboard-given (rank uint))
  (map-get? leaderboard-given { rank: rank })
)

;; Calculate most appreciated category for a user
(define-read-only (get-top-category (contributor principal))
  (let
    (
      (stats (map-get? contributor-stats { contributor: contributor }))
    )
    (match stats
      data
        (let
          (
            (helpful (get helpful-received data))
            (thorough (get thorough-received data))
            (creative (get creative-received data))
            (mentor (get mentor-received data))
            (collaborative (get collaborative-received data))
          )
          (ok (if (and (>= helpful thorough) (and (>= helpful creative) (and (>= helpful mentor) (>= helpful collaborative))))
            "helpful"
            (if (and (>= thorough creative) (and (>= thorough mentor) (>= thorough collaborative)))
              "thorough"
              (if (and (>= creative mentor) (>= creative collaborative))
                "creative"
                (if (>= mentor collaborative)
                  "mentor"
                  "collaborative"
                )
              )
            )
          ))
        )
      (ok "none")
    )
  )
)

;; title: appreciation-metrics
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

