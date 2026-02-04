;; Code Review Sentiment Tracker - Toxicity Detector Contract
;; Monitors team communication tone and flags harsh language in PR reviews

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-invalid-severity (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-unauthorized (err u105))

;; Severity levels
(define-constant severity-low u1)
(define-constant severity-medium u2)
(define-constant severity-high u3)
(define-constant severity-critical u4)

;; Data Variables
(define-data-var total-flags uint u0)
(define-data-var total-users uint u0)
(define-data-var system-enabled bool true)

;; Data Maps

;; Store flagged comment details
(define-map flagged-comments
  { flag-id: uint }
  {
    commenter: principal,
    comment-hash: (string-ascii 64),
    severity: uint,
    timestamp: uint,
    reviewer: principal,
    resolved: bool
  }
)

;; Track user toxicity scores
(define-map user-toxicity-data
  { user: principal }
  {
    total-flags: uint,
    low-severity: uint,
    medium-severity: uint,
    high-severity: uint,
    critical-severity: uint,
    total-score: uint,
    first-flag-time: uint,
    last-flag-time: uint
  }
)

;; Store rephrasing suggestions
(define-map rephrasing-suggestions
  { flag-id: uint }
  {
    original-snippet: (string-utf8 256),
    suggested-rephrase: (string-utf8 256),
    suggestion-author: principal,
    votes: uint
  }
)

;; Track moderators
(define-map moderators
  { moderator: principal }
  { active: bool, added-at: uint }
)

;; User flag history tracking
(define-map user-flag-history
  { user: principal, index: uint }
  { flag-id: uint }
)

(define-map user-flag-count
  { user: principal }
  { count: uint }
)

;; Private Functions

(define-private (is-moderator (user principal))
  (default-to false
    (get active (map-get? moderators { moderator: user }))
  )
)

(define-private (is-valid-severity (severity uint))
  (or
    (is-eq severity severity-low)
    (or
      (is-eq severity severity-medium)
      (or
        (is-eq severity severity-high)
        (is-eq severity severity-critical)
      )
    )
  )
)

(define-private (calculate-severity-score (severity uint))
  (if (is-eq severity severity-low)
    u1
    (if (is-eq severity severity-medium)
      u3
      (if (is-eq severity severity-high)
        u7
        u15
      )
    )
  )
)

(define-private (increment-user-severity (user principal) (severity uint))
  (let
    (
      (user-data (default-to
        {
          total-flags: u0,
          low-severity: u0,
          medium-severity: u0,
          high-severity: u0,
          critical-severity: u0,
          total-score: u0,
          first-flag-time: stacks-block-height,
          last-flag-time: stacks-block-height
        }
        (map-get? user-toxicity-data { user: user })
      ))
    )
    (map-set user-toxicity-data
      { user: user }
      {
        total-flags: (+ (get total-flags user-data) u1),
        low-severity: (if (is-eq severity severity-low)
          (+ (get low-severity user-data) u1)
          (get low-severity user-data)
        ),
        medium-severity: (if (is-eq severity severity-medium)
          (+ (get medium-severity user-data) u1)
          (get medium-severity user-data)
        ),
        high-severity: (if (is-eq severity severity-high)
          (+ (get high-severity user-data) u1)
          (get high-severity user-data)
        ),
        critical-severity: (if (is-eq severity severity-critical)
          (+ (get critical-severity user-data) u1)
          (get critical-severity user-data)
        ),
        total-score: (+ (get total-score user-data) (calculate-severity-score severity)),
        first-flag-time: (get first-flag-time user-data),
        last-flag-time: stacks-block-height
      }
    )
  )
)

;; Public Functions

;; Flag a potentially toxic comment
(define-public (flag-comment (commenter principal) (comment-hash (string-ascii 64)) (severity uint))
  (let
    (
      (flag-id (+ (var-get total-flags) u1))
      (current-count (default-to u0 
        (get count (map-get? user-flag-count { user: commenter }))
      ))
    )
    (asserts! (var-get system-enabled) (err u106))
    (asserts! (or (is-eq tx-sender contract-owner) (is-moderator tx-sender)) err-unauthorized)
    (asserts! (is-valid-severity severity) err-invalid-severity)
    (asserts! (> (len comment-hash) u0) err-invalid-input)
    
    (map-set flagged-comments
      { flag-id: flag-id }
      {
        commenter: commenter,
        comment-hash: comment-hash,
        severity: severity,
        timestamp: stacks-block-height,
        reviewer: tx-sender,
        resolved: false
      }
    )
    
    (increment-user-severity commenter severity)
    
    ;; Update user flag history
    (map-set user-flag-history
      { user: commenter, index: current-count }
      { flag-id: flag-id }
    )
    
    (map-set user-flag-count
      { user: commenter }
      { count: (+ current-count u1) }
    )
    
    (var-set total-flags flag-id)
    (ok flag-id)
  )
)

