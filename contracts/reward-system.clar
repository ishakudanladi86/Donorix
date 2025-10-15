;; Donorix Reward System Contract
;; Manages donor rewards, achievements, and recognition for the micro-donations platform

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-UNAUTHORIZED (err u2001))
(define-constant ERR-USER-NOT-FOUND (err u2002))
(define-constant ERR-REWARD-NOT-FOUND (err u2003))
(define-constant ERR-ACHIEVEMENT-NOT-FOUND (err u2004))
(define-constant ERR-ALREADY-CLAIMED (err u2005))
(define-constant ERR-INSUFFICIENT-ACTIVITY (err u2006))
(define-constant ERR-INVALID-AMOUNT (err u2007))
(define-constant ERR-LEADERBOARD-FULL (err u2008))
(define-constant ERR-NOT-ELIGIBLE (err u2009))
(define-constant ERR-BADGE-EXISTS (err u2010))

;; Donor Level Constants
(define-constant LEVEL-BRONZE u1)
(define-constant LEVEL-SILVER u2)
(define-constant LEVEL-GOLD u3)
(define-constant LEVEL-PLATINUM u4)

;; Achievement Type Constants
(define-constant ACHIEVEMENT-FIRST-DONOR u1)
(define-constant ACHIEVEMENT-GOAL-ACHIEVER u2)
(define-constant ACHIEVEMENT-CONSISTENT-GIVER u3)
(define-constant ACHIEVEMENT-IMPACT-CHAMPION u4)
(define-constant ACHIEVEMENT-COMMUNITY-BUILDER u5)
(define-constant ACHIEVEMENT-EARLY-SUPPORTER u6)
(define-constant ACHIEVEMENT-MEGA-DONOR u7)

;; Reward thresholds
(define-constant BRONZE-THRESHOLD u1) ;; 1 donation
(define-constant SILVER-THRESHOLD u10) ;; 10 donations or 100 STX
(define-constant GOLD-THRESHOLD u50) ;; 50 donations or 500 STX
(define-constant PLATINUM-THRESHOLD u100) ;; 100 donations or 1000 STX

(define-constant SILVER-AMOUNT-THRESHOLD u100000000) ;; 100 STX
(define-constant GOLD-AMOUNT-THRESHOLD u500000000) ;; 500 STX
(define-constant PLATINUM-AMOUNT-THRESHOLD u1000000000) ;; 1000 STX

;; Reward token amounts
(define-constant BRONZE-REWARD-TOKENS u100)
(define-constant SILVER-REWARD-TOKENS u500)
(define-constant GOLD-REWARD-TOKENS u1500)
(define-constant PLATINUM-REWARD-TOKENS u5000)

;; Leaderboard constants
(define-constant MAX-LEADERBOARD-ENTRIES u50)
(define-constant LEADERBOARD-UPDATE-COOLDOWN u144) ;; ~24 hours in blocks

;; Data Variables
(define-data-var total-reward-tokens-distributed uint u0)
(define-data-var total-achievements-earned uint u0)
(define-data-var total-active-donors uint u0)
(define-data-var leaderboard-last-updated uint u0)

;; Data Maps

;; Donor level and rewards
(define-map donor-levels principal {
    current-level: uint,
    total-donations: uint,
    total-amount: uint,
    reward-tokens: uint,
    level-achieved-at: uint,
    next-level-progress: uint
})

;; Achievement tracking
(define-map donor-achievements principal {
    first-donor: bool,
    goal-achiever: bool,
    consistent-giver: bool,
    impact-champion: bool,
    community-builder: bool,
    early-supporter: bool,
    mega-donor: bool,
    total-achievements: uint,
    last-achievement-at: uint
})

;; Badge system
(define-map donor-badges principal (list 20 uint))

;; Special recognition
(define-map monthly-top-donors uint {
    month: uint,
    year: uint,
    donors: (list 10 principal),
    amounts: (list 10 uint)
})

;; Campaign-specific rewards
(define-map campaign-rewards uint {
    first-donor-reward: uint,
    milestone-rewards: (list 4 uint),
    completion-bonus: uint,
    total-reward-pool: uint,
    distributed-rewards: uint
})

;; Donor impact tracking
(define-map donor-impact principal {
    campaigns-supported: uint,
    campaigns-helped-complete: uint,
    total-impact-score: uint,
    favorite-categories: (list 5 (string-ascii 32)),
    impact-multiplier: uint
})

;; Leaderboard entries
(define-map donation-leaderboard uint {
    donor: principal,
    total-donated: uint,
    total-campaigns: uint,
    level: uint,
    is-anonymous: bool,
    rank: uint
})

;; Streak tracking
(define-map donor-streaks principal {
    current-streak: uint,
    longest-streak: uint,
    last-donation-month: uint,
    streak-start-date: uint,
    streak-multiplier: uint
})

