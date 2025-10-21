;; EduChain - Blockchain Textbook Licensing System
;; Prevents textbook piracy through immutable digital licenses

;; Constants for error handling
(define-constant ERR-UNAUTHORIZED (err u100))
(define-constant ERR-TEXTBOOK-NOT-FOUND (err u101))
(define-constant ERR-LICENSE-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-TEXTBOOK-INACTIVE (err u104))
(define-constant ERR-INVALID-PRICE (err u105))
(define-constant ERR-INVALID-ROYALTY (err u106))
(define-constant ERR-LICENSE-EXPIRED (err u107))
(define-constant ERR-ALREADY-LICENSED (err u108))
(define-constant ERR-INVALID-ACCESS-LEVEL (err u109))
(define-constant ERR-TRANSFER-RESTRICTED (err u110))

;; Constants for system configuration
(define-constant PLATFORM-FEE-RATE u250) ;; 2.5% platform fee
(define-constant MAX-ROYALTY-RATE u5000) ;; 50% maximum royalty rate
(define-constant MIN-PRICE u1000) ;; Minimum price in microSTX
(define-constant ACCESS-LEVEL-VIEW u1)
(define-constant ACCESS-LEVEL-PRINT u2)
(define-constant ACCESS-LEVEL-DOWNLOAD u3)
(define-constant SECONDS-PER-DAY u86400)
(define-constant CONTRACT-OWNER tx-sender)

;; Data variables
(define-data-var next-textbook-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var platform-treasury principal CONTRACT-OWNER)
(define-data-var total-platform-revenue uint u0)

;; Textbook registry data structure
(define-map textbooks
  uint ;; textbook-id
  {
    title: (string-ascii 100),
    author: principal,
    publisher: principal,
    isbn: (string-ascii 20),
    price: uint,
    royalty-rate: uint, ;; Basis points (100 = 1%)
    publication-date: uint,
    is-active: bool,
    total-sales: uint,
    total-revenue: uint
  }
)

;; License records
(define-map licenses
  uint ;; license-id
  {
    textbook-id: uint,
    owner: principal,
    purchase-date: uint,
    expiry-date: (optional uint),
    access-level: uint,
    is-transferable: bool,
    purchase-price: uint
  }
)

;; User license ownership mapping
(define-map user-textbook-licenses
  { user: principal, textbook-id: uint }
  uint ;; license-id
)

;; Publisher statistics
(define-map publisher-stats
  principal
  {
    total-textbooks: uint,
    total-sales: uint,
    total-revenue: uint,
    active-textbooks: uint
  }
)

;; Author royalty tracking
(define-map author-royalties
  principal
  {
    total-earned: uint,
    total-textbooks: uint,
    pending-withdrawal: uint
  }
)

;; Bulk license discounts
(define-map bulk-discounts
  uint ;; textbook-id
  {
    min-quantity: uint,
    discount-rate: uint ;; Basis points
  }
)

;; Public function: Register a new textbook
(define-public (register-textbook
  (title (string-ascii 100))
  (isbn (string-ascii 20))
  (price uint)
  (royalty-rate uint)
  (author principal)
)
  (let
    (
      (textbook-id (var-get next-textbook-id))
      (publisher tx-sender)
    )
    (asserts! (>= price MIN-PRICE) ERR-INVALID-PRICE)
    (asserts! (<= royalty-rate MAX-ROYALTY-RATE) ERR-INVALID-ROYALTY)
    
    (begin
      ;; Create textbook record
      (map-set textbooks textbook-id
        {
          title: title,
          author: author,
          publisher: publisher,
          isbn: isbn,
          price: price,
          royalty-rate: royalty-rate,
          publication-date: stacks-block-height,
          is-active: true,
          total-sales: u0,
          total-revenue: u0
        }
      )
      
      ;; Update publisher stats
      (update-publisher-stats publisher textbook-id true)
      
      ;; Update author stats
      (update-author-stats author)
      
      ;; Increment textbook ID
      (var-set next-textbook-id (+ textbook-id u1))
      
      (ok textbook-id)
    )
  )
)

