;; title: greenhouse_kit_assembly_registry
;; version: 1.0.0
;; summary: Smart contract for Greenhouse Kit Assembly Registry

(define-constant ERR-NOT-FOUND u404)
(define-constant ERR-UNAUTHORIZED u401)
(define-constant ERR-INVALID-STATUS u400)
(define-constant ERR-ALREADY-EXISTS u409)

(define-data-var next-kit-id uint u0)
(define-data-var contract-owner principal tx-sender)

(define-map kits
  { kit-id: uint }
  {
    owner: principal,
    name: (string-ascii 100),
    status: (string-ascii 20),
    components-count: uint,
    created-at: uint,
    completed-at: (optional uint)
  }
)

(define-map components
  { kit-id: uint, component-id: uint }
  {
    name: (string-ascii 50),
    quantity: uint,
    installed: bool,
    installed-at: (optional uint)
  }
)

(define-map kit-assemblies
  { assembly-id: uint }
  {
    kit-id: uint,
    assembler: principal,
    assembly-date: uint,
    completion-percentage: uint,
    notes: (string-ascii 256)
  }
)

(define-public (register-kit (kit-name (string-ascii 100)) (components-count uint))
  (let
    (
      (kit-id (var-get next-kit-id))
    )
    (map-set kits
      { kit-id: kit-id }
      {
        owner: tx-sender,
        name: kit-name,
        status: "pending",
        components-count: components-count,
        created-at: burn-block-height,
        completed-at: none
      }
    )
    (var-set next-kit-id (+ kit-id u1))
    (ok kit-id)
  )
)

(define-public (add-component (kit-id uint) (component-id uint) (comp-name (string-ascii 50)) (qty uint))
  (let
    (
      (kit (map-get? kits { kit-id: kit-id }))
    )
    (if (is-none kit)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic kit))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set components
            { kit-id: kit-id, component-id: component-id }
            {
              name: comp-name,
              quantity: qty,
              installed: false,
              installed-at: none
            }
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (mark-component-installed (kit-id uint) (component-id uint))
  (let
    (
      (component (map-get? components { kit-id: kit-id, component-id: component-id }))
      (kit (map-get? kits { kit-id: kit-id }))
    )
    (if (is-none component)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic kit))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set components
            { kit-id: kit-id, component-id: component-id }
            (merge (unwrap-panic component) { installed: true, installed-at: (some burn-block-height) })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (complete-kit (kit-id uint))
  (let
    (
      (kit (map-get? kits { kit-id: kit-id }))
    )
    (if (is-none kit)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic kit))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set kits
            { kit-id: kit-id }
            (merge (unwrap-panic kit) { status: "completed", completed-at: (some burn-block-height) })
          )
          (ok true)
        )
      )
    )
  )
)

(define-public (update-kit-status (kit-id uint) (new-status (string-ascii 20)))
  (let
    (
      (kit (map-get? kits { kit-id: kit-id }))
    )
    (if (is-none kit)
      (err ERR-NOT-FOUND)
      (if (not (is-eq tx-sender (get owner (unwrap-panic kit))))
        (err ERR-UNAUTHORIZED)
        (begin
          (map-set kits
            { kit-id: kit-id }
            (merge (unwrap-panic kit) { status: new-status })
          )
          (ok true)
        )
      )
    )
  )
)

(define-read-only (get-kit (kit-id uint))
  (map-get? kits { kit-id: kit-id })
)

(define-read-only (get-component (kit-id uint) (component-id uint))
  (map-get? components { kit-id: kit-id, component-id: component-id })
)

(define-read-only (get-next-kit-id)
  (ok (var-get next-kit-id))
)
