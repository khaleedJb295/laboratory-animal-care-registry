;; title: laboratory_animal_care_registry
;; version: 1.0.0
;; summary: Smart contract for Laboratory Animal Care Registry

(define-constant contract-owner tx-sender)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-DUPLICATE-RECORD u409)

(define-data-var total-animals uint u0)
(define-data-var total-facilities uint u0)

(define-map animals
  { animal-id: uint }
  {
    species: (string-ascii 30),
    facility-id: uint,
    health-status: (string-ascii 20),
    last-checkup: uint,
    caretaker: principal,
    created-at: uint
  }
)

(define-map facilities
  { facility-id: uint }
  {
    name: (string-ascii 50),
    location: (string-ascii 100),
    capacity: uint,
    manager: principal,
    registered-at: uint
  }
)

(define-map care-logs
  { log-id: uint }
  {
    animal-id: uint,
    care-type: (string-ascii 30),
    notes: (string-ascii 200),
    timestamp: uint,
    logged-by: principal
  }
)

(define-read-only (get-animal (animal-id uint))
  (map-get? animals { animal-id: animal-id })
)

(define-read-only (get-facility (facility-id uint))
  (map-get? facilities { facility-id: facility-id })
)

(define-read-only (get-total-animals)
  (ok (var-get total-animals))
)

(define-public (register-facility
  (facility-id uint)
  (name (string-ascii 50))
  (location (string-ascii 100))
  (capacity uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err ERR-UNAUTHORIZED))
    (asserts! (is-none (map-get? facilities { facility-id: facility-id })) (err ERR-DUPLICATE-RECORD))
    (map-set facilities
      { facility-id: facility-id }
      {
        name: name,
        location: location,
        capacity: capacity,
        manager: tx-sender,
        registered-at: burn-block-height
      }
    )
    (var-set total-facilities (+ (var-get total-facilities) u1))
    (ok true)
  )
)

(define-public (admit-animal
  (animal-id uint)
  (species (string-ascii 30))
  (facility-id uint)
  (caretaker principal))
  (begin
    (asserts! (is-some (map-get? facilities { facility-id: facility-id })) (err ERR-NOT-FOUND))
    (asserts! (is-none (map-get? animals { animal-id: animal-id })) (err ERR-DUPLICATE-RECORD))
    (map-set animals
      { animal-id: animal-id }
      {
        species: species,
        facility-id: facility-id,
        health-status: "healthy",
        last-checkup: burn-block-height,
        caretaker: caretaker,
        created-at: burn-block-height
      }
    )
    (var-set total-animals (+ (var-get total-animals) u1))
    (ok true)
  )
)

(define-public (update-health-status
  (animal-id uint)
  (new-status (string-ascii 20)))
  (let ((animal (map-get? animals { animal-id: animal-id })))
    (begin
      (asserts! (is-some animal) (err ERR-NOT-FOUND))
      (asserts! (is-eq tx-sender contract-owner) (err ERR-UNAUTHORIZED))
      (map-set animals
        { animal-id: animal-id }
        (merge (unwrap-panic animal) { health-status: new-status, last-checkup: burn-block-height })
      )
      (ok true)
    )
  )
)

(define-public (log-care-activity
  (log-id uint)
  (animal-id uint)
  (care-type (string-ascii 30))
  (notes (string-ascii 200)))
  (begin
    (asserts! (is-some (map-get? animals { animal-id: animal-id })) (err ERR-NOT-FOUND))
    (map-set care-logs
      { log-id: log-id }
      {
        animal-id: animal-id,
        care-type: care-type,
        notes: notes,
        timestamp: burn-block-height,
        logged-by: tx-sender
      }
    )
    (ok true)
  )
)

(define-public (discharge-animal (animal-id uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) (err ERR-UNAUTHORIZED))
    (asserts! (is-some (map-get? animals { animal-id: animal-id })) (err ERR-NOT-FOUND))
    (map-delete animals { animal-id: animal-id })
    (ok true)
  )
)
