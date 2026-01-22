;; title: readme-only-project-classifier
;; version: 1.0.0
;; summary: Identifies repos where documentation outlived actual code
;; description: Analyzes documentation-to-code ratios and classifies project types

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-found (err u201))
(define-constant err-already-exists (err u202))
(define-constant err-invalid-input (err u203))
(define-constant err-unauthorized (err u204))

;; Project classification types
(define-constant classification-vaporware u1)
(define-constant classification-proof-of-concept u2)
(define-constant classification-abandoned u3)
(define-constant classification-active u4)
(define-constant classification-readme-hero u5)

;; Badge levels
(define-constant badge-bronze u1)
(define-constant badge-silver u2)
(define-constant badge-gold u3)
(define-constant badge-platinum u4)

;; Data Variables
(define-data-var repo-counter uint u0)
(define-data-var total-readme-only-repos uint u0)

;; Data Maps
(define-map repositories
  { repo-id: uint }
  {
    owner: principal,
    repo-name: (string-ascii 50),
    readme-lines: uint,
    code-lines: uint,
    doc-to-code-ratio: uint,
    classification: uint,
    badge-level: uint,
    created-at: uint,
    last-analyzed: uint,
    is-readme-only: bool,
    documentation-quality: uint
  }
)

(define-map repo-history
  { repo-id: uint, snapshot-id: uint }
  {
    readme-lines: uint,
    code-lines: uint,
    timestamp: uint,
    notes: (string-ascii 100)
  }
)

(define-map user-repos
  { owner: principal, index: uint }
  { repo-id: uint }
)

(define-map user-repo-count
  { owner: principal }
  { count: uint }
)

(define-map snapshot-counter
  { repo-id: uint }
  { count: uint }
)

(define-map badge-achievements
  { owner: principal }
  {
    bronze-count: uint,
    silver-count: uint,
    gold-count: uint,
    platinum-count: uint
  }
)

;; Private Functions

(define-private (calculate-doc-to-code-ratio (readme-lines uint) (code-lines uint))
  (if (is-eq code-lines u0)
    u1000
    (/ (* readme-lines u100) code-lines)
  )
)

(define-private (determine-classification (ratio uint) (readme-lines uint) (code-lines uint))
  (if (>= ratio u500)
    classification-readme-hero
    (if (and (>= ratio u300) (< code-lines u50))
      classification-vaporware
      (if (and (>= ratio u200) (< code-lines u100))
        classification-proof-of-concept
        (if (and (> ratio u100) (is-eq code-lines u0))
          classification-abandoned
          classification-active
        )
      )
    )
  )
)

(define-private (calculate-badge-level (ratio uint) (readme-lines uint))
  (if (and (>= ratio u500) (>= readme-lines u500))
    badge-platinum
    (if (and (>= ratio u300) (>= readme-lines u300))
      badge-gold
      (if (and (>= ratio u200) (>= readme-lines u150))
        badge-silver
        badge-bronze
      )
    )
  )
)

(define-private (calculate-documentation-quality (readme-lines uint) (code-lines uint))
  (let
    (
      (base-score (if (> readme-lines u100) u50 (/ (* readme-lines u50) u100)))
      (ratio (calculate-doc-to-code-ratio readme-lines code-lines))
      (ratio-bonus (if (> ratio u200) u30 (if (> ratio u100) u15 u5)))
    )
    (if (> (+ base-score ratio-bonus) u100)
      u100
      (+ base-score ratio-bonus)
    )
  )
)

(define-private (is-repo-owner (repo-id uint) (caller principal))
  (match (map-get? repositories { repo-id: repo-id })
    repo (is-eq (get owner repo) caller)
    false
  )
)

;; Public Functions

(define-public (register-repository 
  (repo-name (string-ascii 50)) 
  (readme-lines uint) 
  (code-lines uint)
)
  (let
    (
      (new-repo-id (+ (var-get repo-counter) u1))
      (current-time stacks-block-height)
      (caller tx-sender)
      (user-count (default-to { count: u0 } (map-get? user-repo-count { owner: caller })))
      (ratio (calculate-doc-to-code-ratio readme-lines code-lines))
      (classification (determine-classification ratio readme-lines code-lines))
      (badge (calculate-badge-level ratio readme-lines))
      (doc-quality (calculate-documentation-quality readme-lines code-lines))
      (is-readme-only (is-eq code-lines u0))
    )
    (asserts! (> (len repo-name) u0) err-invalid-input)
    
    (map-set repositories
      { repo-id: new-repo-id }
      {
        owner: caller,
        repo-name: repo-name,
        readme-lines: readme-lines,
        code-lines: code-lines,
        doc-to-code-ratio: ratio,
        classification: classification,
        badge-level: badge,
        created-at: current-time,
        last-analyzed: current-time,
        is-readme-only: is-readme-only,
        documentation-quality: doc-quality
      }
    )
    
    (map-set user-repos
      { owner: caller, index: (get count user-count) }
      { repo-id: new-repo-id }
    )
    
    (map-set user-repo-count
      { owner: caller }
      { count: (+ (get count user-count) u1) }
    )
    
    (map-set snapshot-counter
      { repo-id: new-repo-id }
      { count: u0 }
    )
    
    (if is-readme-only
      (var-set total-readme-only-repos (+ (var-get total-readme-only-repos) u1))
      true
    )
    
    (update-user-badges caller badge)
    (var-set repo-counter new-repo-id)
    (ok new-repo-id)
  )
)

