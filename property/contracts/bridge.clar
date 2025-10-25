;; Property Bridge - Real Estate Escrow Contract
;; Secure escrow for property transactions with milestone-based fund release

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-wrong-status (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-dispute-active (err u107))

;; Data Variables
(define-data-var escrow-counter uint u0)
(define-data-var platform-fee uint u250) ;; 2.5%
(define-data-var total-volume uint u0)

;; Data Maps
(define-map escrows
    uint
    {
        property-id: (string-ascii 128),
        buyer: principal,
        seller: principal,
        agent: (optional principal),
        purchase-price: uint,
        earnest-deposit: uint,
        total-deposited: uint,
        created-at: uint,
        closing-date: uint,
        status: (string-ascii 32),
        inspection-complete: bool,
        appraisal-complete: bool,
        title-clear: bool
    }
)

(define-map escrow-milestones
    {escrow-id: uint, milestone: (string-ascii 32)}
    {
        amount: uint,
        released: bool,
        released-at: (optional uint),
        approver: (optional principal)
    }
)

(define-map property-details
    uint
    {
        address: (string-utf8 256),
        property-type: (string-ascii 32),
        square-feet: uint,
        description: (optional (string-utf8 512))
    }
)

(define-map escrow-disputes
    uint
    {
        initiated-by: principal,
        reason: (string-utf8 256),
        initiated-at: uint,
        is-resolved: bool,
        resolution: (optional (string-utf8 256))
    }
)

(define-map buyer-escrows
    principal
    (list 50 uint)
)

(define-map seller-escrows
    principal
    (list 50 uint)
)

(define-map agent-commissions
    principal
    uint
)

;; Read-Only Functions
(define-read-only (get-escrow (escrow-id uint))
    (map-get? escrows escrow-id)
)

(define-read-only (get-property-details (escrow-id uint))
    (map-get? property-details escrow-id)
)

(define-read-only (get-milestone (escrow-id uint) (milestone (string-ascii 32)))
    (map-get? escrow-milestones {escrow-id: escrow-id, milestone: milestone})
)

(define-read-only (get-dispute (escrow-id uint))
    (map-get? escrow-disputes escrow-id)
)

(define-read-only (get-buyer-escrows (buyer principal))
    (default-to (list) (map-get? buyer-escrows buyer))
)

(define-read-only (get-seller-escrows (seller principal))
    (default-to (list) (map-get? seller-escrows seller))
)

(define-read-only (get-agent-commissions (agent principal))
    (ok (default-to u0 (map-get? agent-commissions agent)))
)

(define-read-only (calculate-platform-fee (amount uint))
    (ok (/ (* amount (var-get platform-fee)) u10000))
)

;; Private Functions
(define-private (add-to-buyer-escrows (buyer principal) (escrow-id uint))
    (let ((current-list (default-to (list) (map-get? buyer-escrows buyer))))
        (map-set buyer-escrows buyer 
            (unwrap-panic (as-max-len? (append current-list escrow-id) u50))
        )
    )
)

(define-private (add-to-seller-escrows (seller principal) (escrow-id uint))
    (let ((current-list (default-to (list) (map-get? seller-escrows seller))))
        (map-set seller-escrows seller 
            (unwrap-panic (as-max-len? (append current-list escrow-id) u50))
        )
    )
)

;; Public Functions
(define-public (create-escrow
    (property-id (string-ascii 128))
    (seller principal)
    (agent (optional principal))
    (purchase-price uint)
    (earnest-deposit uint)
    (closing-date uint)
    (address (string-utf8 256))
    (property-type (string-ascii 32))
    (square-feet uint)
    (description (optional (string-utf8 512)))
)
    (let ((escrow-id (+ (var-get escrow-counter) u1)))
        (asserts! (> purchase-price u0) err-invalid-amount)
        (asserts! (> earnest-deposit u0) err-invalid-amount)
        (asserts! (<= earnest-deposit purchase-price) err-invalid-amount)
        (asserts! (> closing-date stacks-block-height) err-invalid-amount)
        
        (map-set escrows escrow-id {
            property-id: property-id,
            buyer: tx-sender,
            seller: seller,
            agent: agent,
            purchase-price: purchase-price,
            earnest-deposit: earnest-deposit,
            total-deposited: u0,
            created-at: stacks-block-height,
            closing-date: closing-date,
            status: "pending",
            inspection-complete: false,
            appraisal-complete: false,
            title-clear: false
        })
        
        (map-set property-details escrow-id {
            address: address,
            property-type: property-type,
            square-feet: square-feet,
            description: description
        })
        
        (map-set escrow-milestones {escrow-id: escrow-id, milestone: "earnest-money"} {
            amount: earnest-deposit,
            released: false,
            released-at: none,
            approver: none
        })
        
        (map-set escrow-milestones {escrow-id: escrow-id, milestone: "closing"} {
            amount: (- purchase-price earnest-deposit),
            released: false,
            released-at: none,
            approver: none
        })
        
        (add-to-buyer-escrows tx-sender escrow-id)
        (add-to-seller-escrows seller escrow-id)
        (var-set escrow-counter escrow-id)
        
        (ok escrow-id)
    )
)

