;; title: PromptX - On-Chain Prompt Marketplace
;; version: 1.0.0
;; summary: Trade verified AI prompts on-chain with quality ratings and escrow
;; description: A decentralized marketplace for buying, selling, and rating AI prompts
;;              with built-in verification, escrow, and reputation system

;; ============================================================================
;; CONSTANTS
;; ============================================================================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u1001))
(define-constant ERR-PROMPT-NOT-FOUND (err u1002))
(define-constant ERR-INSUFFICIENT-BALANCE (err u1003))
(define-constant ERR-INVALID-PRICE (err u1004))
(define-constant ERR-PROMPT-NOT-FOR-SALE (err u1005))
(define-constant ERR-CANNOT-BUY-OWN-PROMPT (err u1006))
(define-constant ERR-ALREADY-RATED (err u1007))
(define-constant ERR-INVALID-RATING (err u1008))
(define-constant ERR-ESCROW-NOT-FOUND (err u1009))
(define-constant ERR-ESCROW-ALREADY-RELEASED (err u1010))
(define-constant ERR-INVALID-CATEGORY (err u1011))
(define-constant ERR-PROMPT-ALREADY-VERIFIED (err u1012))
(define-constant ERR-VERIFICATION-FAILED (err u1013))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u1014))

;; System constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant PLATFORM-FEE-RATE u250) ;; 2.5% (250/10000)
(define-constant MIN-PRICE u1000000) ;; 1 STX minimum
(define-constant MAX-PRICE u1000000000000) ;; 1M STX maximum
(define-constant VERIFICATION-THRESHOLD u5) ;; Minimum ratings for verification
(define-constant MIN-REPUTATION-TO-SELL u100) ;; Minimum reputation to sell

;; Prompt categories
(define-constant CATEGORY-WRITING u1)
(define-constant CATEGORY-CODING u2)
(define-constant CATEGORY-CREATIVE u3)
(define-constant CATEGORY-BUSINESS u4)
(define-constant CATEGORY-RESEARCH u5)
(define-constant CATEGORY-EDUCATIONAL u6)
(define-constant CATEGORY-OTHER u7)

;; ============================================================================
;; DATA VARIABLES
;; ============================================================================

;; Global state
(define-data-var next-prompt-id uint u1)
(define-data-var next-escrow-id uint u1)
(define-data-var total-prompts uint u0)
(define-data-var total-sales uint u0)
(define-data-var total-volume uint u0)
(define-data-var platform-treasury uint u0)

;; ============================================================================
;; DATA MAPS
;; ============================================================================

;; Prompt data structure
(define-map prompts
  uint ;; prompt-id
  {
    creator: principal,
    title: (string-ascii 100),
    description: (string-ascii 500),
    category: uint,
    price: uint,
    content-hash: (buff 32), ;; IPFS hash or encrypted content
    preview: (string-ascii 200),
    tags: (list 10 (string-ascii 20)),
    created-at: uint,
    updated-at: uint,
    for-sale: bool,
    verified: bool,
    total-ratings: uint,
    sum-ratings: uint,
    sales-count: uint,
    revenue: uint
  }
)

;; User profiles and reputation
(define-map user-profiles
  principal
  {
    username: (string-ascii 50),
    reputation-score: uint,
    total-sales: uint,
    total-purchases: uint,
    prompts-created: uint,
    ratings-given: uint,
    earnings: uint,
    joined-at: uint,
    verified-seller: bool
  }
)

;; Ownership tracking
(define-map prompt-ownership
  { prompt-id: uint, owner: principal }
  { purchased-at: uint, access-count: uint }
)

;; Ratings and reviews
(define-map ratings
  { prompt-id: uint, rater: principal }
  {
    rating: uint, ;; 1-5 stars
    review: (string-ascii 300),
    created-at: uint
  }
)

;; Escrow system for secure transactions
(define-map escrows
  uint ;; escrow-id
  {
    buyer: principal,
    seller: principal,
    prompt-id: uint,
    amount: uint,
    created-at: uint,
    released: bool,
    disputed: bool
  }
)

;; Category statistics
(define-map category-stats
  uint ;; category-id
  {
    total-prompts: uint,
    total-sales: uint,
    average-price: uint,
    top-rated-prompt: uint
  }
)

;; User collections (favorites, bookmarks)
(define-map user-collections
  { user: principal, prompt-id: uint }
  { added-at: uint, collection-type: (string-ascii 20) }
)

;; ============================================================================
;; PRIVATE HELPER FUNCTIONS
;; ============================================================================

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount PLATFORM-FEE-RATE) u10000)
)

