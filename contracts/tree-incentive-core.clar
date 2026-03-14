;; Tree Maintenance Incentive System
;; A smart contract that rewards verified tree planting and maintenance

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-checkpoint (err u104))
(define-constant err-already-verified (err u105))
(define-constant err-too-early (err u106))
(define-constant err-tree-dead (err u107))
(define-constant err-insufficient-balance (err u108))
(define-constant err-contract-paused (err u109))
(define-constant err-invalid-coordinates (err u110))
(define-constant err-invalid-species (err u111))

;; Checkpoint time requirements (in blocks, approximating days)
(define-constant checkpoint-1-blocks u4320)  ;; ~30 days
(define-constant checkpoint-2-blocks u12960) ;; ~90 days
(define-constant checkpoint-3-blocks u25920) ;; ~180 days
(define-constant checkpoint-4-blocks u52560) ;; ~365 days

;; Reward amounts per checkpoint
(define-constant reward-checkpoint-1 u10000000) ;; 10 tokens
(define-constant reward-checkpoint-2 u25000000) ;; 25 tokens
(define-constant reward-checkpoint-3 u50000000) ;; 50 tokens
(define-constant reward-checkpoint-4 u100000000) ;; 100 tokens

;; Bonus multipliers (in percentage)
(define-constant native-species-bonus u20) ;; 20% bonus
(define-constant climate-difficulty-bonus u30) ;; 30% bonus

;; Data Variables
(define-data-var tree-id-nonce uint u0)
(define-data-var total-trees-registered uint u0)
(define-data-var total-trees-surviving uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var contract-paused bool false)
(define-data-var token-reserve uint u1000000000000) ;; Initial reserve

;; Data Maps

;; Tree registry with comprehensive data
(define-map trees
  { tree-id: uint }
  {
    planter: principal,
    species: (string-ascii 50),
    latitude: int,
    longitude: int,
    planting-block: uint,
    is-native: bool,
    climate-difficulty: bool,
    is-alive: bool,
    checkpoint-1-verified: bool,
    checkpoint-2-verified: bool,
    checkpoint-3-verified: bool,
    checkpoint-4-verified: bool,
    checkpoint-1-block: uint,
    checkpoint-2-block: uint,
    checkpoint-3-block: uint,
    checkpoint-4-block: uint,
    total-rewards-earned: uint,
    last-verification-block: uint,
    verifier-notes: (string-ascii 200)
  }
)

;; Planter statistics and balances
(define-map planters
  { planter: principal }
  {
    trees-planted: uint,
    trees-surviving: uint,
    total-rewards: uint,
    registration-block: uint,
    reputation-score: uint
  }
)

;; Authorized verifiers
(define-map verifiers
  { verifier: principal }
  {
    authorized: bool,
    verification-count: uint,
    authorization-block: uint,
    authorized-by: principal
  }
)

;; Verification history log
(define-map verification-events
  { tree-id: uint, checkpoint: uint }
  {
    verifier: principal,
    verification-block: uint,
    health-status: (string-ascii 20),
    notes: (string-ascii 200),
    reward-amount: uint
  }
)

;; Tree ownership by planter
(define-map planter-trees
  { planter: principal, index: uint }
  { tree-id: uint }
)

;; Planter tree count
(define-map planter-tree-count
  { planter: principal }
  { count: uint }
)

;; Read-only functions

(define-read-only (get-tree-info (tree-id uint))
  (map-get? trees { tree-id: tree-id })
)

(define-read-only (get-planter-info (planter principal))
  (map-get? planters { planter: planter })
)

(define-read-only (get-verifier-info (verifier principal))
  (map-get? verifiers { verifier: verifier })
)

(define-read-only (get-verification-event (tree-id uint) (checkpoint uint))
  (map-get? verification-events { tree-id: tree-id, checkpoint: checkpoint })
)

(define-read-only (is-authorized-verifier (verifier principal))
  (default-to false
    (get authorized (map-get? verifiers { verifier: verifier }))
  )
)

(define-read-only (get-contract-stats)
  {
    total-trees: (var-get total-trees-registered),
    surviving-trees: (var-get total-trees-surviving),
    total-rewards: (var-get total-rewards-distributed),
    token-reserve: (var-get token-reserve),
    is-paused: (var-get contract-paused)
  }
)

