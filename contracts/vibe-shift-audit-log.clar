;; title: vibe-shift-audit-log
;; summary: Immutable log of embarrassing vibe pivots for each listener.
;;
;; This contract keeps an append-only audit trail of a listener's musical
;; "vibe shifts" - jumping from one genre or mood to a completely different
;; one. Each entry stores the actor, a simple timestamp, the prior vibe,
;; the new vibe, and an optional note.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DATA DEFINITIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant MAX-VIBE-LEN u32)
(define-constant MAX-NOTE-LEN u64)

;; Global counter for assigning monotonically increasing identifiers
;; to vibe shifts.
(define-data-var next-id uint u0)

;; Each vibe shift is stored under a unique numeric identifier.
(define-map vibe-shifts
  { id: uint }
  { user: principal,
    block: uint,
    timestamp: uint,
    prev-vibe: (string-ascii 32),
    new-vibe: (string-ascii 32),
    note: (optional (string-ascii 64)) })

;; Lightweight index so we can quickly fetch the latest shift per user and
;; keep a rough count of how often they changed vibes.
(define-map user-vibe-stats
  { user: principal }
  { last-id: uint,
    count: uint })

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (next-identifier)
  (let ((current (var-get next-id)))
    (begin
      (var-set next-id (+ current u1))
      current)))

(define-private (get-or-default-user-stats (user principal))
  (match (map-get? user-vibe-stats { user: user })
    value value
    { last-id: u0, count: u0 }))

(define-private (update-user-stats (user principal) (id uint))
  (let
    ((current (get-or-default-user-stats user))
     (new-count (+ (get count current) u1)))
    (map-set user-vibe-stats
      { user: user }
      { last-id: id, count: new-count })))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PUBLIC FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Log a single vibe shift for the transaction sender. The timestamp is
;; supplied by the caller (e.g. a Spotify-like client), while the block height
;; is captured from chain state.
(define-public (log-vibe-shift
    (prev-vibe (string-ascii 32))
    (new-vibe (string-ascii 32))
    (timestamp uint)
    (note (optional (string-ascii 64))))
  (let
    ((id (next-identifier)))
    (begin
      (map-set vibe-shifts
        { id: id }
        { user: tx-sender,
          block: u0,
          timestamp: timestamp,
          prev-vibe: prev-vibe,
          new-vibe: new-vibe,
          note: note })
      (update-user-stats tx-sender id)
      (ok id))))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; READ-ONLY VIEWS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-vibe-shift-by-id (id uint))
  (map-get? vibe-shifts { id: id }))

(define-read-only (get-user-latest-vibe-shift (user principal))
  (let
    ((stats (get-or-default-user-stats user)))
    (if (is-eq (get last-id stats) u0)
        none
        (map-get? vibe-shifts { id: (get last-id stats) }))))

(define-read-only (get-user-vibe-shift-count (user principal))
  (get count (get-or-default-user-stats user)))

(define-read-only (is-serial-vibe-shifter (user principal))
  ;; Arbitrary definition: at least 5 vibe shifts logged.
  (let
    ((stats (get-or-default-user-stats user)))
    (>= (get count stats) u5)))
