;; Grant Distributor Contract
;; Handles grant distributions and tracking

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-STUDENT-NOT-FOUND (err u101))
(define-constant ERR-PROGRAM-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-ALREADY-EXISTS (err u105))
(define-constant ERR-PROGRAM-INACTIVE (err u108))
(define-constant ERR-INVALID-INPUT (err u109))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Data structures
(define-map grant-programs
  { grant-id: uint }
  {
    program-name: (string-ascii 100),
    grant-type: (string-ascii 50),
    total-budget: uint,
    remaining-budget: uint,
    funding-agency: principal,
    eligibility-criteria: {
      income-threshold: uint,
      enrollment-status: (string-ascii 20),
      credit-hours-min: uint,
      special-requirements: (string-ascii 200)
    },
    distribution-rules: {
      max-per-student: uint,
      payment-frequency: (string-ascii 20),
      academic-year: uint
    },
    is-active: bool,
    created-block: uint
  }
)

(define-map grant-distributions
  { distribution-id: uint }
  {
    student-id: uint,
    grant-id: uint,
    amount-awarded: uint,
    amount-distributed: uint,
    distribution-status: (string-ascii 20),
    payment-schedule: (list 8 uint),
    payment-dates: (list 8 uint),
    conditions: (string-ascii 200),
    created-block: uint,
    last-payment-block: (optional uint)
  }
)

(define-map student-grant-history
  { student-id: uint }
  {
    total-grants-received: uint,
    active-grants: (list 10 uint),
    completed-grants: (list 20 uint),
    total-amount-received: uint,
    last-distribution-block: (optional uint)
  }
)

(define-map payment-transactions
  { transaction-id: uint }
  {
    distribution-id: uint,
    student-id: uint,
    amount: uint,
    payment-type: (string-ascii 30),
    transaction-block: uint,
    verification-status: (string-ascii 20)
  }
)

;; Data variables
(define-data-var next-grant-id uint u1)
(define-data-var next-distribution-id uint u1)
(define-data-var next-transaction-id uint u1)
(define-data-var total-grants-distributed uint u0)
(define-data-var total-amount-distributed uint u0)

;; Authorization check
(define-private (is-authorized (caller principal))
  (or (is-eq caller CONTRACT-OWNER)
      (is-eq caller (as-contract tx-sender)))
)

;; Create grant program
(define-public (create-grant-program
  (program-name (string-ascii 100))
  (grant-type (string-ascii 50))
  (total-budget uint)
  (income-threshold uint)
  (enrollment-status (string-ascii 20))
  (credit-hours-min uint)
  (max-per-student uint)
  (payment-frequency (string-ascii 20))
  (academic-year uint))
  (let ((grant-id (var-get next-grant-id)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (> (len program-name) u0) ERR-INVALID-INPUT)
    (asserts! (> total-budget u0) ERR-INVALID-AMOUNT)
    (asserts! (> max-per-student u0) ERR-INVALID-AMOUNT)
    (asserts! (<= max-per-student total-budget) ERR-INVALID-AMOUNT)

    (map-set grant-programs
      { grant-id: grant-id }
      {
        program-name: program-name,
        grant-type: grant-type,
        total-budget: total-budget,
        remaining-budget: total-budget,
        funding-agency: tx-sender,
        eligibility-criteria: {
          income-threshold: income-threshold,
          enrollment-status: enrollment-status,
          credit-hours-min: credit-hours-min,
          special-requirements: ""
        },
        distribution-rules: {
          max-per-student: max-per-student,
          payment-frequency: payment-frequency,
          academic-year: academic-year
        },
        is-active: true,
        created-block: block-height
      }
    )

    (var-set next-grant-id (+ grant-id u1))
    (ok grant-id)
  )
)

;; Process grant distribution
(define-public (process-grant-distribution
  (student-id uint)
  (grant-id uint)
  (award-amount uint)
  (payment-schedule (list 8 uint))
  (conditions (string-ascii 200)))
  (let (
    (grant-data (unwrap! (map-get? grant-programs { grant-id: grant-id }) ERR-PROGRAM-NOT-FOUND))
    (distribution-id (var-get next-distribution-id))
    (distribution-rules (get distribution-rules grant-data))
  )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (get is-active grant-data) ERR-PROGRAM-INACTIVE)
    (asserts! (>= (get remaining-budget grant-data) award-amount) ERR-INSUFFICIENT-FUNDS)
    (asserts! (<= award-amount (get max-per-student distribution-rules)) ERR-INVALID-AMOUNT)
    (asserts! (> award-amount u0) ERR-INVALID-AMOUNT)

    ;; Create distribution record
    (map-set grant-distributions
      { distribution-id: distribution-id }
      {
        student-id: student-id,
        grant-id: grant-id,
        amount-awarded: award-amount,
        amount-distributed: u0,
        distribution-status: "approved",
        payment-schedule: payment-schedule,
        payment-dates: (list u0 u0 u0 u0 u0 u0 u0 u0),
        conditions: conditions,
        created-block: block-height,
        last-payment-block: none
      }
    )

    ;; Update grant program budget
    (map-set grant-programs
      { grant-id: grant-id }
      (merge grant-data { remaining-budget: (- (get remaining-budget grant-data) award-amount) })
    )

    ;; Update student grant history
    (let ((current-history (default-to
      { total-grants-received: u0, active-grants: (list), completed-grants: (list),
        total-amount-received: u0, last-distribution-block: none }
      (map-get? student-grant-history { student-id: student-id }))))
      (map-set student-grant-history
        { student-id: student-id }
        (merge current-history {
          total-grants-received: (+ (get total-grants-received current-history) u1),
          active-grants: (unwrap-panic (as-max-len? (append (get active-grants current-history) distribution-id) u10)),
          total-amount-received: (+ (get total-amount-received current-history) award-amount)
        })
      )
    )

    (var-set next-distribution-id (+ distribution-id u1))
    (var-set total-grants-distributed (+ (var-get total-grants-distributed) u1))
    (ok distribution-id)
  )
)

