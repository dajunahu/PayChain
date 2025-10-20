# PayChain

A decentralized invoice generation and settlement system built on the Stacks blockchain with instant payment verification and receipt NFT minting.

## Overview

PayChain is a smart contract written in Clarity that enables users to create invoices, process payments, and automatically mint receipt NFTs as proof of payment. The system provides a transparent, trustless way to handle business transactions with built-in payment verification and immutable receipt generation.

## Features

- **Invoice Generation**: Create invoices with customizable amounts and descriptions
- **Instant Payment Settlement**: Direct STX transfers from payer to issuer
- **Receipt NFT Minting**: Automatic NFT generation upon payment completion (SIP-009 compliant)
- **Payment Verification**: On-chain proof of payment with timestamp tracking
- **User Invoice Tracking**: Query all invoices issued by or paid by a user
- **Invoice Management**: Cancel unpaid invoices when needed
- **Access Control**: Built-in authorization checks for secure operations
- **Decentralized**: No intermediaries or third-party payment processors

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **NFT Standard**: SIP-009
- **Contract Name**: PayChain

### Data Structures

**Invoices**
- Invoice ID (uint)
- Issuer (principal)
- Recipient (principal)
- Amount (uint)
- Description (string-utf8 256)
- Created at block height
- Payment status
- Payment timestamp
- Associated receipt ID

**Receipts**
- Receipt ID (uint)
- Associated invoice ID
- Payer (principal)
- Amount (uint)
- Timestamp