(define-read-only (get-planter-tree-ids (planter principal) (start uint) (limit uint))
  (let
    (
      (total-count (default-to u0 (get count (map-get? planter-tree-count { planter: planter }))))
    )
    (map get-tree-id-at-index (list start))
  )
)

(define-read-only (calculate-reward-with-bonus (base-reward uint) (is-native bool) (climate-difficulty bool))
  (let
    (
      (native-multiplier (if is-native (+ u100 native-species-bonus) u100))
      (climate-multiplier (if climate-difficulty (+ u100 climate-difficulty-bonus) u100))
      (total-multiplier (* native-multiplier climate-multiplier))
    )
    (/ (* base-reward total-multiplier) u10000)
  )
)

(define-read-only (get-next-checkpoint-requirement (tree-id uint))
  (let
    (
      (tree-data (unwrap! (map-get? trees { tree-id: tree-id }) (err err-not-found)))
      (planting-block (get planting-block tree-data))
    )
    (if (not (get checkpoint-1-verified tree-data))
      (ok { checkpoint: u1, required-block: (+ planting-block checkpoint-1-blocks), reward: reward-checkpoint-1 })
      (if (not (get checkpoint-2-verified tree-data))
        (ok { checkpoint: u2, required-block: (+ planting-block checkpoint-2-blocks), reward: reward-checkpoint-2 })
        (if (not (get checkpoint-3-verified tree-data))
          (ok { checkpoint: u3, required-block: (+ planting-block checkpoint-3-blocks), reward: reward-checkpoint-3 })
          (if (not (get checkpoint-4-verified tree-data))
            (ok { checkpoint: u4, required-block: (+ planting-block checkpoint-4-blocks), reward: reward-checkpoint-4 })
            (ok { checkpoint: u0, required-block: u0, reward: u0 })
          )
        )
      )
    )
  )
)

;; Private functions

(define-private (get-tree-id-at-index (index uint))
  u0 ;; Placeholder
)

;; Public functions

;; Register a new tree
(define-public (register-tree 
  (species (string-ascii 50))
  (latitude int)
  (longitude int)
  (is-native bool)
  (climate-difficulty bool))
  (let
    (
      (new-tree-id (+ (var-get tree-id-nonce) u1))
      (current-block stacks-block-height)
      (planter-data (default-to
        { trees-planted: u0, trees-surviving: u0, total-rewards: u0, registration-block: current-block, reputation-score: u0 }
        (map-get? planters { planter: tx-sender })
      ))
      (tree-count-data (default-to { count: u0 } (map-get? planter-tree-count { planter: tx-sender })))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (and (> latitude (* -90 1000000)) (< latitude (* 90 1000000))) err-invalid-coordinates)
    (asserts! (and (> longitude (* -180 1000000)) (< longitude (* 180 1000000))) err-invalid-coordinates)
    (asserts! (> (len species) u0) err-invalid-species)
    
    ;; Create tree record
    (map-set trees
      { tree-id: new-tree-id }
      {
        planter: tx-sender,
        species: species,
        latitude: latitude,
        longitude: longitude,
        planting-block: current-block,
        is-native: is-native,
        climate-difficulty: climate-difficulty,
        is-alive: true,
        checkpoint-1-verified: false,
        checkpoint-2-verified: false,
        checkpoint-3-verified: false,
        checkpoint-4-verified: false,
        checkpoint-1-block: u0,
        checkpoint-2-block: u0,
        checkpoint-3-block: u0,
        checkpoint-4-block: u0,
        total-rewards-earned: u0,
        last-verification-block: current-block,
        verifier-notes: ""
      }
    )
    
    ;; Update planter stats
    (map-set planters
      { planter: tx-sender }
      (merge planter-data { trees-planted: (+ (get trees-planted planter-data) u1) })
    )
    
    ;; Add tree to planter's list
    (map-set planter-trees
      { planter: tx-sender, index: (get count tree-count-data) }
      { tree-id: new-tree-id }
    )
    
    (map-set planter-tree-count
      { planter: tx-sender }
      { count: (+ (get count tree-count-data) u1) }
    )
    
    ;; Update global counters
    (var-set tree-id-nonce new-tree-id)
    (var-set total-trees-registered (+ (var-get total-trees-registered) u1))
    (var-set total-trees-surviving (+ (var-get total-trees-surviving) u1))
    
    (ok new-tree-id)
  )
)

