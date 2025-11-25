;; Lumber Drying Coordinator
;; A smart contract for managing shared kiln usage, tracking wood moisture content,
;; and coordinating drying schedules among woodworking artisans

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-kiln-unavailable (err u105))
(define-constant err-time-conflict (err u106))
(define-constant err-insufficient-balance (err u107))

;; Data Variables
(define-data-var kiln-id-nonce uint u0)
(define-data-var lumber-batch-nonce uint u0)
(define-data-var schedule-id-nonce uint u0)
(define-data-var reading-id-nonce uint u0)

;; Data Maps

;; Kilns Registry - stores information about drying kilns
(define-map kilns-registry
  { kiln-id: uint }
  {
    kiln-name: (string-ascii 100),
    capacity-cubic-feet: uint,
    energy-cost-per-hour: uint,
    is-available: bool,
    owner: principal,
    registration-date: uint
  }
)

;; Lumber Batches - tracks lumber being dried
(define-map lumber-batches
  { batch-id: uint }
  {
    wood-species: (string-ascii 100),
    quantity-board-feet: uint,
    initial-moisture: uint,
    target-moisture: uint,
    current-moisture: uint,
    batch-owner: principal,
    registration-date: uint,
    drying-status: (string-ascii 20)
  }
)

;; Kiln Schedules - manages kiln reservations
(define-map kiln-schedules
  { schedule-id: uint }
  {
    kiln-id: uint,
    batch-id: uint,
    member: principal,
    start-time: uint,
    duration-hours: uint,
    end-time: uint,
    total-cost: uint,
    status: (string-ascii 20)
  }
)

;; Moisture Readings - tracks moisture levels over time
(define-map moisture-readings
  { reading-id: uint }
  {
    batch-id: uint,
    moisture-percentage: uint,
    reading-timestamp: uint,
    recorded-by: principal,
    notes: (string-ascii 200)
  }
)

;; Member Balances - tracks member payments and usage
(define-map member-balances
  { member: principal }
  {
    total-paid: uint,
    total-used: uint,
    balance: int,
    join-date: uint
  }
)

;; Cooperative Members - tracks membership status
(define-map cooperative-members
  { member: principal }
  {
    member-name: (string-ascii 100),
    is-active: bool,
    join-date: uint,
    total-usage-hours: uint
  }
)

;; Kiln Availability Tracking
(define-map kiln-time-slots
  { kiln-id: uint, time-slot: uint }
  { is-booked: bool, schedule-id: uint }
)

;; Helper Maps
(define-map kiln-name-to-id
  { kiln-name: (string-ascii 100) }
  { kiln-id: uint }
)

;; Read-Only Functions

(define-read-only (get-kiln-details (kiln-id uint))
  (map-get? kilns-registry { kiln-id: kiln-id })
)

(define-read-only (get-lumber-batch (batch-id uint))
  (map-get? lumber-batches { batch-id: batch-id })
)

(define-read-only (get-schedule-details (schedule-id uint))
  (map-get? kiln-schedules { schedule-id: schedule-id })
)

(define-read-only (get-moisture-reading (reading-id uint))
  (map-get? moisture-readings { reading-id: reading-id })
)

(define-read-only (get-member-balance (member principal))
  (map-get? member-balances { member: member })
)

(define-read-only (get-member-info (member principal))
  (map-get? cooperative-members { member: member })
)

(define-read-only (is-time-slot-available (kiln-id uint) (time-slot uint))
  (match (map-get? kiln-time-slots { kiln-id: kiln-id, time-slot: time-slot })
    slot-data (not (get is-booked slot-data))
    true
  )
)

(define-read-only (get-kiln-id-by-name (kiln-name (string-ascii 100)))
  (map-get? kiln-name-to-id { kiln-name: kiln-name })
)

(define-read-only (get-current-kiln-nonce)
  (ok (var-get kiln-id-nonce))
)

(define-read-only (get-current-batch-nonce)
  (ok (var-get lumber-batch-nonce))
)

(define-read-only (get-current-schedule-nonce)
  (ok (var-get schedule-id-nonce))
)

;; Public Functions

