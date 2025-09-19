;; sapphire-lexicon-protocol - Blue gem inspired lexicon management system

;; Comprehensive tracking, access control, and lifecycle management for unique digital specimens
;; Each specimen contains quantum-encoded metadata including classification, dimensional properties, and provenance data

;; -----------------------------
;; CORE PROTOCOL CONSTANTS
;; -----------------------------
;; Primary protocol administrator designation
(define-constant NEXUS-CONTROLLER tx-sender)

;; Protocol response status definitions for operation feedback
(define-constant RESPONSE-SPECIMEN-NOT-FOUND (err u301))      ;; Specimen lookup failure indicator
(define-constant RESPONSE-CONTROLLER-ONLY (err u307))         ;; Administrative privilege requirement indicator
(define-constant RESPONSE-SPECIMEN-EXISTS (err u302))         ;; Duplicate specimen registration indicator
(define-constant RESPONSE-INVALID-LABEL (err u303))           ;; Label format validation failure indicator
(define-constant RESPONSE-INVALID-SCALE (err u304))           ;; Scale parameter validation failure indicator
(define-constant RESPONSE-ACCESS-DENIED (err u305))           ;; Permission validation failure indicator
(define-constant RESPONSE-TARGET-INVALID (err u306))          ;; Recipient validation failure indicator
(define-constant RESPONSE-VIEW-RESTRICTED (err u308))         ;; Viewing access restriction indicator

;; -----------------------------
;; QUANTUM STATE VARIABLES
;; -----------------------------
;; Global specimen counter for sequential identification
(define-data-var total-specimen-count uint u0)

;; -----------------------------
;; PRIMARY DATA MAPPINGS
;; -----------------------------
;; Central specimen data repository with quantum-encoded properties
(define-map quantum-specimen-vault
  { specimen-index: uint }
  {
    specimen-label: (string-ascii 64),           ;; Primary identification label
    originator: principal,                       ;; Entity responsible for specimen creation
    scale-factor: uint,                          ;; Dimensional scale measurement
    genesis-height: uint,                        ;; Blockchain height at creation time
    metadata-payload: (string-ascii 128),       ;; Extended descriptive information
    taxonomy-tags: (list 10 (string-ascii 32))  ;; Categorical classification markers
  }
)

;; Access control matrix for specimen-specific permissions
(define-map nexus-access-control
  { specimen-index: uint, accessor: principal }
  { viewing-privilege: bool }
)

;; -----------------------------
;; INTERNAL VALIDATION ROUTINES
;; -----------------------------
;; Specimen existence verification routine
(define-private (specimen-registered? (specimen-index uint))
  (is-some (map-get? quantum-specimen-vault { specimen-index: specimen-index }))
)

;; Taxonomy tag format validation routine
(define-private (valid-taxonomy-tag? (tag (string-ascii 32)))
  (and 
    (> (len tag) u0)
    (< (len tag) u33)
  )
)

;; Comprehensive taxonomy collection validation
(define-private (taxonomy-collection-valid? (tags (list 10 (string-ascii 32))))
  (and
    (> (len tags) u0)
    (<= (len tags) u10)
    (is-eq (len (filter valid-taxonomy-tag? tags)) (len tags))
  )
)

;; String boundary validation utility
(define-private (string-bounds-valid? (text (string-ascii 64)) (lower uint) (upper uint))
  (and 
    (>= (len text) lower)
    (<= (len text) upper)
  )
)

;; Originator identity verification for specimen
(define-private (specimen-originator? (specimen-index uint) (candidate principal))
  (match (map-get? quantum-specimen-vault { specimen-index: specimen-index })
    specimen-data (is-eq (get originator specimen-data) candidate)
    false
  )
)

;; Scale factor extraction utility
(define-private (extract-specimen-scale (specimen-index uint))
  (default-to u0 
    (get scale-factor 
      (map-get? quantum-specimen-vault { specimen-index: specimen-index })
    )
  )
)

;; Sequential counter increment with previous value return
(define-private (advance-specimen-counter)
  (let ((previous-count (var-get total-specimen-count)))
    (var-set total-specimen-count (+ previous-count u1))
    (ok previous-count)
  )
)

;; -----------------------------
;; PUBLIC PROTOCOL INTERFACES
;; -----------------------------
;; Specimen ownership transfer mechanism
(define-public (transfer-specimen-control (specimen-index uint) (recipient principal))
  (let
    (
      (specimen-data (unwrap! (map-get? quantum-specimen-vault { specimen-index: specimen-index }) RESPONSE-SPECIMEN-NOT-FOUND))
    )
    ;; Validation sequence for transfer operation
    (asserts! (specimen-registered? specimen-index) RESPONSE-SPECIMEN-NOT-FOUND)
    (asserts! (is-eq (get originator specimen-data) tx-sender) RESPONSE-ACCESS-DENIED)

    ;; Execute ownership modification
    (map-set quantum-specimen-vault
      { specimen-index: specimen-index }
      (merge specimen-data { originator: recipient })
    )
    (ok true)
  )
)