;; Verify tree health at checkpoint
(define-public (verify-tree-checkpoint
  (tree-id uint)
  (checkpoint uint)
  (is-healthy bool)
  (health-status (string-ascii 20))
  (notes (string-ascii 200)))
  (let
    (
      (tree-data (unwrap! (map-get? trees { tree-id: tree-id }) err-not-found))
      (planter (get planter tree-data))
      (planting-block (get planting-block tree-data))
      (current-block stacks-block-height)
      (planter-data (unwrap! (map-get? planters { planter: planter }) err-not-found))
    )
    (asserts! (not (var-get contract-paused)) err-contract-paused)
    (asserts! (is-authorized-verifier tx-sender) err-unauthorized)
    (asserts! (get is-alive tree-data) err-tree-dead)
    
    ;; Validate checkpoint and timing
    (asserts! (and (>= checkpoint u1) (<= checkpoint u4)) err-invalid-checkpoint)
    
    (if (is-eq checkpoint u1)
      (begin
        (asserts! (>= current-block (+ planting-block checkpoint-1-blocks)) err-too-early)
        (asserts! (not (get checkpoint-1-verified tree-data)) err-already-verified)
        (begin
          (if is-healthy
            (begin
              (unwrap-panic (distribute-checkpoint-reward tree-id planter checkpoint reward-checkpoint-1 tree-data))
              true
            )
            (begin
              (unwrap-panic (mark-tree-dead tree-id planter))
              true
            )
          )
          (map-set trees
            { tree-id: tree-id }
            (merge tree-data {
              checkpoint-1-verified: true,
              checkpoint-1-block: current-block,
              last-verification-block: current-block,
              verifier-notes: notes,
              is-alive: is-healthy
            })
          )
        )
      )
      (if (is-eq checkpoint u2)
        (begin
          (asserts! (>= current-block (+ planting-block checkpoint-2-blocks)) err-too-early)
          (asserts! (get checkpoint-1-verified tree-data) err-invalid-checkpoint)
          (asserts! (not (get checkpoint-2-verified tree-data)) err-already-verified)
          (begin
            (if is-healthy
              (begin
                (unwrap-panic (distribute-checkpoint-reward tree-id planter checkpoint reward-checkpoint-2 tree-data))
                true
              )
              (begin
                (unwrap-panic (mark-tree-dead tree-id planter))
                true
              )
            )
            (map-set trees
              { tree-id: tree-id }
              (merge tree-data {
                checkpoint-2-verified: true,
                checkpoint-2-block: current-block,
                last-verification-block: current-block,
                verifier-notes: notes,
                is-alive: is-healthy
              })
            )
          )
        )
        (if (is-eq checkpoint u3)
          (begin
            (asserts! (>= current-block (+ planting-block checkpoint-3-blocks)) err-too-early)
            (asserts! (get checkpoint-2-verified tree-data) err-invalid-checkpoint)
            (asserts! (not (get checkpoint-3-verified tree-data)) err-already-verified)
            (begin
              (if is-healthy
                (begin
                  (unwrap-panic (distribute-checkpoint-reward tree-id planter checkpoint reward-checkpoint-3 tree-data))
                  true
                )
                (begin
                  (unwrap-panic (mark-tree-dead tree-id planter))
                  true
                )
              )
              (map-set trees
                { tree-id: tree-id }
                (merge tree-data {
                  checkpoint-3-verified: true,
                  checkpoint-3-block: current-block,
                  last-verification-block: current-block,
                  verifier-notes: notes,
                  is-alive: is-healthy
                })
              )
            )
          )
          (begin
            (asserts! (>= current-block (+ planting-block checkpoint-4-blocks)) err-too-early)
            (asserts! (get checkpoint-3-verified tree-data) err-invalid-checkpoint)
            (asserts! (not (get checkpoint-4-verified tree-data)) err-already-verified)
            (begin
              (if is-healthy
                (begin
                  (unwrap-panic (distribute-checkpoint-reward tree-id planter checkpoint reward-checkpoint-4 tree-data))
                  true
                )
                (begin
                  (unwrap-panic (mark-tree-dead tree-id planter))
                  true
                )
              )
              (map-set trees
                { tree-id: tree-id }
                (merge tree-data {
                  checkpoint-4-verified: true,
                  checkpoint-4-block: current-block,
                  last-verification-block: current-block,
                  verifier-notes: notes,
                  is-alive: is-healthy
                })
              )
            )
          )
        )
      )
    )
    
    ;; Log verification event
    (map-set verification-events
      { tree-id: tree-id, checkpoint: checkpoint }
      {
        verifier: tx-sender,
        verification-block: current-block,
        health-status: health-status,
        notes: notes,
        reward-amount: (if is-healthy (calculate-reward-with-bonus
          (if (is-eq checkpoint u1) reward-checkpoint-1
            (if (is-eq checkpoint u2) reward-checkpoint-2
              (if (is-eq checkpoint u3) reward-checkpoint-3 reward-checkpoint-4)))
          (get is-native tree-data)
          (get climate-difficulty tree-data)) u0)
      }
    )
    
    ;; Update verifier stats
    (let
      (
        (verifier-data (unwrap! (map-get? verifiers { verifier: tx-sender }) err-unauthorized))
      )
      (map-set verifiers
        { verifier: tx-sender }
        (merge verifier-data { verification-count: (+ (get verification-count verifier-data) u1) })
      )
    )
    
    (ok true)
  )
)

