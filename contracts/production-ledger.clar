;; Theatre Production Ledger Smart Contract
;; Manages theatrical productions, ticketing, and revenue distribution

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-ticket-sold (err u106))
(define-constant err-invalid-status (err u107))
(define-constant err-invalid-percentage (err u108))
(define-constant err-seat-unavailable (err u109))
(define-constant err-production-not-active (err u110))
(define-constant err-show-not-found (err u111))
(define-constant err-invalid-capacity (err u112))
(define-constant err-distribution-failed (err u113))

;; Production status values
(define-constant status-funding u1)
(define-constant status-rehearsal u2)
(define-constant status-active u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Ticket tier types
(define-constant tier-standard u1)
(define-constant tier-premium u2)
(define-constant tier-vip u3)

;; Data Variables
(define-data-var production-nonce uint u0)
(define-data-var ticket-nonce uint u0)
(define-data-var show-nonce uint u0)
(define-data-var stakeholder-nonce uint u0)
(define-data-var expense-nonce uint u0)

;; Data Maps

;; Production records
(define-map productions
  uint
  {
    title: (string-ascii 100),
    producer: principal,
    venue: (string-ascii 100),
    capacity: uint,
    start-date: uint,
    end-date: uint,
    status: uint,
    total-revenue: uint,
    total-expenses: uint,
    ticket-price-standard: uint,
    ticket-price-premium: uint,
    ticket-price-vip: uint,
    tickets-sold: uint,
    created-at: uint
  }
)

;; Show/Performance records
(define-map shows
  uint
  {
    production-id: uint,
    show-date: uint,
    start-time: uint,
    tickets-sold: uint,
    revenue: uint,
    attendance: uint,
    is-completed: bool
  }
)

;; Ticket records
(define-map tickets
  uint
  {
    production-id: uint,
    show-id: uint,
    owner: principal,
    seat-number: uint,
    tier: uint,
    price: uint,
    is-used: bool,
    purchased-at: uint
  }
)

;; Stakeholder records (cast, crew, investors)
(define-map stakeholders
  { production-id: uint, address: principal }
  {
    role: (string-ascii 50),
    share-percentage: uint,
    total-earned: uint,
    is-active: bool
  }
)

;; Expense records
(define-map expenses
  uint
  {
    production-id: uint,
    category: (string-ascii 50),
    amount: uint,
    description: (string-ascii 200),
    recorded-by: principal,
    recorded-at: uint
  }
)

;; Seat availability tracking
(define-map seat-reservations
  { production-id: uint, show-id: uint, seat-number: uint }
  { is-reserved: bool, ticket-id: uint }
)

;; Production to shows mapping
(define-map production-shows
  { production-id: uint, show-index: uint }
  uint
)

(define-map production-show-count
  uint
  uint
)

;; Helper functions

(define-private (is-producer (production-id uint) (caller principal))
  (match (map-get? productions production-id)
    production (is-eq (get producer production) caller)
    false
  )
)

(define-private (calculate-percentage (amount uint) (percentage uint))
  (/ (* amount percentage) u10000)
)

;; Read-only functions

(define-read-only (get-production (production-id uint))
  (ok (map-get? productions production-id))
)

(define-read-only (get-show (show-id uint))
  (ok (map-get? shows show-id))
)

(define-read-only (get-ticket (ticket-id uint))
  (ok (map-get? tickets ticket-id))
)

(define-read-only (get-stakeholder (production-id uint) (address principal))
  (ok (map-get? stakeholders { production-id: production-id, address: address }))
)

(define-read-only (get-expense (expense-id uint))
  (ok (map-get? expenses expense-id))
)

(define-read-only (check-seat-availability (production-id uint) (show-id uint) (seat-number uint))
  (match (map-get? seat-reservations { production-id: production-id, show-id: show-id, seat-number: seat-number })
    reservation (ok (not (get is-reserved reservation)))
    (ok true)
  )
)

(define-read-only (get-production-revenue (production-id uint))
  (match (map-get? productions production-id)
    production (ok (get total-revenue production))
    err-not-found
  )
)

(define-read-only (get-production-profit (production-id uint))
  (match (map-get? productions production-id)
    production (ok (- (get total-revenue production) (get total-expenses production)))
    err-not-found
  )
)

(define-read-only (get-show-count (production-id uint))
  (ok (default-to u0 (map-get? production-show-count production-id)))
)

(define-read-only (get-production-show-id (production-id uint) (show-index uint))
  (ok (map-get? production-shows { production-id: production-id, show-index: show-index }))
)

;; Public functions

(define-public (create-production 
  (title (string-ascii 100))
  (venue (string-ascii 100))
  (capacity uint)
  (start-date uint)
  (end-date uint)
  (price-standard uint)
  (price-premium uint)
  (price-vip uint))
  
  (let
    (
      (production-id (+ (var-get production-nonce) u1))
    )
    (asserts! (> capacity u0) err-invalid-capacity)
    (asserts! (> price-standard u0) err-invalid-amount)
    (asserts! (>= price-premium price-standard) err-invalid-amount)
    (asserts! (>= price-vip price-premium) err-invalid-amount)
    (asserts! (> end-date start-date) err-invalid-amount)
    
    (map-set productions production-id {
      title: title,
      producer: tx-sender,
      venue: venue,
      capacity: capacity,
      start-date: start-date,
      end-date: end-date,
      status: status-funding,
      total-revenue: u0,
      total-expenses: u0,
      ticket-price-standard: price-standard,
      ticket-price-premium: price-premium,
      ticket-price-vip: price-vip,
      tickets-sold: u0,
      created-at: stacks-block-height
    })
    
    (map-set production-show-count production-id u0)
    (var-set production-nonce production-id)
    (ok production-id)
  )
)

(define-public (update-production-status (production-id uint) (new-status uint))
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (and (>= new-status status-funding) (<= new-status status-cancelled)) err-invalid-status)
    
    (map-set productions production-id (merge production { status: new-status }))
    (ok true)
  )
)

