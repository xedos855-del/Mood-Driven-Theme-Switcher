;; title: dark-mode-catharsis
;; version: 1.0.0
;; summary: Triggers night theme upon cryptic stack traces
;; description: This contract monitors error events and automatically activates dark mode
;; when encountering complex or frustrating debugging scenarios. It analyzes stack trace
;; complexity, error frequency, and provides visual comfort during intense debugging sessions.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-invalid-complexity (err u201))
(define-constant err-invalid-threshold (err u202))
(define-constant err-not-found (err u203))
(define-constant err-invalid-duration (err u204))
(define-constant err-rate-limited (err u205))

;; Complexity thresholds (0-10 scale)
(define-constant min-complexity u0)
(define-constant max-complexity u10)
(define-constant default-activation-threshold u6)
(define-constant critical-threshold u8)

;; Time constants (in blocks)
(define-constant cooldown-period u10)  ;; ~100 minutes between auto-activations
(define-constant dark-mode-duration u144)  ;; ~24 hours
(define-constant error-window u6)  ;; ~1 hour for error frequency analysis
(define-constant rate-limit-window u1)  ;; ~10 minutes rate limit

;; Error tracking thresholds
(define-constant frustration-threshold u5)  ;; Errors in window to trigger frustration mode
(define-constant max-error-history u100)  ;; Maximum stored error events per user

;; Data Variables
(define-data-var total-activations uint u0)
(define-data-var total-errors-tracked uint u0)
(define-data-var global-average-complexity uint u5)

;; Data Maps

;; Stores dark mode state for each user
(define-map dark-mode-states
  principal
  {
    is-active: bool,
    activated-at: uint,
    auto-activated: bool,
    manual-override: bool,
    activation-count: uint
  }
)

;; Stores user-specific thresholds and preferences
(define-map catharsis-settings
  principal
  {
    activation-threshold: uint,
    auto-enable: bool,
    duration-blocks: uint,
    require-confirmation: bool
  }
)

;; Stores error events with complexity scores
(define-map error-events
  { user: principal, event-id: uint }
  {
    error-type: (string-ascii 50),
    complexity: uint,
    timestamp: uint,
    triggered-dark-mode: bool
  }
)

;; Tracks error frequency for frustration detection
(define-map error-frequency
  principal
  {
    recent-errors: uint,
    last-error-time: uint,
    total-errors: uint,
    frustration-level: uint
  }
)

;; Stores last action timestamp for rate limiting
(define-map rate-limits
  principal
  { last-report-time: uint }
)

;; Stack trace analysis results
(define-map stack-analysis
  principal
  {
    avg-complexity: uint,
    peak-complexity: uint,
    total-analyzed: uint,
    last-analysis: uint
  }
)

;; Private Functions

;; Calculate frustration level based on error frequency
(define-private (calculate-frustration-level (error-count uint) (time-span uint))
  (let
    (
      (frequency-ratio (if (> time-span u0)
                          (/ (* error-count u100) time-span)
                          u0))
      (normalized-frustration (if (> frequency-ratio u100)
                                 u100
                                 frequency-ratio))
    )
    normalized-frustration
  )
)

;; Check if dark mode should be activated based on complexity
(define-private (should-auto-activate (complexity uint) (threshold uint) (recent-errors uint))
  (or
    (>= complexity critical-threshold)
    (and (>= complexity threshold) (>= recent-errors frustration-threshold))
  )
)

;; Validate complexity score
(define-private (is-valid-complexity (complexity uint))
  (and (>= complexity min-complexity) (<= complexity max-complexity))
)

;; Check if rate limit allows action (accepts current block for read-only context)
(define-read-only (check-rate-limit-readonly (user principal) (current-block uint))
  (match (map-get? rate-limits user)
    limit
    (let
      (
        (elapsed (- current-block (get last-report-time limit)))
      )
      (ok (>= elapsed rate-limit-window))
    )
    (ok true)  ;; No previous limit, allow
  )
)

