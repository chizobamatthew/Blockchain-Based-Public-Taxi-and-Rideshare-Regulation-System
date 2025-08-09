;; Airport and Transit Coordination Contract
;; Manages taxi and rideshare pickup areas at airports and train stations

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u400))
(define-constant ERR-INVALID-INPUT (err u401))
(define-constant ERR-ZONE-NOT-FOUND (err u402))
(define-constant ERR-VEHICLE-NOT-AUTHORIZED (err u403))
(define-constant ERR-QUEUE-FULL (err u404))
(define-constant ERR-VEHICLE-NOT-IN-QUEUE (err u405))

;; Data Variables
(define-data-var contract-admin principal CONTRACT-OWNER)
(define-data-var max-queue-size uint u50)
(define-data-var pickup-time-limit uint u10)
(define-data-var zone-fee uint u25)

;; Data Maps
(define-map pickup-zones
  { zone-id: uint }
  {
    zone-name: (string-ascii 100),
    location: (string-ascii 200),
    zone-type: (string-ascii 50),
    capacity: uint,
    current-occupancy: uint,
    operating-hours-start: uint,
    operating-hours-end: uint,
    fee-required: bool,
    active: bool
  }
)

(define-map vehicle-authorizations
  { license-plate: (string-ascii 20) }
  {
    operator: principal,
    driver: principal,
    authorized-zones: (list 10 uint),
    authorization-date: uint,
    expiry-date: uint,
    permit-type: (string-ascii 20),
    status: (string-ascii 20)
  }
)

(define-map queue-positions
  { zone-id: uint, position: uint }
  {
    license-plate: (string-ascii 20),
    driver: principal,
    entry-time: uint,
    estimated-pickup-time: uint,
    passenger-count: uint
  }
)

(define-map pickup-records
  { record-id: uint }
  {
    zone-id: uint,
    license-plate: (string-ascii 20),
    driver: principal,
    pickup-time: uint,
    passenger-count: uint,
    destination-zone: (string-ascii 100),
    trip-duration: uint,
    fee-paid: uint
  }
)

(define-map zone-statistics
  { zone-id: uint, date: uint }
  {
    total-pickups: uint,
    total-vehicles: uint,
    average-wait-time: uint,
    peak-occupancy: uint,
    revenue-collected: uint
  }
)

;; Read-only functions
(define-read-only (get-pickup-zone (zone-id uint))
  (map-get? pickup-zones { zone-id: zone-id })
)

(define-read-only (get-vehicle-authorization (license-plate (string-ascii 20)))
  (map-get? vehicle-authorizations { license-plate: license-plate })
)

(define-read-only (get-queue-position (zone-id uint) (position uint))
  (map-get? queue-positions { zone-id: zone-id, position: position })
)

(define-read-only (get-pickup-record (record-id uint))
  (map-get? pickup-records { record-id: record-id })
)

(define-read-only (get-zone-statistics (zone-id uint) (date uint))
  (map-get? zone-statistics { zone-id: zone-id, date: date })
)

(define-read-only (is-vehicle-authorized (license-plate (string-ascii 20)) (zone-id uint))
  (match (map-get? vehicle-authorizations { license-plate: license-plate })
    auth-data
    (and
      (is-eq (get status auth-data) "active")
      (> (get expiry-date auth-data) block-height)
      (is-some (index-of (get authorized-zones auth-data) zone-id))
    )
    false
  )
)

(define-read-only (get-current-queue-size (zone-id uint))
  (match (map-get? pickup-zones { zone-id: zone-id })
    zone-data
    (ok (get current-occupancy zone-data))
    ERR-ZONE-NOT-FOUND
  )
)

(define-read-only (get-estimated-wait-time (zone-id uint))
  (match (map-get? pickup-zones { zone-id: zone-id })
    zone-data
    (let
      (
        (queue-size (get current-occupancy zone-data))
        (avg-pickup-time (var-get pickup-time-limit))
      )
      (ok (* queue-size avg-pickup-time))
    )
    ERR-ZONE-NOT-FOUND
  )
)

