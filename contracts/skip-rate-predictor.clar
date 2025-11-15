;; title: skip-rate-predictor
;; summary: Tracks how often listeners skip tracks and derives a simple loyalty score.
;;
;; This contract models commitment-phobic listening behavior in a Spotify-like
;; environment. It records how many tracks a listener starts and how often they
;; skip before finishing. From those counts it computes a skip rate and a
;; derived "loyalty" score.

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; DATA DEFINITIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-constant ERR-NO-STATS u100)

;; Per-listener statistics: total tracks started vs skipped.
(define-map user-stats
  { listener: principal }
  { plays: uint,
    skips: uint })

;; Aggregate statistics across all listeners.
(define-data-var total-plays uint u0)
(define-data-var total-skips uint u0)

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; HELPERS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-private (get-or-default-stats (listener principal))
  (match (map-get? user-stats { listener: listener })
    stats stats
    { plays: u0, skips: u0 }))

(define-private (update-stats (listener principal) (delta-plays uint) (delta-skips uint))
  (let
    (
      (current (get-or-default-stats listener))
      (new-plays (+ (get plays current) delta-plays))
      (new-skips (+ (get skips current) delta-skips))
    )
    (begin
      (map-set user-stats
        { listener: listener }
        { plays: new-plays, skips: new-skips })
      (ok true))))

(define-private (safe-div (numerator uint) (denominator uint))
  (if (is-eq denominator u0)
      u0
      (/ numerator denominator)))

(define-private (compute-skip-rate (plays uint) (skips uint))
  ;; Skip rate expressed as a percentage in the range [0, 100].
  (if (is-eq plays u0)
      u0
      (let
        ((scaled (* skips u100)))
        (safe-div scaled plays))))

(define-private (compute-loyalty (skip-rate uint))
  ;; Loyalty is the inverse of skip rate: 100 - skip-rate, clamped at 0.
  (if (> skip-rate u100)
      u0
      (- u100 skip-rate)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; PUBLIC FUNCTIONS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;; Record that the sender started a track. Off-chain systems can decide whether
;; this represents reaching the chorus or just pressing play.
(define-public (record-play (track-id uint))
  (begin
    (var-set total-plays (+ (var-get total-plays) u1))
    (update-stats tx-sender u1 u0)))

;; Record that the sender skipped a track. We also bump the play counter to
;; keep stats consistent when only skip events are used.
(define-public (record-skip (track-id uint))
  (begin
    (var-set total-plays (+ (var-get total-plays) u1))
    (var-set total-skips (+ (var-get total-skips) u1))
    (update-stats tx-sender u1 u1)))

;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;
;; READ-ONLY VIEWS
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

(define-read-only (get-user-stats (listener principal))
  (ok (get-or-default-stats listener)))

(define-read-only (get-aggregate-stats)
  { total-plays: (var-get total-plays),
    total-skips: (var-get total-skips) })

(define-read-only (get-user-skip-rate (listener principal))
  (let
    ((stats (get-or-default-stats listener)))
    (ok (compute-skip-rate (get plays stats) (get skips stats)))))

(define-read-only (get-user-loyalty-score (listener principal))
  (let
    ((stats (get-or-default-stats listener))
     (skip-rate (compute-skip-rate (get plays (get-or-default-stats listener))
                                   (get skips (get-or-default-stats listener)))))
    (ok (compute-loyalty skip-rate))))

(define-read-only (is-commitment-phobic (listener principal))
  ;; A simple boolean label: true if skip rate is strictly above 60%.
  (let
    ((stats (get-or-default-stats listener))
     (threshold u60))
    (let
      ((rate (compute-skip-rate (get plays stats) (get skips stats))))
      (> rate threshold))))
