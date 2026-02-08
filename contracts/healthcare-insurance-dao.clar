;; Healthcare Insurance DAO
;; A decentralized autonomous organization for collective healthcare coverage
;; Members pool funds and vote democratically on medical claim approvals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-insufficient-stake (err u103))
(define-constant err-claim-not-found (err u104))
(define-constant err-voting-closed (err u105))
(define-constant err-voting-active (err u106))
(define-constant err-already-voted (err u107))
(define-constant err-claim-not-approved (err u108))
(define-constant err-claim-already-executed (err u109))
(define-constant err-insufficient-pool-balance (err u110))
(define-constant err-invalid-amount (err u111))
(define-constant err-cooldown-active (err u112))
(define-constant err-no-stake (err u113))
(define-constant err-claim-amount-too-high (err u114))
(define-constant err-contract-paused (err u115))

;; Configuration constants
(define-constant min-stake u100000000) ;; 100 STX in microSTX
(define-constant voting-period u1008) ;; ~7 days in blocks
(define-constant approval-threshold u60) ;; 60% approval needed
(define-constant withdrawal-cooldown u144) ;; ~1 day in blocks
(define-constant max-claim-amount u100000000000) ;; 100,000 STX max per claim

;; Data Variables
(define-data-var total-members uint u0)
(define-data-var claim-nonce uint u0)
(define-data-var contract-paused bool false)

;; Data Maps
(define-map members
  principal
  {
    total-contribution: uint,
    joined-at: uint,
    last-withdrawal-request: uint
  }
)

(define-map claims
  uint
  {
    claimant: principal,
    amount: uint,
    description: (string-ascii 256),
    submitted-at: uint,
    voting-ends-at: uint,
    votes-for: uint,
    votes-against: uint,
    total-voting-weight: uint,
    executed: bool,
    approved: bool
  }
)

(define-map votes
  { claim-id: uint, voter: principal }
  { vote: bool, weight: uint }
)

;; Private Functions

(define-private (calculate-pool-balance)
  (stx-get-balance (as-contract tx-sender))
)

(define-private (is-member (account principal))
  (is-some (map-get? members account))
)

(define-private (has-voted (claim-id uint) (voter principal))
  (is-some (map-get? votes { claim-id: claim-id, voter: voter }))
)

(define-private (calculate-approval-percentage (votes-for uint) (total-weight uint))
  (if (is-eq total-weight u0)
    u0
    (/ (* votes-for u100) total-weight)
  )
)

;; Read-Only Functions

(define-read-only (get-member (account principal))
  (map-get? members account)
)

(define-read-only (get-claim (claim-id uint))
  (map-get? claims claim-id)
)

(define-read-only (get-vote (claim-id uint) (voter principal))
  (map-get? votes { claim-id: claim-id, voter: voter })
)

(define-read-only (get-pool-balance)
  (ok (calculate-pool-balance))
)

(define-read-only (get-total-members)
  (ok (var-get total-members))
)

(define-read-only (get-claim-nonce)
  (ok (var-get claim-nonce))
)

(define-read-only (is-contract-paused)
  (ok (var-get contract-paused))
)

(define-read-only (get-min-stake)
  (ok min-stake)
)

(define-read-only (get-voting-period)
  (ok voting-period)
)

(define-read-only (get-approval-threshold)
  (ok approval-threshold)
)

(define-read-only (check-membership (account principal))
  (ok (is-member account))
)

(define-read-only (get-claim-status (claim-id uint))
  (match (map-get? claims claim-id)
    claim-data
    (ok {
      executed: (get executed claim-data),
      approved: (get approved claim-data),
      voting-ends-at: (get voting-ends-at claim-data)
    })
    (err err-claim-not-found)
  )
)

(define-read-only (get-dao-stats)
  (ok {
    total-members: (var-get total-members),
    pool-balance: (calculate-pool-balance),
    total-claims: (var-get claim-nonce),
    contract-paused: (var-get contract-paused)
  })
)

;; Public Functions

