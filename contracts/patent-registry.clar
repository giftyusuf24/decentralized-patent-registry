;; Decentralized Patent Registry
;; A blockchain-based system for registering intellectual property and establishing proof of creation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-not-authorized (err u100))
(define-constant err-patent-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-invalid-transfer (err u104))
(define-constant err-patent-revoked (err u105))
(define-constant err-invalid-input (err u106))
(define-constant err-prior-art-not-found (err u107))

;; Patent status enumeration
(define-constant status-active u1)
(define-constant status-expired u2)
(define-constant status-revoked u3)
(define-constant status-pending u4)

;; Data Variables
(define-data-var patent-id-nonce uint u0)
(define-data-var total-patents uint u0)

;; Data Maps

;; Main patent storage with comprehensive metadata
(define-map patents
  { patent-id: uint }
  {
    owner: principal,
    title: (string-ascii 256),
    description: (string-utf8 1024),
    proof-hash: (buff 32),
    creation-timestamp: uint,
    registration-block: uint,
    status: uint,
    category: (string-ascii 64),
    inventor-name: (string-ascii 128),
    country-code: (string-ascii 3),
    expiration-block: uint
  }
)

;; Track ownership history for each patent
(define-map ownership-history
  { patent-id: uint, transfer-index: uint }
  {
    from-owner: principal,
    to-owner: principal,
    transfer-timestamp: uint,
    transfer-block: uint
  }
)

;; Count transfers per patent
(define-map transfer-count
  { patent-id: uint }
  { count: uint }
)

;; Track patents by owner
(define-map owner-patents
  { owner: principal, index: uint }
  { patent-id: uint }
)

;; Count patents per owner
(define-map owner-patent-count
  { owner: principal }
  { count: uint }
)

;; Prior art references linking patents
(define-map prior-art
  { patent-id: uint, reference-index: uint }
  {
    referenced-patent-id: uint,
    relationship-type: (string-ascii 64),
    added-timestamp: uint
  }
)

;; Count prior art references per patent
(define-map prior-art-count
  { patent-id: uint }
  { count: uint }
)

;; Patent metadata extensions
(define-map patent-extensions
  { patent-id: uint }
  {
    claims-count: uint,
    drawings-hash: (optional (buff 32)),
    technical-field: (string-ascii 128),
    keywords: (string-ascii 256)
  }
)

;; Read-only functions

;; Get patent details by ID
(define-read-only (get-patent-by-id (patent-id uint))
  (map-get? patents { patent-id: patent-id })
)

;; Get patent owner
(define-read-only (get-patent-owner (patent-id uint))
  (match (map-get? patents { patent-id: patent-id })
    patent-data (ok (get owner patent-data))
    err-patent-not-found
  )
)

;; Check if caller is patent owner
(define-read-only (is-patent-owner (patent-id uint) (caller principal))
  (match (map-get? patents { patent-id: patent-id })
    patent-data (ok (is-eq (get owner patent-data) caller))
    err-patent-not-found
  )
)

;; Get patent status
(define-read-only (get-patent-status (patent-id uint))
  (match (map-get? patents { patent-id: patent-id })
    patent-data (ok (get status patent-data))
    err-patent-not-found
  )
)

;; Get total number of registered patents
(define-read-only (get-total-patents)
  (ok (var-get total-patents))
)

