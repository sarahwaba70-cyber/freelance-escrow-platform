;; Freelance Job Escrow Platform
;; A decentralized escrow system for protecting freelancers and clients from payment fraud

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-job-expired (err u107))
(define-constant err-job-not-active (err u108))
(define-constant err-already-accepted (err u109))
(define-constant err-not-freelancer (err u110))
(define-constant err-not-client (err u111))
(define-constant err-milestone-not-found (err u112))
(define-constant err-dispute-exists (err u113))
(define-constant err-no-dispute (err u114))
(define-constant err-not-arbitrator (err u115))
(define-constant err-contract-paused (err u116))
(define-constant err-invalid-deadline (err u117))
(define-constant err-payment-failed (err u118))

;; Job status constants
(define-constant status-open u1)
(define-constant status-accepted u2)
(define-constant status-in-progress u3)
(define-constant status-completed u4)
(define-constant status-approved u5)
(define-constant status-cancelled u6)
(define-constant status-disputed u7)

;; Data Variables
(define-data-var job-counter uint u0)
(define-data-var milestone-counter uint u0)
(define-data-var dispute-counter uint u0)
(define-data-var platform-fee-percentage uint u250) ;; 2.5% represented as basis points
(define-data-var total-platform-fees uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map jobs
  { job-id: uint }
  {
    client: principal,
    freelancer: (optional principal),
    title: (string-ascii 100),
    description: (string-ascii 500),
    payment-amount: uint,
    escrow-amount: uint,
    status: uint,
    deadline: uint,
    created-at: uint,
    completed-at: (optional uint),
    has-dispute: bool
  }
)

(define-map milestones
  { milestone-id: uint }
  {
    job-id: uint,
    description: (string-ascii 300),
    payment-amount: uint,
    status: uint,
    completed-at: (optional uint),
    approved-at: (optional uint)
  }
)

(define-map job-milestones
  { job-id: uint }
  { milestone-ids: (list 20 uint) }
)

(define-map disputes
  { dispute-id: uint }
  {
    job-id: uint,
    milestone-id: (optional uint),
    raised-by: principal,
    reason: (string-ascii 500),
    evidence: (string-ascii 500),
    status: uint,
    resolved-by: (optional principal),
    resolution: (optional (string-ascii 500)),
    created-at: uint,
    resolved-at: (optional uint)
  }
)

(define-map arbitrators
  { arbitrator: principal }
  { authorized: bool }
)

(define-map freelancer-earnings
  { freelancer: principal }
  { available-balance: uint, total-earned: uint }
)

(define-map client-refunds
  { client: principal }
  { available-balance: uint }
)

(define-map job-disputes
  { job-id: uint }
  { dispute-id: uint }
)

;; Private Functions
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount (var-get platform-fee-percentage)) u10000)
)

(define-private (is-job-owner (job-id uint) (user principal))
  (match (map-get? jobs { job-id: job-id })
    job-data (is-eq (get client job-data) user)
    false
  )
)

(define-private (is-job-freelancer (job-id uint) (user principal))
  (match (map-get? jobs { job-id: job-id })
    job-data
      (match (get freelancer job-data)
        freelancer-principal (is-eq freelancer-principal user)
        false
      )
    false
  )
)

(define-private (update-freelancer-earnings (freelancer principal) (amount uint))
  (let
    (
      (current-earnings (default-to { available-balance: u0, total-earned: u0 }
        (map-get? freelancer-earnings { freelancer: freelancer })))
    )
    (map-set freelancer-earnings
      { freelancer: freelancer }
      {
        available-balance: (+ (get available-balance current-earnings) amount),
        total-earned: (+ (get total-earned current-earnings) amount)
      }
    )
  )
)

;; Read-only Functions
(define-read-only (get-job (job-id uint))
  (map-get? jobs { job-id: job-id })
)

(define-read-only (get-milestone (milestone-id uint))
  (map-get? milestones { milestone-id: milestone-id })
)

(define-read-only (get-job-milestones (job-id uint))
  (map-get? job-milestones { job-id: job-id })
)

(define-read-only (get-dispute (dispute-id uint))
  (map-get? disputes { dispute-id: dispute-id })
)

(define-read-only (get-job-dispute (job-id uint))
  (map-get? job-disputes { job-id: job-id })
)

(define-read-only (get-freelancer-earnings (freelancer principal))
  (default-to { available-balance: u0, total-earned: u0 }
    (map-get? freelancer-earnings { freelancer: freelancer }))
)

(define-read-only (get-client-refunds (client principal))
  (default-to { available-balance: u0 }
    (map-get? client-refunds { client: client }))
)

(define-read-only (is-arbitrator (user principal))
  (default-to false
    (get authorized (map-get? arbitrators { arbitrator: user })))
)

(define-read-only (get-platform-fee-percentage)
  (var-get platform-fee-percentage)
)

