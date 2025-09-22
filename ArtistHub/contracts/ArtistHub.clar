;; ArtistHub - Stacks-powered platform for creative project funding
;; A decentralized platform for supporting artistic endeavors and creative projects

;; Contract constants
(define-constant PLATFORM_CURATOR tx-sender)
(define-constant ERR_UNAUTHORIZED_ACCESS (err u300))
(define-constant ERR_INVALID_PLEDGE (err u301))
(define-constant ERR_ARTWORK_NOT_FOUND (err u302))
(define-constant ERR_ARTWORK_DEADLINE_PASSED (err u303))
(define-constant ERR_ARTWORK_IN_PROGRESS (err u304))
(define-constant ERR_FUNDING_GOAL_REACHED (err u305))
(define-constant ERR_INSUFFICIENT_FUNDS (err u306))
(define-constant ERR_REWARDS_CLAIMED (err u307))

;; Platform commission (2% = 200 basis points)
(define-constant PLATFORM_COMMISSION u200)
(define-constant COMMISSION_DENOMINATOR u10000)

;; Data variables
(define-data-var next-artwork-id uint u1)
(define-data-var platform-vault uint u0)

;; Creative project data structure
(define-map artistic-ventures
    uint
    {
        creator: principal,
        artwork-title: (string-ascii 100),
        creation-description: (string-ascii 500),
        goal-amount: uint,
        current-backing: uint,
        completion-block: uint,
        rewards-distributed: bool,
        venture-active: bool
    }
)

;; Backer pledges tracking
(define-map patron-pledges
    {artwork-id: uint, patron: principal}
    uint
)

;; Patron list for each artwork
(define-map artwork-patrons
    uint
    (list 1000 principal)
)

;; Patron backing history
(define-map patron-portfolio
    principal
    (list 100 {artwork-id: uint, pledge-amount: uint, block-time: uint})
)

;; Artwork metrics
(define-map artwork-metrics
    uint
    {
        patron-count: uint,
        mean-pledge: uint,
        highest-pledge: uint
    }
)

;; Read-only functions

;; Get artwork information
(define-read-only (get-artwork-details (artwork-id uint))
    (map-get? artistic-ventures artwork-id)
)

;; Get patron pledge for specific artwork
(define-read-only (get-patron-pledge (artwork-id uint) (patron principal))
    (default-to u0 (map-get? patron-pledges {artwork-id: artwork-id, patron: patron}))
)

;; Get artwork metrics
(define-read-only (get-artwork-metrics (artwork-id uint))
    (map-get? artwork-metrics artwork-id)
)

;; Get patron's backing portfolio
(define-read-only (get-patron-portfolio (patron principal))
    (default-to (list) (map-get? patron-portfolio patron))
)

;; Get artwork patrons
(define-read-only (get-artwork-patrons (artwork-id uint))
    (default-to (list) (map-get? artwork-patrons artwork-id))
)

;; Get platform vault balance
(define-read-only (get-platform-vault)
    (var-get platform-vault)
)

;; Check if artwork is accepting pledges
(define-read-only (is-artwork-accepting-pledges (artwork-id uint))
    (match (map-get? artistic-ventures artwork-id)
        artwork (and 
            (get venture-active artwork)
            (< block-height (get completion-block artwork))
            (< (get current-backing artwork) (get goal-amount artwork))
        )
        false
    )
)

;; Calculate platform commission
(define-read-only (calculate-platform-commission (amount uint))
    (/ (* amount PLATFORM_COMMISSION) COMMISSION_DENOMINATOR)
)

;; Public functions

;; Launch a new creative project
(define-public (launch-creative-venture 
    (artwork-title (string-ascii 100))
    (creation-description (string-ascii 500))
    (goal-amount uint)
    (creation-timeline uint)
)
    (let
        (
            (artwork-id (var-get next-artwork-id))
            (completion-block (+ block-height creation-timeline))
        )
        (asserts! (> goal-amount u0) ERR_INVALID_PLEDGE)
        (asserts! (> creation-timeline u0) ERR_INVALID_PLEDGE)
        
        ;; Create artistic venture
        (map-set artistic-ventures artwork-id
            {
                creator: tx-sender,
                artwork-title: artwork-title,
                creation-description: creation-description,
                goal-amount: goal-amount,
                current-backing: u0,
                completion-block: completion-block,
                rewards-distributed: false,
                venture-active: true
            }
        )
        
        ;; Initialize artwork metrics
        (map-set artwork-metrics artwork-id
            {
                patron-count: u0,
                mean-pledge: u0,
                highest-pledge: u0
            }
        )
        
        ;; Increment artwork ID
        (var-set next-artwork-id (+ artwork-id u1))
        
        (print {
            event: "creative-venture-launched",
            artwork-id: artwork-id,
            creator: tx-sender,
            goal: goal-amount,
            deadline: completion-block
        })
        
        (ok artwork-id)
    )
)