;; Referral system
(define-map donor-referrals principal {
    total-referrals: uint,
    successful-referrals: uint,
    referral-rewards: uint,
    referred-by: (optional principal)
})

;; Helper Functions

;; Custom min function
(define-private (min (a uint) (b uint))
    (if (<= a b) a b)
)

;; Custom max function
(define-private (max (a uint) (b uint))
    (if (>= a b) a b)
)

;; Calculate donor level based on activity
(define-private (calculate-donor-level (total-donations uint) (total-amount uint))
    (if (or (>= total-donations PLATINUM-THRESHOLD) (>= total-amount PLATINUM-AMOUNT-THRESHOLD))
        LEVEL-PLATINUM
        (if (or (>= total-donations GOLD-THRESHOLD) (>= total-amount GOLD-AMOUNT-THRESHOLD))
            LEVEL-GOLD
            (if (or (>= total-donations SILVER-THRESHOLD) (>= total-amount SILVER-AMOUNT-THRESHOLD))
                LEVEL-SILVER
                (if (>= total-donations BRONZE-THRESHOLD)
                    LEVEL-BRONZE
                    u0
                )
            )
        )
    )
)

;; Calculate reward tokens for level
(define-private (get-level-reward-tokens (level uint))
    (if (is-eq level LEVEL-PLATINUM)
        PLATINUM-REWARD-TOKENS
        (if (is-eq level LEVEL-GOLD)
            GOLD-REWARD-TOKENS
            (if (is-eq level LEVEL-SILVER)
                SILVER-REWARD-TOKENS
                (if (is-eq level LEVEL-BRONZE)
                    BRONZE-REWARD-TOKENS
                    u0
                )
            )
        )
    )
)

;; Calculate impact score based on various factors
(define-private (calculate-impact-score 
    (total-amount uint) 
    (campaigns-supported uint) 
    (campaigns-completed uint)
)
    (let (
        (amount-score (/ total-amount u1000000)) ;; 1 point per STX
        (campaign-score (* campaigns-supported u10)) ;; 10 points per campaign
        (completion-bonus (* campaigns-completed u25)) ;; 25 points per completed campaign
    )
        (+ amount-score campaign-score completion-bonus)
    )
)

;; Check if achievement criteria is met
(define-private (check-achievement-criteria (achievement-type uint) (donor principal))
    (let (
        (donor-level-data (map-get? donor-levels donor))
        (donor-impact-data (map-get? donor-impact donor))
        (donor-streak-data (map-get? donor-streaks donor))
    )
        (match donor-level-data
            level-data
                (match donor-impact-data
                    impact-data
                        (match donor-streak-data
                            streak-data
                                (if (is-eq achievement-type ACHIEVEMENT-FIRST-DONOR)
                                    (>= (get total-donations level-data) u1)
                                    (if (is-eq achievement-type ACHIEVEMENT-GOAL-ACHIEVER)
                                        (>= (get campaigns-helped-complete impact-data) u1)
                                        (if (is-eq achievement-type ACHIEVEMENT-CONSISTENT-GIVER)
                                            (>= (get current-streak streak-data) u6) ;; 6 months
                                            (if (is-eq achievement-type ACHIEVEMENT-IMPACT-CHAMPION)
                                                (>= (get campaigns-supported impact-data) u10)
                                                (if (is-eq achievement-type ACHIEVEMENT-MEGA-DONOR)
                                                    (>= (get total-amount level-data) u1000000000) ;; 1000 STX
                                                    false
                                                )
                                            )
                                        )
                                    )
                                )
                            false
                        )
                    false
                )
            false
        )
    )
)

;; Update donor streak based on donation timing
(define-private (update-donor-streak (donor principal))
    (let (
        (current-month (/ stacks-block-height u4320)) ;; Approximate month in blocks
        (current-streak-data (default-to {current-streak: u0, longest-streak: u0, last-donation-month: u0, 
                                         streak-start-date: stacks-block-height, streak-multiplier: u100}
                                        (map-get? donor-streaks donor)))
        (last-month (get last-donation-month current-streak-data))
        (current-streak (get current-streak current-streak-data))
    )
        (let (
            (new-streak (if (is-eq (- current-month last-month) u1)
                           (+ current-streak u1) ;; Continue streak
                           (if (> (- current-month last-month) u1)
                               u1 ;; Reset streak
                               current-streak ;; Same month
                           )
                       ))
            (new-longest (if (> new-streak (get longest-streak current-streak-data))
                           new-streak
                           (get longest-streak current-streak-data)))
            (streak-multiplier (+ u100 (* new-streak u5))) ;; 5% bonus per month streak
        )
            (map-set donor-streaks donor {
                current-streak: new-streak,
                longest-streak: new-longest,
                last-donation-month: current-month,
                streak-start-date: (if (is-eq new-streak u1) stacks-block-height (get streak-start-date current-streak-data)),
                streak-multiplier: streak-multiplier
            })
        )
    )
)

