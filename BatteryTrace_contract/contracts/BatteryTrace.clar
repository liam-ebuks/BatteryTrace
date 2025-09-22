
;; title: BatteryTrace
;; version: 1.0.0
;; summary: Supply chain tracking smart contract for battery manufacturing and recycling
;; description: This contract tracks batteries through their entire lifecycle from manufacturing to recycling,
;; providing transparency and accountability in the battery supply chain.

;; traits
;;

;; token definitions
;;

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-UNAUTHORIZED (err u103))
(define-constant ERR-INVALID-STATUS (err u104))
(define-constant ERR-INVALID-STAGE (err u105))

;; Battery lifecycle stages
(define-constant STAGE-MANUFACTURED u1)
(define-constant STAGE-DISTRIBUTED u2)
(define-constant STAGE-SOLD u3)
(define-constant STAGE-IN-USE u4)
(define-constant STAGE-COLLECTED u5)
(define-constant STAGE-RECYCLED u6)

;; data vars
(define-data-var next-battery-id uint u1)

;; data maps
;; Battery tracking - core battery information
(define-map batteries
  { battery-id: uint }
  {
    manufacturer: principal,
    model: (string-ascii 50),
    manufacture-date: uint,
    chemical-composition: (string-ascii 100),
    capacity-mah: uint,
    current-stage: uint,
    current-owner: principal,
    created-at: uint
  }
)

;; Supply chain events - track all movements and status changes
(define-map supply-chain-events
  { event-id: uint }
  {
    battery-id: uint,
    from-stage: uint,
    to-stage: uint,
    actor: principal,
    timestamp: uint,
    location: (optional (string-ascii 100)),
    notes: (optional (string-ascii 200))
  }
)

;; Event counter for unique event IDs
(define-data-var next-event-id uint u1)

;; Authorized actors for different stages (manufacturers, distributors, recyclers, etc.)
(define-map authorized-actors
  { actor: principal }
  {
    actor-type: (string-ascii 20),
    authorized-stages: (list 10 uint),
    active: bool
  }
)

;; Recycling data - specific information for recycled batteries
(define-map recycling-data
  { battery-id: uint }
  {
    recycler: principal,
    recycling-date: uint,
    materials-recovered: (string-ascii 200),
    recovery-percentage: uint,
    disposal-method: (string-ascii 100)
  }
)

;; public functions

;; Initialize a new battery in the system (only manufacturers)
(define-public (manufacture-battery
    (model (string-ascii 50))
    (chemical-composition (string-ascii 100))
    (capacity-mah uint))
  (let
    (
      (battery-id (var-get next-battery-id))
      (current-time (unwrap! (get-block-info? time (- block-height u1)) (err u999)))
    )
    (asserts! (is-authorized-for-stage tx-sender STAGE-MANUFACTURED) ERR-UNAUTHORIZED)

    ;; Create battery record
    (map-set batteries
      { battery-id: battery-id }
      {
        manufacturer: tx-sender,
        model: model,
        manufacture-date: current-time,
        chemical-composition: chemical-composition,
        capacity-mah: capacity-mah,
        current-stage: STAGE-MANUFACTURED,
        current-owner: tx-sender,
        created-at: current-time
      }
    )

    ;; Record manufacturing event
    (unwrap! (record-supply-chain-event
        battery-id
        u0
        STAGE-MANUFACTURED
        tx-sender
        (some "Manufacturing facility")
        (some "Battery manufactured")
    ) (err u999))

    ;; Increment battery ID for next battery
    (var-set next-battery-id (+ battery-id u1))

    (ok battery-id)
  )
)

;; Transfer battery to next stage in supply chain
(define-public (transfer-battery
    (battery-id uint)
    (to-stage uint)
    (new-owner principal)
    (location (optional (string-ascii 100)))
    (notes (optional (string-ascii 200))))
  (let
    (
      (battery (unwrap! (map-get? batteries { battery-id: battery-id }) ERR-NOT-FOUND))
      (current-stage (get current-stage battery))
    )
    ;; Verify caller is current owner or authorized for current stage
    (asserts! (or
        (is-eq tx-sender (get current-owner battery))
        (is-authorized-for-stage tx-sender current-stage)
    ) ERR-UNAUTHORIZED)

    ;; Verify new owner is authorized for target stage
    (asserts! (is-authorized-for-stage new-owner to-stage) ERR-UNAUTHORIZED)

    ;; Verify valid stage progression
    (asserts! (is-valid-stage-transition current-stage to-stage) ERR-INVALID-STAGE)

    ;; Update battery record
    (map-set batteries
      { battery-id: battery-id }
      (merge battery {
        current-stage: to-stage,
        current-owner: new-owner
      })
    )

    ;; Record transfer event
    (unwrap! (record-supply-chain-event
        battery-id
        current-stage
        to-stage
        tx-sender
        location
        notes
    ) (err u999))

    (ok true)
  )
)

