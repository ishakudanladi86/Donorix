;; Donorix Donation Manager Contract
;; Handles campaign creation, donations, and fund distribution for micro-donations platform

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u1001))
(define-constant ERR-CAMPAIGN-NOT-FOUND (err u1002))
(define-constant ERR-CAMPAIGN-INACTIVE (err u1003))
(define-constant ERR-INVALID-AMOUNT (err u1004))
(define-constant ERR-CAMPAIGN-ENDED (err u1005))
(define-constant ERR-GOAL-NOT-REACHED (err u1006))
(define-constant ERR-ALREADY-WITHDRAWN (err u1007))
(define-constant ERR-CAMPAIGN-ACTIVE (err u1008))
(define-constant ERR-INSUFFICIENT-FUNDS (err u1009))
(define-constant ERR-INVALID-DURATION (err u1010))
(define-constant ERR-INVALID-GOAL (err u1011))
(define-constant ERR-DONATION-NOT-FOUND (err u1012))

;; Campaign Status Constants
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-PAUSED u2)
(define-constant STATUS-COMPLETED u3)
(define-constant STATUS-CANCELLED u4)
(define-constant STATUS-EXPIRED u5)

;; Platform constants
(define-constant PLATFORM-FEE-BPS u200) ;; 2% = 200 basis points
(define-constant BASIS-POINTS u10000)
(define-constant MIN-DONATION u1000000) ;; 1 STX minimum donation
(define-constant MIN-GOAL u10000000) ;; 10 STX minimum campaign goal
(define-constant MAX-DURATION u52560) ;; ~1 year in blocks (10 min blocks)
(define-constant EARLY-WITHDRAWAL-PENALTY-BPS u1000) ;; 10% penalty for early withdrawal

;; Data Variables
(define-data-var next-campaign-id uint u1)
(define-data-var next-donation-id uint u1)
(define-data-var total-campaigns-created uint u0)
(define-data-var total-donations-made uint u0)
(define-data-var total-amount-donated uint u0)
(define-data-var platform-fee-collected uint u0)
(define-data-var contract-balance uint u0)

;; Data Maps

;; Campaign data structure
(define-map campaigns uint {
    creator: principal,
    title: (string-ascii 128),
    description: (string-ascii 512),
    goal: uint,
    raised: uint,
    status: uint,
    created-at: uint,
    end-date: uint,
    withdrawn: bool,
    total-donations: uint,
    min-donation: uint,
    category: (string-ascii 64),
    is-verified: bool
})

;; Donation data structure
(define-map donations uint {
    donor: principal,
    campaign-id: uint,
    amount: uint,
    timestamp: uint,
    message: (optional (string-ascii 256)),
    is-anonymous: bool
})

;; Campaign donations tracking (campaign-id -> donation-id list)
(define-map campaign-donations uint (list 1000 uint))

;; Donor campaign participation (donor -> campaign-id list)
(define-map donor-campaigns principal (list 100 uint))

;; Campaign creator stats
(define-map creator-stats principal {
    total-campaigns: uint,
    successful-campaigns: uint,
    total-raised: uint,
    is-verified: bool
})

;; Donor stats
(define-map donor-stats principal {
    total-donations: uint,
    total-amount: uint,
    campaigns-supported: uint,
    first-donation-at: uint,
    last-donation-at: uint
})

;; Campaign milestones
(define-map campaign-milestones uint {
    milestone-25: bool,
    milestone-50: bool,
    milestone-75: bool,
    milestone-100: bool
})

;; Helper Functions

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
    (/ (* amount PLATFORM-FEE-BPS) BASIS-POINTS)
)

;; Calculate early withdrawal penalty
(define-private (calculate-early-withdrawal-penalty (amount uint))
    (/ (* amount EARLY-WITHDRAWAL-PENALTY-BPS) BASIS-POINTS)
)

