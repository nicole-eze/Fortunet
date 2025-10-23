;; Decentralized Lottery Contract
;; A fair and transparent lottery system with multiple prize tiers

;; Error constants
(define-constant ERR-LOTTERY-NOT-FOUND (err u700))
(define-constant ERR-LOTTERY-ENDED (err u701))
(define-constant ERR-INSUFFICIENT-FUNDS (err u702))
(define-constant ERR-ALREADY-DRAWN (err u703))
(define-constant ERR-NOT-AUTHORIZED (err u704))
(define-constant ERR-INVALID-TICKET-PRICE (err u705))
(define-constant ERR-TOO-MANY-TICKETS (err u706))
(define-constant ERR-INVALID-PARAMETER (err u707))
(define-constant ERR-NO-TICKETS-SOLD (err u708))
(define-constant ERR-REFUND-NOT-AVAILABLE (err u709))

;; Constants
(define-constant MAX-TICKETS-PER-USER u100)
(define-constant LOTTERY-ACTIVE u0)
(define-constant LOTTERY-ENDED u1)
(define-constant LOTTERY-DRAWN u2)
(define-constant MIN-DURATION u10) ;; Minimum 10 blocks
(define-constant MAX-DURATION u52560) ;; ~1 year in blocks

;; Data variables
(define-data-var lottery-counter uint u0)
(define-data-var admin principal tx-sender)

;; Data maps
(define-map lotteries
  { lottery-id: uint }
  {
    creator: principal,
    ticket-price: uint,
    max-tickets: uint,
    tickets-sold: uint,
    end-block: uint,
    status: uint,
    prize-pool: uint,
    winner: (optional principal),
    created-at: uint
  }
)

(define-map tickets
  { lottery-id: uint, ticket-number: uint }
  { owner: principal, purchased-at: uint }
)

(define-map user-tickets
  { lottery-id: uint, user: principal }
  { count: uint, ticket-numbers: (list 100 uint) }
)

(define-map lottery-participants
  { lottery-id: uint }
  { participants: (list 1000 principal) }
)

;; Create a new lottery
(define-public (create-lottery 
  (ticket-price uint) 
  (max-tickets uint) 
  (duration uint)
)
  (let
    (
      (lottery-id (+ (var-get lottery-counter) u1))
      (end-block (+ block-height duration))
    )
    ;; Validate inputs
    (asserts! (> ticket-price u0) ERR-INVALID-TICKET-PRICE)
    (asserts! (> max-tickets u0) ERR-INVALID-PARAMETER)
    (asserts! (<= max-tickets u10000) ERR-TOO-MANY-TICKETS)
    (asserts! (>= duration MIN-DURATION) ERR-INVALID-PARAMETER)
    (asserts! (<= duration MAX-DURATION) ERR-INVALID-PARAMETER)
    
    (map-set lotteries
      { lottery-id: lottery-id }
      {
        creator: tx-sender,
        ticket-price: ticket-price,
        max-tickets: max-tickets,
        tickets-sold: u0,
        end-block: end-block,
        status: LOTTERY-ACTIVE,
        prize-pool: u0,
        winner: none,
        created-at: block-height
      }
    )
    
    (var-set lottery-counter lottery-id)
    (ok lottery-id)
  )
)