(define-public (deposit-earnest-money (escrow-id uint))
    (let (
        (escrow (unwrap! (get-escrow escrow-id) err-not-found))
        (milestone (unwrap! (get-milestone escrow-id "earnest-money") err-not-found))
    )
        (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized)
        (asserts! (is-eq (get status escrow) "pending") err-wrong-status)
        (asserts! (not (get released milestone)) err-already-exists)
        
        (map-set escrows escrow-id
            (merge escrow {
                total-deposited: (+ (get total-deposited escrow) (get earnest-deposit escrow)),
                status: "earnest-deposited"
            })
        )
        
        (ok true)
    )
)

(define-public (complete-inspection (escrow-id uint) (passed bool))
    (let ((escrow (unwrap! (get-escrow escrow-id) err-not-found)))
        (asserts! (or 
            (is-eq tx-sender (get buyer escrow))
            (match (get agent escrow)
                agent-principal (is-eq tx-sender agent-principal)
                false
            )
        ) err-unauthorized)
        (asserts! (is-eq (get status escrow) "earnest-deposited") err-wrong-status)
        
        (map-set escrows escrow-id
            (merge escrow {
                inspection-complete: passed,
                status: (if passed "inspection-passed" "inspection-failed")
            })
        )
        
        (ok true)
    )
)

(define-public (complete-appraisal (escrow-id uint) (passed bool))
    (let ((escrow (unwrap! (get-escrow escrow-id) err-not-found)))
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (match (get agent escrow)
                agent-principal (is-eq tx-sender agent-principal)
                false
            )
        ) err-unauthorized)
        (asserts! (is-eq (get status escrow) "inspection-passed") err-wrong-status)
        
        (map-set escrows escrow-id
            (merge escrow {
                appraisal-complete: passed,
                status: (if passed "appraisal-passed" "appraisal-failed")
            })
        )
        
        (ok true)
    )
)

(define-public (clear-title (escrow-id uint))
    (let ((escrow (unwrap! (get-escrow escrow-id) err-not-found)))
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (is-eq tx-sender (get seller escrow))
        ) err-unauthorized)
        (asserts! (is-eq (get status escrow) "appraisal-passed") err-wrong-status)
        
        (map-set escrows escrow-id
            (merge escrow {
                title-clear: true,
                status: "ready-to-close"
            })
        )
        
        (ok true)
    )
)

(define-public (deposit-closing-funds (escrow-id uint))
    (let (
        (escrow (unwrap! (get-escrow escrow-id) err-not-found))
        (milestone (unwrap! (get-milestone escrow-id "closing") err-not-found))
    )
        (asserts! (is-eq tx-sender (get buyer escrow)) err-unauthorized)
        (asserts! (is-eq (get status escrow) "ready-to-close") err-wrong-status)
        (asserts! (not (get released milestone)) err-already-exists)
        
        (map-set escrows escrow-id
            (merge escrow {
                total-deposited: (+ (get total-deposited escrow) (get amount milestone)),
                status: "funds-deposited"
            })
        )
        
        (ok true)
    )
)

