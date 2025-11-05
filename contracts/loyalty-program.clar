;; Retail Customer Loyalty Program Platform
;; Program design, technology selection, member experience, and ROI measurement

(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-value (err u103))

(define-map loyalty-programs
  { program-id: uint }
  {
    consultant: principal,
    retailer-name: (string-ascii 100),
    program-type: (string-ascii 30),
    technology-stack: (string-ascii 50),
    member-count: uint,
    roi-score: uint,
    status: (string-ascii 20),
    launched-at: uint
  }
)

(define-map member-experiences
  { program-id: uint, experience-id: uint }
  {
    experience-type: (string-ascii 40),
    satisfaction-score: uint,
    engagement-level: uint,
    feedback: (string-ascii 200),
    recorded-at: uint
  }
)

(define-map roi-measurements
  { program-id: uint, measurement-id: uint }
  {
    measurement-period: (string-ascii 50),
    revenue-impact: uint,
    customer-retention: uint,
    program-costs: uint,
    roi-percentage: uint,
    measured-at: uint
  }
)

(define-data-var program-nonce uint u0)
(define-data-var experience-nonce uint u0)
(define-data-var measurement-nonce uint u0)

(define-public (create-loyalty-program (retailer-name (string-ascii 100)) (program-type (string-ascii 30)) (technology-stack (string-ascii 50)))
  (let
    (
      (program-id (var-get program-nonce))
    )
    (map-set loyalty-programs
      { program-id: program-id }
      {
        consultant: tx-sender,
        retailer-name: retailer-name,
        program-type: program-type,
        technology-stack: technology-stack,
        member-count: u0,
        roi-score: u0,
        status: "design",
        launched-at: stacks-block-height
      }
    )
    (var-set program-nonce (+ program-id u1))
    (ok program-id)
  )
)

(define-public (record-member-experience (program-id uint) (experience-type (string-ascii 40)) (satisfaction-score uint) (engagement-level uint) (feedback (string-ascii 200)))
  (let
    (
      (experience-id (var-get experience-nonce))
      (program (unwrap! (map-get? loyalty-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (<= satisfaction-score u100) (err u104))
    (asserts! (<= engagement-level u10) (err u105))
    (map-set member-experiences
      { program-id: program-id, experience-id: experience-id }
      {
        experience-type: experience-type,
        satisfaction-score: satisfaction-score,
        engagement-level: engagement-level,
        feedback: feedback,
        recorded-at: stacks-block-height
      }
    )
    (var-set experience-nonce (+ experience-id u1))
    (ok experience-id)
  )
)

(define-public (measure-roi (program-id uint) (measurement-period (string-ascii 50)) (revenue-impact uint) (customer-retention uint) (program-costs uint))
  (let
    (
      (measurement-id (var-get measurement-nonce))
      (program (unwrap! (map-get? loyalty-programs { program-id: program-id }) err-not-found))
      (roi-calc (if (> program-costs u0)
                   (/ (* (- revenue-impact program-costs) u100) program-costs)
                   u0))
    )
    (asserts! (<= customer-retention u100) (err u106))
    (map-set roi-measurements
      { program-id: program-id, measurement-id: measurement-id }
      {
        measurement-period: measurement-period,
        revenue-impact: revenue-impact,
        customer-retention: customer-retention,
        program-costs: program-costs,
        roi-percentage: roi-calc,
        measured-at: stacks-block-height
      }
    )
    (map-set loyalty-programs
      { program-id: program-id }
      (merge program { roi-score: roi-calc })
    )
    (var-set measurement-nonce (+ measurement-id u1))
    (ok roi-calc)
  )
)

(define-public (update-program-status (program-id uint) (new-status (string-ascii 20)))
  (let
    (
      (program (unwrap! (map-get? loyalty-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get consultant program)) err-unauthorized)
    (map-set loyalty-programs
      { program-id: program-id }
      (merge program { status: new-status })
    )
    (ok true)
  )
)

(define-public (update-member-count (program-id uint) (new-count uint))
  (let
    (
      (program (unwrap! (map-get? loyalty-programs { program-id: program-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender (get consultant program)) err-unauthorized)
    (map-set loyalty-programs
      { program-id: program-id }
      (merge program { member-count: new-count })
    )
    (ok true)
  )
)

(define-read-only (get-program (program-id uint))
  (ok (map-get? loyalty-programs { program-id: program-id }))
)

(define-read-only (get-experience (program-id uint) (experience-id uint))
  (ok (map-get? member-experiences { program-id: program-id, experience-id: experience-id }))
)

(define-read-only (get-roi-measurement (program-id uint) (measurement-id uint))
  (ok (map-get? roi-measurements { program-id: program-id, measurement-id: measurement-id }))
)

(define-read-only (get-program-count)
  (ok (var-get program-nonce))
)