(define-public (add-stakeholder 
  (production-id uint)
  (stakeholder-address principal)
  (role (string-ascii 50))
  (share-percentage uint))
  
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (and (> share-percentage u0) (<= share-percentage u10000)) err-invalid-percentage)
    
    (map-set stakeholders 
      { production-id: production-id, address: stakeholder-address }
      {
        role: role,
        share-percentage: share-percentage,
        total-earned: u0,
        is-active: true
      }
    )
    (ok true)
  )
)

(define-public (create-show 
  (production-id uint)
  (show-date uint)
  (start-time uint))
  
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
      (show-id (+ (var-get show-nonce) u1))
      (show-count (default-to u0 (map-get? production-show-count production-id)))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status production) status-active) err-production-not-active)
    
    (map-set shows show-id {
      production-id: production-id,
      show-date: show-date,
      start-time: start-time,
      tickets-sold: u0,
      revenue: u0,
      attendance: u0,
      is-completed: false
    })
    
    (map-set production-shows 
      { production-id: production-id, show-index: show-count }
      show-id
    )
    (map-set production-show-count production-id (+ show-count u1))
    
    (var-set show-nonce show-id)
    (ok show-id)
  )
)

(define-public (purchase-ticket 
  (production-id uint)
  (show-id uint)
  (seat-number uint)
  (tier uint))
  
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
      (show (unwrap! (map-get? shows show-id) err-show-not-found))
      (ticket-id (+ (var-get ticket-nonce) u1))
      (price (if (is-eq tier tier-vip)
                (get ticket-price-vip production)
                (if (is-eq tier tier-premium)
                  (get ticket-price-premium production)
                  (get ticket-price-standard production)
                )
              ))
      (is-available (unwrap! (check-seat-availability production-id show-id seat-number) err-seat-unavailable))
    )
    (asserts! (is-eq (get production-id show) production-id) err-not-found)
    (asserts! is-available err-seat-unavailable)
    (asserts! (<= seat-number (get capacity production)) err-invalid-capacity)
    (asserts! (or (is-eq tier tier-standard) (or (is-eq tier tier-premium) (is-eq tier tier-vip))) err-invalid-amount)
    
    ;; Record ticket
    (map-set tickets ticket-id {
      production-id: production-id,
      show-id: show-id,
      owner: tx-sender,
      seat-number: seat-number,
      tier: tier,
      price: price,
      is-used: false,
      purchased-at: stacks-block-height
    })
    
    ;; Reserve seat
    (map-set seat-reservations
      { production-id: production-id, show-id: show-id, seat-number: seat-number }
      { is-reserved: true, ticket-id: ticket-id }
    )
    
    ;; Update show revenue
    (map-set shows show-id (merge show {
      tickets-sold: (+ (get tickets-sold show) u1),
      revenue: (+ (get revenue show) price)
    }))
    
    ;; Update production totals
    (map-set productions production-id (merge production {
      total-revenue: (+ (get total-revenue production) price),
      tickets-sold: (+ (get tickets-sold production) u1)
    }))
    
    (var-set ticket-nonce ticket-id)
    (ok ticket-id)
  )
)

