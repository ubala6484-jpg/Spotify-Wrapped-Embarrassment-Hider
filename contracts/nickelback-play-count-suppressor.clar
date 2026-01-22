;; Nickelback Play Count Suppressor
;; What happens in private browsing mode stays in private browsing mode

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-TRACK-NOT-FOUND (err u101))
(define-constant ERR-INVALID-SUPPRESSION-LEVEL (err u102))
(define-constant ERR-ALREADY-SUPPRESSED (err u103))
(define-constant ERR-NOT-SUPPRESSED (err u104))
(define-constant ERR-INVALID-PLAY-COUNT (err u105))
(define-constant ERR-SESSION-NOT-FOUND (err u106))
(define-constant ERR-EMERGENCY-COOLDOWN (err u107))

;; Suppression levels
(define-constant SUPPRESSION-NONE u0)
(define-constant SUPPRESSION-PARTIAL u1)
(define-constant SUPPRESSION-FULL u2)
(define-constant SUPPRESSION-NUCLEAR u3)

;; Data Variables
(define-data-var total-tracks-suppressed uint u0)
(define-data-var total-play-counts-hidden uint u0)
(define-data-var emergency-reveal-cooldown uint u1000) ;; blocks

;; Data Maps
(define-map suppressed-tracks
  { user: principal, track-id: (string-ascii 64) }
  {
    suppression-level: uint,
    real-play-count: uint,
    public-play-count: uint,
    suppressed-at: uint,
    track-name: (string-utf8 128),
    artist-name: (string-utf8 128),
    is-active: bool
  }
)

(define-map listening-sessions
  { user: principal, session-id: uint }
  {
    track-id: (string-ascii 64),
    timestamp: uint,
    is-private: bool,
    play-duration: uint,
    skip-threshold: uint
  }
)

(define-map user-stats
  { user: principal }
  {
    total-tracks-suppressed: uint,
    total-sessions: uint,
    total-private-plays: uint,
    last-emergency-reveal: uint,
    reputation-score: uint
  }
)

(define-map suppression-presets
  { preset-name: (string-ascii 32) }
  {
    suppression-level: uint,
    public-play-percentage: uint,
    auto-apply: bool,
    description: (string-utf8 256)
  }
)

;; Private Functions
(define-private (calculate-public-play-count (real-count uint) (suppression-level uint))
  (if (is-eq suppression-level SUPPRESSION-NONE)
    real-count
    (if (is-eq suppression-level SUPPRESSION-PARTIAL)
      (/ (* real-count u25) u100) ;; Show 25%
      (if (is-eq suppression-level SUPPRESSION-FULL)
        (/ (* real-count u5) u100) ;; Show 5%
        u0 ;; Nuclear: show nothing
      )
    )
  )
)

(define-private (is-valid-suppression-level (level uint))
  (or
    (is-eq level SUPPRESSION-NONE)
    (or
      (is-eq level SUPPRESSION-PARTIAL)
      (or
        (is-eq level SUPPRESSION-FULL)
        (is-eq level SUPPRESSION-NUCLEAR)
      )
    )
  )
)

(define-private (update-user-stats-internal (user principal) (increment-tracks bool) (increment-sessions bool) (increment-plays bool))
  (let
    (
      (current-stats (default-to
        { total-tracks-suppressed: u0, total-sessions: u0, total-private-plays: u0, last-emergency-reveal: u0, reputation-score: u100 }
        (map-get? user-stats { user: user })
      ))
    )
    (map-set user-stats
      { user: user }
      {
        total-tracks-suppressed: (if increment-tracks (+ (get total-tracks-suppressed current-stats) u1) (get total-tracks-suppressed current-stats)),
        total-sessions: (if increment-sessions (+ (get total-sessions current-stats) u1) (get total-sessions current-stats)),
        total-private-plays: (if increment-plays (+ (get total-private-plays current-stats) u1) (get total-private-plays current-stats)),
        last-emergency-reveal: (get last-emergency-reveal current-stats),
        reputation-score: (get reputation-score current-stats)
      }
    )
    true
  )
)

;; Public Functions

;; Register a track for suppression
(define-public (suppress-track (track-id (string-ascii 64)) (track-name (string-utf8 128)) (artist-name (string-utf8 128)) (real-play-count uint) (suppression-level uint))
  (let
    (
      (caller tx-sender)
      (public-count (calculate-public-play-count real-play-count suppression-level))
    )
    (asserts! (is-valid-suppression-level suppression-level) ERR-INVALID-SUPPRESSION-LEVEL)
    (asserts! (> real-play-count u0) ERR-INVALID-PLAY-COUNT)
    (asserts! (is-none (map-get? suppressed-tracks { user: caller, track-id: track-id })) ERR-ALREADY-SUPPRESSED)
    
    (map-set suppressed-tracks
      { user: caller, track-id: track-id }
      {
        suppression-level: suppression-level,
        real-play-count: real-play-count,
        public-play-count: public-count,
        suppressed-at: stacks-block-height,
        track-name: track-name,
        artist-name: artist-name,
        is-active: true
      }
    )
    
    (var-set total-tracks-suppressed (+ (var-get total-tracks-suppressed) u1))
    (var-set total-play-counts-hidden (+ (var-get total-play-counts-hidden) (- real-play-count public-count)))
    (update-user-stats-internal caller true false false)
    
    (ok { track-id: track-id, public-count: public-count, suppression-level: suppression-level })
  )
)

