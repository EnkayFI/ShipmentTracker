;; ShipmentTracker - Package Delivery Management Smart Contract
;; A decentralized logistics tracking system secured by Bitcoin through Stacks

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-shipment-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-shipment-exists (err u103))
(define-constant err-invalid-status (err u104))

;; Data Variables
(define-data-var shipment-counter uint u0)

;; Shipment Status Options
(define-constant STATUS-CREATED u0)
(define-constant STATUS-IN-TRANSIT u1)
(define-constant STATUS-OUT-FOR-DELIVERY u2)
(define-constant STATUS-DELIVERED u3)

;; Data Maps
(define-map shipments
    { shipment-id: uint }
    {
        tracking-number: (string-ascii 100),
        sender: principal,
        current-handler: principal,
        status: uint,
        created-at: uint,
        last-updated: uint,
        origin-location: (string-ascii 100),
        destination-location: (string-ascii 100)
    }
)

(define-map shipment-events
    { shipment-id: uint, event-id: uint }
    {
        handler: principal,
        status: uint,
        location: (string-ascii 100),
        timestamp: uint,
        notes: (string-ascii 256)
    }
)

(define-map event-counter
    { shipment-id: uint }
    { total-events: uint }
)

(define-map authorized-carriers
    { carrier: principal, sender: principal }
    { authorized: bool }
)

;; Read-only functions
(define-read-only (get-shipment (shipment-id uint))
    (map-get? shipments { shipment-id: shipment-id })
)

(define-read-only (get-event (shipment-id uint) (event-id uint))
    (map-get? shipment-events { shipment-id: shipment-id, event-id: event-id })
)

(define-read-only (get-event-count (shipment-id uint))
    (default-to { total-events: u0 } (map-get? event-counter { shipment-id: shipment-id }))
)

(define-read-only (is-carrier-authorized (carrier principal) (sender principal))
    (default-to false (get authorized (map-get? authorized-carriers { carrier: carrier, sender: sender })))
)

;; Private functions
(define-private (log-event (shipment-id uint))
    (let
        (
            (current-count (get total-events (get-event-count shipment-id)))
            (new-count (+ current-count u1))
        )
        (map-set event-counter
            { shipment-id: shipment-id }
            { total-events: new-count }
        )
        new-count
    )
)

;; Public functions
(define-public (create-shipment (tracking-number (string-ascii 100)) (origin-location (string-ascii 100)) (destination-location (string-ascii 100)))
    (let
        (
            (shipment-id (var-get shipment-counter))
            (current-block stacks-block-height)
        )
        ;; Create shipment entry
        (map-set shipments
            { shipment-id: shipment-id }
            {
                tracking-number: tracking-number,
                sender: tx-sender,
                current-handler: tx-sender,
                status: STATUS-CREATED,
                created-at: current-block,
                last-updated: current-block,
                origin-location: origin-location,
                destination-location: destination-location
            }
        )
        ;; Initialize event counter
        (map-set event-counter
            { shipment-id: shipment-id }
            { total-events: u0 }
        )
        ;; Log initial event
        (map-set shipment-events
            { shipment-id: shipment-id, event-id: u0 }
            {
                handler: tx-sender,
                status: STATUS-CREATED,
                location: origin-location,
                timestamp: current-block,
                notes: "Shipment created and ready for pickup"
            }
        )
        ;; Increment event counter
        (log-event shipment-id)
        ;; Increment shipment counter
        (var-set shipment-counter (+ shipment-id u1))
        (ok shipment-id)
    )
)

(define-public (update-shipment-status (shipment-id uint) (new-status uint) (location (string-ascii 100)) (notes (string-ascii 256)))
    (let
        (
            (shipment-data (unwrap! (get-shipment shipment-id) err-shipment-not-found))
            (next-event (get total-events (get-event-count shipment-id)))
            (current-block stacks-block-height)
        )
        ;; Check if caller is current handler or authorized carrier
        (asserts! (or 
            (is-eq tx-sender (get current-handler shipment-data))
            (is-carrier-authorized tx-sender (get sender shipment-data))
        ) err-unauthorized)
        
        ;; Validate status
        (asserts! (<= new-status STATUS-DELIVERED) err-invalid-status)
        
        ;; Update shipment
        (map-set shipments
            { shipment-id: shipment-id }
            (merge shipment-data {
                status: new-status,
                last-updated: current-block
            })
        )
        
        ;; Add event log entry
        (map-set shipment-events
            { shipment-id: shipment-id, event-id: next-event }
            {
                handler: tx-sender,
                status: new-status,
                location: location,
                timestamp: current-block,
                notes: notes
            }
        )
        
        ;; Log event
        (log-event shipment-id)
        (ok true)
    )
)

(define-public (transfer-shipment (shipment-id uint) (new-handler principal) (location (string-ascii 100)) (notes (string-ascii 256)))
    (let
        (
            (shipment-data (unwrap! (get-shipment shipment-id) err-shipment-not-found))
            (next-event (get total-events (get-event-count shipment-id)))
            (current-block stacks-block-height)
        )
        ;; Check if caller is current handler or authorized carrier
        (asserts! (or 
            (is-eq tx-sender (get current-handler shipment-data))
            (is-carrier-authorized tx-sender (get sender shipment-data))
        ) err-unauthorized)
        
        ;; Update shipment handler
        (map-set shipments
            { shipment-id: shipment-id }
            (merge shipment-data {
                current-handler: new-handler,
                last-updated: current-block,
                status: STATUS-OUT-FOR-DELIVERY
            })
        )
        
        ;; Add event log entry
        (map-set shipment-events
            { shipment-id: shipment-id, event-id: next-event }
            {
                handler: new-handler,
                status: STATUS-OUT-FOR-DELIVERY,
                location: location,
                timestamp: current-block,
                notes: notes
            }
        )
        
        ;; Log event
        (log-event shipment-id)
        (ok true)
    )
)

(define-public (authorize-carrier (carrier principal))
    (begin
        (map-set authorized-carriers
            { carrier: carrier, sender: tx-sender }
            { authorized: true }
        )
        (ok true)
    )
)

(define-public (revoke-carrier (carrier principal))
    (begin
        (map-set authorized-carriers
            { carrier: carrier, sender: tx-sender }
            { authorized: false }
        )
        (ok true)
    )
)