;; Back a creative project
(define-public (back-artwork (artwork-id uint) (pledge-amount uint))
    (let
        (
            (artwork (unwrap! (map-get? artistic-ventures artwork-id) ERR_ARTWORK_NOT_FOUND))
            (existing-pledge (get-patron-pledge artwork-id tx-sender))
            (commission-fee (calculate-platform-commission pledge-amount))
            (net-pledge (- pledge-amount commission-fee))
            (new-backing (+ (get current-backing artwork) net-pledge))
            (metrics (default-to {patron-count: u0, mean-pledge: u0, highest-pledge: u0} 
                                 (map-get? artwork-metrics artwork-id)))
            (is-new-patron (is-eq existing-pledge u0))
            (new-patron-count (if is-new-patron (+ (get patron-count metrics) u1) (get patron-count metrics)))
            (total-patron-pledge (+ existing-pledge pledge-amount))
            (new-highest-pledge (if (> total-patron-pledge (get highest-pledge metrics)) 
                                   total-patron-pledge 
                                   (get highest-pledge metrics)))
        )
        
        ;; Validations
        (asserts! (> pledge-amount u0) ERR_INVALID_PLEDGE)
        (asserts! (is-artwork-accepting-pledges artwork-id) ERR_ARTWORK_DEADLINE_PASSED)
        (asserts! (>= (stx-get-balance tx-sender) pledge-amount) ERR_INSUFFICIENT_FUNDS)
        
        ;; Transfer STX (commission to contract, pledge to artwork)
        (try! (stx-transfer? commission-fee tx-sender (as-contract tx-sender)))
        
        ;; Update platform vault
        (var-set platform-vault (+ (var-get platform-vault) commission-fee))
        
        ;; Update artwork
        (map-set artistic-ventures artwork-id (merge artwork {current-backing: new-backing}))
        
        ;; Update pledge record
        (map-set patron-pledges 
            {artwork-id: artwork-id, patron: tx-sender} 
            total-patron-pledge
        )
        
        ;; Update artwork metrics
        (map-set artwork-metrics artwork-id
            {
                patron-count: new-patron-count,
                mean-pledge: (if (> new-patron-count u0) (/ new-backing new-patron-count) u0),
                highest-pledge: new-highest-pledge
            }
        )
        
        ;; Add patron to artwork patrons list (if new patron)
        (if is-new-patron
            (let ((current-patrons (get-artwork-patrons artwork-id)))
                (map-set artwork-patrons artwork-id 
                    (unwrap! (as-max-len? (append current-patrons tx-sender) u1000) ERR_INVALID_PLEDGE))
            )
            true
        )
        
        ;; Update patron portfolio
        (let
            (
                (patron-history (get-patron-portfolio tx-sender))
                (new-entry {artwork-id: artwork-id, pledge-amount: pledge-amount, block-time: block-height})
            )
            (map-set patron-portfolio tx-sender
                (unwrap! (as-max-len? (append patron-history new-entry) u100) ERR_INVALID_PLEDGE))
        )
        
        (print {
            event: "artwork-backed",
            artwork-id: artwork-id,
            patron: tx-sender,
            pledge: pledge-amount,
            net-amount: net-pledge,
            commission: commission-fee,
            total-backing: new-backing
        })
        
        (ok true)
    )
)

;; Claim artwork funding (creator only)
(define-public (claim-artwork-rewards (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artistic-ventures artwork-id) ERR_ARTWORK_NOT_FOUND))
            (backing-amount (get current-backing artwork))
        )
        
        ;; Validations
        (asserts! (is-eq tx-sender (get creator artwork)) ERR_UNAUTHORIZED_ACCESS)
        (asserts! (>= block-height (get completion-block artwork)) ERR_ARTWORK_IN_PROGRESS)
        (asserts! (not (get rewards-distributed artwork)) ERR_REWARDS_CLAIMED)
        (asserts! (> backing-amount u0) ERR_INSUFFICIENT_FUNDS)
        
        ;; Mark as claimed
        (map-set artistic-ventures artwork-id (merge artwork {rewards-distributed: true}))
        
        ;; Transfer funds to creator
        (try! (as-contract (stx-transfer? backing-amount tx-sender (get creator artwork))))
        
        (print {
            event: "artwork-rewards-claimed",
            artwork-id: artwork-id,
            creator: (get creator artwork),
            amount: backing-amount
        })
        
        (ok backing-amount)
    )
)

;; Pause artwork (creator only)
(define-public (pause-artwork (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artistic-ventures artwork-id) ERR_ARTWORK_NOT_FOUND))
        )
        
        (asserts! (is-eq tx-sender (get creator artwork)) ERR_UNAUTHORIZED_ACCESS)
        
        (map-set artistic-ventures artwork-id (merge artwork {venture-active: false}))
        
        (print {
            event: "artwork-paused",
            artwork-id: artwork-id,
            creator: tx-sender
        })
        
        (ok true)
    )
)

;; Withdraw platform commission (curator only)
(define-public (withdraw-platform-commission)
    (let
        (
            (vault-balance (var-get platform-vault))
        )
        
        (asserts! (is-eq tx-sender PLATFORM_CURATOR) ERR_UNAUTHORIZED_ACCESS)
        (asserts! (> vault-balance u0) ERR_INSUFFICIENT_FUNDS)
        
        (var-set platform-vault u0)
        (try! (as-contract (stx-transfer? vault-balance tx-sender PLATFORM_CURATOR)))
        
        (print {
            event: "platform-commission-withdrawn",
            amount: vault-balance,
            curator: PLATFORM_CURATOR
        })
        
        (ok vault-balance)
    )
)

;; Emergency halt artwork (curator only)
(define-public (emergency-halt-artwork (artwork-id uint))
    (let
        (
            (artwork (unwrap! (map-get? artistic-ventures artwork-id) ERR_ARTWORK_NOT_FOUND))
        )
        
        (asserts! (is-eq tx-sender PLATFORM_CURATOR) ERR_UNAUTHORIZED_ACCESS)
        
        (map-set artistic-ventures artwork-id (merge artwork {venture-active: false}))
        
        (print {
            event: "emergency-halt",
            artwork-id: artwork-id,
            curator: tx-sender
        })
        
        (ok true)
    )
)