;; Administrative functions
(define-public (set-admin (new-admin principal))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (var-set contract-admin new-admin)
    (ok true)
  )
)

(define-public (set-queue-parameters (max-size uint) (time-limit uint) (fee uint))
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> max-size u0) ERR-INVALID-INPUT)
    (asserts! (> time-limit u0) ERR-INVALID-INPUT)
    (var-set max-queue-size max-size)
    (var-set pickup-time-limit time-limit)
    (var-set zone-fee fee)
    (ok true)
  )
)

;; Core functions
(define-public (create-pickup-zone
  (zone-id uint)
  (zone-name (string-ascii 100))
  (location (string-ascii 200))
  (zone-type (string-ascii 50))
  (capacity uint)
  (operating-hours-start uint)
  (operating-hours-end uint)
  (fee-required bool)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (> capacity u0) ERR-INVALID-INPUT)
    (asserts! (< operating-hours-start operating-hours-end) ERR-INVALID-INPUT)
    (asserts! (<= operating-hours-end u24) ERR-INVALID-INPUT)

    (map-set pickup-zones
      { zone-id: zone-id }
      {
        zone-name: zone-name,
        location: location,
        zone-type: zone-type,
        capacity: capacity,
        current-occupancy: u0,
        operating-hours-start: operating-hours-start,
        operating-hours-end: operating-hours-end,
        fee-required: fee-required,
        active: true
      }
    )

    (print {
      event: "pickup-zone-created",
      zone-id: zone-id,
      zone-name: zone-name,
      location: location,
      capacity: capacity,
      block-height: block-height
    })

    (ok true)
  )
)