(define-read-only (get-total-platform-fees)
  (var-get total-platform-fees)
)

(define-read-only (get-job-counter)
  (var-get job-counter)
)

(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Public Functions - Administrative
(define-public (set-platform-fee (new-fee uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
    (var-set platform-fee-percentage new-fee)
    (ok true)
  )
)

(define-public (add-arbitrator (arbitrator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set arbitrators { arbitrator: arbitrator } { authorized: true })
    (ok true)
  )
)

(define-public (remove-arbitrator (arbitrator principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set arbitrators { arbitrator: arbitrator } { authorized: false })
    (ok true)
  )
)

(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

(define-public (withdraw-platform-fees (amount uint))
  (let
    (
      (available-fees (var-get total-platform-fees))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount available-fees) err-insufficient-funds)
    (try! (stx-transfer? amount (as-contract tx-sender) contract-owner))
    (var-set total-platform-fees (- available-fees amount))
    (ok true)
  )
)

;; Public Functions - Job Management
(define-public (create-job (title (string-ascii 100)) (description (string-ascii 500)) (payment-amount uint) (deadline uint))
  (let
    (
      (new-job-id (+ (var-get job-counter) u1))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> payment-amount u0) err-invalid-amount)
    (asserts! (> deadline stacks-block-height) err-invalid-deadline)
    
    (map-set jobs
      { job-id: new-job-id }
      {
        client: tx-sender,
        freelancer: none,
        title: title,
        description: description,
        payment-amount: payment-amount,
        escrow-amount: u0,
        status: status-open,
        deadline: deadline,
        created-at: stacks-block-height,
        completed-at: none,
        has-dispute: false
      }
    )
    
    (var-set job-counter new-job-id)
    (ok new-job-id)
  )
)

(define-public (accept-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq (get status job) status-open) err-invalid-status)
    (asserts! (is-none (get freelancer job)) err-already-accepted)
    (asserts! (not (is-eq tx-sender (get client job))) err-unauthorized)
    
    (map-set jobs
      { job-id: job-id }
      (merge job { freelancer: (some tx-sender), status: status-accepted })
    )
    (ok true)
  )
)

(define-public (deposit-escrow (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (payment-amount (get payment-amount job))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get client job)) err-not-client)
    (asserts! (is-eq (get status job) status-accepted) err-invalid-status)
    (asserts! (is-eq (get escrow-amount job) u0) err-already-exists)
    
    (try! (stx-transfer? payment-amount tx-sender (as-contract tx-sender)))
    
    (map-set jobs
      { job-id: job-id }
      (merge job { escrow-amount: payment-amount, status: status-in-progress })
    )
    (ok true)
  )
)

(define-public (complete-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-job-freelancer job-id tx-sender) err-not-freelancer)
    (asserts! (is-eq (get status job) status-in-progress) err-invalid-status)
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: status-completed, completed-at: (some stacks-block-height) })
    )
    (ok true)
  )
)

(define-public (approve-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (escrow-amount (get escrow-amount job))
      (platform-fee (calculate-platform-fee escrow-amount))
      (freelancer-payment (- escrow-amount platform-fee))
      (freelancer (unwrap! (get freelancer job) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get client job)) err-not-client)
    (asserts! (is-eq (get status job) status-completed) err-invalid-status)
    (asserts! (> escrow-amount u0) err-insufficient-funds)
    
    (update-freelancer-earnings freelancer freelancer-payment)
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: status-approved, escrow-amount: u0 })
    )
    (ok true)
  )
)

(define-public (cancel-job (job-id uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (escrow-amount (get escrow-amount job))
      (client (get client job))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender client) err-not-client)
    (asserts! (or (is-eq (get status job) status-open) (is-eq (get status job) status-accepted)) err-invalid-status)
    
    (if (> escrow-amount u0)
      (let
        (
          (current-refunds (default-to { available-balance: u0 }
            (map-get? client-refunds { client: client })))
        )
        (map-set client-refunds
          { client: client }
          { available-balance: (+ (get available-balance current-refunds) escrow-amount) }
        )
      )
      true
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: status-cancelled, escrow-amount: u0 })
    )
    (ok true)
  )
)

;; Public Functions - Milestone Management
(define-public (create-milestone (job-id uint) (description (string-ascii 300)) (payment-amount uint))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (new-milestone-id (+ (var-get milestone-counter) u1))
      (current-milestones (default-to { milestone-ids: (list ) }
        (map-get? job-milestones { job-id: job-id })))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get client job)) err-not-client)
    (asserts! (> payment-amount u0) err-invalid-amount)
    
    (map-set milestones
      { milestone-id: new-milestone-id }
      {
        job-id: job-id,
        description: description,
        payment-amount: payment-amount,
        status: status-open,
        completed-at: none,
        approved-at: none
      }
    )
    
    (map-set job-milestones
      { job-id: job-id }
      { milestone-ids: (unwrap! (as-max-len? (append (get milestone-ids current-milestones) new-milestone-id) u20) err-invalid-amount) }
    )
    
    (var-set milestone-counter new-milestone-id)
    (ok new-milestone-id)
  )
)