(define-public (update-repository-stats
  (repo-id uint)
  (new-readme-lines uint)
  (new-code-lines uint)
  (notes (string-ascii 100))
)
  (let
    (
      (repo (unwrap! (map-get? repositories { repo-id: repo-id }) err-not-found))
      (caller tx-sender)
      (snapshot-count-data (default-to { count: u0 } (map-get? snapshot-counter { repo-id: repo-id })))
      (new-snapshot-id (+ (get count snapshot-count-data) u1))
      (new-ratio (calculate-doc-to-code-ratio new-readme-lines new-code-lines))
      (new-classification (determine-classification new-ratio new-readme-lines new-code-lines))
      (new-badge (calculate-badge-level new-ratio new-readme-lines))
      (new-doc-quality (calculate-documentation-quality new-readme-lines new-code-lines))
      (was-readme-only (get is-readme-only repo))
      (is-readme-only-now (is-eq new-code-lines u0))
    )
    (asserts! (is-repo-owner repo-id caller) err-unauthorized)
    
    (map-set repo-history
      { repo-id: repo-id, snapshot-id: new-snapshot-id }
      {
        readme-lines: (get readme-lines repo),
        code-lines: (get code-lines repo),
        timestamp: stacks-block-height,
        notes: notes
      }
    )
    
    (map-set snapshot-counter
      { repo-id: repo-id }
      { count: new-snapshot-id }
    )
    
    (map-set repositories
      { repo-id: repo-id }
      (merge repo {
        readme-lines: new-readme-lines,
        code-lines: new-code-lines,
        doc-to-code-ratio: new-ratio,
        classification: new-classification,
        badge-level: new-badge,
        last-analyzed: stacks-block-height,
        is-readme-only: is-readme-only-now,
        documentation-quality: new-doc-quality
      })
    )
    
    (if (and (not was-readme-only) is-readme-only-now)
      (var-set total-readme-only-repos (+ (var-get total-readme-only-repos) u1))
      (if (and was-readme-only (not is-readme-only-now))
        (var-set total-readme-only-repos (- (var-get total-readme-only-repos) u1))
        true
      )
    )
    
    (ok true)
  )
)

(define-public (award-special-badge (repo-id uint) (special-badge uint))
  (let
    (
      (repo (unwrap! (map-get? repositories { repo-id: repo-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-repo-owner repo-id caller) err-unauthorized)
    (asserts! (<= special-badge badge-platinum) err-invalid-input)
    
    (map-set repositories
      { repo-id: repo-id }
      (merge repo { badge-level: special-badge })
    )
    
    (update-user-badges caller special-badge)
    (ok true)
  )
)

(define-private (update-user-badges (user principal) (badge-level uint))
  (let
    (
      (current-badges (default-to 
        { bronze-count: u0, silver-count: u0, gold-count: u0, platinum-count: u0 }
        (map-get? badge-achievements { owner: user })
      ))
    )
    (map-set badge-achievements
      { owner: user }
      (if (is-eq badge-level badge-platinum)
        (merge current-badges { platinum-count: (+ (get platinum-count current-badges) u1) })
        (if (is-eq badge-level badge-gold)
          (merge current-badges { gold-count: (+ (get gold-count current-badges) u1) })
          (if (is-eq badge-level badge-silver)
            (merge current-badges { silver-count: (+ (get silver-count current-badges) u1) })
            (merge current-badges { bronze-count: (+ (get bronze-count current-badges) u1) })
          )
        )
      )
    )
    true
  )
)

;; Read-Only Functions

(define-read-only (get-repository (repo-id uint))
  (ok (map-get? repositories { repo-id: repo-id }))
)

(define-read-only (get-repo-snapshot (repo-id uint) (snapshot-id uint))
  (ok (map-get? repo-history { repo-id: repo-id, snapshot-id: snapshot-id }))
)

(define-read-only (get-user-repo-at-index (owner principal) (index uint))
  (ok (map-get? user-repos { owner: owner, index: index }))
)

(define-read-only (get-user-repo-count (owner principal))
  (ok (default-to { count: u0 } (map-get? user-repo-count { owner: owner })))
)

(define-read-only (get-user-badges (owner principal))
  (ok (map-get? badge-achievements { owner: owner }))
)

(define-read-only (get-classification-name (classification uint))
  (ok
    (if (is-eq classification classification-vaporware)
      "vaporware"
      (if (is-eq classification classification-proof-of-concept)
        "proof-of-concept"
        (if (is-eq classification classification-abandoned)
          "abandoned"
          (if (is-eq classification classification-active)
            "active"
            "readme-hero"
          )
        )
      )
    )
  )
)

(define-read-only (is-readme-only-repo (repo-id uint))
  (match (map-get? repositories { repo-id: repo-id })
    repo (ok (get is-readme-only repo))
    err-not-found
  )
)

(define-read-only (get-total-repositories)
  (ok (var-get repo-counter))
)

(define-read-only (get-total-readme-only-repos)
  (ok (var-get total-readme-only-repos))
)

(define-read-only (get-repo-quality-score (repo-id uint))
  (match (map-get? repositories { repo-id: repo-id })
    repo (ok (get documentation-quality repo))
    err-not-found
  )
)