(define-public (complete-closing (escrow-id uint))
    (let (
        (escrow (unwrap! (get-escrow escrow-id) err-not-found))
        (earnest-milestone (unwrap! (get-milestone escrow-id "earnest-money") err-not-found))
        (closing-milestone (unwrap! (get-milestone escrow-id "closing") err-not-found))
        (fee-amount (unwrap! (calculate-platform-fee (get purchase-price escrow)) err-invalid-amount))
        (agent-commission (if (is-some (get agent escrow))
            (/ (* (get purchase-price escrow) u300) u10000) ;; 3% commission
            u0
        ))
        (seller-payout (- (- (get purchase-price escrow) fee-amount) agent-commission))
    )
        (asserts! (or 
            (is-eq tx-sender contract-owner)
            (match (get agent escrow)
                agent-principal (is-eq tx-sender agent-principal)
                false
            )
        ) err-unauthorized)
        (asserts! (is-eq (get status escrow) "funds-deposited") err-wrong-status)
        (asserts! (get inspection-complete escrow) err-wrong-status)
        (asserts! (get appraisal-complete escrow) err-wrong-status)
        (asserts! (get title-clear escrow) err-wrong-status)
        
        (map-set escrow-milestones {escrow-id: escrow-id, milestone: "earnest-money"}
            (merge earnest-milestone {
                released: true,
                released-at: (some stacks-block-height),
                approver: (some tx-sender)
            })
        )
        
        (map-set escrow-milestones {escrow-id: escrow-id, milestone: "closing"}
            (merge closing-milestone {
                released: true,
                released-at: (some stacks-block-height),
                approver: (some tx-sender)
            })
        )
        
        (map-set escrows escrow-id
            (merge escrow {status: "completed"})
        )
        
        (match (get agent escrow)
            agent-principal (map-set agent-commissions 
                agent-principal
                (+ (default-to u0 (map-get? agent-commissions agent-principal)) agent-commission)
            )
            true
        )
        
        (var-set total-volume (+ (var-get total-volume) (get purchase-price escrow)))
        
        (ok {
            seller-payout: seller-payout,
            platform-fee: fee-amount,
            agent-commission: agent-commission
        })
    )
)

(define-public (initiate-dispute (escrow-id uint) (reason (string-utf8 256)))
    (let ((escrow (unwrap! (get-escrow escrow-id) err-not-found)))
        (asserts! (or 
            (is-eq tx-sender (get buyer escrow))
            (is-eq tx-sender (get seller escrow))
        ) err-unauthorized)
        (asserts! (not (is-eq (get status escrow) "completed")) err-wrong-status)
        
        (map-set escrow-disputes escrow-id {
            initiated-by: tx-sender,
            reason: reason,
            initiated-at: stacks-block-height,
            is-resolved: false,
            resolution: none
        })
        
        (map-set escrows escrow-id
            (merge escrow {status: "disputed"})
        )
        
        (ok true)
    )
)

(define-public (resolve-dispute (escrow-id uint) (refund-buyer bool) (resolution (string-utf8 256)))
    (let (
        (escrow (unwrap! (get-escrow escrow-id) err-not-found))
        (dispute (unwrap! (get-dispute escrow-id) err-not-found))
    )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (not (get is-resolved dispute)) err-already-exists)
        
        (map-set escrow-disputes escrow-id
            (merge dispute {
                is-resolved: true,
                resolution: (some resolution)
            })
        )
        
        (map-set escrows escrow-id
            (merge escrow {
                status: (if refund-buyer "refunded" "seller-awarded")
            })
        )
        
        (ok refund-buyer)
    )
)

(define-public (cancel-escrow (escrow-id uint))
    (let ((escrow (unwrap! (get-escrow escrow-id) err-not-found)))
        (asserts! (or 
            (is-eq tx-sender (get buyer escrow))
            (is-eq tx-sender (get seller escrow))
        ) err-unauthorized)
        (asserts! (is-eq (get status escrow) "pending") err-wrong-status)
        
        (map-set escrows escrow-id
            (merge escrow {status: "cancelled"})
        )
        
        (ok true)
    )
)

(define-public (withdraw-agent-commission)
    (let ((commission (default-to u0 (map-get? agent-commissions tx-sender))))
        (asserts! (> commission u0) err-insufficient-funds)
        
        (map-set agent-commissions tx-sender u0)
        
        (ok commission)
    )
)

(define-public (update-platform-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (<= new-fee u1000) err-invalid-amount) ;; Max 10%
        (var-set platform-fee new-fee)
        (ok true)
    )
)