(define-public (join-dao (stake-amount uint))
  (let
    (
      (sender tx-sender)
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (not (is-member sender)) err-already-member)
    (asserts! (>= stake-amount min-stake) err-insufficient-stake)
    
    (try! (stx-transfer? stake-amount sender (as-contract tx-sender)))
    
    (map-set members sender {
      total-contribution: stake-amount,
      joined-at: stacks-block-height,
      last-withdrawal-request: u0
    })
    
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

(define-public (add-contribution (amount uint))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> amount u0) err-invalid-amount)
    
    (try! (stx-transfer? amount sender (as-contract tx-sender)))
    
    (map-set members sender
      (merge member-data {
        total-contribution: (+ (get total-contribution member-data) amount)
      })
    )
    (ok true)
  )
)

(define-public (submit-claim (amount uint) (description (string-ascii 256)))
  (let
    (
      (sender tx-sender)
      (new-claim-id (var-get claim-nonce))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-member sender) err-not-member)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (<= amount max-claim-amount) err-claim-amount-too-high)
    (asserts! (<= amount (calculate-pool-balance)) err-insufficient-pool-balance)
    
    (map-set claims new-claim-id {
      claimant: sender,
      amount: amount,
      description: description,
      submitted-at: stacks-block-height,
      voting-ends-at: (+ stacks-block-height voting-period),
      votes-for: u0,
      votes-against: u0,
      total-voting-weight: u0,
      executed: false,
      approved: false
    })
    
    (var-set claim-nonce (+ new-claim-id u1))
    (ok new-claim-id)
  )
)

(define-public (vote-on-claim (claim-id uint) (approve bool))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found))
      (vote-weight (get total-contribution member-data))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (< stacks-block-height (get voting-ends-at claim-data)) err-voting-closed)
    (asserts! (not (has-voted claim-id sender)) err-already-voted)
    
    (map-set votes { claim-id: claim-id, voter: sender } {
      vote: approve,
      weight: vote-weight
    })
    
    (map-set claims claim-id
      (merge claim-data {
        votes-for: (if approve 
          (+ (get votes-for claim-data) vote-weight)
          (get votes-for claim-data)
        ),
        votes-against: (if approve
          (get votes-against claim-data)
          (+ (get votes-against claim-data) vote-weight)
        ),
        total-voting-weight: (+ (get total-voting-weight claim-data) vote-weight)
      })
    )
    
    (ok true)
  )
)

(define-public (execute-claim (claim-id uint))
  (let
    (
      (claim-data (unwrap! (map-get? claims claim-id) err-claim-not-found))
      (approval-pct (calculate-approval-percentage 
        (get votes-for claim-data) 
        (get total-voting-weight claim-data)
      ))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (>= stacks-block-height (get voting-ends-at claim-data)) err-voting-active)
    (asserts! (not (get executed claim-data)) err-claim-already-executed)
    (asserts! (>= approval-pct approval-threshold) err-claim-not-approved)
    
    (map-set claims claim-id
      (merge claim-data {
        executed: true,
        approved: true
      })
    )
    
    (try! (as-contract (stx-transfer? 
      (get amount claim-data) 
      tx-sender 
      (get claimant claim-data)
    )))
    
    (ok true)
  )
)

(define-public (withdraw-stake (amount uint))
  (let
    (
      (sender tx-sender)
      (member-data (unwrap! (map-get? members sender) err-not-member))
      (current-contribution (get total-contribution member-data))
      (last-request (get last-withdrawal-request member-data))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (> current-contribution u0) err-no-stake)
    (asserts! (<= amount current-contribution) err-invalid-amount)
    (asserts! (>= (- stacks-block-height last-request) withdrawal-cooldown) err-cooldown-active)
    
    (try! (as-contract (stx-transfer? amount tx-sender sender)))
    
    (map-set members sender
      (merge member-data {
        total-contribution: (- current-contribution amount),
        last-withdrawal-request: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Admin Functions

(define-public (toggle-pause)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused (not (var-get contract-paused)))
    (ok true)
  )
)

