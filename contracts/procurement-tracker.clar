;; ProcureNet - Blockchain Procurement Tracker
;; A comprehensive smart contract for transparent and corruption-resistant procurement management
;; Tracks the entire procurement lifecycle from tender creation to contract completion

;; Define procurement status constants
(define-constant STATUS-DRAFT u0)
(define-constant STATUS-PUBLISHED u1)
(define-constant STATUS-BIDDING u2)
(define-constant STATUS-EVALUATION u3)
(define-constant STATUS-AWARDED u4)
(define-constant STATUS-COMPLETED u5)
(define-constant STATUS-CANCELLED u6)

;; Define bid status constants
(define-constant BID-SUBMITTED u0)
(define-constant BID-EVALUATED u1)
(define-constant BID-AWARDED u2)
(define-constant BID-REJECTED u3)

;; Define error constants
(define-constant ERR-NOT-FOUND (err u404))
(define-constant ERR-UNAUTHORIZED (err u403))
(define-constant ERR-INVALID-STATUS (err u400))
(define-constant ERR-INVALID-AMOUNT (err u401))
(define-constant ERR-ALREADY-EXISTS (err u409))
(define-constant ERR-DEADLINE-PASSED (err u410))
(define-constant ERR-INVALID-BID (err u411))
(define-constant ERR-NOT-REGISTERED (err u412))

;; Data variable for tracking procurement counter
(define-data-var procurement-counter uint u0)
(define-data-var bid-counter uint u0)

;; Define procurement data structure
(define-map procurements
  { procurement-id: uint }
  {
    title: (string-ascii 100),
    description: (string-ascii 500),
    authority: principal,
    status: uint,
    budget: uint,
    requirements: (string-ascii 300),
    created-at: uint,
    deadline: uint,
    awarded-at: (optional uint),
    winner: (optional principal),
    winning-amount: (optional uint),
    bid-count: uint,
    total-bids-value: uint
  }
)

;; Define bid data structure
(define-map bids
  { bid-id: uint }
  {
    procurement-id: uint,
    bidder: principal,
    amount: uint,
    proposal: (string-ascii 300),
    submitted-at: uint,
    status: uint,
    evaluation-score: (optional uint),
    evaluated-at: (optional uint),
    notes: (optional (string-ascii 200))
  }
)

;; Define authority data structure for access control
(define-map authorities
  { authority: principal }
  {
    is-registered: bool,
    reputation-score: uint,
    active-procurements: uint,
    total-procurements: uint,
    registered-at: uint
  }
)

;; Map to track bids per procurement
(define-map procurement-bids
  { procurement-id: uint, bidder: principal }
  { bid-id: uint }
)

;; Map to track authority procurements
(define-map authority-procurements
  { authority: principal, procurement-id: uint }
  { created-at: uint }
)

;; Public function to register as a procurement authority
(define-public (register-authority)
  (let (
    (caller tx-sender)
  )
    (asserts! (is-none (map-get? authorities { authority: caller })) ERR-ALREADY-EXISTS)
    (map-set authorities
      { authority: caller }
      {
        is-registered: true,
        reputation-score: u100,
        active-procurements: u0,
        total-procurements: u0,
        registered-at: stacks-block-height
      }
    )
    (ok true)
  )
)

;; Public function to create a new procurement
(define-public (create-procurement 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (budget uint)
  (requirements (string-ascii 300))
  (deadline-blocks uint)
)
  (let (
    (caller tx-sender)
    (procurement-id (+ (var-get procurement-counter) u1))
    (current-height stacks-block-height)
    (deadline-height (+ current-height deadline-blocks))
    (authority-data (map-get? authorities { authority: caller }))
  )
    ;; Verify caller is registered authority
    (asserts! (is-some authority-data) ERR-NOT-REGISTERED)
    (asserts! (get is-registered (unwrap! authority-data ERR-NOT-REGISTERED)) ERR-UNAUTHORIZED)
    
    ;; Validate inputs
    (asserts! (> budget u0) ERR-INVALID-AMOUNT)
    (asserts! (> deadline-blocks u0) ERR-INVALID-AMOUNT)
    
    ;; Create procurement record
    (map-set procurements
      { procurement-id: procurement-id }
      {
        title: title,
        description: description,
        authority: caller,
        status: STATUS-DRAFT,
        budget: budget,
        requirements: requirements,
        created-at: current-height,
        deadline: deadline-height,
        awarded-at: none,
        winner: none,
        winning-amount: none,
        bid-count: u0,
        total-bids-value: u0
      }
    )
    
    ;; Track authority procurement
    (map-set authority-procurements
      { authority: caller, procurement-id: procurement-id }
      { created-at: current-height }
    )
    
    ;; Update authority stats
    (map-set authorities
      { authority: caller }
      (merge (unwrap! authority-data ERR-NOT-REGISTERED)
        {
          active-procurements: (+ (get active-procurements (unwrap! authority-data ERR-NOT-REGISTERED)) u1),
          total-procurements: (+ (get total-procurements (unwrap! authority-data ERR-NOT-REGISTERED)) u1)
        }
      )
    )
    
    ;; Update procurement counter
    (var-set procurement-counter procurement-id)
    
    (ok procurement-id)
  )
)

