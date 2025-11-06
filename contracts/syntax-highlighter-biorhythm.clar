;; title: syntax-highlighter-biorhythm
;; version: 1.0.0
;; summary: Maps energy levels to color temperature for adaptive theming
;; description: This contract manages developer biorhythm states and translates them
;; into optimal color temperatures for syntax highlighting. It tracks energy levels,
;; activity patterns, and user preferences to create a responsive visual experience.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-invalid-energy (err u101))
(define-constant err-invalid-temperature (err u102))
(define-constant err-not-found (err u103))
(define-constant err-invalid-range (err u104))

;; Energy level bounds (0-100)
(define-constant min-energy u0)
(define-constant max-energy u100)

;; Color temperature ranges (in Kelvin)
(define-constant min-temp u2700)  ;; Warm (low energy)
(define-constant max-temp u9000)  ;; Cool (high energy)
(define-constant default-min-temp u4000)
(define-constant default-max-temp u7000)

;; Time constants (in blocks)
(define-constant energy-decay-period u144)  ;; ~24 hours
(define-constant activity-weight u25)  ;; 25% weight for recent activity

;; Data Variables
(define-data-var total-users uint u0)
(define-data-var global-average-energy uint u50)

;; Data Maps

;; Stores current energy state for each user
(define-map energy-states
  principal
  {
    energy-level: uint,
    last-updated: uint,
    update-count: uint,
    average-energy: uint
  }
)

;; Stores user theme preferences
(define-map theme-preferences
  principal
  {
    min-color-temp: uint,
    max-color-temp: uint,
    sensitivity: uint,  ;; 0-100, affects transition speed
    auto-adjust: bool
  }
)

;; Stores historical energy patterns
(define-map energy-history
  { user: principal, timestamp: uint }
  { energy: uint, context: (string-ascii 50) }
)

;; Stores calculated color temperatures
(define-map color-mappings
  principal
  {
    current-temp: uint,
    target-temp: uint,
    last-calculated: uint
  }
)

;; Private Functions

;; Calculate color temperature based on energy level
(define-private (calculate-temperature (energy uint) (min-temp-val uint) (max-temp-val uint))
  (let
    (
      (range (- max-temp-val min-temp-val))
      (energy-ratio (/ (* energy u100) max-energy))
      (temp-offset (/ (* range energy-ratio) u100))
    )
    (+ min-temp-val temp-offset)
  )
)

;; Apply decay to energy level based on time elapsed
(define-private (apply-energy-decay (current-energy uint) (blocks-elapsed uint))
  (let
    (
      (decay-factor (/ (* blocks-elapsed u100) energy-decay-period))
      (energy-loss (/ (* current-energy decay-factor) u100))
      (decayed-energy (if (> current-energy energy-loss)
                         (- current-energy energy-loss)
                         u0))
    )
    decayed-energy
  )
)

;; Calculate weighted average between old and new energy
(define-private (calculate-weighted-average (old-energy uint) (new-energy uint))
  (let
    (
      (old-weight (- u100 activity-weight))
      (old-contribution (/ (* old-energy old-weight) u100))
      (new-contribution (/ (* new-energy activity-weight) u100))
    )
    (+ old-contribution new-contribution)
  )
)

;; Validate energy level is within bounds
(define-private (is-valid-energy (energy uint))
  (and (>= energy min-energy) (<= energy max-energy))
)

;; Validate temperature is within bounds
(define-private (is-valid-temperature (temp uint))
  (and (>= temp min-temp) (<= temp max-temp))
)

;; Public Functions

;; Initialize user with default settings
(define-public (initialize-user)
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (existing-state (map-get? energy-states user))
    )
    (if (is-none existing-state)
      (begin
        (map-set energy-states user {
          energy-level: u50,
          last-updated: current-block,
          update-count: u0,
          average-energy: u50
        })
        (map-set theme-preferences user {
          min-color-temp: default-min-temp,
          max-color-temp: default-max-temp,
          sensitivity: u50,
          auto-adjust: true
        })
        (map-set color-mappings user {
          current-temp: u5500,
          target-temp: u5500,
          last-calculated: current-block
        })
        (var-set total-users (+ (var-get total-users) u1))
        (ok true)
      )
      (ok false)
    )
  )
)

