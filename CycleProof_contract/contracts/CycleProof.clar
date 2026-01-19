;; title: CycleProof
;; version: 1.0.0
;; summary: Recycled plastic material tracking token
;; description: Mints tokens representing recycled plastic materials, providing on-chain tracking for circular economy metrics.

;; traits
;;

;; token definitions
(define-fungible-token cycle-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INVALID-AMOUNT (err u101))
(define-constant ERR-MATERIAL-NOT-FOUND (err u102))
(define-constant ERR-ALREADY-VERIFIED (err u103))
(define-constant ERR-NOT-VERIFIED (err u104))
(define-constant ERR-INVALID-MATERIAL-TYPE (err u105))

;; Material types: 1=PET, 2=HDPE, 3=PVC, 4=LDPE, 5=PP, 6=PS, 7=Other
(define-constant MATERIAL-TYPE-MIN u1)
(define-constant MATERIAL-TYPE-MAX u7)

;; data vars
(define-data-var total-recycled-weight uint u0)
(define-data-var total-materials-registered uint u0)
(define-data-var authorized-verifiers (list 10 principal) (list))

;; data maps
;; Tracks individual recycled material batches
(define-map recycled-materials
    { material-id: uint }
    {
        owner: principal,
        material-type: uint,
        weight-kg: uint,
        origin-location: (string-ascii 64),
        timestamp: uint,
        verified: bool,
        verifier: (optional principal),
        tokens-minted: uint
    }
)

;; Tracks total recycled weight per user
(define-map user-recycling-stats
    { user: principal }
    {
        total-weight: uint,
        total-batches: uint,
        total-tokens-earned: uint
    }
)

;; Tracks recycling metrics by material type
(define-map material-type-stats
    { material-type: uint }
    {
        total-weight: uint,
        total-batches: uint
    }
)

;; public functions

;; Register a new recycled material batch
(define-public (register-material
    (material-type uint)
    (weight-kg uint)
    (origin-location (string-ascii 64)))
    (let
        (
            (material-id (+ (var-get total-materials-registered) u1))
        )
        ;; Validate inputs
        (asserts! (and (>= material-type MATERIAL-TYPE-MIN) (<= material-type MATERIAL-TYPE-MAX)) ERR-INVALID-MATERIAL-TYPE)
        (asserts! (> weight-kg u0) ERR-INVALID-AMOUNT)

        ;; Store the material record
        (map-set recycled-materials
            { material-id: material-id }
            {
                owner: tx-sender,
                material-type: material-type,
                weight-kg: weight-kg,
                origin-location: origin-location,
                timestamp: stacks-block-height,
                verified: false,
                verifier: none,
                tokens-minted: u0
            }
        )

        ;; Update counters
        (var-set total-materials-registered material-id)

        (ok material-id)
    )
)

;; Verify a material batch and mint tokens (only authorized verifiers)
(define-public (verify-and-mint (material-id uint))
    (let
        (
            (material (unwrap! (map-get? recycled-materials { material-id: material-id }) ERR-MATERIAL-NOT-FOUND))
            (weight (get weight-kg material))
            (material-type (get material-type material))
            (owner (get owner material))
            ;; Token calculation: 10 tokens per kg of recycled material
            (tokens-to-mint (* weight u10))
        )
        ;; Check authorization
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER) (is-authorized-verifier tx-sender)) ERR-NOT-AUTHORIZED)
        ;; Check not already verified
        (asserts! (not (get verified material)) ERR-ALREADY-VERIFIED)

        ;; Mint tokens to the material owner
        (try! (ft-mint? cycle-token tokens-to-mint owner))

        ;; Update material record
        (map-set recycled-materials
            { material-id: material-id }
            (merge material {
                verified: true,
                verifier: (some tx-sender),
                tokens-minted: tokens-to-mint
            })
        )

        ;; Update user stats
        (update-user-stats owner weight tokens-to-mint)

        ;; Update material type stats
        (update-material-type-stats material-type weight)

        ;; Update global stats
        (var-set total-recycled-weight (+ (var-get total-recycled-weight) weight))

        (ok tokens-to-mint)
    )
)

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? cycle-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)
    )
)