;; Public function: Purchase a textbook license
(define-public (purchase-license
  (textbook-id uint)
  (access-level uint)
  (duration-days (optional uint))
)
  (let
    (
      (textbook-info (unwrap! (map-get? textbooks textbook-id) ERR-TEXTBOOK-NOT-FOUND))
      (buyer tx-sender)
      (license-id (var-get next-license-id))
      (price (get price textbook-info))
      (expiry-date (match duration-days
        days (some (+ stacks-block-height (* days SECONDS-PER-DAY)))
        none
      ))
    )
    ;; Validate inputs
    (asserts! (get is-active textbook-info) ERR-TEXTBOOK-INACTIVE)
    (asserts! (<= access-level ACCESS-LEVEL-DOWNLOAD) ERR-INVALID-ACCESS-LEVEL)
    (asserts! (is-none (map-get? user-textbook-licenses { user: buyer, textbook-id: textbook-id })) ERR-ALREADY-LICENSED)
    
    ;; Process payment
    (try! (process-payment buyer textbook-id price))
    
    (begin
      ;; Create license record
      (map-set licenses license-id
        {
          textbook-id: textbook-id,
          owner: buyer,
          purchase-date: stacks-block-height,
          expiry-date: expiry-date,
          access-level: access-level,
          is-transferable: true,
          purchase-price: price
        }
      )
      
      ;; Map user to license
      (map-set user-textbook-licenses
        { user: buyer, textbook-id: textbook-id }
        license-id
      )
      
      ;; Update textbook sales stats
      (update-textbook-sales textbook-id price)
      
      ;; Increment license ID
      (var-set next-license-id (+ license-id u1))
      
      (ok license-id)
    )
  )
)

;; Public function: Verify access to textbook content
(define-public (verify-access (user principal) (textbook-id uint))
  (let
    (
      (license-id-opt (map-get? user-textbook-licenses { user: user, textbook-id: textbook-id }))
    )
    (match license-id-opt
      license-id
      (let
        (
          (license-info (unwrap! (map-get? licenses license-id) ERR-LICENSE-NOT-FOUND))
        )
        ;; Check if license is still valid
        (match (get expiry-date license-info)
          expiry (asserts! (< stacks-block-height expiry) ERR-LICENSE-EXPIRED)
          true
        )
        (ok (get access-level license-info))
      )
      ERR-LICENSE-NOT-FOUND
    )
  )
)

;; Public function: Transfer license to another user
(define-public (transfer-license (textbook-id uint) (new-owner principal))
  (let
    (
      (current-owner tx-sender)
      (license-id-opt (map-get? user-textbook-licenses { user: current-owner, textbook-id: textbook-id }))
    )
    (match license-id-opt
      license-id
      (let
        (
          (license-info (unwrap! (map-get? licenses license-id) ERR-LICENSE-NOT-FOUND))
        )
        (asserts! (get is-transferable license-info) ERR-TRANSFER-RESTRICTED)
        
        ;; Remove old mapping
        (map-delete user-textbook-licenses { user: current-owner, textbook-id: textbook-id })
        
        ;; Create new mapping
        (map-set user-textbook-licenses
          { user: new-owner, textbook-id: textbook-id }
          license-id
        )
        
        ;; Update license owner
        (map-set licenses license-id
          (merge license-info { owner: new-owner })
        )
        
        (ok license-id)
      )
      ERR-LICENSE-NOT-FOUND
    )
  )
)

;; Public function: Update textbook information (publisher only)
(define-public (update-textbook
  (textbook-id uint)
  (new-price (optional uint))
  (new-active-status (optional bool))
)
  (let
    (
      (textbook-info (unwrap! (map-get? textbooks textbook-id) ERR-TEXTBOOK-NOT-FOUND))
    )
    (asserts! (is-eq tx-sender (get publisher textbook-info)) ERR-UNAUTHORIZED)
    
    ;; Update price if provided
    (let
      (
        (updated-info (match new-price
          price (begin
            (asserts! (>= price MIN-PRICE) ERR-INVALID-PRICE)
            (merge textbook-info { price: price })
          )
          textbook-info
        ))
      )
      ;; Update active status if provided
      (let
        (
          (final-info (match new-active-status
            status (merge updated-info { is-active: status })
            updated-info
          ))
        )
        (map-set textbooks textbook-id final-info)
        (ok true)
      )
    )
  )
)

;; Private function: Process payment for license purchase
(define-private (process-payment (buyer principal) (textbook-id uint) (total-price uint))
  (let
    (
      (textbook-info (unwrap! (map-get? textbooks textbook-id) ERR-TEXTBOOK-NOT-FOUND))
      (author (get author textbook-info))
      (publisher (get publisher textbook-info))
      (royalty-rate (get royalty-rate textbook-info))
      (platform-treasury-addr (var-get platform-treasury))
      
      ;; Calculate payment distribution
      (platform-fee (/ (* total-price PLATFORM-FEE-RATE) u10000))
      (author-royalty (/ (* total-price royalty-rate) u10000))
      (publisher-amount (- total-price platform-fee author-royalty))
    )
    
    (begin
      ;; Transfer platform fee
      (try! (stx-transfer? platform-fee buyer platform-treasury-addr))
      
      ;; Transfer author royalty
      (try! (stx-transfer? author-royalty buyer author))
      
      ;; Transfer publisher amount
      (try! (stx-transfer? publisher-amount buyer publisher))
      
      ;; Update platform revenue
      (var-set total-platform-revenue (+ (var-get total-platform-revenue) platform-fee))
      
      ;; Update author royalty tracking
      (update-author-royalty-stats author author-royalty)
      
      (ok true)
    )
  )
)