;; Register a new kiln
(define-public (register-kiln
  (kiln-name (string-ascii 100))
  (capacity uint)
  (energy-cost uint))
  (let
    (
      (new-kiln-id (+ (var-get kiln-id-nonce) u1))
    )
    ;; Validate inputs
    (asserts! (> (len kiln-name) u0) err-invalid-input)
    (asserts! (> capacity u0) err-invalid-input)
    
    ;; Store kiln details
    (map-set kilns-registry
      { kiln-id: new-kiln-id }
      {
        kiln-name: kiln-name,
        capacity-cubic-feet: capacity,
        energy-cost-per-hour: energy-cost,
        is-available: true,
        owner: tx-sender,
        registration-date: block-height
      }
    )
    
    ;; Store name lookup
    (map-set kiln-name-to-id
      { kiln-name: kiln-name }
      { kiln-id: new-kiln-id }
    )
    
    ;; Increment nonce
    (var-set kiln-id-nonce new-kiln-id)
    (ok new-kiln-id)
  )
)

;; Register cooperative member
(define-public (register-member
  (member-name (string-ascii 100)))
  (begin
    ;; Validate input
    (asserts! (> (len member-name) u0) err-invalid-input)
    (asserts! (is-none (map-get? cooperative-members { member: tx-sender })) err-already-exists)
    
    ;; Register member
    (map-set cooperative-members
      { member: tx-sender }
      {
        member-name: member-name,
        is-active: true,
        join-date: block-height,
        total-usage-hours: u0
      }
    )
    
    ;; Initialize balance
    (map-set member-balances
      { member: tx-sender }
      {
        total-paid: u0,
        total-used: u0,
        balance: 0,
        join-date: block-height
      }
    )
    
    (ok true)
  )
)

;; Register lumber batch for drying
(define-public (register-lumber-batch
  (wood-species (string-ascii 100))
  (quantity uint)
  (initial-moisture uint)
  (target-moisture uint))
  (let
    (
      (new-batch-id (+ (var-get lumber-batch-nonce) u1))
      (member-data (unwrap! (map-get? cooperative-members { member: tx-sender }) err-unauthorized))
    )
    ;; Validate inputs
    (asserts! (> (len wood-species) u0) err-invalid-input)
    (asserts! (> quantity u0) err-invalid-input)
    (asserts! (> initial-moisture target-moisture) err-invalid-input)
    (asserts! (<= target-moisture u100) err-invalid-input)
    
    ;; Store batch details
    (map-set lumber-batches
      { batch-id: new-batch-id }
      {
        wood-species: wood-species,
        quantity-board-feet: quantity,
        initial-moisture: initial-moisture,
        target-moisture: target-moisture,
        current-moisture: initial-moisture,
        batch-owner: tx-sender,
        registration-date: block-height,
        drying-status: "pending"
      }
    )
    
    ;; Increment nonce
    (var-set lumber-batch-nonce new-batch-id)
    (ok new-batch-id)
  )
)

;; Schedule kiln usage
(define-public (schedule-kiln-usage
  (kiln-id uint)
  (batch-id uint)
  (start-time uint)
  (duration uint))
  (let
    (
      (new-schedule-id (+ (var-get schedule-id-nonce) u1))
      (kiln-data (unwrap! (map-get? kilns-registry { kiln-id: kiln-id }) err-not-found))
      (batch-data (unwrap! (map-get? lumber-batches { batch-id: batch-id }) err-not-found))
      (member-data (unwrap! (map-get? cooperative-members { member: tx-sender }) err-unauthorized))
      (end-time (+ start-time duration))
      (total-cost (* (get energy-cost-per-hour kiln-data) duration))
    )
    ;; Validate inputs
    (asserts! (get is-available kiln-data) err-kiln-unavailable)
    (asserts! (> duration u0) err-invalid-input)
    (asserts! (is-eq tx-sender (get batch-owner batch-data)) err-unauthorized)
    (asserts! (get is-active member-data) err-unauthorized)
    
    ;; Check time slot availability
    (asserts! (is-time-slot-available kiln-id start-time) err-time-conflict)
    
    ;; Create schedule
    (map-set kiln-schedules
      { schedule-id: new-schedule-id }
      {
        kiln-id: kiln-id,
        batch-id: batch-id,
        member: tx-sender,
        start-time: start-time,
        duration-hours: duration,
        end-time: end-time,
        total-cost: total-cost,
        status: "scheduled"
      }
    )
    
    ;; Mark time slot as booked
    (map-set kiln-time-slots
      { kiln-id: kiln-id, time-slot: start-time }
      { is-booked: true, schedule-id: new-schedule-id }
    )
    
    ;; Update batch status
    (map-set lumber-batches
      { batch-id: batch-id }
      (merge batch-data { drying-status: "scheduled" })
    )
    
    ;; Update member balance
    (match (map-get? member-balances { member: tx-sender })
      balance-data
      (map-set member-balances
        { member: tx-sender }
        {
          total-paid: (get total-paid balance-data),
          total-used: (+ (get total-used balance-data) total-cost),
          balance: (- (get balance balance-data) (to-int total-cost)),
          join-date: (get join-date balance-data)
        }
      )
      true
    )
    
    ;; Increment nonce
    (var-set schedule-id-nonce new-schedule-id)
    (ok new-schedule-id)
  )
)