**User Tracking**
- User invoices (max 500 per user)
- User receipts (max 500 per user)

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity runtime and development tool
- [Node.js](https://nodejs.org/) v16 or higher
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd PayChain
```

2. Navigate to the contract directory:
```bash
cd PayChain_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check the contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### Creating an Invoice

```clarity
;; Create an invoice for 1000 STX
(contract-call? .PayChain create-invoice
    'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7  ;; recipient
    u1000000000                                    ;; amount in micro-STX
    u"Web development services - Q1 2024")         ;; description
```

**Returns**: Invoice ID

### Paying an Invoice

```clarity
;; Pay invoice #1 (must be called by the recipient)
(contract-call? .PayChain pay-invoice u1)
```

**Returns**: Receipt ID and mints a receipt NFT to the payer

### Querying Invoice Details

```clarity
;; Get details of invoice #1
(contract-call? .PayChain get-invoice u1)
```

**Returns**: Invoice object with all details or none if not found

### Checking Payment Status

```clarity
;; Check if invoice #1 has been paid
(contract-call? .PayChain is-invoice-paid u1)
```

**Returns**: Boolean indicating payment status

### Retrieving User Invoices

```clarity
;; Get all invoices created by a user
(contract-call? .PayChain get-user-invoices 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Returns**: List of invoice IDs

### Retrieving User Receipts

```clarity
;; Get all receipts owned by a user
(contract-call? .PayChain get-user-receipts 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Returns**: List of receipt IDs

### Canceling an Invoice

```clarity
;; Cancel unpaid invoice #1 (only issuer can cancel)
(contract-call? .PayChain cancel-invoice u1)
```

**Returns**: Boolean success indicator

### NFT Operations

```clarity
;; Get receipt NFT owner
(contract-call? .PayChain get-owner u1)

;; Transfer receipt NFT
(contract-call? .PayChain transfer u1 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get receipt URI
(contract-call? .PayChain get-token-uri u1)
```

## Contract Functions Documentation

### Public Functions

#### `create-invoice`
Creates a new invoice and assigns it a unique ID.

**Parameters:**
- `recipient` (principal): Address that will pay the invoice
- `amount` (uint): Amount in micro-STX
- `description` (string-utf8 256): Invoice description

**Returns:** `(response uint uint)` - Invoice ID on success

**Validations:**
- Amount must be greater than 0
- Recipient cannot be the issuer
- Description limited to 256 UTF-8 characters

---

#### `pay-invoice`
Processes payment for an invoice, transfers STX, and mints a receipt NFT.

**Parameters:**
- `invoice-id` (uint): The ID of the invoice to pay

**Returns:** `(response uint uint)` - Receipt ID on success

**Validations:**
- Caller must be the invoice recipient
- Invoice must not be already paid
- Invoice must exist
- Caller must have sufficient STX balance

**Side Effects:**
- Transfers STX from payer to issuer
- Updates invoice status to paid
- Creates receipt record
- Mints receipt NFT to payer
- Updates user receipts list

---

#### `cancel-invoice`
Cancels an unpaid invoice (issuer only).

**Parameters:**
- `invoice-id` (uint): The ID of the invoice to cancel

**Returns:** `(response bool uint)` - True on success

**Validations:**
- Caller must be the invoice issuer
- Invoice must not be paid
- Invoice must exist

**Side Effects:**
- Removes invoice from storage

---

#### `transfer`
Transfers a receipt NFT to another address (SIP-009 standard).

**Parameters:**
- `token-id` (uint): Receipt NFT ID
- `sender` (principal): Current owner
- `recipient` (principal): New owner

**Returns:** `(response bool uint)` - True on success

**Validations:**
- Caller must be the current owner

---

### Read-Only Functions

#### `get-invoice`
Retrieves invoice details by ID.

**Parameters:**
- `invoice-id` (uint)

**Returns:** `(response (optional invoice) uint)` - Invoice data or none

---

#### `get-receipt`
Retrieves receipt details by ID.

**Parameters:**
- `receipt-id` (uint)

**Returns:** `(response (optional receipt) uint)` - Receipt data or none

---

#### `get-user-invoices`
Gets all invoice IDs for a user.

**Parameters:**
- `user` (principal)

**Returns:** `(response (list 500 uint) uint)` - List of invoice IDs

---

#### `get-user-receipts`
Gets all receipt IDs for a user.

**Parameters:**
- `user` (principal)

**Returns:** `(response (list 500 uint) uint)` - List of receipt IDs

---

#### `get-invoice-count`
Returns the total number of invoices created.

**Returns:** `(response uint uint)` - Total invoice count

---

#### `get-receipt-count`
Returns the total number of receipts issued.

**Returns:** `(response uint uint)` - Total receipt count

---

#### `is-invoice-paid`
Checks if an invoice has been paid.

**Parameters:**
- `invoice-id` (uint)

**Returns:** `(response bool uint)` - Payment status

---

#### `get-last-token-id`
Returns the last minted receipt NFT ID (SIP-009 standard).

**Returns:** `(response uint uint)` - Last token ID

---

#### `get-token-uri`
Returns the metadata URI for a receipt NFT (SIP-009 standard).

**Parameters:**
- `token-id` (uint)

**Returns:** `(response (optional string-ascii) uint)` - Token URI

---

#### `get-owner`
Returns the owner of a receipt NFT (SIP-009 standard).

**Parameters:**
- `token-id` (uint)

**Returns:** `(response (optional principal) uint)` - Token owner

---

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Invoice or receipt not found |
| u102 | err-already-paid | Invoice has already been paid |
| u103 | err-invalid-amount | Invalid amount (must be > 0) |
| u104 | err-unauthorized | Caller not authorized for this operation |
| u105 | err-already-exists | Resource already exists |
| u106 | err-invalid-recipient | Invalid recipient (cannot be self) |

## Deployment Guide

### Local Testing with Clarinet

1. Start Clarinet console:
```bash
clarinet console
```

2. Test contract functions:
```clarity
;; In the console
(contract-call? .PayChain create-invoice 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM u1000000 u"Test invoice")
```

### Testnet Deployment

1. Configure your deployment settings in `Clarinet.toml`

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

3. Note the deployed contract address for frontend integration

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Review security audit recommendations

3. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

4. Verify contract deployment on Stacks explorer

## Security Notes

### Access Control
- **Invoice Creation**: Any user can create invoices
- **Payment**: Only the designated recipient can pay an invoice
- **Cancellation**: Only the invoice issuer can cancel their unpaid invoices
- **NFT Transfer**: Only the NFT owner can transfer receipt NFTs

### Payment Safety
- Payments are atomic - either the full transaction succeeds or fails
- STX transfers occur before invoice status updates
- Double-payment protection through paid status flag
- Invoice cannot be modified after payment

### Limitations
- Maximum 500 invoices per user
- Maximum 500 receipts per user
- Description limited to 256 UTF-8 characters
- Once paid, invoices cannot be canceled

### Best Practices
1. Always verify invoice details before payment
2. Store invoice IDs securely for reference
3. Verify sufficient STX balance before attempting payment
4. Consider implementing frontend validation before contract calls
5. Monitor for failed transactions and handle appropriately

### Known Considerations
- The contract does not implement invoice expiration
- No built-in dispute resolution mechanism
- Receipt NFTs are transferable by design
- The `uint-to-ascii` helper function is simplified and only handles single digits

## Testing

Run the test suite:
```bash
cd PayChain_contract
clarinet test
```

Run specific tests:
```bash
clarinet test --filter "test-name"
```

## Project Structure

```
PayChain/
├── PayChain_contract/
│   ├── contracts/
│   │   └── PayChain.clar          # Main contract
│   ├── tests/
│   │   └── PayChain.test.ts       # Contract tests
│   ├── settings/
│   │   └── Devnet.toml            # Development settings
│   ├── Clarinet.toml              # Clarinet configuration
│   ├── package.json               # Node dependencies
│   └── vitest.config.js           # Test configuration
└── README.md                      # This file
```

## Integration Examples

### JavaScript/TypeScript Integration

```typescript
import { makeContractCall, AnchorMode, PostConditionMode } from '@stacks/transactions';

async function createInvoice(recipient: string, amount: number, description: string) {
  const txOptions = {
    contractAddress: 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM',
    contractName: 'PayChain',
    functionName: 'create-invoice',
    functionArgs: [
      principalCV(recipient),
      uintCV(amount),
      stringUtf8CV(description)
    ],
    network: new StacksTestnet(),
    anchorMode: AnchorMode.Any,
    postConditionMode: PostConditionMode.Allow,
  };

  const transaction = await makeContractCall(txOptions);
  return broadcastTransaction(transaction, network);
}
```

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request with a clear description

## License

This project is provided as-is for educational and commercial use. Please review the license file for specific terms.

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Review existing documentation
- Check the Clarity language documentation

## Roadmap

Potential future enhancements:
- Invoice expiration functionality
- Partial payment support
- Multi-currency support
- Dispute resolution mechanism
- Enhanced NFT metadata
- Batch invoice operations
- Invoice templates
- Payment reminders

## Resources

- [Clarity Language Documentation](https://docs.stacks.co/clarity)
- [Stacks Blockchain](https://www.stacks.co/)
- [SIP-009 NFT Standard](https://github.com/stacksgov/sips/blob/main/sips/sip-009/sip-009-nft-standard.md)
- [Clarinet Documentation](https://github.com/hirosystems/clarinet)

---

Built with Clarity on Stacks