;; Private function: Update textbook sales statistics
(define-private (update-textbook-sales (textbook-id uint) (sale-amount uint))
  (match (map-get? textbooks textbook-id)
    textbook-info
    (map-set textbooks textbook-id
      (merge textbook-info
        {
          total-sales: (+ (get total-sales textbook-info) u1),
          total-revenue: (+ (get total-revenue textbook-info) sale-amount)
        }
      )
    )
    false
  )
)

;; Private function: Update publisher statistics
(define-private (update-publisher-stats (publisher principal) (textbook-id uint) (is-new bool))
  (let
    (
      (current-stats (default-to
        { total-textbooks: u0, total-sales: u0, total-revenue: u0, active-textbooks: u0 }
        (map-get? publisher-stats publisher)
      ))
    )
    (if is-new
      (map-set publisher-stats publisher
        (merge current-stats
          {
            total-textbooks: (+ (get total-textbooks current-stats) u1),
            active-textbooks: (+ (get active-textbooks current-stats) u1)
          }
        )
      )
      (map-set publisher-stats publisher
        (merge current-stats
          {
            total-sales: (+ (get total-sales current-stats) u1)
          }
        )
      )
    )
  )
)

;; Private function: Update author statistics
(define-private (update-author-stats (author principal))
  (let
    (
      (current-stats (default-to
        { total-earned: u0, total-textbooks: u0, pending-withdrawal: u0 }
        (map-get? author-royalties author)
      ))
    )
    (map-set author-royalties author
      (merge current-stats
        {
          total-textbooks: (+ (get total-textbooks current-stats) u1)
        }
      )
    )
  )
)

;; Private function: Update author royalty earnings
(define-private (update-author-royalty-stats (author principal) (royalty-amount uint))
  (let
    (
      (current-stats (default-to
        { total-earned: u0, total-textbooks: u0, pending-withdrawal: u0 }
        (map-get? author-royalties author)
      ))
    )
    (map-set author-royalties author
      (merge current-stats
        {
          total-earned: (+ (get total-earned current-stats) royalty-amount)
        }
      )
    )
  )
)

;; Read-only function: Get textbook information
(define-read-only (get-textbook (textbook-id uint))
  (map-get? textbooks textbook-id)
)

;; Read-only function: Get license information
(define-read-only (get-license (license-id uint))
  (map-get? licenses license-id)
)

;; Read-only function: Check if user owns license for textbook
(define-read-only (check-ownership (user principal) (textbook-id uint))
  (is-some (map-get? user-textbook-licenses { user: user, textbook-id: textbook-id }))
)

;; Read-only function: Get user's license for specific textbook
(define-read-only (get-user-license (user principal) (textbook-id uint))
  (match (map-get? user-textbook-licenses { user: user, textbook-id: textbook-id })
    license-id (map-get? licenses license-id)
    none
  )
)

;; Read-only function: Get publisher statistics
(define-read-only (get-publisher-stats (publisher principal))
  (map-get? publisher-stats publisher)
)

;; Read-only function: Get author royalty information
(define-read-only (get-author-royalties (author principal))
  (map-get? author-royalties author)
)

;; Read-only function: Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-revenue: (var-get total-platform-revenue),
    next-textbook-id: (var-get next-textbook-id),
    next-license-id: (var-get next-license-id),
    platform-treasury: (var-get platform-treasury)
  }
)

;; Read-only function: Get textbook active status
(define-read-only (is-textbook-active (textbook-id uint))
  (match (map-get? textbooks textbook-id)
    textbook-info (get is-active textbook-info)
    false
  )
)

;; Read-only function: Calculate license price with potential bulk discount
(define-read-only (calculate-license-price (textbook-id uint) (quantity uint))
  (let
    (
      (textbook-info (unwrap! (map-get? textbooks textbook-id) ERR-TEXTBOOK-NOT-FOUND))
      (base-price (get price textbook-info))
      (bulk-discount-info (map-get? bulk-discounts textbook-id))
    )
    (match bulk-discount-info
      discount-info
      (if (>= quantity (get min-quantity discount-info))
        (let
          (
            (discount-rate (get discount-rate discount-info))
            (discount-amount (/ (* base-price discount-rate) u10000))
            (discounted-price (- base-price discount-amount))
          )
          (ok (* discounted-price quantity))
        )
        (ok (* base-price quantity))
      )
      (ok (* base-price quantity))
    )
  )
)

;; title: textbook-licensing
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