;; Public Functions

;; Update donor rewards after donation
(define-public (update-donor-rewards 
    (donor principal) 
    (donation-amount uint) 
    (campaign-id uint)
    (is-first-campaign-donor bool)
    (helped-complete-campaign bool)
)
    (let (
        (current-level-data (default-to {current-level: u0, total-donations: u0, total-amount: u0, 
                                       reward-tokens: u0, level-achieved-at: u0, next-level-progress: u0}
                                       (map-get? donor-levels donor)))
        (new-total-donations (+ (get total-donations current-level-data) u1))
        (new-total-amount (+ (get total-amount current-level-data) donation-amount))
        (new-level (calculate-donor-level new-total-donations new-total-amount))
        (level-changed (> new-level (get current-level current-level-data)))
        (level-reward (if level-changed (get-level-reward-tokens new-level) u0))
    )
        ;; Update donor level data
        (map-set donor-levels donor {
            current-level: new-level,
            total-donations: new-total-donations,
            total-amount: new-total-amount,
            reward-tokens: (+ (get reward-tokens current-level-data) level-reward),
            level-achieved-at: (if level-changed stacks-block-height (get level-achieved-at current-level-data)),
            next-level-progress: (calculate-next-level-progress new-total-donations new-total-amount new-level)
        })
        
        ;; Update donor impact
        (let (
            (current-impact (default-to {campaigns-supported: u0, campaigns-helped-complete: u0, 
                                       total-impact-score: u0, favorite-categories: (list), impact-multiplier: u100}
                                       (map-get? donor-impact donor)))
        )
            (map-set donor-impact donor {
                campaigns-supported: (+ (get campaigns-supported current-impact) u1),
                campaigns-helped-complete: (if helped-complete-campaign 
                                              (+ (get campaigns-helped-complete current-impact) u1)
                                              (get campaigns-helped-complete current-impact)),
                total-impact-score: (calculate-impact-score new-total-amount 
                                                          (+ (get campaigns-supported current-impact) u1)
                                                          (if helped-complete-campaign 
                                                             (+ (get campaigns-helped-complete current-impact) u1)
                                                             (get campaigns-helped-complete current-impact))),
                favorite-categories: (get favorite-categories current-impact),
                impact-multiplier: (get impact-multiplier current-impact)
            })
        )
        
        ;; Update streak
        (update-donor-streak donor)
        
        ;; Award special achievements
        (if is-first-campaign-donor
            (begin
                (try! (award-achievement donor ACHIEVEMENT-FIRST-DONOR))
                true
            )
            true
        )
        
        (if helped-complete-campaign
            (begin
                (try! (award-achievement donor ACHIEVEMENT-GOAL-ACHIEVER))
                true
            )
            true
        )
        
        ;; Update global stats if level changed
        (if level-changed
            (var-set total-reward-tokens-distributed (+ (var-get total-reward-tokens-distributed) level-reward))
            true
        )
        
        (ok {
            level-changed: level-changed,
            new-level: new-level,
            reward-tokens-earned: level-reward
        })
    )
)

;; Award achievement to donor
(define-public (award-achievement (donor principal) (achievement-type uint))
    (let (
        (current-achievements (default-to {first-donor: false, goal-achiever: false, consistent-giver: false,
                                         impact-champion: false, community-builder: false, early-supporter: false,
                                         mega-donor: false, total-achievements: u0, last-achievement-at: u0}
                                         (map-get? donor-achievements donor)))
        (eligible (check-achievement-criteria achievement-type donor))
    )
        (asserts! eligible ERR-NOT-ELIGIBLE)
        
        ;; Check for specific achievement types and ensure not already claimed
        (if (is-eq achievement-type ACHIEVEMENT-FIRST-DONOR)
            (asserts! (not (get first-donor current-achievements)) ERR-ALREADY-CLAIMED)
            (if (is-eq achievement-type ACHIEVEMENT-GOAL-ACHIEVER)
                (asserts! (not (get goal-achiever current-achievements)) ERR-ALREADY-CLAIMED)
                (if (is-eq achievement-type ACHIEVEMENT-CONSISTENT-GIVER)
                    (asserts! (not (get consistent-giver current-achievements)) ERR-ALREADY-CLAIMED)
                    (if (is-eq achievement-type ACHIEVEMENT-IMPACT-CHAMPION)
                        (asserts! (not (get impact-champion current-achievements)) ERR-ALREADY-CLAIMED)
                        (if (is-eq achievement-type ACHIEVEMENT-MEGA-DONOR)
                            (asserts! (not (get mega-donor current-achievements)) ERR-ALREADY-CLAIMED)
                            true
                        )
                    )
                )
            )
        )
        
        (let (
            (updated-achievements
                (if (is-eq achievement-type ACHIEVEMENT-FIRST-DONOR)
                    (merge current-achievements {first-donor: true})
                    (if (is-eq achievement-type ACHIEVEMENT-GOAL-ACHIEVER)
                        (merge current-achievements {goal-achiever: true})
                        (if (is-eq achievement-type ACHIEVEMENT-CONSISTENT-GIVER)
                            (merge current-achievements {consistent-giver: true})
                            (if (is-eq achievement-type ACHIEVEMENT-IMPACT-CHAMPION)
                                (merge current-achievements {impact-champion: true})
                                (if (is-eq achievement-type ACHIEVEMENT-MEGA-DONOR)
                                    (merge current-achievements {mega-donor: true})
                                    current-achievements
                                )
                            )
                        )
                    )
                )
            )
        )
            (map-set donor-achievements donor 
                (merge updated-achievements {
                    total-achievements: (+ (get total-achievements current-achievements) u1),
                    last-achievement-at: stacks-block-height
                })
            )
            
            (var-set total-achievements-earned (+ (var-get total-achievements-earned) u1))
            (ok achievement-type)
        )
    )
)