;; Buy lottery tickets
(define-public (buy-tickets (lottery-id uint) (ticket-count uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lotteries { lottery-id: lottery-id }) ERR-LOTTERY-NOT-FOUND))
      (user-ticket-data (default-to { count: u0, ticket-numbers: (list) } 
        (map-get? user-tickets { lottery-id: lottery-id, user: tx-sender })))
      (total-cost (* (get ticket-price lottery-data) ticket-count))
      (current-tickets (get tickets-sold lottery-data))
      (user-current-tickets (get count user-ticket-data))
      (existing-ticket-list (get ticket-numbers user-ticket-data))
      (existing-list-length (len existing-ticket-list))
    )
    ;; Validate lottery state
    (asserts! (> ticket-count u0) ERR-INVALID-PARAMETER)
    (asserts! (<= ticket-count u10) ERR-TOO-MANY-TICKETS) ;; Max 10 tickets per transaction
    (asserts! (is-eq (get status lottery-data) LOTTERY-ACTIVE) ERR-LOTTERY-ENDED)
    (asserts! (<= block-height (get end-block lottery-data)) ERR-LOTTERY-ENDED)
    
    ;; Validate ticket availability
    (asserts! (<= (+ current-tickets ticket-count) (get max-tickets lottery-data)) ERR-TOO-MANY-TICKETS)
    (asserts! (<= (+ user-current-tickets ticket-count) MAX-TICKETS-PER-USER) ERR-TOO-MANY-TICKETS)
    
    ;; CRITICAL: Ensure concatenated list won't exceed 100 elements
    (asserts! (<= (+ existing-list-length ticket-count) u100) ERR-TOO-MANY-TICKETS)
    
    ;; Validate sufficient funds
    (asserts! (>= (stx-get-balance tx-sender) total-cost) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer payment to contract
    (try! (stx-transfer? total-cost tx-sender (as-contract tx-sender)))
    
    ;; Generate ticket numbers and update records
    (let
      (
        (new-ticket-numbers (generate-ticket-numbers current-tickets ticket-count))
      )
      
      ;; Create individual ticket records
      (unwrap-panic (process-tickets lottery-id tx-sender new-ticket-numbers ticket-count))
      
      ;; Update user tickets with proper list concatenation
      (map-set user-tickets
        { lottery-id: lottery-id, user: tx-sender }
        {
          count: (+ user-current-tickets ticket-count),
          ticket-numbers: (unwrap-panic (as-max-len? (concat existing-ticket-list new-ticket-numbers) u100))
        }
      )
      
      ;; Update lottery data
      (map-set lotteries
        { lottery-id: lottery-id }
        (merge lottery-data {
          tickets-sold: (+ current-tickets ticket-count),
          prize-pool: (+ (get prize-pool lottery-data) total-cost)
        })
      )
      
      (ok new-ticket-numbers)
    )
  )
)

;; Helper function to generate ticket numbers (up to 10)
(define-private (generate-ticket-numbers (start uint) (count uint))
  (if (is-eq count u1)
    (list (+ start u0))
    (if (is-eq count u2)
      (list (+ start u0) (+ start u1))
      (if (is-eq count u3)
        (list (+ start u0) (+ start u1) (+ start u2))
        (if (is-eq count u4)
          (list (+ start u0) (+ start u1) (+ start u2) (+ start u3))
          (if (is-eq count u5)
            (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4))
            (if (is-eq count u6)
              (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5))
              (if (is-eq count u7)
                (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6))
                (if (is-eq count u8)
                  (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6) (+ start u7))
                  (if (is-eq count u9)
                    (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6) (+ start u7) (+ start u8))
                    (list (+ start u0) (+ start u1) (+ start u2) (+ start u3) (+ start u4) (+ start u5) (+ start u6) (+ start u7) (+ start u8) (+ start u9))
                  )
                )
              )
            )
          )
        )
      )
    )
  )
)

;; Helper function to process and create ticket records
(define-private (process-tickets 
  (lottery-id uint) 
  (owner principal) 
  (ticket-numbers (list 10 uint))
  (count uint)
)
  (begin
    (if (>= count u1) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u0)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u2) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u1)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u3) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u2)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u4) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u3)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u5) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u4)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u6) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u5)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u7) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u6)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u8) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u7)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u9) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u8)) } { owner: owner, purchased-at: block-height }) true)
    (if (>= count u10) (map-set tickets { lottery-id: lottery-id, ticket-number: (unwrap-panic (element-at ticket-numbers u9)) } { owner: owner, purchased-at: block-height }) true)
    (ok true)
  )
)

;; Draw lottery winner
(define-public (draw-winner (lottery-id uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lotteries { lottery-id: lottery-id }) ERR-LOTTERY-NOT-FOUND))
    )
    ;; Validate lottery can be drawn
    (asserts! (is-eq (get status lottery-data) LOTTERY-ACTIVE) ERR-ALREADY-DRAWN)
    (asserts! (> block-height (get end-block lottery-data)) ERR-LOTTERY-ENDED)
    (asserts! (> (get tickets-sold lottery-data) u0) ERR-NO-TICKETS-SOLD)
    
    (let
      (
        (tickets-sold (get tickets-sold lottery-data))
        (random-seed (+ block-height tickets-sold (unwrap-panic (get-block-info? time (- block-height u1)))))
        (winning-ticket (mod random-seed tickets-sold))
        (winner-data (unwrap! (map-get? tickets { lottery-id: lottery-id, ticket-number: winning-ticket }) ERR-LOTTERY-NOT-FOUND))
        (winner (get owner winner-data))
        (prize-amount (get prize-pool lottery-data))
      )
      
      ;; Validate winner data exists
      (asserts! (> prize-amount u0) ERR-INSUFFICIENT-FUNDS)
      
      ;; Transfer prize to winner
      (try! (as-contract (stx-transfer? prize-amount tx-sender winner)))
      
      ;; Update lottery status
      (map-set lotteries
        { lottery-id: lottery-id }
        (merge lottery-data {
          status: LOTTERY-DRAWN,
          winner: (some winner)
        })
      )
      
      (ok winner)
    )
  )
)

