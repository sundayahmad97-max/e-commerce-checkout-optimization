(define-data-var next-session-id uint u0)
(define-data-var total-conversions uint u0)
(define-data-var total-abandoned uint u0)

(define-map sessions
  { session-id: uint }
  {
    user-principal: principal,
    cart-value: uint,
    items-count: uint,
    status: (string-ascii 20),
    created-at: uint,
    completed-at: uint,
    payment-method: (string-ascii 20),
    trust-score: uint
  }
)

(define-map ux-tests
  { test-id: uint }
  {
    session-id: uint,
    test-type: (string-ascii 30),
    completion-rate: uint,
    avg-time-ms: uint,
    result: (string-ascii 20)
  }
)

(define-public (create-session (cart-value uint) (items-count uint))
  (let ((session-id (var-get next-session-id)))
    (if (> cart-value u0)
      (begin
        (map-insert sessions
          { session-id: session-id }
          {
            user-principal: tx-sender,
            cart-value: cart-value,
            items-count: items-count,
            status: "active",
            created-at: u0,
            completed-at: u0,
            payment-method: "pending",
            trust-score: u85
          }
        )
        (var-set next-session-id (+ session-id u1))
        (ok session-id)
      )
      (err u1)
    )
  )
)

(define-public (update-payment-method (session-id uint) (method (string-ascii 20)))
  (match (map-get? sessions { session-id: session-id })
    session (begin
      (map-insert sessions
        { session-id: session-id }
        (merge session { payment-method: method })
      )
      (ok true)
    )
    (err u2)
  )
)

(define-public (update-trust-score (session-id uint) (score uint))
  (match (map-get? sessions { session-id: session-id })
    session (if (<= score u100)
      (begin
        (map-insert sessions
          { session-id: session-id }
          (merge session { trust-score: score })
        )
        (ok true)
      )
      (err u3)
    )
    (err u2)
  )
)

(define-public (record-ux-test (session-id uint) (test-type (string-ascii 30)) (completion-rate uint) (avg-time-ms uint))
  (match (map-get? sessions { session-id: session-id })
    session (if (and (>= completion-rate u0) (<= completion-rate u100))
      (begin
        (map-insert ux-tests
          { test-id: (var-get next-session-id) }
          {
            session-id: session-id,
            test-type: test-type,
            completion-rate: completion-rate,
            avg-time-ms: avg-time-ms,
            result: (if (>= completion-rate u75) "success" "needs-improvement")
          }
        )
        (ok true)
      )
      (err u4)
    )
    (err u2)
  )
)

(define-public (complete-checkout (session-id uint))
  (match (map-get? sessions { session-id: session-id })
    session (begin
      (map-insert sessions
        { session-id: session-id }
        (merge session { status: "completed", completed-at: u1 })
      )
      (var-set total-conversions (+ (var-get total-conversions) u1))
      (ok true)
    )
    (err u2)
  )
)

(define-public (abandon-cart (session-id uint))
  (match (map-get? sessions { session-id: session-id })
    session (begin
      (map-insert sessions
        { session-id: session-id }
        (merge session { status: "abandoned", completed-at: u1 })
      )
      (var-set total-abandoned (+ (var-get total-abandoned) u1))
      (ok true)
    )
    (err u2)
  )
)

(define-read-only (get-session (session-id uint))
  (map-get? sessions { session-id: session-id })
)

(define-read-only (get-conversion-rate)
  (let ((total (+ (var-get total-conversions) (var-get total-abandoned))))
    (if (> total u0)
      (ok (/ (* (var-get total-conversions) u100) total))
      (ok u0)
    )
  )
)

(define-read-only (get-abandonment-rate)
  (let ((total (+ (var-get total-conversions) (var-get total-abandoned))))
    (if (> total u0)
      (ok (/ (* (var-get total-abandoned) u100) total))
      (ok u0)
    )
  )
)