;; Distribute checkpoint reward
(define-private (distribute-checkpoint-reward
  (tree-id uint)
  (planter principal)
  (checkpoint uint)
  (base-reward uint)
  (tree-data (tuple 
    (planter principal)
    (species (string-ascii 50))
    (latitude int)
    (longitude int)
    (planting-block uint)
    (is-native bool)
    (climate-difficulty bool)
    (is-alive bool)
    (checkpoint-1-verified bool)
    (checkpoint-2-verified bool)
    (checkpoint-3-verified bool)
    (checkpoint-4-verified bool)
    (checkpoint-1-block uint)
    (checkpoint-2-block uint)
    (checkpoint-3-block uint)
    (checkpoint-4-block uint)
    (total-rewards-earned uint)
    (last-verification-block uint)
    (verifier-notes (string-ascii 200))
  )))
  (let
    (
      (final-reward (calculate-reward-with-bonus base-reward (get is-native tree-data) (get climate-difficulty tree-data)))
      (current-reserve (var-get token-reserve))
      (planter-data (unwrap! (map-get? planters { planter: planter }) err-not-found))
    )
    (asserts! (>= current-reserve final-reward) err-insufficient-balance)
    
    ;; Update token reserve
    (var-set token-reserve (- current-reserve final-reward))
    
    ;; Update tree rewards
    (map-set trees
      { tree-id: tree-id }
      (merge tree-data { total-rewards-earned: (+ (get total-rewards-earned tree-data) final-reward) })
    )
    
    ;; Update planter rewards
    (map-set planters
      { planter: planter }
      (merge planter-data {
        total-rewards: (+ (get total-rewards planter-data) final-reward),
        reputation-score: (+ (get reputation-score planter-data) u10)
      })
    )
    
    ;; Update global stats
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) final-reward))
    
    (ok final-reward)
  )
)

;; Mark tree as dead
(define-private (mark-tree-dead (tree-id uint) (planter principal))
  (let
    (
      (planter-data (unwrap! (map-get? planters { planter: planter }) err-not-found))
    )
    ;; Update surviving count
    (map-set planters
      { planter: planter }
      (merge planter-data { trees-surviving: (if (> (get trees-surviving planter-data) u0) (- (get trees-surviving planter-data) u1) u0) })
    )
    
    (var-set total-trees-surviving (if (> (var-get total-trees-surviving) u0) (- (var-get total-trees-surviving) u1) u0))
    
    (ok true)
  )
)

;; Admin: Authorize verifier
(define-public (authorize-verifier (verifier principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers
      { verifier: verifier }
      {
        authorized: true,
        verification-count: u0,
        authorization-block: stacks-block-height,
        authorized-by: tx-sender
      }
    )
    (ok true)
  )
)

;; Admin: Revoke verifier
(define-public (revoke-verifier (verifier principal))
  (let
    (
      (verifier-data (unwrap! (map-get? verifiers { verifier: verifier }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set verifiers
      { verifier: verifier }
      (merge verifier-data { authorized: false })
    )
    (ok true)
  )
)

;; Admin: Pause contract
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Admin: Resume contract
(define-public (resume-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Admin: Add tokens to reserve
(define-public (add-to-reserve (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set token-reserve (+ (var-get token-reserve) amount))
    (ok true)
  )
)

;; title: tree-incentive-core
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

