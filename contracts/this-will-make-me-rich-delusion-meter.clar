;; title: this-will-make-me-rich-delusion-meter
;; version: 1.0.0
;; summary: Tracks enthusiasm decay from 'unicorn startup' to 'maybe later'
;; description: Monitors project confidence levels and calculates delusion-to-reality ratios

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))

;; Enthusiasm level constants
(define-constant enthusiasm-unicorn u100)
(define-constant enthusiasm-high u75)
(define-constant enthusiasm-medium u50)
(define-constant enthusiasm-low u25)
(define-constant enthusiasm-abandoned u0)

;; Data Variables
(define-data-var project-counter uint u0)
(define-data-var total-delusion-score uint u0)

;; Data Maps
(define-map projects
  { project-id: uint }
  {
    owner: principal,
    project-name: (string-ascii 50),
    initial-enthusiasm: uint,
    current-enthusiasm: uint,
    commit-count: uint,
    created-at: uint,
    last-updated: uint,
    reality-check-count: uint,
    is-abandoned: bool,
    delusion-score: uint
  }
)

(define-map project-milestones
  { project-id: uint, milestone-id: uint }
  {
    enthusiasm-level: uint,
    timestamp: uint,
    commit-count: uint,
    notes: (string-ascii 100)
  }
)

(define-map user-projects
  { owner: principal, index: uint }
  { project-id: uint }
)

(define-map user-project-count
  { owner: principal }
  { count: uint }
)

(define-map milestone-counter
  { project-id: uint }
  { count: uint }
)

;; Private Functions

(define-private (calculate-delusion-score (initial uint) (current uint) (commits uint))
  (let
    (
      (enthusiasm-drop (if (>= initial current) (- initial current) u0))
      (commit-penalty (if (< commits u5) (* (- u5 commits) u10) u0))
    )
    (+ enthusiasm-drop commit-penalty)
  )
)

(define-private (calculate-decay-rate (initial uint) (current uint) (time-elapsed uint))
  (if (is-eq time-elapsed u0)
    u0
    (let
      (
        (enthusiasm-lost (if (>= initial current) (- initial current) u0))
      )
      (/ (* enthusiasm-lost u100) time-elapsed)
    )
  )
)

(define-private (is-project-owner (project-id uint) (caller principal))
  (match (map-get? projects { project-id: project-id })
    project (is-eq (get owner project) caller)
    false
  )
)

;; Public Functions

(define-public (register-project (project-name (string-ascii 50)) (initial-enthusiasm uint))
  (let
    (
      (new-project-id (+ (var-get project-counter) u1))
      (current-time stacks-block-height)
      (caller tx-sender)
      (user-count (default-to { count: u0 } (map-get? user-project-count { owner: caller })))
    )
    (asserts! (<= initial-enthusiasm enthusiasm-unicorn) err-invalid-input)
    (asserts! (> (len project-name) u0) err-invalid-input)
    
    (map-set projects
      { project-id: new-project-id }
      {
        owner: caller,
        project-name: project-name,
        initial-enthusiasm: initial-enthusiasm,
        current-enthusiasm: initial-enthusiasm,
        commit-count: u0,
        created-at: current-time,
        last-updated: current-time,
        reality-check-count: u0,
        is-abandoned: false,
        delusion-score: u0
      }
    )
    
    (map-set user-projects
      { owner: caller, index: (get count user-count) }
      { project-id: new-project-id }
    )
    
    (map-set user-project-count
      { owner: caller }
      { count: (+ (get count user-count) u1) }
    )
    
    (map-set milestone-counter
      { project-id: new-project-id }
      { count: u0 }
    )
    
    (var-set project-counter new-project-id)
    (ok new-project-id)
  )
)

(define-public (update-enthusiasm (project-id uint) (new-enthusiasm uint) (new-commit-count uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (caller tx-sender)
      (current-time stacks-block-height)
    )
    (asserts! (is-project-owner project-id caller) err-unauthorized)
    (asserts! (<= new-enthusiasm enthusiasm-unicorn) err-invalid-input)
    
    (let
      (
        (time-elapsed (- current-time (get created-at project)))
        (new-delusion (calculate-delusion-score 
          (get initial-enthusiasm project) 
          new-enthusiasm 
          new-commit-count
        ))
      )
      (map-set projects
        { project-id: project-id }
        (merge project {
          current-enthusiasm: new-enthusiasm,
          commit-count: new-commit-count,
          last-updated: current-time,
          delusion-score: new-delusion
        })
      )
      
      (var-set total-delusion-score (+ (var-get total-delusion-score) new-delusion))
      (ok true)
    )
  )
)

(define-public (record-reality-check (project-id uint) (notes (string-ascii 100)))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (caller tx-sender)
      (milestone-count-data (default-to { count: u0 } (map-get? milestone-counter { project-id: project-id })))
      (new-milestone-id (+ (get count milestone-count-data) u1))
    )
    (asserts! (is-project-owner project-id caller) err-unauthorized)
    
    (map-set project-milestones
      { project-id: project-id, milestone-id: new-milestone-id }
      {
        enthusiasm-level: (get current-enthusiasm project),
        timestamp: stacks-block-height,
        commit-count: (get commit-count project),
        notes: notes
      }
    )
    
    (map-set milestone-counter
      { project-id: project-id }
      { count: new-milestone-id }
    )
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        reality-check-count: (+ (get reality-check-count project) u1)
      })
    )
    
    (ok new-milestone-id)
  )
)

(define-public (mark-as-abandoned (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (caller tx-sender)
    )
    (asserts! (is-project-owner project-id caller) err-unauthorized)
    
    (map-set projects
      { project-id: project-id }
      (merge project {
        is-abandoned: true,
        current-enthusiasm: enthusiasm-abandoned,
        last-updated: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-project (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

(define-read-only (get-project-milestone (project-id uint) (milestone-id uint))
  (ok (map-get? project-milestones { project-id: project-id, milestone-id: milestone-id }))
)

(define-read-only (get-user-project-at-index (owner principal) (index uint))
  (ok (map-get? user-projects { owner: owner, index: index }))
)

(define-read-only (get-user-project-count (owner principal))
  (ok (default-to { count: u0 } (map-get? user-project-count { owner: owner })))
)

(define-read-only (get-delusion-ratio (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project
      (let
        (
          (initial (get initial-enthusiasm project))
          (current (get current-enthusiasm project))
        )
        (if (is-eq current u0)
          (ok u100)
          (ok (/ (* (- initial current) u100) initial))
        )
      )
    err-not-found
  )
)

(define-read-only (get-decay-rate (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project
      (let
        (
          (time-elapsed (- stacks-block-height (get created-at project)))
          (rate (calculate-decay-rate 
            (get initial-enthusiasm project)
            (get current-enthusiasm project)
            time-elapsed
          ))
        )
        (ok rate)
      )
    err-not-found
  )
)

(define-read-only (get-total-projects)
  (ok (var-get project-counter))
)

(define-read-only (get-total-delusion-score)
  (ok (var-get total-delusion-score))
)

(define-read-only (is-project-abandoned (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get is-abandoned project))
    err-not-found
  )
)