;; Get patent count for specific owner
(define-read-only (get-owner-patent-count (owner principal))
  (match (map-get? owner-patent-count { owner: owner })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get specific patent ID owned by principal at index
(define-read-only (get-owner-patent-at-index (owner principal) (index uint))
  (map-get? owner-patents { owner: owner, index: index })
)

;; Get ownership transfer history
(define-read-only (get-transfer-history (patent-id uint) (transfer-index uint))
  (map-get? ownership-history { patent-id: patent-id, transfer-index: transfer-index })
)

;; Get total transfers for a patent
(define-read-only (get-transfer-count (patent-id uint))
  (match (map-get? transfer-count { patent-id: patent-id })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get prior art reference
(define-read-only (get-prior-art-reference (patent-id uint) (reference-index uint))
  (map-get? prior-art { patent-id: patent-id, reference-index: reference-index })
)

;; Get prior art count for patent
(define-read-only (get-prior-art-count (patent-id uint))
  (match (map-get? prior-art-count { patent-id: patent-id })
    count-data (ok (get count count-data))
    (ok u0)
  )
)

;; Get patent extensions
(define-read-only (get-patent-extensions (patent-id uint))
  (map-get? patent-extensions { patent-id: patent-id })
)

;; Check if patent is active
(define-read-only (is-patent-active (patent-id uint))
  (match (map-get? patents { patent-id: patent-id })
    patent-data (ok (is-eq (get status patent-data) status-active))
    err-patent-not-found
  )
)

;; Private functions

;; Increment owner's patent count
(define-private (increment-owner-count (owner principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? owner-patent-count { owner: owner }))))
    )
    (map-set owner-patent-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    current-count
  )
)

;; Decrement owner's patent count
(define-private (decrement-owner-count (owner principal))
  (let
    (
      (current-count (default-to u0 (get count (map-get? owner-patent-count { owner: owner }))))
    )
    (if (> current-count u0)
      (map-set owner-patent-count
        { owner: owner }
        { count: (- current-count u1) }
      )
      false
    )
  )
)

;; Validate status value
(define-private (is-valid-status (status uint))
  (or (is-eq status status-active)
      (or (is-eq status status-expired)
          (or (is-eq status status-revoked)
              (is-eq status status-pending))))
)

;; Public functions

;; Register a new patent
(define-public (register-patent
    (title (string-ascii 256))
    (description (string-utf8 1024))
    (proof-hash (buff 32))
    (category (string-ascii 64))
    (inventor-name (string-ascii 128))
    (country-code (string-ascii 3))
    (expiration-blocks uint)
  )
  (let
    (
      (new-patent-id (+ (var-get patent-id-nonce) u1))
      (caller tx-sender)
      (current-block stacks-block-height)
      (owner-index (increment-owner-count caller))
    )
    ;; Validate inputs
    (asserts! (> (len title) u0) err-invalid-input)
    (asserts! (> (len description) u0) err-invalid-input)
    (asserts! (> expiration-blocks u0) err-invalid-input)
    
    ;; Store patent data
    (map-set patents
      { patent-id: new-patent-id }
      {
        owner: caller,
        title: title,
        description: description,
        proof-hash: proof-hash,
        creation-timestamp: burn-block-height,
        registration-block: current-block,
        status: status-active,
        category: category,
        inventor-name: inventor-name,
        country-code: country-code,
        expiration-block: (+ current-block expiration-blocks)
      }
    )
    
    ;; Add to owner's patent list
    (map-set owner-patents
      { owner: caller, index: owner-index }
      { patent-id: new-patent-id }
    )
    
    ;; Initialize transfer count
    (map-set transfer-count
      { patent-id: new-patent-id }
      { count: u0 }
    )
    
    ;; Initialize prior art count
    (map-set prior-art-count
      { patent-id: new-patent-id }
      { count: u0 }
    )
    
    ;; Update counters
    (var-set patent-id-nonce new-patent-id)
    (var-set total-patents (+ (var-get total-patents) u1))
    
    (ok new-patent-id)
  )
)

;; Transfer patent ownership
(define-public (transfer-patent-ownership (patent-id uint) (new-owner principal))
  (let
    (
      (patent-data (unwrap! (map-get? patents { patent-id: patent-id }) err-patent-not-found))
      (current-owner (get owner patent-data))
      (current-status (get status patent-data))
      (current-transfer-count (default-to u0 (get count (map-get? transfer-count { patent-id: patent-id }))))
    )
    ;; Validate caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)
    
    ;; Validate patent is not revoked
    (asserts! (not (is-eq current-status status-revoked)) err-patent-revoked)
    
    ;; Validate new owner is different
    (asserts! (not (is-eq current-owner new-owner)) err-invalid-transfer)
    
    ;; Record transfer in history
    (map-set ownership-history
      { patent-id: patent-id, transfer-index: current-transfer-count }
      {
        from-owner: current-owner,
        to-owner: new-owner,
        transfer-timestamp: burn-block-height,
        transfer-block: stacks-block-height
      }
    )
    
    ;; Update transfer count
    (map-set transfer-count
      { patent-id: patent-id }
      { count: (+ current-transfer-count u1) }
    )
    
    ;; Update patent owner
    (map-set patents
      { patent-id: patent-id }
      (merge patent-data { owner: new-owner })
    )
    
    ;; Update owner counts
    (decrement-owner-count current-owner)
    (let
      (
        (new-owner-index (increment-owner-count new-owner))
      )
      (map-set owner-patents
        { owner: new-owner, index: new-owner-index }
        { patent-id: patent-id }
      )
    )
    
    (ok true)
  )
)