;; Update play count for a suppressed track
(define-public (update-play-count (track-id (string-ascii 64)) (new-play-count uint))
  (let
    (
      (caller tx-sender)
      (track-data (unwrap! (map-get? suppressed-tracks { user: caller, track-id: track-id }) ERR-TRACK-NOT-FOUND))
      (suppression-level (get suppression-level track-data))
      (new-public-count (calculate-public-play-count new-play-count suppression-level))
    )
    (asserts! (> new-play-count u0) ERR-INVALID-PLAY-COUNT)
    (asserts! (get is-active track-data) ERR-NOT-SUPPRESSED)
    
    (map-set suppressed-tracks
      { user: caller, track-id: track-id }
      (merge track-data {
        real-play-count: new-play-count,
        public-play-count: new-public-count
      })
    )
    
    (ok { real-count: new-play-count, public-count: new-public-count })
  )
)

;; Record a private listening session
(define-public (record-private-session (track-id (string-ascii 64)) (session-id uint) (play-duration uint) (skip-threshold uint))
  (let
    (
      (caller tx-sender)
    )
    (asserts! (> play-duration u0) ERR-INVALID-PLAY-COUNT)
    
    (map-set listening-sessions
      { user: caller, session-id: session-id }
      {
        track-id: track-id,
        timestamp: stacks-block-height,
        is-private: true,
        play-duration: play-duration,
        skip-threshold: skip-threshold
      }
    )
    
    (update-user-stats-internal caller false true true)
    (ok session-id)
  )
)

;; Change suppression level for an existing track
(define-public (change-suppression-level (track-id (string-ascii 64)) (new-level uint))
  (let
    (
      (caller tx-sender)
      (track-data (unwrap! (map-get? suppressed-tracks { user: caller, track-id: track-id }) ERR-TRACK-NOT-FOUND))
      (real-count (get real-play-count track-data))
      (new-public-count (calculate-public-play-count real-count new-level))
    )
    (asserts! (is-valid-suppression-level new-level) ERR-INVALID-SUPPRESSION-LEVEL)
    (asserts! (get is-active track-data) ERR-NOT-SUPPRESSED)
    
    (map-set suppressed-tracks
      { user: caller, track-id: track-id }
      (merge track-data {
        suppression-level: new-level,
        public-play-count: new-public-count
      })
    )
    
    (ok { new-level: new-level, new-public-count: new-public-count })
  )
)

;; Emergency reveal - when you finally own your truth
(define-public (emergency-reveal (track-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (track-data (unwrap! (map-get? suppressed-tracks { user: caller, track-id: track-id }) ERR-TRACK-NOT-FOUND))
      (user-data (default-to
        { total-tracks-suppressed: u0, total-sessions: u0, total-private-plays: u0, last-emergency-reveal: u0, reputation-score: u100 }
        (map-get? user-stats { user: caller })
      ))
    )
    (asserts! (get is-active track-data) ERR-NOT-SUPPRESSED)
    (asserts! (>= (- stacks-block-height (get last-emergency-reveal user-data)) (var-get emergency-reveal-cooldown)) ERR-EMERGENCY-COOLDOWN)
    
    (map-set suppressed-tracks
      { user: caller, track-id: track-id }
      (merge track-data {
        suppression-level: SUPPRESSION-NONE,
        public-play-count: (get real-play-count track-data),
        is-active: false
      })
    )
    
    (map-set user-stats
      { user: caller }
      (merge user-data { last-emergency-reveal: stacks-block-height })
    )
    
    (ok true)
  )
)

;; Deactivate suppression for a track
(define-public (deactivate-suppression (track-id (string-ascii 64)))
  (let
    (
      (caller tx-sender)
      (track-data (unwrap! (map-get? suppressed-tracks { user: caller, track-id: track-id }) ERR-TRACK-NOT-FOUND))
    )
    (asserts! (get is-active track-data) ERR-NOT-SUPPRESSED)
    
    (map-set suppressed-tracks
      { user: caller, track-id: track-id }
      (merge track-data { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

(define-read-only (get-track-info (user principal) (track-id (string-ascii 64)))
  (ok (map-get? suppressed-tracks { user: user, track-id: track-id }))
)

(define-read-only (get-public-play-count (user principal) (track-id (string-ascii 64)))
  (ok (get public-play-count (default-to
    { suppression-level: u0, real-play-count: u0, public-play-count: u0, suppressed-at: u0, track-name: u"", artist-name: u"", is-active: false }
    (map-get? suppressed-tracks { user: user, track-id: track-id })
  )))
)

(define-read-only (get-user-stats (user principal))
  (ok (map-get? user-stats { user: user }))
)

(define-read-only (get-session-info (user principal) (session-id uint))
  (ok (map-get? listening-sessions { user: user, session-id: session-id }))
)

(define-read-only (get-total-tracks-suppressed)
  (ok (var-get total-tracks-suppressed))
)

(define-read-only (get-total-plays-hidden)
  (ok (var-get total-play-counts-hidden))
)

(define-read-only (is-track-suppressed (user principal) (track-id (string-ascii 64)))
  (ok (is-some (map-get? suppressed-tracks { user: user, track-id: track-id })))
)

;; title: nickelback-play-count-suppressor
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