;; Check if campaign is active and not ended
(define-private (is-campaign-active (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (and 
                   (is-eq (get status campaign) STATUS-ACTIVE)
                   (<= stacks-block-height (get end-date campaign))
                   (< (get raised campaign) (get goal campaign))
                 )
        false
    )
)

;; Check if campaign goal is reached
(define-private (is-goal-reached (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (>= (get raised campaign) (get goal campaign))
        false
    )
)

;; Check milestone achievement
(define-private (check-milestone (raised uint) (goal uint) (milestone-percent uint))
    (>= (* raised u100) (* goal milestone-percent))
)

;; Update campaign milestones
(define-private (update-milestones (campaign-id uint) (raised uint) (goal uint))
    (let (
        (current-milestones (default-to {milestone-25: false, milestone-50: false, milestone-75: false, milestone-100: false}
                                        (map-get? campaign-milestones campaign-id)))
    )
        (map-set campaign-milestones campaign-id {
            milestone-25: (or (get milestone-25 current-milestones) (check-milestone raised goal u25)),
            milestone-50: (or (get milestone-50 current-milestones) (check-milestone raised goal u50)),
            milestone-75: (or (get milestone-75 current-milestones) (check-milestone raised goal u75)),
            milestone-100: (or (get milestone-100 current-milestones) (check-milestone raised goal u100))
        })
    )
)

;; Update donor statistics
(define-private (update-donor-stats (donor principal) (amount uint) (campaign-id uint))
    (let (
        (current-stats (default-to {total-donations: u0, total-amount: u0, campaigns-supported: u0, 
                                    first-donation-at: stacks-block-height, last-donation-at: stacks-block-height}
                                   (map-get? donor-stats donor)))
        (is-first-donation (is-eq (get total-donations current-stats) u0))
        (campaigns-list (default-to (list) (map-get? donor-campaigns donor)))
        (new-campaign (not (is-some (index-of campaigns-list campaign-id))))
    )
        ;; Update donor stats
        (map-set donor-stats donor {
            total-donations: (+ (get total-donations current-stats) u1),
            total-amount: (+ (get total-amount current-stats) amount),
            campaigns-supported: (if new-campaign 
                                   (+ (get campaigns-supported current-stats) u1)
                                   (get campaigns-supported current-stats)),
            first-donation-at: (if is-first-donation stacks-block-height (get first-donation-at current-stats)),
            last-donation-at: stacks-block-height
        })
        
        ;; Update donor campaigns list if new campaign
        (if new-campaign
            (map-set donor-campaigns donor (unwrap! (as-max-len? (append campaigns-list campaign-id) u100) false))
            true
        )
    )
)

;; Update campaign donations list
(define-private (add-donation-to-campaign (campaign-id uint) (donation-id uint))
    (let (
        (current-donations (default-to (list) (map-get? campaign-donations campaign-id)))
    )
        (map-set campaign-donations campaign-id 
                 (unwrap! (as-max-len? (append current-donations donation-id) u1000) false))
    )
)

;; Public Functions

;; Create a new donation campaign
(define-public (create-campaign 
    (title (string-ascii 128))
    (description (string-ascii 512))
    (goal uint)
    (duration uint)
    (min-donation uint)
    (category (string-ascii 64))
)
    (let (
        (campaign-id (var-get next-campaign-id))
        (end-date (+ stacks-block-height duration))
        (actual-min-donation (if (>= min-donation MIN-DONATION) min-donation MIN-DONATION))
    )
        ;; Validate inputs
        (asserts! (>= goal MIN-GOAL) ERR-INVALID-GOAL)
        (asserts! (and (> duration u0) (<= duration MAX-DURATION)) ERR-INVALID-DURATION)
        (asserts! (> (len title) u0) ERR-INVALID-AMOUNT)
        (asserts! (> (len description) u0) ERR-INVALID-AMOUNT)
        
        ;; Create campaign
        (map-set campaigns campaign-id {
            creator: tx-sender,
            title: title,
            description: description,
            goal: goal,
            raised: u0,
            status: STATUS-ACTIVE,
            created-at: stacks-block-height,
            end-date: end-date,
            withdrawn: false,
            total-donations: u0,
            min-donation: actual-min-donation,
            category: category,
            is-verified: false
        })
        
        ;; Initialize milestones
        (map-set campaign-milestones campaign-id {
            milestone-25: false,
            milestone-50: false,
            milestone-75: false,
            milestone-100: false
        })
        
        ;; Update creator stats
        (let (
            (current-creator-stats (default-to {total-campaigns: u0, successful-campaigns: u0, 
                                               total-raised: u0, is-verified: false}
                                               (map-get? creator-stats tx-sender)))
        )
            (map-set creator-stats tx-sender {
                total-campaigns: (+ (get total-campaigns current-creator-stats) u1),
                successful-campaigns: (get successful-campaigns current-creator-stats),
                total-raised: (get total-raised current-creator-stats),
                is-verified: (get is-verified current-creator-stats)
            })
        )
        
        ;; Update global stats
        (var-set next-campaign-id (+ campaign-id u1))
        (var-set total-campaigns-created (+ (var-get total-campaigns-created) u1))
        
        (ok campaign-id)
    )
)

;; Make a donation to a campaign
(define-public (donate 
    (campaign-id uint) 
    (amount uint) 
    (message (optional (string-ascii 256)))
    (is-anonymous bool)
)
    (let (
        (campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND))
        (donation-id (var-get next-donation-id))
        (platform-fee (calculate-platform-fee amount))
        (net-donation (- amount platform-fee))
    )
        ;; Validate donation
        (asserts! (is-campaign-active campaign-id) ERR-CAMPAIGN-INACTIVE)
        (asserts! (>= amount (get min-donation campaign)) ERR-INVALID-AMOUNT)
        (asserts! (not (is-eq tx-sender (get creator campaign))) ERR-UNAUTHORIZED) ;; Creators can't donate to own campaigns
        
        ;; Transfer donation to contract
        (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
        
        ;; Create donation record
        (map-set donations donation-id {
            donor: tx-sender,
            campaign-id: campaign-id,
            amount: amount,
            timestamp: stacks-block-height,
            message: message,
            is-anonymous: is-anonymous
        })
        
        ;; Update campaign
        (let ((new-raised (+ (get raised campaign) net-donation)))
            (map-set campaigns campaign-id 
                (merge campaign {
                    raised: new-raised,
                    total-donations: (+ (get total-donations campaign) u1),
                    status: (if (>= new-raised (get goal campaign)) STATUS-COMPLETED (get status campaign))
                })
            )
            
            ;; Update milestones
            (update-milestones campaign-id new-raised (get goal campaign))
        )
        
        ;; Update statistics
        (update-donor-stats tx-sender amount campaign-id)
        (add-donation-to-campaign campaign-id donation-id)
        
        ;; Update global stats
        (var-set next-donation-id (+ donation-id u1))
        (var-set total-donations-made (+ (var-get total-donations-made) u1))
        (var-set total-amount-donated (+ (var-get total-amount-donated) amount))
        (var-set platform-fee-collected (+ (var-get platform-fee-collected) platform-fee))
        (var-set contract-balance (+ (var-get contract-balance) amount))
        
        (ok donation-id)
    )
)

;; Withdraw funds from completed campaign
(define-public (withdraw-funds (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        ;; Validate withdrawal
        (asserts! (is-eq tx-sender (get creator campaign)) ERR-UNAUTHORIZED)
        (asserts! (not (get withdrawn campaign)) ERR-ALREADY-WITHDRAWN)
        (asserts! (or (is-goal-reached campaign-id) 
                     (> stacks-block-height (get end-date campaign))) ERR-GOAL-NOT-REACHED)
        
        (let (
            (withdrawal-amount (get raised campaign))
            (goal-reached (is-goal-reached campaign-id))
            (penalty (if (not goal-reached) (calculate-early-withdrawal-penalty withdrawal-amount) u0))
            (final-amount (- withdrawal-amount penalty))
        )
            ;; Transfer funds to creator
            (try! (as-contract (stx-transfer? final-amount tx-sender (get creator campaign))))
            
            ;; Mark as withdrawn
            (map-set campaigns campaign-id 
                (merge campaign {withdrawn: true})
            )
            
            ;; Update creator stats if goal was reached
            (if goal-reached
                (let (
                    (creator-stats-data (default-to {total-campaigns: u0, successful-campaigns: u0, 
                                                     total-raised: u0, is-verified: false}
                                                    (map-get? creator-stats (get creator campaign))))
                )
                    (map-set creator-stats (get creator campaign) {
                        total-campaigns: (get total-campaigns creator-stats-data),
                        successful-campaigns: (+ (get successful-campaigns creator-stats-data) u1),
                        total-raised: (+ (get total-raised creator-stats-data) final-amount),
                        is-verified: (get is-verified creator-stats-data)
                    })
                )
                true
            )
            
            ;; Update contract balance
            (var-set contract-balance (- (var-get contract-balance) withdrawal-amount))
            
            (ok final-amount)
        )
    )
)

;; Pause/resume campaign (creator only)
(define-public (toggle-campaign-status (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (asserts! (is-eq tx-sender (get creator campaign)) ERR-UNAUTHORIZED)
        (asserts! (not (get withdrawn campaign)) ERR-ALREADY-WITHDRAWN)
        (asserts! (<= stacks-block-height (get end-date campaign)) ERR-CAMPAIGN-ENDED)
        
        (let (
            (current-status (get status campaign))
            (new-status (if (is-eq current-status STATUS-ACTIVE) STATUS-PAUSED STATUS-ACTIVE))
        )
            (map-set campaigns campaign-id 
                (merge campaign {status: new-status})
            )
            (ok new-status)
        )
    )
)

;; Verify campaign (admin only)
(define-public (verify-campaign (campaign-id uint))
    (let ((campaign (unwrap! (map-get? campaigns campaign-id) ERR-CAMPAIGN-NOT-FOUND)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        
        (map-set campaigns campaign-id 
            (merge campaign {is-verified: true})
        )
        (ok true)
    )
)

;; Verify creator (admin only)
(define-public (verify-creator (creator principal))
    (let (
        (creator-stats-data (default-to {total-campaigns: u0, successful-campaigns: u0, 
                                        total-raised: u0, is-verified: false}
                                       (map-get? creator-stats creator)))
    )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        
        (map-set creator-stats creator 
            (merge creator-stats-data {is-verified: true})
        )
        (ok true)
    )
)

;; Withdraw platform fees (admin only)
(define-public (withdraw-platform-fees (recipient principal))
    (let ((fees (var-get platform-fee-collected)))
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-UNAUTHORIZED)
        (asserts! (> fees u0) ERR-INSUFFICIENT-FUNDS)
        
        (try! (as-contract (stx-transfer? fees tx-sender recipient)))
        (var-set platform-fee-collected u0)
        (var-set contract-balance (- (var-get contract-balance) fees))
        
        (ok fees)
    )
)

;; Read-only functions

;; Get campaign details
(define-read-only (get-campaign (campaign-id uint))
    (map-get? campaigns campaign-id)
)

;; Get donation details
(define-read-only (get-donation (donation-id uint))
    (map-get? donations donation-id)
)

;; Get campaign donations
(define-read-only (get-campaign-donations (campaign-id uint))
    (default-to (list) (map-get? campaign-donations campaign-id))
)

;; Get donor campaigns
(define-read-only (get-donor-campaigns (donor principal))
    (default-to (list) (map-get? donor-campaigns donor))
)

;; Get donor stats
(define-read-only (get-donor-stats (donor principal))
    (map-get? donor-stats donor)
)

;; Get creator stats
(define-read-only (get-creator-stats (creator principal))
    (map-get? creator-stats creator)
)

;; Get campaign milestones
(define-read-only (get-campaign-milestones (campaign-id uint))
    (map-get? campaign-milestones campaign-id)
)

;; Get campaign progress percentage
(define-read-only (get-campaign-progress (campaign-id uint))
    (match (map-get? campaigns campaign-id)
        campaign (let (
                    (raised (get raised campaign))
                    (goal (get goal campaign))
                 )
                    (if (> goal u0)
                        (some (/ (* raised u100) goal))
                        none
                    )
                 )
        none
    )
)

;; Get platform statistics
(define-read-only (get-platform-stats)
    {
        total-campaigns: (var-get total-campaigns-created),
        total-donations: (var-get total-donations-made),
        total-amount: (var-get total-amount-donated),
        platform-fees: (var-get platform-fee-collected),
        contract-balance: (var-get contract-balance)
    }
)

;; Check if user can donate to campaign
(define-read-only (can-donate-to-campaign (campaign-id uint) (donor principal) (amount uint))
    (match (map-get? campaigns campaign-id)
        campaign (and 
                   (is-campaign-active campaign-id)
                   (>= amount (get min-donation campaign))
                   (not (is-eq donor (get creator campaign)))
                 )
        false
    )
)

;; title: donation-manager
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