(define-public (complete-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-milestone-not-found))
      (job-id (get job-id milestone))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-job-freelancer job-id tx-sender) err-not-freelancer)
    (asserts! (is-eq (get status milestone) status-open) err-invalid-status)
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { status: status-completed, completed-at: (some stacks-block-height) })
    )
    (ok true)
  )
)

(define-public (approve-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones { milestone-id: milestone-id }) err-milestone-not-found))
      (job-id (get job-id milestone))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (payment-amount (get payment-amount milestone))
      (platform-fee (calculate-platform-fee payment-amount))
      (freelancer-payment (- payment-amount platform-fee))
      (freelancer (unwrap! (get freelancer job) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-eq tx-sender (get client job)) err-not-client)
    (asserts! (is-eq (get status milestone) status-completed) err-invalid-status)
    (asserts! (>= (get escrow-amount job) payment-amount) err-insufficient-funds)
    
    (update-freelancer-earnings freelancer freelancer-payment)
    (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
    
    (map-set milestones
      { milestone-id: milestone-id }
      (merge milestone { status: status-approved, approved-at: (some stacks-block-height) })
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job { escrow-amount: (- (get escrow-amount job) payment-amount) })
    )
    (ok true)
  )
)

;; Public Functions - Dispute Management
(define-public (raise-dispute (job-id uint) (reason (string-ascii 500)) (evidence (string-ascii 500)))
  (let
    (
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (new-dispute-id (+ (var-get dispute-counter) u1))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (not (get has-dispute job)) err-dispute-exists)
    (asserts!
      (or (is-eq tx-sender (get client job))
          (is-job-freelancer job-id tx-sender))
      err-unauthorized
    )
    
    (map-set disputes
      { dispute-id: new-dispute-id }
      {
        job-id: job-id,
        milestone-id: none,
        raised-by: tx-sender,
        reason: reason,
        evidence: evidence,
        status: status-open,
        resolved-by: none,
        resolution: none,
        created-at: stacks-block-height,
        resolved-at: none
      }
    )
    
    (map-set job-disputes
      { job-id: job-id }
      { dispute-id: new-dispute-id }
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: status-disputed, has-dispute: true })
    )
    
    (var-set dispute-counter new-dispute-id)
    (ok new-dispute-id)
  )
)

(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 500)) (award-to-freelancer bool))
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) err-not-found))
      (job-id (get job-id dispute))
      (job (unwrap! (map-get? jobs { job-id: job-id }) err-not-found))
      (escrow-amount (get escrow-amount job))
      (platform-fee (calculate-platform-fee escrow-amount))
      (net-amount (- escrow-amount platform-fee))
      (freelancer (unwrap! (get freelancer job) err-not-found))
      (client (get client job))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-arbitrator tx-sender) err-not-arbitrator)
    (asserts! (is-eq (get status dispute) status-open) err-invalid-status)
    
    (if award-to-freelancer
      (begin
        (update-freelancer-earnings freelancer net-amount)
        (var-set total-platform-fees (+ (var-get total-platform-fees) platform-fee))
      )
      (let
        (
          (current-refunds (default-to { available-balance: u0 }
            (map-get? client-refunds { client: client })))
        )
        (map-set client-refunds
          { client: client }
          { available-balance: (+ (get available-balance current-refunds) escrow-amount) }
        )
      )
    )
    
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute {
        status: status-approved,
        resolved-by: (some tx-sender),
        resolution: (some resolution),
        resolved-at: (some stacks-block-height)
      })
    )
    
    (map-set jobs
      { job-id: job-id }
      (merge job { status: status-approved, escrow-amount: u0 })
    )
    (ok true)
  )
)

;; Public Functions - Withdrawals
(define-public (withdraw-earnings (amount uint))
  (let
    (
      (earnings (get-freelancer-earnings tx-sender))
      (available-balance (get available-balance earnings))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (<= amount available-balance) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set freelancer-earnings
      { freelancer: tx-sender }
      (merge earnings { available-balance: (- available-balance amount) })
    )
    (ok true)
  )
)

(define-public (withdraw-refund (amount uint))
  (let
    (
      (refunds (get-client-refunds tx-sender))
      (available-balance (get available-balance refunds))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (<= amount available-balance) err-insufficient-funds)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (as-contract (stx-transfer? amount tx-sender tx-sender)))
    
    (map-set client-refunds
      { client: tx-sender }
      { available-balance: (- available-balance amount) }
    )
    (ok true)
  )
)

;; title: escrow-platform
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