;; Add an authorized verifier (only contract owner)
(define-public (add-verifier (verifier principal))
    (let
        (
            (current-verifiers (var-get authorized-verifiers))
        )
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set authorized-verifiers (unwrap! (as-max-len? (append current-verifiers verifier) u10) ERR-NOT-AUTHORIZED))
        (ok true)
    )
)

;; Remove an authorized verifier (only contract owner)
(define-public (remove-verifier (verifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (var-set authorized-verifiers (filter is-not-verifier (var-get authorized-verifiers)))
        (ok true)
    )
)

;; Burn tokens (for redemption purposes)
(define-public (burn (amount uint))
    (begin
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (ft-burn? cycle-token amount tx-sender)
    )
)

;; read only functions

;; Get token balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance cycle-token account))
)

;; Get total supply
(define-read-only (get-total-supply)
    (ok (ft-get-supply cycle-token))
)

;; Get token name
(define-read-only (get-name)
    (ok "CycleProof Token")
)

;; Get token symbol
(define-read-only (get-symbol)
    (ok "CYCLE")
)

;; Get token decimals
(define-read-only (get-decimals)
    (ok u0)
)

;; Get material details
(define-read-only (get-material (material-id uint))
    (map-get? recycled-materials { material-id: material-id })
)

;; Get user recycling stats
(define-read-only (get-user-stats (user principal))
    (default-to
        { total-weight: u0, total-batches: u0, total-tokens-earned: u0 }
        (map-get? user-recycling-stats { user: user })
    )
)

;; Get material type statistics
(define-read-only (get-material-type-stats (material-type uint))
    (default-to
        { total-weight: u0, total-batches: u0 }
        (map-get? material-type-stats { material-type: material-type })
    )
)

;; Get global recycling metrics
(define-read-only (get-global-metrics)
    {
        total-recycled-weight: (var-get total-recycled-weight),
        total-materials-registered: (var-get total-materials-registered),
        total-tokens-minted: (ft-get-supply cycle-token)
    }
)

;; Get total materials registered
(define-read-only (get-total-materials)
    (var-get total-materials-registered)
)

;; Check if an address is an authorized verifier
(define-read-only (is-verifier (address principal))
    (is-authorized-verifier address)
)

;; Get list of authorized verifiers
(define-read-only (get-verifiers)
    (var-get authorized-verifiers)
)

;; Get material type name
(define-read-only (get-material-type-name (material-type uint))
    (if (is-eq material-type u1)
        (ok "PET")
        (if (is-eq material-type u2)
            (ok "HDPE")
            (if (is-eq material-type u3)
                (ok "PVC")
                (if (is-eq material-type u4)
                    (ok "LDPE")
                    (if (is-eq material-type u5)
                        (ok "PP")
                        (if (is-eq material-type u6)
                            (ok "PS")
                            (if (is-eq material-type u7)
                                (ok "Other")
                                ERR-INVALID-MATERIAL-TYPE
                            )
                        )
                    )
                )
            )
        )
    )
)

;; private functions

;; Check if principal is an authorized verifier
(define-private (is-authorized-verifier (address principal))
    (is-some (index-of? (var-get authorized-verifiers) address))
)

;; Helper for filtering verifiers (used in remove-verifier)
(define-private (is-not-verifier (verifier principal))
    (not (is-eq verifier tx-sender))
)

;; Update user recycling statistics
(define-private (update-user-stats (user principal) (weight uint) (tokens uint))
    (let
        (
            (current-stats (default-to
                { total-weight: u0, total-batches: u0, total-tokens-earned: u0 }
                (map-get? user-recycling-stats { user: user })
            ))
        )
        (map-set user-recycling-stats
            { user: user }
            {
                total-weight: (+ (get total-weight current-stats) weight),
                total-batches: (+ (get total-batches current-stats) u1),
                total-tokens-earned: (+ (get total-tokens-earned current-stats) tokens)
            }
        )
    )
)

;; Update material type statistics
(define-private (update-material-type-stats (material-type uint) (weight uint))
    (let
        (
            (current-stats (default-to
                { total-weight: u0, total-batches: u0 }
                (map-get? material-type-stats { material-type: material-type })
            ))
        )
        (map-set material-type-stats
            { material-type: material-type }
            {
                total-weight: (+ (get total-weight current-stats) weight),
                total-batches: (+ (get total-batches current-stats) u1)
            }
        )
    )
)