;; Execute payment
(define-public (execute-payment (distribution-id uint) (payment-amount uint))
  (let (
    (distribution-data (unwrap! (map-get? grant-distributions { distribution-id: distribution-id }) ERR-PROGRAM-NOT-FOUND))
    (transaction-id (var-get next-transaction-id))
  )
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get distribution-status distribution-data) "approved") ERR-PROGRAM-INACTIVE)
    (asserts! (> payment-amount u0) ERR-INVALID-AMOUNT)
    (asserts! (<= (+ (get amount-distributed distribution-data) payment-amount)
                  (get amount-awarded distribution-data)) ERR-INVALID-AMOUNT)

    ;; Record payment transaction
    (map-set payment-transactions
      { transaction-id: transaction-id }
      {
        distribution-id: distribution-id,
        student-id: (get student-id distribution-data),
        amount: payment-amount,
        payment-type: "grant-disbursement",
        transaction-block: block-height,
        verification-status: "verified"
      }
    )

    ;; Update distribution record
    (map-set grant-distributions
      { distribution-id: distribution-id }
      (merge distribution-data {
        amount-distributed: (+ (get amount-distributed distribution-data) payment-amount),
        last-payment-block: (some block-height),
        distribution-status: (if (is-eq (+ (get amount-distributed distribution-data) payment-amount)
                                        (get amount-awarded distribution-data))
                                "completed" "active")
      })
    )

    (var-set next-transaction-id (+ transaction-id u1))
    (var-set total-amount-distributed (+ (var-get total-amount-distributed) payment-amount))
    (ok transaction-id)
  )
)

;; Get grant program
(define-read-only (get-grant-program (grant-id uint))
  (map-get? grant-programs { grant-id: grant-id })
)

;; Get grant distribution
(define-read-only (get-grant-distribution (distribution-id uint))
  (map-get? grant-distributions { distribution-id: distribution-id })
)

;; Get student grant history
(define-read-only (get-student-grant-history (student-id uint))
  (map-get? student-grant-history { student-id: student-id })
)

;; Get payment transaction
(define-read-only (get-payment-transaction (transaction-id uint))
  (map-get? payment-transactions { transaction-id: transaction-id })
)

;; Get distribution statistics
(define-read-only (get-distribution-stats)
  {
    total-programs: (- (var-get next-grant-id) u1),
    total-distributions: (var-get total-grants-distributed),
    total-amount-distributed: (var-get total-amount-distributed),
    next-grant-id: (var-get next-grant-id),
    next-distribution-id: (var-get next-distribution-id),
    next-transaction-id: (var-get next-transaction-id)
  }
)

;; Update distribution status
(define-public (update-distribution-status (distribution-id uint) (new-status (string-ascii 20)))
  (let ((distribution-data (unwrap! (map-get? grant-distributions { distribution-id: distribution-id }) ERR-PROGRAM-NOT-FOUND)))
    (asserts! (is-authorized tx-sender) ERR-NOT-AUTHORIZED)

    (map-set grant-distributions
      { distribution-id: distribution-id }
      (merge distribution-data { distribution-status: new-status })
    )
    (ok true)
  )
)

;; Suspend grant program
(define-public (suspend-grant-program (grant-id uint))
  (let ((grant-data (unwrap! (map-get? grant-programs { grant-id: grant-id }) ERR-PROGRAM-NOT-FOUND)))
    (asserts! (or (is-eq tx-sender (get funding-agency grant-data)) (is-authorized tx-sender)) ERR-NOT-AUTHORIZED)

    (map-set grant-programs
      { grant-id: grant-id }
      (merge grant-data { is-active: false })
    )
    (ok true)
  )
)

;; Calculate remaining payment amount
(define-read-only (get-remaining-payment (distribution-id uint))
  (match (map-get? grant-distributions { distribution-id: distribution-id })
    distribution-data (ok (- (get amount-awarded distribution-data) (get amount-distributed distribution-data)))
    ERR-PROGRAM-NOT-FOUND
  )
)