;; End lottery early (creator only)
(define-public (end-lottery (lottery-id uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lotteries { lottery-id: lottery-id }) ERR-LOTTERY-NOT-FOUND))
    )
    ;; Validate authorization and state
    (asserts! (is-eq tx-sender (get creator lottery-data)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status lottery-data) LOTTERY-ACTIVE) ERR-ALREADY-DRAWN)
    
    (map-set lotteries
      { lottery-id: lottery-id }
      (merge lottery-data { status: LOTTERY-ENDED, end-block: block-height })
    )
    
    (ok true)
  )
)

;; Refund tickets (if lottery cancelled by creator)
(define-public (claim-refund (lottery-id uint))
  (let
    (
      (lottery-data (unwrap! (map-get? lotteries { lottery-id: lottery-id }) ERR-LOTTERY-NOT-FOUND))
      (user-ticket-data (unwrap! (map-get? user-tickets { lottery-id: lottery-id, user: tx-sender }) ERR-LOTTERY-NOT-FOUND))
      (ticket-count (get count user-ticket-data))
      (refund-amount (* ticket-count (get ticket-price lottery-data)))
    )
    ;; Validate refund conditions
    (asserts! (is-eq (get status lottery-data) LOTTERY-ENDED) ERR-REFUND-NOT-AVAILABLE)
    (asserts! (is-none (get winner lottery-data)) ERR-ALREADY-DRAWN)
    (asserts! (> ticket-count u0) ERR-LOTTERY-NOT-FOUND)
    (asserts! (> refund-amount u0) ERR-INSUFFICIENT-FUNDS)
    
    ;; Validate contract has sufficient balance
    (asserts! (>= (stx-get-balance (as-contract tx-sender)) refund-amount) ERR-INSUFFICIENT-FUNDS)
    
    ;; Transfer refund
    (try! (as-contract (stx-transfer? refund-amount tx-sender tx-sender)))
    
    ;; Clear user tickets
    (map-delete user-tickets { lottery-id: lottery-id, user: tx-sender })
    
    (ok refund-amount)
  )
)

;; Read-only functions
(define-read-only (get-lottery (lottery-id uint))
  (map-get? lotteries { lottery-id: lottery-id })
)

(define-read-only (get-ticket (lottery-id uint) (ticket-number uint))
  (map-get? tickets { lottery-id: lottery-id, ticket-number: ticket-number })
)

(define-read-only (get-user-tickets (lottery-id uint) (user principal))
  (map-get? user-tickets { lottery-id: lottery-id, user: user })
)

(define-read-only (get-lottery-count)
  (var-get lottery-counter)
)

(define-read-only (is-lottery-active (lottery-id uint))
  (match (map-get? lotteries { lottery-id: lottery-id })
    lottery-data 
      (and 
        (is-eq (get status lottery-data) LOTTERY-ACTIVE)
        (<= block-height (get end-block lottery-data))
      )
    false
  )
)

(define-read-only (can-draw-winner (lottery-id uint))
  (match (map-get? lotteries { lottery-id: lottery-id })
    lottery-data 
      (and 
        (is-eq (get status lottery-data) LOTTERY-ACTIVE)
        (> block-height (get end-block lottery-data))
        (> (get tickets-sold lottery-data) u0)
      )
    false
  )
)

(define-read-only (get-lottery-stats (lottery-id uint))
  (match (map-get? lotteries { lottery-id: lottery-id })
    lottery-data 
      {
        tickets-remaining: (- (get max-tickets lottery-data) (get tickets-sold lottery-data)),
        time-remaining: (if (> (get end-block lottery-data) block-height) 
          (- (get end-block lottery-data) block-height) 
          u0),
        prize-pool: (get prize-pool lottery-data),
        tickets-sold: (get tickets-sold lottery-data)
      }
    { tickets-remaining: u0, time-remaining: u0, prize-pool: u0, tickets-sold: u0 }
  )
)

;; Get admin
(define-read-only (get-admin)
  (var-get admin)
)

;; Update admin (admin only)
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get admin)) ERR-NOT-AUTHORIZED)
    (var-set admin new-admin)
    (ok true)
  )
)
