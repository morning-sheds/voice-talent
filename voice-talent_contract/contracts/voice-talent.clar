
;; title: voice-talent
;; version: 1.0.0
;; summary: IP registry smart contract for voice actor performance rights and audio content ownership
;; description: This contract allows voice actors to register their performances, manage rights,
;;              and track ownership of audio content on the Stacks blockchain.

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-unauthorized (err u103))
(define-constant err-invalid-input (err u104))
(define-constant err-transfer-failed (err u105))

;; data vars
;;
(define-data-var registration-fee uint u1000000) ;; 1 STX in microSTX
(define-data-var next-registration-id uint u1)

;; data maps
;;

;; Map to store voice performance registrations
(define-map registrations
    uint  ;; registration-id
    {
        owner: principal,
        voice-actor: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        content-hash: (string-ascii 64), ;; IPFS hash or similar
        recording-date: uint,
        registered-at: uint,
        duration-seconds: uint,
        is-active: bool
    }
)

;; Map to track ownership history for transfers
(define-map ownership-history
    { registration-id: uint, transfer-index: uint }
    {
        from: principal,
        to: principal,
        transferred-at: uint
    }
)

;; Map to count transfers per registration
(define-map transfer-count
    uint  ;; registration-id
    uint  ;; count
)

;; Map to track rights and licenses granted
(define-map usage-rights
    { registration-id: uint, licensee: principal }
    {
        granted-by: principal,
        granted-at: uint,
        expires-at: (optional uint),
        usage-type: (string-ascii 50), ;; e.g., "commercial", "personal", "broadcast"
        is-active: bool
    }
)

;; Map to track voice actor profiles
(define-map voice-actor-profiles
    principal
    {
        name: (string-utf8 100),
        bio: (string-utf8 500),
        registered-at: uint,
        total-registrations: uint
    }
)

;; Map to quickly lookup registrations by voice actor
(define-map actor-registrations
    { actor: principal, index: uint }
    uint  ;; registration-id
)

;; public functions
;;

;; Register a voice actor profile
(define-public (register-voice-actor (name (string-utf8 100)) (bio (string-utf8 500)))
    (let
        (
            (caller tx-sender)
        )
        (asserts! (is-none (map-get? voice-actor-profiles caller)) err-already-exists)
        (asserts! (> (len name) u0) err-invalid-input)

        (ok (map-set voice-actor-profiles caller {
            name: name,
            bio: bio,
            registered-at: block-height,
            total-registrations: u0
        }))
    )
)

;; Update voice actor profile
(define-public (update-voice-actor-profile (name (string-utf8 100)) (bio (string-utf8 500)))
    (let
        (
            (caller tx-sender)
            (profile (unwrap! (map-get? voice-actor-profiles caller) err-not-found))
        )
        (asserts! (> (len name) u0) err-invalid-input)

        (ok (map-set voice-actor-profiles caller
            (merge profile { name: name, bio: bio })
        ))
    )
)

;; Register a voice performance/audio content
(define-public (register-performance
    (title (string-ascii 100))
    (description (string-utf8 500))
    (content-hash (string-ascii 64))
    (recording-date uint)
    (duration-seconds uint)
)
    (let
        (
            (caller tx-sender)
            (registration-id (var-get next-registration-id))
            (fee (var-get registration-fee))
            (profile (map-get? voice-actor-profiles caller))
        )
        (asserts! (> (len title) u0) err-invalid-input)
        (asserts! (> (len content-hash) u0) err-invalid-input)
        (asserts! (> duration-seconds u0) err-invalid-input)

        ;; Transfer registration fee to contract
        (try! (stx-transfer? fee caller (as-contract tx-sender)))

        ;; Create registration
        (map-set registrations registration-id {
            owner: caller,
            voice-actor: caller,
            title: title,
            description: description,
            content-hash: content-hash,
            recording-date: recording-date,
            registered-at: block-height,
            duration-seconds: duration-seconds,
            is-active: true
        })

        ;; Update voice actor profile if exists
        (match profile
            actor-profile
                (let
                    (
                        (current-count (get total-registrations actor-profile))
                    )
                    (map-set voice-actor-profiles caller
                        (merge actor-profile { total-registrations: (+ current-count u1) })
                    )
                    (map-set actor-registrations
                        { actor: caller, index: current-count }
                        registration-id
                    )
                )
            true ;; No profile exists, skip
        )

        ;; Initialize transfer count
        (map-set transfer-count registration-id u0)

        ;; Increment next ID
        (var-set next-registration-id (+ registration-id u1))

        (ok registration-id)
    )
)