(define-public (use-ticket (ticket-id uint))
  (let
    (
      (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
    )
    (asserts! (is-eq (get owner ticket) tx-sender) err-unauthorized)
    (asserts! (not (get is-used ticket)) err-ticket-sold)
    
    (map-set tickets ticket-id (merge ticket { is-used: true }))
    
    ;; Update show attendance
    (match (map-get? shows (get show-id ticket))
      show (map-set shows (get show-id ticket) 
             (merge show { attendance: (+ (get attendance show) u1) }))
      true
    )
    
    (ok true)
  )
)

(define-public (record-expense 
  (production-id uint)
  (category (string-ascii 50))
  (amount uint)
  (description (string-ascii 200)))
  
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
      (expense-id (+ (var-get expense-nonce) u1))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    
    (map-set expenses expense-id {
      production-id: production-id,
      category: category,
      amount: amount,
      description: description,
      recorded-by: tx-sender,
      recorded-at: stacks-block-height
    })
    
    ;; Update production total expenses
    (map-set productions production-id 
      (merge production { total-expenses: (+ (get total-expenses production) amount) })
    )
    
    (var-set expense-nonce expense-id)
    (ok expense-id)
  )
)

(define-public (distribute-show-revenue (production-id uint) (show-id uint))
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
      (show (unwrap! (map-get? shows show-id) err-show-not-found))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get production-id show) production-id) err-not-found)
    (asserts! (not (get is-completed show)) err-invalid-status)
    
    ;; Mark show as completed
    (map-set shows show-id (merge show { is-completed: true }))
    
    (ok (get revenue show))
  )
)

(define-public (update-stakeholder-earnings
  (production-id uint)
  (stakeholder-address principal)
  (amount uint))
  
  (let
    (
      (stakeholder (unwrap! (map-get? stakeholders 
                             { production-id: production-id, address: stakeholder-address })
                            err-not-found))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (get is-active stakeholder) err-unauthorized)
    
    (map-set stakeholders
      { production-id: production-id, address: stakeholder-address }
      (merge stakeholder { total-earned: (+ (get total-earned stakeholder) amount) })
    )
    (ok true)
  )
)

(define-public (deactivate-stakeholder (production-id uint) (stakeholder-address principal))
  (let
    (
      (stakeholder (unwrap! (map-get? stakeholders 
                             { production-id: production-id, address: stakeholder-address })
                            err-not-found))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    
    (map-set stakeholders
      { production-id: production-id, address: stakeholder-address }
      (merge stakeholder { is-active: false })
    )
    (ok true)
  )
)

(define-public (finalize-production (production-id uint))
  (let
    (
      (production (unwrap! (map-get? productions production-id) err-not-found))
    )
    (asserts! (is-producer production-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq (get status production) status-completed)) err-invalid-status)
    
    (map-set productions production-id (merge production { status: status-completed }))
    (ok {
      final-revenue: (get total-revenue production),
      final-expenses: (get total-expenses production),
      net-profit: (- (get total-revenue production) (get total-expenses production)),
      tickets-sold: (get tickets-sold production)
    })
  )
)

(define-public (transfer-ticket (ticket-id uint) (new-owner principal))
  (let
    (
      (ticket (unwrap! (map-get? tickets ticket-id) err-not-found))
    )
    (asserts! (is-eq (get owner ticket) tx-sender) err-unauthorized)
    (asserts! (not (get is-used ticket)) err-ticket-sold)
    
    (map-set tickets ticket-id (merge ticket { owner: new-owner }))
    (ok true)
  )
)

;; title: production-ledger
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