;; Public function to publish a procurement (make it available for bidding)
(define-public (publish-procurement (procurement-id uint))
  (let (
    (caller tx-sender)
    (procurement-data (map-get? procurements { procurement-id: procurement-id }))
  )
    (asserts! (is-some procurement-data) ERR-NOT-FOUND)
    (let (
      (procurement (unwrap! procurement-data ERR-NOT-FOUND))
    )
      ;; Verify caller is the authority who created this procurement
      (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
      
      ;; Verify current status is draft
      (asserts! (is-eq (get status procurement) STATUS-DRAFT) ERR-INVALID-STATUS)
      
      ;; Update status to published
      (map-set procurements
        { procurement-id: procurement-id }
        (merge procurement { status: STATUS-PUBLISHED })
      )
      
      (ok true)
    )
  )
)

;; Public function to start bidding period
(define-public (start-bidding (procurement-id uint))
  (let (
    (caller tx-sender)
    (procurement-data (map-get? procurements { procurement-id: procurement-id }))
  )
    (asserts! (is-some procurement-data) ERR-NOT-FOUND)
    (let (
      (procurement (unwrap! procurement-data ERR-NOT-FOUND))
    )
      ;; Verify caller is the authority
      (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
      
      ;; Verify current status is published
      (asserts! (is-eq (get status procurement) STATUS-PUBLISHED) ERR-INVALID-STATUS)
      
      ;; Update status to bidding
      (map-set procurements
        { procurement-id: procurement-id }
        (merge procurement { status: STATUS-BIDDING })
      )
      
      (ok true)
    )
  )
)

;; Public function to submit a bid
(define-public (submit-bid 
  (procurement-id uint)
  (amount uint)
  (proposal (string-ascii 300))
)
  (let (
    (caller tx-sender)
    (bid-id (+ (var-get bid-counter) u1))
    (current-height stacks-block-height)
    (procurement-data (map-get? procurements { procurement-id: procurement-id }))
  )
    (asserts! (is-some procurement-data) ERR-NOT-FOUND)
    (let (
      (procurement (unwrap! procurement-data ERR-NOT-FOUND))
      (existing-bid (map-get? procurement-bids { procurement-id: procurement-id, bidder: caller }))
    )
      ;; Verify procurement is in bidding status
      (asserts! (is-eq (get status procurement) STATUS-BIDDING) ERR-INVALID-STATUS)
      
      ;; Verify deadline hasn't passed
      (asserts! (< current-height (get deadline procurement)) ERR-DEADLINE-PASSED)
      
      ;; Verify bid amount is valid
      (asserts! (> amount u0) ERR-INVALID-AMOUNT)
      (asserts! (<= amount (get budget procurement)) ERR-INVALID-AMOUNT)
      
      ;; Verify bidder hasn't already bid (one bid per bidder)
      (asserts! (is-none existing-bid) ERR-ALREADY-EXISTS)
      
      ;; Create bid record
      (map-set bids
        { bid-id: bid-id }
        {
          procurement-id: procurement-id,
          bidder: caller,
          amount: amount,
          proposal: proposal,
          submitted-at: current-height,
          status: BID-SUBMITTED,
          evaluation-score: none,
          evaluated-at: none,
          notes: none
        }
      )
      
      ;; Track bid for this procurement and bidder
      (map-set procurement-bids
        { procurement-id: procurement-id, bidder: caller }
        { bid-id: bid-id }
      )
      
      ;; Update procurement stats
      (map-set procurements
        { procurement-id: procurement-id }
        (merge procurement
          {
            bid-count: (+ (get bid-count procurement) u1),
            total-bids-value: (+ (get total-bids-value procurement) amount)
          }
        )
      )
      
      ;; Update bid counter
      (var-set bid-counter bid-id)
      
      (ok bid-id)
    )
  )
)

;; Public function to start evaluation period
(define-public (start-evaluation (procurement-id uint))
  (let (
    (caller tx-sender)
    (procurement-data (map-get? procurements { procurement-id: procurement-id }))
  )
    (asserts! (is-some procurement-data) ERR-NOT-FOUND)
    (let (
      (procurement (unwrap! procurement-data ERR-NOT-FOUND))
    )
      ;; Verify caller is the authority
      (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
      
      ;; Verify current status is bidding
      (asserts! (is-eq (get status procurement) STATUS-BIDDING) ERR-INVALID-STATUS)
      
      ;; Verify there are bids to evaluate
      (asserts! (> (get bid-count procurement) u0) ERR-INVALID-STATUS)
      
      ;; Update status to evaluation
      (map-set procurements
        { procurement-id: procurement-id }
        (merge procurement { status: STATUS-EVALUATION })
      )
      
      (ok true)
    )
  )
)

;; Public function to evaluate a bid
(define-public (evaluate-bid 
  (bid-id uint)
  (score uint)
  (notes (string-ascii 200))
)
  (let (
    (caller tx-sender)
    (current-height stacks-block-height)
    (bid-data (map-get? bids { bid-id: bid-id }))
  )
    (asserts! (is-some bid-data) ERR-NOT-FOUND)
    (let (
      (bid (unwrap! bid-data ERR-NOT-FOUND))
      (procurement-data (map-get? procurements { procurement-id: (get procurement-id bid) }))
    )
      (asserts! (is-some procurement-data) ERR-NOT-FOUND)
      (let (
        (procurement (unwrap! procurement-data ERR-NOT-FOUND))
      )
        ;; Verify caller is the authority
        (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
        
        ;; Verify procurement is in evaluation status
        (asserts! (is-eq (get status procurement) STATUS-EVALUATION) ERR-INVALID-STATUS)
        
        ;; Verify bid is submitted
        (asserts! (is-eq (get status bid) BID-SUBMITTED) ERR-INVALID-STATUS)
        
        ;; Verify score is valid (0-100)
        (asserts! (<= score u100) ERR-INVALID-AMOUNT)
        
        ;; Update bid with evaluation
        (map-set bids
          { bid-id: bid-id }
          (merge bid
            {
              status: BID-EVALUATED,
              evaluation-score: (some score),
              evaluated-at: (some current-height),
              notes: (some notes)
            }
          )
        )
        
        (ok true)
      )
    )
  )
)

;; Public function to award a contract to a winning bidder
(define-public (award-contract (bid-id uint))
  (let (
    (caller tx-sender)
    (current-height stacks-block-height)
    (bid-data (map-get? bids { bid-id: bid-id }))
  )
    (asserts! (is-some bid-data) ERR-NOT-FOUND)
    (let (
      (bid (unwrap! bid-data ERR-NOT-FOUND))
      (procurement-data (map-get? procurements { procurement-id: (get procurement-id bid) }))
    )
      (asserts! (is-some procurement-data) ERR-NOT-FOUND)
      (let (
        (procurement (unwrap! procurement-data ERR-NOT-FOUND))
      )
        ;; Verify caller is the authority
        (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
        
        ;; Verify procurement is in evaluation status
        (asserts! (is-eq (get status procurement) STATUS-EVALUATION) ERR-INVALID-STATUS)
        
        ;; Verify bid has been evaluated
        (asserts! (is-eq (get status bid) BID-EVALUATED) ERR-INVALID-STATUS)
        
        ;; Verify bid has an evaluation score
        (asserts! (is-some (get evaluation-score bid)) ERR-INVALID-BID)
        
        ;; Update bid status to awarded
        (map-set bids
          { bid-id: bid-id }
          (merge bid { status: BID-AWARDED })
        )
        
        ;; Update procurement with winner information
        (map-set procurements
          { procurement-id: (get procurement-id bid) }
          (merge procurement
            {
              status: STATUS-AWARDED,
              winner: (some (get bidder bid)),
              winning-amount: (some (get amount bid)),
              awarded-at: (some current-height)
            }
          )
        )
        
        (ok true)
      )
    )
  )
)

;; Public function to complete a procurement
(define-public (complete-procurement (procurement-id uint))
  (let (
    (caller tx-sender)
    (procurement-data (map-get? procurements { procurement-id: procurement-id }))
  )
    (asserts! (is-some procurement-data) ERR-NOT-FOUND)
    (let (
      (procurement (unwrap! procurement-data ERR-NOT-FOUND))
      (authority-data (map-get? authorities { authority: (get authority procurement) }))
    )
      ;; Verify caller is the authority
      (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
      
      ;; Verify current status is awarded
      (asserts! (is-eq (get status procurement) STATUS-AWARDED) ERR-INVALID-STATUS)
      
      ;; Update procurement status to completed
      (map-set procurements
        { procurement-id: procurement-id }
        (merge procurement { status: STATUS-COMPLETED })
      )
      
      ;; Update authority stats (reduce active procurements, increase reputation)
      (match authority-data
        authority-info
        (map-set authorities
          { authority: (get authority procurement) }
          (merge authority-info
            {
              active-procurements: (- (get active-procurements authority-info) u1),
              reputation-score: (if (<= (+ (get reputation-score authority-info) u5) u100)
                                (+ (get reputation-score authority-info) u5)
                                u100)
            }
          )
        )
        false
      )
      
      (ok true)
    )
  )
)

;; Public function to cancel a procurement
(define-public (cancel-procurement (procurement-id uint))
  (let (
    (caller tx-sender)
    (procurement-data (map-get? procurements { procurement-id: procurement-id }))
  )
    (asserts! (is-some procurement-data) ERR-NOT-FOUND)
    (let (
      (procurement (unwrap! procurement-data ERR-NOT-FOUND))
      (authority-data (map-get? authorities { authority: (get authority procurement) }))
    )
      ;; Verify caller is the authority
      (asserts! (is-eq caller (get authority procurement)) ERR-UNAUTHORIZED)
      
      ;; Verify current status allows cancellation (not completed)
      (asserts! (not (is-eq (get status procurement) STATUS-COMPLETED)) ERR-INVALID-STATUS)
      
      ;; Update procurement status to cancelled
      (map-set procurements
        { procurement-id: procurement-id }
        (merge procurement { status: STATUS-CANCELLED })
      )
      
      ;; Update authority stats if procurement was active
      (if (< (get status procurement) STATUS-COMPLETED)
        (match authority-data
          authority-info
          (map-set authorities
            { authority: (get authority procurement) }
            (merge authority-info
              {
                active-procurements: (- (get active-procurements authority-info) u1),
                reputation-score: (if (>= (get reputation-score authority-info) u10)
                                  (- (get reputation-score authority-info) u10)
                                  u0)
              }
            )
          )
          false
        )
        true
      )
      
      (ok true)
    )
  )
)

;; Read-only function to get procurement details
(define-read-only (get-procurement (procurement-id uint))
  (map-get? procurements { procurement-id: procurement-id })
)

;; Read-only function to get bid details
(define-read-only (get-bid (bid-id uint))
  (map-get? bids { bid-id: bid-id })
)

;; Read-only function to get authority details
(define-read-only (get-authority (authority-principal principal))
  (map-get? authorities { authority: authority-principal })
)

;; Read-only function to get bid for a specific bidder on a procurement
(define-read-only (get-bid-for-procurement (procurement-id uint) (bidder principal))
  (match (map-get? procurement-bids { procurement-id: procurement-id, bidder: bidder })
    bid-info (map-get? bids { bid-id: (get bid-id bid-info) })
    none
  )
)

;; Read-only function to get current counters
(define-read-only (get-counters)
  {
    procurement-counter: (var-get procurement-counter),
    bid-counter: (var-get bid-counter)
  }
)

;; Read-only function to check if a principal is registered authority
(define-read-only (is-registered-authority (authority-principal principal))
  (match (map-get? authorities { authority: authority-principal })
    authority-info (get is-registered authority-info)
    false
  )
)
