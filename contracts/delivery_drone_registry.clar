;; title: delivery_drone_registry
;; version: 1.0.0
;; summary: Smart contract for Delivery Drone Registry

;; Error codes
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-ALREADY-EXISTS u409)
(define-constant ERR-INVALID-STATUS u400)

;; Data structures
(define-map drones
  { drone-id: (string-ascii 50) }
  {
    owner: principal,
    status: (string-ascii 20),
    max-payload-kg: uint,
    registration-block: uint,
    last-inspection-block: uint,
    battery-level: uint
  }
)

(define-map drone-locations
  { drone-id: (string-ascii 50) }
  {
    latitude: int,
    longitude: int,
    altitude: uint,
    updated-at: uint
  }
)

(define-data-var total-registered-drones uint u0)
(define-data-var contract-owner principal tx-sender)

;; Register a new delivery drone
(define-public (register-drone (drone-id (string-ascii 50)) (max-payload uint))
  (let ((existing (map-get? drones { drone-id: drone-id })))
    (if (is-some existing)
      (err ERR-ALREADY-EXISTS)
      (begin
        (map-set drones
          { drone-id: drone-id }
          {
            owner: tx-sender,
            status: "registered",
            max-payload-kg: max-payload,
            registration-block: burn-block-height,
            last-inspection-block: burn-block-height,
            battery-level: u100
          }
        )
        (var-set total-registered-drones (+ (var-get total-registered-drones) u1))
        (ok true)
      )
    )
  )
)

;; Update drone status
(define-public (update-drone-status (drone-id (string-ascii 50)) (new-status (string-ascii 20)))
  (let ((drone (map-get? drones { drone-id: drone-id })))
    (if (is-none drone)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic drone)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set drones
            { drone-id: drone-id }
            (merge (unwrap-panic drone) { status: new-status })
          )
          (ok true)
        )
      )
    )
  )
)

;; Update drone location and battery
(define-public (update-location (drone-id (string-ascii 50)) (lat int) (lon int) (alt uint) (battery uint))
  (let ((drone (map-get? drones { drone-id: drone-id })))
    (if (is-none drone)
      (err ERR-NOT-FOUND)
      (begin
        (map-set drone-locations
          { drone-id: drone-id }
          {
            latitude: lat,
            longitude: lon,
            altitude: alt,
            updated-at: burn-block-height
          }
        )
        (map-set drones
          { drone-id: drone-id }
          (merge (unwrap-panic drone) { battery-level: battery })
        )
        (ok true)
      )
    )
  )
)

;; Perform inspection and update last inspection block
(define-public (perform-inspection (drone-id (string-ascii 50)))
  (let ((drone (map-get? drones { drone-id: drone-id })))
    (if (is-none drone)
      (err ERR-NOT-FOUND)
      (begin
        (map-set drones
          { drone-id: drone-id }
          (merge (unwrap-panic drone) { last-inspection-block: burn-block-height })
        )
        (ok true)
      )
    )
  )
)

;; Deregister a drone
(define-public (deregister-drone (drone-id (string-ascii 50)))
  (let ((drone (map-get? drones { drone-id: drone-id })))
    (if (is-none drone)
      (err ERR-NOT-FOUND)
      (if (not (is-eq (get owner (unwrap-panic drone)) tx-sender))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-delete drones { drone-id: drone-id })
          (map-delete drone-locations { drone-id: drone-id })
          (var-set total-registered-drones (- (var-get total-registered-drones) u1))
          (ok true)
        )
      )
    )
  )
)

;; Read-only: Get drone details
(define-read-only (get-drone-info (drone-id (string-ascii 50)))
  (map-get? drones { drone-id: drone-id })
)

;; Read-only: Get drone location
(define-read-only (get-drone-location (drone-id (string-ascii 50)))
  (map-get? drone-locations { drone-id: drone-id })
)

;; Read-only: Get total registered drones
(define-read-only (get-total-drones)
  (ok (var-get total-registered-drones))
)