;; Record moisture reading
(define-public (record-moisture-reading
  (batch-id uint)
  (moisture-percentage uint)
  (notes (string-ascii 200)))
  (let
    (
      (new-reading-id (+ (var-get reading-id-nonce) u1))
      (batch-data (unwrap! (map-get? lumber-batches { batch-id: batch-id }) err-not-found))
    )
    ;; Validate inputs
    (asserts! (<= moisture-percentage u100) err-invalid-input)
    
    ;; Store reading
    (map-set moisture-readings
      { reading-id: new-reading-id }
      {
        batch-id: batch-id,
        moisture-percentage: moisture-percentage,
        reading-timestamp: block-height,
        recorded-by: tx-sender,
        notes: notes
      }
    )
    
    ;; Update current moisture in batch
    (map-set lumber-batches
      { batch-id: batch-id }
      (merge batch-data { 
        current-moisture: moisture-percentage,
        drying-status: (if (<= moisture-percentage (get target-moisture batch-data)) "complete" "drying")
      })
    )
    
    ;; Increment nonce
    (var-set reading-id-nonce new-reading-id)
    (ok new-reading-id)
  )
)

;; Add payment to member balance
(define-public (add-member-payment (amount uint))
  (let
    (
      (member-data (unwrap! (map-get? cooperative-members { member: tx-sender }) err-unauthorized))
    )
    ;; Validate active membership
    (asserts! (get is-active member-data) err-unauthorized)
    (asserts! (> amount u0) err-invalid-input)
    
    ;; Update balance
    (match (map-get? member-balances { member: tx-sender })
      balance-data
      (map-set member-balances
        { member: tx-sender }
        {
          total-paid: (+ (get total-paid balance-data) amount),
          total-used: (get total-used balance-data),
          balance: (+ (get balance balance-data) (to-int amount)),
          join-date: (get join-date balance-data)
        }
      )
      false
    )
    
    (ok true)
  )
)

;; Complete scheduled drying session
(define-public (complete-drying-session (schedule-id uint))
  (let
    (
      (schedule-data (unwrap! (map-get? kiln-schedules { schedule-id: schedule-id }) err-not-found))
      (member-data (unwrap! (map-get? cooperative-members { member: tx-sender }) err-unauthorized))
    )
    ;; Verify authorization
    (asserts! (is-eq tx-sender (get member schedule-data)) err-unauthorized)
    
    ;; Update schedule status
    (map-set kiln-schedules
      { schedule-id: schedule-id }
      (merge schedule-data { status: "completed" })
    )
    
    ;; Update member usage hours
    (map-set cooperative-members
      { member: tx-sender }
      (merge member-data { 
        total-usage-hours: (+ (get total-usage-hours member-data) (get duration-hours schedule-data))
      })
    )
    
    ;; Free up time slot
    (map-set kiln-time-slots
      { kiln-id: (get kiln-id schedule-data), time-slot: (get start-time schedule-data) }
      { is-booked: false, schedule-id: u0 }
    )
    
    (ok true)
  )
)

;; Update kiln availability
(define-public (update-kiln-availability
  (kiln-id uint)
  (is-available bool))
  (let
    (
      (kiln-data (unwrap! (map-get? kilns-registry { kiln-id: kiln-id }) err-not-found))
    )
    ;; Verify owner
    (asserts! (is-eq tx-sender (get owner kiln-data)) err-unauthorized)
    
    ;; Update availability
    (map-set kilns-registry
      { kiln-id: kiln-id }
      (merge kiln-data { is-available: is-available })
    )
    
    (ok true)
  )
)