(define-public (authorize-vehicle
  (license-plate (string-ascii 20))
  (operator principal)
  (driver principal)
  (authorized-zones (list 10 uint))
  (permit-type (string-ascii 20))
  (validity-period uint)
)
  (let
    (
      (expiry-date (+ block-height validity-period))
    )
    (begin
      (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
      (asserts! (> validity-period u0) ERR-INVALID-INPUT)
      (asserts! (> (len authorized-zones) u0) ERR-INVALID-INPUT)

      (map-set vehicle-authorizations
        { license-plate: license-plate }
        {
          operator: operator,
          driver: driver,
          authorized-zones: authorized-zones,
          authorization-date: block-height,
          expiry-date: expiry-date,
          permit-type: permit-type,
          status: "active"
        }
      )

      (print {
        event: "vehicle-authorized",
        license-plate: license-plate,
        operator: operator,
        driver: driver,
        authorized-zones: authorized-zones,
        expiry-date: expiry-date,
        block-height: block-height
      })

      (ok true)
    )
  )
)

(define-public (join-queue
  (zone-id uint)
  (license-plate (string-ascii 20))
  (passenger-count uint)
)
  (match (map-get? pickup-zones { zone-id: zone-id })
    zone-data
    (let
      (
        (current-occupancy (get current-occupancy zone-data))
        (capacity (get capacity zone-data))
        (new-position (+ current-occupancy u1))
        (estimated-pickup (+ block-height (* new-position (var-get pickup-time-limit))))
      )
      (begin
        (asserts! (get active zone-data) ERR-ZONE-NOT-FOUND)
        (asserts! (< current-occupancy capacity) ERR-QUEUE-FULL)
        (asserts! (is-vehicle-authorized license-plate zone-id) ERR-VEHICLE-NOT-AUTHORIZED)
        (asserts! (> passenger-count u0) ERR-INVALID-INPUT)
        (asserts! (<= passenger-count u8) ERR-INVALID-INPUT)

        (map-set queue-positions
          { zone-id: zone-id, position: new-position }
          {
            license-plate: license-plate,
            driver: tx-sender,
            entry-time: block-height,
            estimated-pickup-time: estimated-pickup,
            passenger-count: passenger-count
          }
        )

        (map-set pickup-zones
          { zone-id: zone-id }
          (merge zone-data { current-occupancy: new-position })
        )

        (print {
          event: "vehicle-joined-queue",
          zone-id: zone-id,
          license-plate: license-plate,
          position: new-position,
          estimated-pickup-time: estimated-pickup,
          block-height: block-height
        })

        (ok new-position)
      )
    )
    ERR-ZONE-NOT-FOUND
  )
)

(define-public (complete-pickup
  (record-id uint)
  (zone-id uint)
  (license-plate (string-ascii 20))
  (destination-zone (string-ascii 100))
  (trip-duration uint)
)
  (match (map-get? pickup-zones { zone-id: zone-id })
    zone-data
    (let
      (
        (fee-amount (if (get fee-required zone-data) (var-get zone-fee) u0))
        (new-occupancy (if (> (get current-occupancy zone-data) u0)
                         (- (get current-occupancy zone-data) u1)
                         u0))
      )
      (begin
        (asserts! (get active zone-data) ERR-ZONE-NOT-FOUND)
        (asserts! (> trip-duration u0) ERR-INVALID-INPUT)

        (map-set pickup-records
          { record-id: record-id }
          {
            zone-id: zone-id,
            license-plate: license-plate,
            driver: tx-sender,
            pickup-time: block-height,
            passenger-count: u1,
            destination-zone: destination-zone,
            trip-duration: trip-duration,
            fee-paid: fee-amount
          }
        )

        (map-set pickup-zones
          { zone-id: zone-id }
          (merge zone-data { current-occupancy: new-occupancy })
        )

        (print {
          event: "pickup-completed",
          record-id: record-id,
          zone-id: zone-id,
          license-plate: license-plate,
          destination-zone: destination-zone,
          fee-paid: fee-amount,
          block-height: block-height
        })

        (ok true)
      )
    )
    ERR-ZONE-NOT-FOUND
  )
)

(define-public (update-zone-statistics
  (zone-id uint)
  (date uint)
  (total-pickups uint)
  (total-vehicles uint)
  (average-wait-time uint)
  (peak-occupancy uint)
  (revenue-collected uint)
)
  (begin
    (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-some (map-get? pickup-zones { zone-id: zone-id })) ERR-ZONE-NOT-FOUND)

    (map-set zone-statistics
      { zone-id: zone-id, date: date }
      {
        total-pickups: total-pickups,
        total-vehicles: total-vehicles,
        average-wait-time: average-wait-time,
        peak-occupancy: peak-occupancy,
        revenue-collected: revenue-collected
      }
    )

    (print {
      event: "zone-statistics-updated",
      zone-id: zone-id,
      date: date,
      total-pickups: total-pickups,
      revenue-collected: revenue-collected,
      block-height: block-height
    })

    (ok true)
  )
)

(define-public (deactivate-zone (zone-id uint))
  (match (map-get? pickup-zones { zone-id: zone-id })
    zone-data
    (begin
      (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

      (map-set pickup-zones
        { zone-id: zone-id }
        (merge zone-data { active: false })
      )

      (print {
        event: "zone-deactivated",
        zone-id: zone-id,
        block-height: block-height
      })

      (ok true)
    )
    ERR-ZONE-NOT-FOUND
  )
)

(define-public (revoke-vehicle-authorization (license-plate (string-ascii 20)))
  (match (map-get? vehicle-authorizations { license-plate: license-plate })
    auth-data
    (begin
      (asserts! (is-eq tx-sender (var-get contract-admin)) ERR-NOT-AUTHORIZED)

      (map-set vehicle-authorizations
        { license-plate: license-plate }
        (merge auth-data { status: "revoked" })
      )

      (print {
        event: "authorization-revoked",
        license-plate: license-plate,
        operator: (get operator auth-data),
        block-height: block-height
      })

      (ok true)
    )
    ERR-VEHICLE-NOT-AUTHORIZED
  )
)