;; Update patent status
(define-public (update-patent-status (patent-id uint) (new-status uint))
  (let
    (
      (patent-data (unwrap! (map-get? patents { patent-id: patent-id }) err-patent-not-found))
      (current-owner (get owner patent-data))
    )
    ;; Validate caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)
    
    ;; Validate status value
    (asserts! (is-valid-status new-status) err-invalid-status)
    
    ;; Update patent status
    (map-set patents
      { patent-id: patent-id }
      (merge patent-data { status: new-status })
    )
    
    (ok true)
  )
)

;; Revoke a patent
(define-public (revoke-patent (patent-id uint))
  (let
    (
      (patent-data (unwrap! (map-get? patents { patent-id: patent-id }) err-patent-not-found))
      (current-owner (get owner patent-data))
    )
    ;; Validate caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)
    
    ;; Update patent status to revoked
    (map-set patents
      { patent-id: patent-id }
      (merge patent-data { status: status-revoked })
    )
    
    (ok true)
  )
)

;; Add prior art reference to patent
(define-public (add-prior-art-reference
    (patent-id uint)
    (referenced-patent-id uint)
    (relationship-type (string-ascii 64))
  )
  (let
    (
      (patent-data (unwrap! (map-get? patents { patent-id: patent-id }) err-patent-not-found))
      (referenced-data (unwrap! (map-get? patents { patent-id: referenced-patent-id }) err-prior-art-not-found))
      (current-owner (get owner patent-data))
      (current-count (default-to u0 (get count (map-get? prior-art-count { patent-id: patent-id }))))
    )
    ;; Validate caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)
    
    ;; Add prior art reference
    (map-set prior-art
      { patent-id: patent-id, reference-index: current-count }
      {
        referenced-patent-id: referenced-patent-id,
        relationship-type: relationship-type,
        added-timestamp: burn-block-height
      }
    )
    
    ;; Update prior art count
    (map-set prior-art-count
      { patent-id: patent-id }
      { count: (+ current-count u1) }
    )
    
    (ok true)
  )
)

;; Add extended metadata to patent
(define-public (add-patent-extensions
    (patent-id uint)
    (claims-count uint)
    (drawings-hash (optional (buff 32)))
    (technical-field (string-ascii 128))
    (keywords (string-ascii 256))
  )
  (let
    (
      (patent-data (unwrap! (map-get? patents { patent-id: patent-id }) err-patent-not-found))
      (current-owner (get owner patent-data))
    )
    ;; Validate caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)
    
    ;; Store extension data
    (map-set patent-extensions
      { patent-id: patent-id }
      {
        claims-count: claims-count,
        drawings-hash: drawings-hash,
        technical-field: technical-field,
        keywords: keywords
      }
    )
    
    (ok true)
  )
)

;; Update patent description
(define-public (update-patent-description (patent-id uint) (new-description (string-utf8 1024)))
  (let
    (
      (patent-data (unwrap! (map-get? patents { patent-id: patent-id }) err-patent-not-found))
      (current-owner (get owner patent-data))
    )
    ;; Validate caller is owner
    (asserts! (is-eq tx-sender current-owner) err-not-authorized)
    (asserts! (> (len new-description) u0) err-invalid-input)
    
    ;; Update description
    (map-set patents
      { patent-id: patent-id }
      (merge patent-data { description: new-description })
    )
    
    (ok true)
  )
)

;; title: patent-registry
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