;; Calculate progress to next level
(define-private (calculate-next-level-progress (donations uint) (amount uint) (current-level uint))
    (if (is-eq current-level LEVEL-PLATINUM)
        u100 ;; Already at max level
        (let (
            (next-level (+ current-level u1))
            (next-donation-threshold 
                (if (is-eq next-level LEVEL-SILVER) SILVER-THRESHOLD
                    (if (is-eq next-level LEVEL-GOLD) GOLD-THRESHOLD
                        (if (is-eq next-level LEVEL-PLATINUM) PLATINUM-THRESHOLD
                            u0
                        )
                    )
                )
            )
            (next-amount-threshold
                (if (is-eq next-level LEVEL-SILVER) SILVER-AMOUNT-THRESHOLD
                    (if (is-eq next-level LEVEL-GOLD) GOLD-AMOUNT-THRESHOLD
                        (if (is-eq next-level LEVEL-PLATINUM) PLATINUM-AMOUNT-THRESHOLD
                            u0
                        )
                    )
                )
            )
        )
            (let (
                (donation-progress (if (> next-donation-threshold u0) 
                                    (min u100 (/ (* donations u100) next-donation-threshold))
                                    u0))
                (amount-progress (if (> next-amount-threshold u0)
                                  (min u100 (/ (* amount u100) next-amount-threshold))
                                  u0))
            )
                (max donation-progress amount-progress)
            )
        )
    )
)

;; Add donor to referral system
(define-public (add-referral (donor principal) (referred-by principal))
    (let (
        (referrer-data (default-to {total-referrals: u0, successful-referrals: u0, 
                                   referral-rewards: u0, referred-by: none}
                                   (map-get? donor-referrals referred-by)))
        (donor-data (default-to {total-referrals: u0, successful-referrals: u0, 
                                referral-rewards: u0, referred-by: none}
                               (map-get? donor-referrals donor)))
    )
        (asserts! (is-none (get referred-by donor-data)) ERR-ALREADY-CLAIMED)
        (asserts! (not (is-eq donor referred-by)) ERR-UNAUTHORIZED)
        
        ;; Update referrer stats
        (map-set donor-referrals referred-by 
            (merge referrer-data {
                total-referrals: (+ (get total-referrals referrer-data) u1)
            })
        )
        
        ;; Set referred-by for new donor
        (map-set donor-referrals donor 
            (merge donor-data {
                referred-by: (some referred-by)
            })
        )
        
        (ok true)
    )
)

;; Get donor level and progress
(define-read-only (get-donor-level (donor principal))
    (map-get? donor-levels donor)
)

;; Get donor achievements
(define-read-only (get-donor-achievements (donor principal))
    (map-get? donor-achievements donor)
)

;; Get donor impact data
(define-read-only (get-donor-impact (donor principal))
    (map-get? donor-impact donor)
)

;; Get donor streak information
(define-read-only (get-donor-streak (donor principal))
    (map-get? donor-streaks donor)
)

;; Get donor referral information
(define-read-only (get-donor-referrals (donor principal))
    (map-get? donor-referrals donor)
)

;; Get platform reward statistics
(define-read-only (get-reward-stats)
    {
        total-tokens-distributed: (var-get total-reward-tokens-distributed),
        total-achievements-earned: (var-get total-achievements-earned),
        total-active-donors: (var-get total-active-donors)
    }
)

;; Check if donor is eligible for specific achievement
(define-read-only (is-eligible-for-achievement (donor principal) (achievement-type uint))
    (check-achievement-criteria achievement-type donor)
)

;; title: reward-system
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