;; Internal rate limit check with block-height
(define-private (check-rate-limit-internal (current-block uint))
  (match (map-get? rate-limits tx-sender)
    limit
    (let
      (
        (elapsed (- current-block (get last-report-time limit)))
      )
      (>= elapsed rate-limit-window)
    )
    true  ;; No previous limit, allow
  )
)

;; Update rate limit timestamp
(define-private (update-rate-limit (user principal) (current-block uint))
  (map-set rate-limits user { last-report-time: current-block })
)

;; Calculate average complexity from history
(define-private (update-stack-analysis (user principal) (new-complexity uint) (current-block uint))
  (let
    (
      (existing (map-get? stack-analysis user))
    )
    (match existing
      analysis
      (let
        (
          (total (get total-analyzed analysis))
          (new-avg (/ (+ (* (get avg-complexity analysis) total) new-complexity)
                     (+ total u1)))
          (new-peak (if (> new-complexity (get peak-complexity analysis))
                       new-complexity
                       (get peak-complexity analysis)))
        )
        (map-set stack-analysis user {
          avg-complexity: new-avg,
          peak-complexity: new-peak,
          total-analyzed: (+ total u1),
          last-analysis: current-block
        })
      )
      (map-set stack-analysis user {
        avg-complexity: new-complexity,
        peak-complexity: new-complexity,
        total-analyzed: u1,
        last-analysis: current-block
      })
    )
  )
)

;; Public Functions

;; Initialize user with default settings
(define-public (initialize-user)
  (let
    (
      (user tx-sender)
      (existing-state (map-get? dark-mode-states user))
    )
    (if (is-none existing-state)
      (begin
        (map-set dark-mode-states user {
          is-active: false,
          activated-at: u0,
          auto-activated: false,
          manual-override: false,
          activation-count: u0
        })
        (map-set catharsis-settings user {
          activation-threshold: default-activation-threshold,
          auto-enable: true,
          duration-blocks: dark-mode-duration,
          require-confirmation: false
        })
        (map-set error-frequency user {
          recent-errors: u0,
          last-error-time: u0,
          total-errors: u0,
          frustration-level: u0
        })
        (ok true)
      )
      (ok false)
    )
  )
)

;; Report an error event with complexity score
(define-public (report-error (error-type (string-ascii 50)) (complexity uint))
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (init-result (match (map-get? catharsis-settings user)
                     existing-settings existing-settings
                     (begin
                       (unwrap! (initialize-user) err-not-found)
                       (unwrap! (map-get? catharsis-settings user) err-not-found))))
      (settings init-result)
      (freq (unwrap! (map-get? error-frequency user) err-not-found))
      (event-id (get total-errors freq))
    )
    (asserts! (is-valid-complexity complexity) err-invalid-complexity)
    (asserts! (check-rate-limit-internal current-block) err-rate-limited)
    
    ;; Update rate limit
    (update-rate-limit user current-block)
    
    ;; Store error event
    (map-set error-events
      { user: user, event-id: event-id }
      {
        error-type: error-type,
        complexity: complexity,
        timestamp: current-block,
        triggered-dark-mode: false
      }
    )
    
    ;; Update error frequency
    (let
      (
        (time-since-last (- current-block (get last-error-time freq)))
        (recent-count (if (<= time-since-last error-window)
                         (+ (get recent-errors freq) u1)
                         u1))
        (frustration (calculate-frustration-level recent-count time-since-last))
      )
      (map-set error-frequency user {
        recent-errors: recent-count,
        last-error-time: current-block,
        total-errors: (+ (get total-errors freq) u1),
        frustration-level: frustration
      })
      
      ;; Update stack analysis
      (update-stack-analysis user complexity current-block)
      
      ;; Check if auto-activation should trigger
      (if (and (get auto-enable settings)
              (should-auto-activate complexity 
                                   (get activation-threshold settings)
                                   recent-count))
        (begin
          (try! (activate-dark-mode-internal true current-block))
          (var-set total-activations (+ (var-get total-activations) u1))
          (ok { activated: true, event-id: event-id })
        )
        (ok { activated: false, event-id: event-id })
      )
    )
  )
)