;; Record battery recycling with detailed information
(define-public (recycle-battery
    (battery-id uint)
    (materials-recovered (string-ascii 200))
    (recovery-percentage uint)
    (disposal-method (string-ascii 100)))
  (let
    (
      (battery (unwrap! (map-get? batteries { battery-id: battery-id }) ERR-NOT-FOUND))
      (current-time (unwrap! (get-block-info? time (- block-height u1)) (err u999)))
    )
    ;; Verify caller is authorized recycler
    (asserts! (is-authorized-for-stage tx-sender STAGE-RECYCLED) ERR-UNAUTHORIZED)

    ;; Verify battery is in collected stage
    (asserts! (is-eq (get current-stage battery) STAGE-COLLECTED) ERR-INVALID-STAGE)

    ;; Update battery to recycled stage
    (map-set batteries
      { battery-id: battery-id }
      (merge battery {
        current-stage: STAGE-RECYCLED,
        current-owner: tx-sender
      })
    )

    ;; Record recycling data
    (map-set recycling-data
      { battery-id: battery-id }
      {
        recycler: tx-sender,
        recycling-date: current-time,
        materials-recovered: materials-recovered,
        recovery-percentage: recovery-percentage,
        disposal-method: disposal-method
      }
    )

    ;; Record recycling event
    (unwrap! (record-supply-chain-event
        battery-id
        STAGE-COLLECTED
        STAGE-RECYCLED
        tx-sender
        (some "Recycling facility")
        (some "Battery recycled")
    ) (err u999))

    (ok true)
  )
)

;; Authorize an actor for specific supply chain stages (only contract owner)
(define-public (authorize-actor
    (actor principal)
    (actor-type (string-ascii 20))
    (authorized-stages (list 10 uint)))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)

    (map-set authorized-actors
      { actor: actor }
      {
        actor-type: actor-type,
        authorized-stages: authorized-stages,
        active: true
      }
    )

    (ok true)
  )
)

;; Deactivate an actor (only contract owner)
(define-public (deactivate-actor (actor principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)

    (match (map-get? authorized-actors { actor: actor })
      actor-data (begin
        (map-set authorized-actors
          { actor: actor }
          (merge actor-data { active: false })
        )
        (ok true)
      )
      ERR-NOT-FOUND
    )
  )
)

;; read only functions

;; Get battery information
(define-read-only (get-battery (battery-id uint))
  (map-get? batteries { battery-id: battery-id })
)

;; Get recycling data for a battery
(define-read-only (get-recycling-data (battery-id uint))
  (map-get? recycling-data { battery-id: battery-id })
)

;; Get supply chain event
(define-read-only (get-supply-chain-event (event-id uint))
  (map-get? supply-chain-events { event-id: event-id })
)

;; Check if actor is authorized for a specific stage
(define-read-only (is-authorized-for-stage (actor principal) (stage uint))
  (match (map-get? authorized-actors { actor: actor })
    actor-data (and
      (get active actor-data)
      (is-some (index-of (get authorized-stages actor-data) stage))
    )
    false
  )
)

;; Get actor authorization info
(define-read-only (get-actor-authorization (actor principal))
  (map-get? authorized-actors { actor: actor })
)

;; Get current battery count
(define-read-only (get-battery-count)
  (- (var-get next-battery-id) u1)
)

;; Get current event count
(define-read-only (get-event-count)
  (- (var-get next-event-id) u1)
)

;; private functions

;; Record a supply chain event
(define-private (record-supply-chain-event
    (battery-id uint)
    (from-stage uint)
    (to-stage uint)
    (actor principal)
    (location (optional (string-ascii 100)))
    (notes (optional (string-ascii 200))))
  (let
    (
      (event-id (var-get next-event-id))
      (current-time (unwrap! (get-block-info? time (- block-height u1)) (err u999)))
    )
    (map-set supply-chain-events
      { event-id: event-id }
      {
        battery-id: battery-id,
        from-stage: from-stage,
        to-stage: to-stage,
        actor: actor,
        timestamp: current-time,
        location: location,
        notes: notes
      }
    )

    (var-set next-event-id (+ event-id u1))
    (ok event-id)
  )
)

;; Validate stage transitions
(define-private (is-valid-stage-transition (from-stage uint) (to-stage uint))
  (or
    ;; Manufactured -> Distributed
    (and (is-eq from-stage STAGE-MANUFACTURED) (is-eq to-stage STAGE-DISTRIBUTED))
    ;; Distributed -> Sold
    (and (is-eq from-stage STAGE-DISTRIBUTED) (is-eq to-stage STAGE-SOLD))
    ;; Sold -> In Use
    (and (is-eq from-stage STAGE-SOLD) (is-eq to-stage STAGE-IN-USE))
    ;; In Use -> Collected
    (and (is-eq from-stage STAGE-IN-USE) (is-eq to-stage STAGE-COLLECTED))
    ;; Collected -> Recycled
    (and (is-eq from-stage STAGE-COLLECTED) (is-eq to-stage STAGE-RECYCLED))
    ;; Allow skipping stages in some cases (e.g., direct from manufacturer to end user)
    (and (is-eq from-stage STAGE-MANUFACTURED) (is-eq to-stage STAGE-SOLD))
    (and (is-eq from-stage STAGE-DISTRIBUTED) (is-eq to-stage STAGE-IN-USE))
  )
)