;; New specimen registration protocol
(define-public (initialize-specimen (label (string-ascii 64)) (scale uint) (payload (string-ascii 128)) (tags (list 10 (string-ascii 32))))
  (let
    (
      (next-specimen-id (+ (var-get total-specimen-count) u1))
    )
    ;; Input parameter validation sequence
    (asserts! (and (> (len label) u0) (< (len label) u65)) RESPONSE-INVALID-LABEL)
    (asserts! (and (> scale u0) (< scale u1000000000)) RESPONSE-INVALID-SCALE)
    (asserts! (and (> (len payload) u0) (< (len payload) u129)) RESPONSE-INVALID-LABEL)
    (asserts! (taxonomy-collection-valid? tags) RESPONSE-INVALID-LABEL)

    ;; Create specimen record in quantum vault
    (map-insert quantum-specimen-vault
      { specimen-index: next-specimen-id }
      {
        specimen-label: label,
        originator: tx-sender,
        scale-factor: scale,
        genesis-height: block-height,
        metadata-payload: payload,
        taxonomy-tags: tags
      }
    )

    ;; Establish initial access privileges for creator
    (map-insert nexus-access-control
      { specimen-index: next-specimen-id, accessor: tx-sender }
      { viewing-privilege: true }
    )

    ;; Update global counter state
    (var-set total-specimen-count next-specimen-id)
    (ok next-specimen-id)
  )
)

;; Specimen removal protocol
(define-public (eliminate-specimen (specimen-index uint))
  (let
    (
      (specimen-data (unwrap! (map-get? quantum-specimen-vault { specimen-index: specimen-index }) RESPONSE-SPECIMEN-NOT-FOUND))
    )
    ;; Authorization validation for elimination
    (asserts! (specimen-registered? specimen-index) RESPONSE-SPECIMEN-NOT-FOUND)
    (asserts! (is-eq (get originator specimen-data) tx-sender) RESPONSE-ACCESS-DENIED)

    ;; Execute specimen elimination
    (map-delete quantum-specimen-vault { specimen-index: specimen-index })
    (ok true)
  )
)

;; Specimen metadata modification protocol
(define-public (update-specimen-properties (specimen-index uint) (updated-label (string-ascii 64)) (updated-scale uint) (updated-payload (string-ascii 128)) (updated-tags (list 10 (string-ascii 32))))
  (let
    (
      (specimen-data (unwrap! (map-get? quantum-specimen-vault { specimen-index: specimen-index }) RESPONSE-SPECIMEN-NOT-FOUND))
    )
    ;; Comprehensive validation for update operation
    (asserts! (specimen-registered? specimen-index) RESPONSE-SPECIMEN-NOT-FOUND)
    (asserts! (is-eq (get originator specimen-data) tx-sender) RESPONSE-ACCESS-DENIED)
    (asserts! (and (> (len updated-label) u0) (< (len updated-label) u65)) RESPONSE-INVALID-LABEL)
    (asserts! (and (> updated-scale u0) (< updated-scale u1000000000)) RESPONSE-INVALID-SCALE)
    (asserts! (and (> (len updated-payload) u0) (< (len updated-payload) u129)) RESPONSE-INVALID-LABEL)
    (asserts! (taxonomy-collection-valid? updated-tags) RESPONSE-INVALID-LABEL)

    ;; Apply property modifications to specimen
    (map-set quantum-specimen-vault
      { specimen-index: specimen-index }
      (merge specimen-data { 
        specimen-label: updated-label, 
        scale-factor: updated-scale, 
        metadata-payload: updated-payload, 
        taxonomy-tags: updated-tags 
      })
    )
    (ok true)
  )
)

;; Access privilege verification interface
(define-public (check-access-rights (specimen-index uint) (accessor principal))
  (let
    (
      (access-data (map-get? nexus-access-control { specimen-index: specimen-index, accessor: accessor }))
    )
    (ok (is-some access-data))
  )
)

;; Metadata payload retrieval interface
(define-public (retrieve-specimen-payload (specimen-index uint))
  (let
    (
      (specimen-data (unwrap! (map-get? quantum-specimen-vault { specimen-index: specimen-index }) RESPONSE-SPECIMEN-NOT-FOUND))
    )
    (ok (get metadata-payload specimen-data))
  )
)

;; Label format validation interface
(define-public (validate-label-format (label (string-ascii 64)))
  (ok (and (> (len label) u0) (<= (len label) u64)))
)

;; Taxonomy tag count calculation interface
(define-public (calculate-taxonomy-count (specimen-index uint))
  (let
    (
      (specimen-data (unwrap! (map-get? quantum-specimen-vault { specimen-index: specimen-index }) RESPONSE-SPECIMEN-NOT-FOUND))
    )
    (ok (len (get taxonomy-tags specimen-data)))
  )
)