;; Activate dark mode (internal function)
(define-private (activate-dark-mode-internal (is-auto bool) (current-block uint))
  (let
    (
      (user tx-sender)
      (state (unwrap! (map-get? dark-mode-states user) err-not-found))
    )
    (map-set dark-mode-states user {
      is-active: true,
      activated-at: current-block,
      auto-activated: is-auto,
      manual-override: (not is-auto),
      activation-count: (+ (get activation-count state) u1)
    })
    (ok true)
  )
)

;; Manually activate dark mode
(define-public (activate-dark-mode)
  (begin
    (try! (activate-dark-mode-internal false stacks-block-height))
    (ok true)
  )
)

;; Deactivate dark mode
(define-public (deactivate-dark-mode)
  (let
    (
      (user tx-sender)
      (state (unwrap! (map-get? dark-mode-states user) err-not-found))
    )
    (map-set dark-mode-states user {
      is-active: false,
      activated-at: (get activated-at state),
      auto-activated: false,
      manual-override: false,
      activation-count: (get activation-count state)
    })
    (ok true)
  )
)

;; Set manual override (prevents auto-deactivation)
(define-public (set-manual-override (enabled bool))
  (let
    (
      (user tx-sender)
      (state (unwrap! (map-get? dark-mode-states user) err-not-found))
    )
    (map-set dark-mode-states user {
      is-active: (get is-active state),
      activated-at: (get activated-at state),
      auto-activated: (get auto-activated state),
      manual-override: enabled,
      activation-count: (get activation-count state)
    })
    (ok true)
  )
)

;; Update catharsis settings
(define-public (update-settings (threshold uint) (auto-enable bool) (duration uint) (require-confirm bool))
  (let
    (
      (user tx-sender)
    )
    (asserts! (is-valid-complexity threshold) err-invalid-threshold)
    (asserts! (> duration u0) err-invalid-duration)
    (map-set catharsis-settings user {
      activation-threshold: threshold,
      auto-enable: auto-enable,
      duration-blocks: duration,
      require-confirmation: require-confirm
    })
    (ok true)
  )
)

;; Reset error frequency (manual reset for testing or cooldown)
(define-public (reset-error-frequency)
  (let
    (
      (user tx-sender)
      (current-block stacks-block-height)
      (freq (unwrap! (map-get? error-frequency user) err-not-found))
    )
    (map-set error-frequency user {
      recent-errors: u0,
      last-error-time: current-block,
      total-errors: (get total-errors freq),
      frustration-level: u0
    })
    (ok true)
  )
)

;; Read-Only Functions

;; Check if dark mode should be active (requires current block height parameter)
(define-read-only (should-activate-dark-mode (user principal) (current-block uint))
  (match (map-get? dark-mode-states user)
    state
    (let
      (
        (time-active (- current-block (get activated-at state)))
        (settings (unwrap! (map-get? catharsis-settings user) err-not-found))
      )
      (ok (and (get is-active state)
              (or (get manual-override state)
                  (< time-active (get duration-blocks settings)))))
    )
    (ok false)
  )
)

;; Get dark mode state
(define-read-only (get-dark-mode-state (user principal))
  (ok (map-get? dark-mode-states user))
)

;; Get catharsis settings
(define-read-only (get-catharsis-settings (user principal))
  (ok (map-get? catharsis-settings user))
)

;; Get error event
(define-read-only (get-error-event (user principal) (event-id uint))
  (ok (map-get? error-events { user: user, event-id: event-id }))
)

;; Get error frequency data
(define-read-only (get-error-frequency (user principal))
  (ok (map-get? error-frequency user))
)

;; Get stack analysis
(define-read-only (get-stack-analysis (user principal))
  (ok (map-get? stack-analysis user))
)

;; Get total activations
(define-read-only (get-total-activations)
  (ok (var-get total-activations))
)

;; Get global average complexity
(define-read-only (get-global-average-complexity)
  (ok (var-get global-average-complexity))
)

;; Check if user is in frustration mode
(define-read-only (is-frustrated (user principal))
  (match (map-get? error-frequency user)
    freq
    (ok (>= (get frustration-level freq) u50))
    (ok false)
  )
)