;; Add a rephrasing suggestion for a flagged comment
(define-public (add-rephrasing-suggestion
    (flag-id uint)
    (original-snippet (string-utf8 256))
    (suggested-rephrase (string-utf8 256))
  )
  (begin
    (asserts! (is-some (map-get? flagged-comments { flag-id: flag-id })) err-not-found)
    (asserts! (> (len original-snippet) u0) err-invalid-input)
    (asserts! (> (len suggested-rephrase) u0) err-invalid-input)
    
    (map-set rephrasing-suggestions
      { flag-id: flag-id }
      {
        original-snippet: original-snippet,
        suggested-rephrase: suggested-rephrase,
        suggestion-author: tx-sender,
        votes: u0
      }
    )
    (ok true)
  )
)

;; Vote for a rephrasing suggestion
(define-public (vote-rephrasing (flag-id uint))
  (let
    (
      (suggestion (unwrap! (map-get? rephrasing-suggestions { flag-id: flag-id }) err-not-found))
    )
    (map-set rephrasing-suggestions
      { flag-id: flag-id }
      (merge suggestion { votes: (+ (get votes suggestion) u1) })
    )
    (ok true)
  )
)

;; Resolve a flagged comment
(define-public (resolve-flag (flag-id uint))
  (let
    (
      (flag-data (unwrap! (map-get? flagged-comments { flag-id: flag-id }) err-not-found))
    )
    (asserts! (or (is-eq tx-sender contract-owner) (is-moderator tx-sender)) err-unauthorized)
    (map-set flagged-comments
      { flag-id: flag-id }
      (merge flag-data { resolved: true })
    )
    (ok true)
  )
)

;; Add a moderator
(define-public (add-moderator (new-moderator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? moderators { moderator: new-moderator })) err-already-exists)
    (map-set moderators
      { moderator: new-moderator }
      { active: true, added-at: stacks-block-height }
    )
    (ok true)
  )
)

;; Remove a moderator
(define-public (remove-moderator (moderator-to-remove principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-some (map-get? moderators { moderator: moderator-to-remove })) err-not-found)
    (map-delete moderators { moderator: moderator-to-remove })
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

;; Read-Only Functions

;; Get flag details
(define-read-only (get-flag-details (flag-id uint))
  (map-get? flagged-comments { flag-id: flag-id })
)

;; Get user toxicity score
(define-read-only (get-user-toxicity-score (user principal))
  (map-get? user-toxicity-data { user: user })
)

;; Get rephrasing suggestion
(define-read-only (get-rephrasing-suggestion (flag-id uint))
  (map-get? rephrasing-suggestions { flag-id: flag-id })
)

;; Get total flags count
(define-read-only (get-total-flags)
  (ok (var-get total-flags))
)

;; Get system status
(define-read-only (get-system-status)
  (ok (var-get system-enabled))
)

;; Check if user is moderator
(define-read-only (check-moderator (user principal))
  (ok (is-moderator user))
)

;; Get user flag history entry
(define-read-only (get-user-flag-by-index (user principal) (index uint))
  (map-get? user-flag-history { user: user, index: index })
)

;; Get total flag count for user
(define-read-only (get-user-total-flag-count (user principal))
  (ok (default-to u0 (get count (map-get? user-flag-count { user: user }))))
)

;; Calculate user risk level based on score
(define-read-only (calculate-user-risk-level (user principal))
  (let
    (
      (user-data (map-get? user-toxicity-data { user: user }))
    )
    (match user-data
      data
        (let ((score (get total-score data)))
          (ok (if (<= score u5)
            "low"
            (if (<= score u15)
              "moderate"
              (if (<= score u30)
                "high"
                "critical"
              )
            )
          ))
        )
      (ok "none")
    )
  )
)

;; title: toxicity-detector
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