;; Calculate seller earnings after fee
(define-private (calculate-seller-earnings (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Validate prompt category
(define-private (is-valid-category (category uint))
  (and 
    (>= category u1)
    (<= category u7)
  )
)

;; Check if user owns a prompt
(define-private (owns-prompt (prompt-id uint) (user principal))
  (is-some (map-get? prompt-ownership { prompt-id: prompt-id, owner: user }))
)

;; Update user reputation
(define-private (update-user-reputation (user principal) (points uint))
  (begin
    (let (
      (current-profile (default-to 
        { username: "", reputation-score: u0, total-sales: u0, total-purchases: u0,
          prompts-created: u0, ratings-given: u0, earnings: u0, joined-at: burn-block-height,
          verified-seller: false }
        (map-get? user-profiles user)
      ))
    )
      (map-set user-profiles user
        (merge current-profile { reputation-score: (+ (get reputation-score current-profile) points) })
      )
    )
    true
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - PROMPT MANAGEMENT
;; ============================================================================

;; Create a new prompt
(define-public (create-prompt 
  (title (string-ascii 100))
  (description (string-ascii 500))
  (category uint)
  (price uint)
  (content-hash (buff 32))
  (preview (string-ascii 200))
  (tags (list 10 (string-ascii 20)))
)
  (let (
    (prompt-id (var-get next-prompt-id))
    (creator tx-sender)
  )
    ;; Validate inputs
    (asserts! (is-valid-category category) ERR-INVALID-CATEGORY)
    (asserts! (and (>= price MIN-PRICE) (<= price MAX-PRICE)) ERR-INVALID-PRICE)
    
    ;; Check minimum reputation for selling
    (let (
      (user-profile (default-to 
        { username: "", reputation-score: u0, total-sales: u0, total-purchases: u0,
          prompts-created: u0, ratings-given: u0, earnings: u0, joined-at: burn-block-height,
          verified-seller: false }
        (map-get? user-profiles creator)
      ))
    )
      (asserts! (>= (get reputation-score user-profile) MIN-REPUTATION-TO-SELL) ERR-INSUFFICIENT-REPUTATION)
      
      ;; Create the prompt
      (map-set prompts prompt-id {
        creator: creator,
        title: title,
        description: description,
        category: category,
        price: price,
        content-hash: content-hash,
        preview: preview,
        tags: tags,
        created-at: burn-block-height,
        updated-at: burn-block-height,
        for-sale: true,
        verified: false,
        total-ratings: u0,
        sum-ratings: u0,
        sales-count: u0,
        revenue: u0
      })
      
      ;; Update counters
      (var-set next-prompt-id (+ prompt-id u1))
      (var-set total-prompts (+ (var-get total-prompts) u1))
      
      ;; Update user profile
      (map-set user-profiles creator
        (merge user-profile { prompts-created: (+ (get prompts-created user-profile) u1) })
      )
      
      ;; Update category stats
      (let (
        (current-stats (default-to 
          { total-prompts: u0, total-sales: u0, average-price: u0, top-rated-prompt: u0 }
          (map-get? category-stats category)
        ))
      )
        (map-set category-stats category
          (merge current-stats { total-prompts: (+ (get total-prompts current-stats) u1) })
        )
      )
      
      (ok prompt-id)
    )
  )
)

;; Update prompt details (only by creator)
(define-public (update-prompt
  (prompt-id uint)
  (title (string-ascii 100))
  (description (string-ascii 500))
  (price uint)
  (for-sale bool)
)
  (let (
    (prompt-data (unwrap! (map-get? prompts prompt-id) ERR-PROMPT-NOT-FOUND))
  )
    ;; Only creator can update
    (asserts! (is-eq tx-sender (get creator prompt-data)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= price MIN-PRICE) (<= price MAX-PRICE)) ERR-INVALID-PRICE)
    
    (map-set prompts prompt-id
      (merge prompt-data {
        title: title,
        description: description,
        price: price,
        for-sale: for-sale,
        updated-at: burn-block-height
      })
    )
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - MARKETPLACE TRANSACTIONS
;; ============================================================================

;; Purchase a prompt with escrow
(define-public (purchase-prompt (prompt-id uint))
  (let (
    (prompt-data (unwrap! (map-get? prompts prompt-id) ERR-PROMPT-NOT-FOUND))
    (buyer tx-sender)
    (seller (get creator prompt-data))
    (price (get price prompt-data))
    (escrow-id (var-get next-escrow-id))
  )
    ;; Validation checks
    (asserts! (get for-sale prompt-data) ERR-PROMPT-NOT-FOR-SALE)
    (asserts! (not (is-eq buyer seller)) ERR-CANNOT-BUY-OWN-PROMPT)
    (asserts! (not (owns-prompt prompt-id buyer)) ERR-NOT-AUTHORIZED)
    
    ;; Transfer payment to escrow (contract)
    (try! (stx-transfer? price buyer (as-contract tx-sender)))
    
    ;; Create escrow record
    (map-set escrows escrow-id {
      buyer: buyer,
      seller: seller,
      prompt-id: prompt-id,
      amount: price,
      created-at: burn-block-height,
      released: false,
      disputed: false
    })
    
    ;; Grant ownership to buyer
    (map-set prompt-ownership 
      { prompt-id: prompt-id, owner: buyer }
      { purchased-at: burn-block-height, access-count: u0 }
    )
    
    ;; Update counters
    (var-set next-escrow-id (+ escrow-id u1))
    (var-set total-sales (+ (var-get total-sales) u1))
    (var-set total-volume (+ (var-get total-volume) price))
    
    ;; Update prompt stats
    (map-set prompts prompt-id
      (merge prompt-data {
        sales-count: (+ (get sales-count prompt-data) u1),
        revenue: (+ (get revenue prompt-data) price)
      })
    )
    
    ;; Release payment automatically (simplified - in production might have dispute period)
    (try! (release-escrow escrow-id))
    
    (ok escrow-id)
  )
)

;; Release escrow payment to seller
(define-public (release-escrow (escrow-id uint))
  (let (
    (escrow-data (unwrap! (map-get? escrows escrow-id) ERR-ESCROW-NOT-FOUND))
    (seller (get seller escrow-data))
    (amount (get amount escrow-data))
    (platform-fee (calculate-platform-fee amount))
    (seller-earnings (calculate-seller-earnings amount))
  )
    ;; Check if already released
    (asserts! (not (get released escrow-data)) ERR-ESCROW-ALREADY-RELEASED)
    
    ;; Transfer earnings to seller
    (try! (as-contract (stx-transfer? seller-earnings tx-sender seller)))
    
    ;; Transfer fee to platform treasury
    (var-set platform-treasury (+ (var-get platform-treasury) platform-fee))
    
    ;; Mark escrow as released
    (map-set escrows escrow-id (merge escrow-data { released: true }))
    
    ;; Update user profiles
    (let (
      (seller-profile (default-to 
        { username: "", reputation-score: u0, total-sales: u0, total-purchases: u0,
          prompts-created: u0, ratings-given: u0, earnings: u0, joined-at: burn-block-height,
          verified-seller: false }
        (map-get? user-profiles seller)
      ))
      (buyer-profile (default-to 
        { username: "", reputation-score: u0, total-sales: u0, total-purchases: u0,
          prompts-created: u0, ratings-given: u0, earnings: u0, joined-at: burn-block-height,
          verified-seller: false }
        (map-get? user-profiles (get buyer escrow-data))
      ))
    )
      (map-set user-profiles seller
        (merge seller-profile {
          total-sales: (+ (get total-sales seller-profile) u1),
          earnings: (+ (get earnings seller-profile) seller-earnings)
        })
      )
      (map-set user-profiles (get buyer escrow-data)
        (merge buyer-profile {
          total-purchases: (+ (get total-purchases buyer-profile) u1)
        })
      )
    )
    
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - RATING SYSTEM
;; ============================================================================

;; Rate a prompt (1-5 stars)
(define-public (rate-prompt 
  (prompt-id uint)
  (rating uint)
  (review (string-ascii 300))
)
  (let (
    (prompt-data (unwrap! (map-get? prompts prompt-id) ERR-PROMPT-NOT-FOUND))
    (rater tx-sender)
  )
    ;; Validate rating
    (asserts! (and (>= rating u1) (<= rating u5)) ERR-INVALID-RATING)
    
    ;; Check if user owns this prompt (can only rate owned prompts)
    (asserts! (owns-prompt prompt-id rater) ERR-NOT-AUTHORIZED)
    
    ;; Check if already rated
    (asserts! (is-none (map-get? ratings { prompt-id: prompt-id, rater: rater })) ERR-ALREADY-RATED)
    
    ;; Add rating
    (map-set ratings { prompt-id: prompt-id, rater: rater } {
      rating: rating,
      review: review,
      created-at: burn-block-height
    })
    
    ;; Update prompt statistics
    (let (
      (new-total-ratings (+ (get total-ratings prompt-data) u1))
      (new-sum-ratings (+ (get sum-ratings prompt-data) rating))
      (should-verify (>= new-total-ratings VERIFICATION-THRESHOLD))
    )
      (map-set prompts prompt-id
        (merge prompt-data {
          total-ratings: new-total-ratings,
          sum-ratings: new-sum-ratings,
          verified: (or (get verified prompt-data) should-verify)
        })
      )
    )
    
    ;; Update user reputation
    (update-user-reputation rater u10) ;; 10 points for rating
    (update-user-reputation (get creator prompt-data) u5) ;; 5 points for getting rated
    
    ;; Update rater profile
    (let (
      (rater-profile (default-to 
        { username: "", reputation-score: u0, total-sales: u0, total-purchases: u0,
          prompts-created: u0, ratings-given: u0, earnings: u0, joined-at: burn-block-height,
          verified-seller: false }
        (map-get? user-profiles rater)
      ))
    )
      (map-set user-profiles rater
        (merge rater-profile { ratings-given: (+ (get ratings-given rater-profile) u1) })
      )
    )
    
    (ok true)
  )
)

;; ============================================================================
;; PUBLIC FUNCTIONS - USER PROFILE MANAGEMENT
;; ============================================================================

;; Create or update user profile
(define-public (update-profile (username (string-ascii 50)))
  (let (
    (current-profile (default-to 
      { username: "", reputation-score: u100, total-sales: u0, total-purchases: u0,
        prompts-created: u0, ratings-given: u0, earnings: u0, joined-at: burn-block-height,
        verified-seller: false }
      (map-get? user-profiles tx-sender)
    ))
  )
    (map-set user-profiles tx-sender
      (merge current-profile { username: username })
    )
    (ok true)
  )
)

;; Add prompt to user collection (favorites/bookmarks)
(define-public (add-to-collection 
  (prompt-id uint)
  (collection-type (string-ascii 20))
)
  (let (
    (prompt-data (unwrap! (map-get? prompts prompt-id) ERR-PROMPT-NOT-FOUND))
  )
    (map-set user-collections 
      { user: tx-sender, prompt-id: prompt-id }
      { added-at: burn-block-height, collection-type: collection-type }
    )
    (ok true)
  )
)

;; ============================================================================
;; READ-ONLY FUNCTIONS - DATA QUERIES
;; ============================================================================

;; Get prompt details
(define-read-only (get-prompt (prompt-id uint))
  (map-get? prompts prompt-id)
)

;; Get user profile
(define-read-only (get-user-profile (user principal))
  (map-get? user-profiles user)
)

;; Get prompt rating by user
(define-read-only (get-rating (prompt-id uint) (rater principal))
  (map-get? ratings { prompt-id: prompt-id, rater: rater })
)

;; Get escrow details
(define-read-only (get-escrow (escrow-id uint))
  (map-get? escrows escrow-id)
)

;; Check if user owns a prompt (public version)
(define-read-only (check-ownership (prompt-id uint) (user principal))
  (is-some (map-get? prompt-ownership { prompt-id: prompt-id, owner: user }))
)

;; Get ownership details
(define-read-only (get-ownership (prompt-id uint) (owner principal))
  (map-get? prompt-ownership { prompt-id: prompt-id, owner: owner })
)

;; Get category statistics
(define-read-only (get-category-stats (category uint))
  (map-get? category-stats category)
)

;; Get marketplace statistics
(define-read-only (get-marketplace-stats)
  {
    total-prompts: (var-get total-prompts),
    total-sales: (var-get total-sales),
    total-volume: (var-get total-volume),
    next-prompt-id: (var-get next-prompt-id),
    platform-treasury: (var-get platform-treasury)
  }
)

;; Calculate average rating for a prompt
(define-read-only (get-average-rating (prompt-id uint))
  (match (map-get? prompts prompt-id)
    prompt-data
      (if (> (get total-ratings prompt-data) u0)
        (ok (/ (get sum-ratings prompt-data) (get total-ratings prompt-data)))
        (ok u0)
      )
    ERR-PROMPT-NOT-FOUND
  )
)

;; Get user collection status for a prompt
(define-read-only (get-collection-status (user principal) (prompt-id uint))
  (map-get? user-collections { user: user, prompt-id: prompt-id })
)

;; Check if prompt is verified
(define-read-only (is-prompt-verified (prompt-id uint))
  (match (map-get? prompts prompt-id)
    prompt-data (ok (get verified prompt-data))
    ERR-PROMPT-NOT-FOUND
  )
)

;; Get platform fee for an amount
(define-read-only (get-platform-fee (amount uint))
  (calculate-platform-fee amount)
)

;; Get seller earnings after fee
(define-read-only (get-seller-earnings (amount uint))
  (calculate-seller-earnings amount)
)