;; Transfer ownership of a registration
(define-public (transfer-ownership (registration-id uint) (new-owner principal))
    (let
        (
            (caller tx-sender)
            (registration (unwrap! (map-get? registrations registration-id) err-not-found))
            (current-transfer-count (default-to u0 (map-get? transfer-count registration-id)))
        )
        (asserts! (is-eq caller (get owner registration)) err-unauthorized)
        (asserts! (get is-active registration) err-unauthorized)
        (asserts! (not (is-eq caller new-owner)) err-invalid-input)

        ;; Update registration owner
        (map-set registrations registration-id
            (merge registration { owner: new-owner })
        )

        ;; Record transfer history
        (map-set ownership-history
            { registration-id: registration-id, transfer-index: current-transfer-count }
            {
                from: caller,
                to: new-owner,
                transferred-at: block-height
            }
        )

        ;; Increment transfer count
        (map-set transfer-count registration-id (+ current-transfer-count u1))

        (ok true)
    )
)

;; Grant usage rights to a licensee
(define-public (grant-usage-rights
    (registration-id uint)
    (licensee principal)
    (usage-type (string-ascii 50))
    (expires-at (optional uint))
)
    (let
        (
            (caller tx-sender)
            (registration (unwrap! (map-get? registrations registration-id) err-not-found))
        )
        (asserts! (is-eq caller (get owner registration)) err-unauthorized)
        (asserts! (get is-active registration) err-unauthorized)
        (asserts! (> (len usage-type) u0) err-invalid-input)

        (ok (map-set usage-rights
            { registration-id: registration-id, licensee: licensee }
            {
                granted-by: caller,
                granted-at: block-height,
                expires-at: expires-at,
                usage-type: usage-type,
                is-active: true
            }
        ))
    )
)

;; Revoke usage rights from a licensee
(define-public (revoke-usage-rights (registration-id uint) (licensee principal))
    (let
        (
            (caller tx-sender)
            (registration (unwrap! (map-get? registrations registration-id) err-not-found))
            (rights (unwrap! (map-get? usage-rights { registration-id: registration-id, licensee: licensee }) err-not-found))
        )
        (asserts! (is-eq caller (get owner registration)) err-unauthorized)

        (ok (map-set usage-rights
            { registration-id: registration-id, licensee: licensee }
            (merge rights { is-active: false })
        ))
    )
)

;; Deactivate a registration (soft delete)
(define-public (deactivate-registration (registration-id uint))
    (let
        (
            (caller tx-sender)
            (registration (unwrap! (map-get? registrations registration-id) err-not-found))
        )
        (asserts! (is-eq caller (get owner registration)) err-unauthorized)

        (ok (map-set registrations registration-id
            (merge registration { is-active: false })
        ))
    )
)

;; Reactivate a registration
(define-public (reactivate-registration (registration-id uint))
    (let
        (
            (caller tx-sender)
            (registration (unwrap! (map-get? registrations registration-id) err-not-found))
        )
        (asserts! (is-eq caller (get owner registration)) err-unauthorized)

        (ok (map-set registrations registration-id
            (merge registration { is-active: true })
        ))
    )
)

;; Update registration fee (owner only)
(define-public (set-registration-fee (new-fee uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set registration-fee new-fee))
    )
)

;; Withdraw collected fees (owner only)
(define-public (withdraw-fees (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (as-contract (stx-transfer? amount tx-sender recipient))
    )
)

;; read only functions
;;

;; Get registration details
(define-read-only (get-registration (registration-id uint))
    (ok (map-get? registrations registration-id))
)

;; Get voice actor profile
(define-read-only (get-voice-actor-profile (actor principal))
    (ok (map-get? voice-actor-profiles actor))
)

;; Get usage rights for a specific licensee
(define-read-only (get-usage-rights (registration-id uint) (licensee principal))
    (ok (map-get? usage-rights { registration-id: registration-id, licensee: licensee }))
)

;; Check if a principal has active usage rights
(define-read-only (has-active-rights (registration-id uint) (licensee principal))
    (match (map-get? usage-rights { registration-id: registration-id, licensee: licensee })
        rights (ok (and (get is-active rights)
                       (match (get expires-at rights)
                           expiry (> expiry block-height)
                           true)))
        (ok false)
    )
)

;; Get ownership transfer history
(define-read-only (get-transfer-history (registration-id uint) (transfer-index uint))
    (ok (map-get? ownership-history { registration-id: registration-id, transfer-index: transfer-index }))
)

;; Get total number of transfers for a registration
(define-read-only (get-transfer-count (registration-id uint))
    (ok (default-to u0 (map-get? transfer-count registration-id)))
)

;; Get registration ID by voice actor and index
(define-read-only (get-actor-registration (actor principal) (index uint))
    (ok (map-get? actor-registrations { actor: actor, index: index }))
)

;; Get current registration fee
(define-read-only (get-registration-fee)
    (ok (var-get registration-fee))
)

;; Get next registration ID
(define-read-only (get-next-registration-id)
    (ok (var-get next-registration-id))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    (ok contract-owner)
)

;; Check if caller is the owner of a registration
(define-read-only (is-registration-owner (registration-id uint) (caller principal))
    (match (map-get? registrations registration-id)
        registration (ok (is-eq caller (get owner registration)))
        (ok false)
    )
)

;; private functions
;;