;; Set energy level for the calling user
(define-public (set-energy-level (new-energy uint))
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (existing-state (map-get? energy-states user))
    )
    (asserts! (is-valid-energy new-energy) err-invalid-energy)
    (match existing-state
      state
      (let
        (
          (blocks-elapsed (- current-block (get last-updated state)))
          (decayed-energy (apply-energy-decay (get energy-level state) blocks-elapsed))
          (weighted-energy (calculate-weighted-average decayed-energy new-energy))
          (new-average (/ (+ (* (get average-energy state) (get update-count state)) new-energy)
                         (+ (get update-count state) u1)))
        )
        (map-set energy-states user {
          energy-level: weighted-energy,
          last-updated: current-block,
          update-count: (+ (get update-count state) u1),
          average-energy: new-average
        })
        (try! (update-color-temperature))
        (ok true)
      )
      (begin
        (map-set energy-states user {
          energy-level: new-energy,
          last-updated: current-block,
          update-count: u1,
          average-energy: new-energy
        })
        (map-set theme-preferences user {
          min-color-temp: default-min-temp,
          max-color-temp: default-max-temp,
          sensitivity: u50,
          auto-adjust: true
        })
        (map-set color-mappings user {
          current-temp: u5500,
          target-temp: u5500,
          last-calculated: current-block
        })
        (var-set total-users (+ (var-get total-users) u1))
        (try! (update-color-temperature))
        (ok true)
      )
    )
  )
)

;; Update theme preferences
(define-public (update-preferences (min-temp-new uint) (max-temp-new uint) (sensitivity-new uint) (auto-adjust-new bool))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-valid-temperature min-temp-new) err-invalid-temperature)
    (asserts! (is-valid-temperature max-temp-new) err-invalid-temperature)
    (asserts! (< min-temp-new max-temp-new) err-invalid-range)
    (asserts! (<= sensitivity-new u100) err-invalid-range)
    (map-set theme-preferences user {
      min-color-temp: min-temp-new,
      max-color-temp: max-temp-new,
      sensitivity: sensitivity-new,
      auto-adjust: auto-adjust-new
    })
    (try! (update-color-temperature))
    (ok true)
  )
)

;; Update color temperature based on current energy and preferences
(define-public (update-color-temperature)
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (state (unwrap! (map-get? energy-states user) err-not-found))
      (prefs (unwrap! (map-get? theme-preferences user) err-not-found))
      (new-temp (calculate-temperature 
                  (get energy-level state)
                  (get min-color-temp prefs)
                  (get max-color-temp prefs)))
    )
    (map-set color-mappings user {
      current-temp: new-temp,
      target-temp: new-temp,
      last-calculated: current-block
    })
    (ok new-temp)
  )
)

;; Record energy event with context
(define-public (record-energy-event (energy uint) (context (string-ascii 50)))
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (existing-state (map-get? energy-states user))
    )
    (asserts! (is-valid-energy energy) err-invalid-energy)
    (map-set energy-history
      { user: user, timestamp: current-block }
      { energy: energy, context: context }
    )
    (match existing-state
      state
      (let
        (
          (blocks-elapsed (- current-block (get last-updated state)))
          (decayed-energy (apply-energy-decay (get energy-level state) blocks-elapsed))
          (weighted-energy (calculate-weighted-average decayed-energy energy))
          (new-average (/ (+ (* (get average-energy state) (get update-count state)) energy)
                         (+ (get update-count state) u1)))
        )
        (map-set energy-states user {
          energy-level: weighted-energy,
          last-updated: current-block,
          update-count: (+ (get update-count state) u1),
          average-energy: new-average
        })
        (try! (update-color-temperature))
        (ok true)
      )
      (begin
        (map-set energy-states user {
          energy-level: energy,
          last-updated: current-block,
          update-count: u1,
          average-energy: energy
        })
        (map-set theme-preferences user {
          min-color-temp: default-min-temp,
          max-color-temp: default-max-temp,
          sensitivity: u50,
          auto-adjust: true
        })
        (map-set color-mappings user {
          current-temp: u5500,
          target-temp: u5500,
          last-calculated: current-block
        })
        (var-set total-users (+ (var-get total-users) u1))
        (try! (update-color-temperature))
        (ok true)
      )
    )
  )
)

;; Read-Only Functions

;; Get current energy state for a user
(define-read-only (get-energy-state (user principal))
  (ok (map-get? energy-states user))
)

;; Get theme preferences for a user
(define-read-only (get-theme-preferences (user principal))
  (ok (map-get? theme-preferences user))
)

;; Get current color temperature for a user
(define-read-only (get-color-temperature (user principal))
  (ok (map-get? color-mappings user))
)

;; Get energy history entry
(define-read-only (get-energy-history (user principal) (timestamp uint))
  (ok (map-get? energy-history { user: user, timestamp: timestamp }))
)

;; Get total number of users
(define-read-only (get-total-users)
  (ok (var-get total-users))
)

;; Get global average energy
(define-read-only (get-global-average-energy)
  (ok (var-get global-average-energy))
)

;; Calculate recommended temperature for given energy
(define-read-only (calculate-recommended-temperature (energy uint))
  (begin
    (asserts! (is-valid-energy energy) err-invalid-energy)
    (ok (calculate-temperature energy default-min-temp default-max-temp))
  )
)

