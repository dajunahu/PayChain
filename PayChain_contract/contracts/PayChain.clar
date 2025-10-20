;; title: PayChain
;; version: 1.0.0
;; summary: A decentralized invoice generation and settlement system
;; description: PayChain enables invoice creation, instant payment verification, and receipt NFT minting

;; traits
;; NFT trait implementation (SIP-009)

;; token definitions
(define-non-fungible-token receipt-nft uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-paid (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-unauthorized (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-invalid-recipient (err u106))

;; data vars
(define-data-var invoice-counter uint u0)
(define-data-var receipt-counter uint u0)

;; data maps
(define-map invoices
    uint
    {
        issuer: principal,
        recipient: principal,
        amount: uint,
        description: (string-utf8 256),
        created-at: uint,
        paid: bool,
        paid-at: uint,
        receipt-id: uint
    }
)

(define-map receipts
    uint
    {
        invoice-id: uint,
        payer: principal,
        amount: uint,
        timestamp: uint
    }
)

(define-map user-invoices
    principal
    (list 500 uint)
)

(define-map user-receipts
    principal
    (list 500 uint)
)

;; NFT trait implementation
(define-read-only (get-last-token-id)
    (ok (var-get receipt-counter))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (some (concat "https://paychain.io/receipt/" (uint-to-ascii token-id))))
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? receipt-nft token-id))
)

(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) err-unauthorized)
        (nft-transfer? receipt-nft token-id sender recipient)
    )
)

;; public functions

;; Create a new invoice
(define-public (create-invoice (recipient principal) (amount uint) (description (string-utf8 256)))
    (let
        (
            (invoice-id (+ (var-get invoice-counter) u1))
            (current-invoices (default-to (list) (map-get? user-invoices tx-sender)))
        )
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (not (is-eq recipient tx-sender)) err-invalid-recipient)

        (map-set invoices invoice-id {
            issuer: tx-sender,
            recipient: recipient,
            amount: amount,
            description: description,
            created-at: block-height,
            paid: false,
            paid-at: u0,
            receipt-id: u0
        })

        (map-set user-invoices tx-sender (unwrap-panic (as-max-len? (append current-invoices invoice-id) u500)))
        (var-set invoice-counter invoice-id)
        (ok invoice-id)
    )
)

;; Pay an invoice and receive a receipt NFT
(define-public (pay-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
            (receipt-id (+ (var-get receipt-counter) u1))
            (current-receipts (default-to (list) (map-get? user-receipts tx-sender)))
        )
        (asserts! (is-eq tx-sender (get recipient invoice)) err-unauthorized)
        (asserts! (not (get paid invoice)) err-already-paid)

        ;; Transfer payment to issuer
        (try! (stx-transfer? (get amount invoice) tx-sender (get issuer invoice)))

        ;; Update invoice status
        (map-set invoices invoice-id (merge invoice {
            paid: true,
            paid-at: block-height,
            receipt-id: receipt-id
        }))

        ;; Create receipt record
        (map-set receipts receipt-id {
            invoice-id: invoice-id,
            payer: tx-sender,
            amount: (get amount invoice),
            timestamp: block-height
        })

        ;; Mint receipt NFT
        (try! (nft-mint? receipt-nft receipt-id tx-sender))

        ;; Update user receipts
        (map-set user-receipts tx-sender (unwrap-panic (as-max-len? (append current-receipts receipt-id) u500)))
        (var-set receipt-counter receipt-id)

        (ok receipt-id)
    )
)

;; Cancel an unpaid invoice (only issuer can cancel)
(define-public (cancel-invoice (invoice-id uint))
    (let
        (
            (invoice (unwrap! (map-get? invoices invoice-id) err-not-found))
        )
        (asserts! (is-eq tx-sender (get issuer invoice)) err-unauthorized)
        (asserts! (not (get paid invoice)) err-already-paid)

        (map-delete invoices invoice-id)
        (ok true)
    )
)

;; read only functions

;; Get invoice details
(define-read-only (get-invoice (invoice-id uint))
    (ok (map-get? invoices invoice-id))
)

;; Get receipt details
(define-read-only (get-receipt (receipt-id uint))
    (ok (map-get? receipts receipt-id))
)

;; Get all invoices for a user
(define-read-only (get-user-invoices (user principal))
    (ok (default-to (list) (map-get? user-invoices user)))
)

;; Get all receipts for a user
(define-read-only (get-user-receipts (user principal))
    (ok (default-to (list) (map-get? user-receipts user)))
)

;; Get total number of invoices
(define-read-only (get-invoice-count)
    (ok (var-get invoice-counter))
)

;; Get total number of receipts
(define-read-only (get-receipt-count)
    (ok (var-get receipt-counter))
)

;; Check if invoice is paid
(define-read-only (is-invoice-paid (invoice-id uint))
    (match (map-get? invoices invoice-id)
        invoice (ok (get paid invoice))
        err-not-found
    )
)

;; private functions

;; Helper function to convert uint to ascii (simplified)
(define-private (uint-to-ascii (value uint))
    (if (<= value u9)
        (unwrap-panic (element-at "0123456789" value))
        "0"
    )
)
