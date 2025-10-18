# Voice Talent

A decentralized IP registry smart contract for voice actor performance rights and audio content ownership on the Stacks blockchain. This contract enables voice actors to register their performances, manage ownership rights, grant licenses, and maintain a complete on-chain record of their audio content.

## Overview

Voice Talent provides a transparent, immutable registry for voice performances and audio content. Voice actors can establish proof of ownership, transfer rights, grant usage licenses to third parties, and maintain their professional profiles entirely on-chain using Clarity smart contracts.

## Features

### Voice Actor Management
- Register and maintain professional voice actor profiles
- Update profile information including name and bio
- Track total registrations per actor
- Query actor-specific performance registrations

### Performance Registration
- Register voice performances with comprehensive metadata
- Store content hashes (IPFS or similar) for verifiable content linking
- Record performance details including title, description, recording date, and duration
- Pay registration fees in STX to establish ownership
- Automatic assignment of unique registration IDs

### Ownership Management
- Transfer ownership of registered performances
- Complete ownership history tracking with timestamps
- Transfer count monitoring per registration
- Deactivate and reactivate registrations as needed

### Rights and Licensing
- Grant usage rights to licensees with customizable terms
- Define usage types (commercial, personal, broadcast, etc.)
- Set expiration dates for time-limited licenses
- Revoke usage rights when necessary
- Query active rights status for any licensee

### Administrative Controls
- Configurable registration fees
- Fee withdrawal mechanism for contract owner
- Read-only verification functions for transparency

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity
- **Clarity Version**: 2
- **Epoch**: 2.5

### Contract Constants
- `contract-owner`: Set to transaction sender at deployment
- `err-owner-only`: u100 - Owner-only operation error
- `err-not-found`: u101 - Resource not found error
- `err-already-exists`: u102 - Resource already exists error
- `err-unauthorized`: u103 - Unauthorized operation error
- `err-invalid-input`: u104 - Invalid input parameter error
- `err-transfer-failed`: u105 - Transfer operation failed error

### Data Structures

#### Registration
```clarity
{
    owner: principal,
    voice-actor: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    content-hash: (string-ascii 64),
    recording-date: uint,
    registered-at: uint,
    duration-seconds: uint,
    is-active: bool
}
```

#### Voice Actor Profile
```clarity
{
    name: (string-utf8 100),
    bio: (string-utf8 500),
    registered-at: uint,
    total-registrations: uint
}
```

#### Usage Rights
```clarity
{
    granted-by: principal,
    granted-at: uint,
    expires-at: (optional uint),
    usage-type: (string-ascii 50),
    is-active: bool
}
```

#### Ownership History
```clarity
{
    from: principal,
    to: principal,
    transferred-at: uint
}
```

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development environment
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd voice-talent
```

2. Install Clarinet (if not already installed):
```bash
# macOS
brew install clarinet

# Other platforms - see https://github.com/hirosystems/clarinet
```

3. Verify installation:
```bash
cd voice-talent_contract
clarinet --version
```

4. Run tests:
```bash
clarinet test
```

5. Start local console:
```bash
clarinet console
```

## Usage Examples

### Register a Voice Actor Profile

```clarity
(contract-call? .voice-talent register-voice-actor
    u"Jane Doe"
    u"Professional voice actor with 10+ years of experience in commercial and animation work")
```

### Register a Performance

```clarity
(contract-call? .voice-talent register-performance
    "Commercial Voiceover 2024"
    u"30-second commercial spot for national brand campaign"
    "QmX7Kd9fH3jN8pL2mR5sT6vW8xY9zA1bC3dE4fG5hI6jK7l"  ;; IPFS hash
    u1704067200  ;; Recording date (Unix timestamp)
    u30)         ;; Duration in seconds
```

### Transfer Ownership

```clarity
(contract-call? .voice-talent transfer-ownership
    u1  ;; registration-id
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)  ;; new owner principal
```

### Grant Usage Rights

```clarity
(contract-call? .voice-talent grant-usage-rights
    u1                    ;; registration-id
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC  ;; licensee principal
    "commercial"          ;; usage type
    (some u2104067200))   ;; expiration date (optional)
```

### Revoke Usage Rights

```clarity
(contract-call? .voice-talent revoke-usage-rights
    u1  ;; registration-id
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)  ;; licensee principal
```

### Query Registration Details

```clarity
(contract-call? .voice-talent get-registration u1)
```

### Check Active Rights

```clarity
(contract-call? .voice-talent has-active-rights
    u1  ;; registration-id
    'ST2JHG361ZXG51QTKY2NQCVBPPRRE2KZB1HR05NNC)  ;; licensee principal
```

### View Voice Actor Profile

```clarity
(contract-call? .voice-talent get-voice-actor-profile
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

## Contract Functions Documentation

### Public Functions

#### `register-voice-actor`
Registers a new voice actor profile.

**Parameters:**
- `name` (string-utf8 100): Actor's display name
- `bio` (string-utf8 500): Actor's biography

**Returns:** `(response bool uint)`

**Errors:**
- `err-already-exists`: Profile already exists for this principal
- `err-invalid-input`: Name is empty

---

#### `update-voice-actor-profile`
Updates an existing voice actor profile.

**Parameters:**
- `name` (string-utf8 100): Updated display name
- `bio` (string-utf8 500): Updated biography

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: No profile exists for caller
- `err-invalid-input`: Name is empty

---

#### `register-performance`
Registers a new voice performance with ownership rights.

**Parameters:**
- `title` (string-ascii 100): Performance title
- `description` (string-utf8 500): Detailed description
- `content-hash` (string-ascii 64): Hash of the audio content (e.g., IPFS CID)
- `recording-date` (uint): Unix timestamp of recording
- `duration-seconds` (uint): Duration of the performance in seconds

**Returns:** `(response uint uint)` - Returns the new registration ID on success

**Requires:** Payment of registration fee (default: 1 STX)

**Errors:**
- `err-invalid-input`: Missing or invalid required fields
- `err-transfer-failed`: Registration fee transfer failed

---

#### `transfer-ownership`
Transfers ownership of a registered performance to a new owner.

**Parameters:**
- `registration-id` (uint): ID of the registration to transfer
- `new-owner` (principal): Address of the new owner

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: Registration doesn't exist
- `err-unauthorized`: Caller is not the current owner or registration is inactive
- `err-invalid-input`: Cannot transfer to self

---

#### `grant-usage-rights`
Grants usage rights to a licensee for a specific registration.

**Parameters:**
- `registration-id` (uint): ID of the registration
- `licensee` (principal): Address receiving the rights
- `usage-type` (string-ascii 50): Type of usage (e.g., "commercial", "personal", "broadcast")
- `expires-at` (optional uint): Optional expiration block height

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: Registration doesn't exist
- `err-unauthorized`: Caller is not the owner or registration is inactive
- `err-invalid-input`: Usage type is empty

---

#### `revoke-usage-rights`
Revokes previously granted usage rights from a licensee.

**Parameters:**
- `registration-id` (uint): ID of the registration
- `licensee` (principal): Address to revoke rights from

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: Registration or rights record doesn't exist
- `err-unauthorized`: Caller is not the owner

---

#### `deactivate-registration`
Deactivates a registration (soft delete - data remains on-chain).

**Parameters:**
- `registration-id` (uint): ID of the registration to deactivate

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: Registration doesn't exist
- `err-unauthorized`: Caller is not the owner

---

#### `reactivate-registration`
Reactivates a previously deactivated registration.

**Parameters:**
- `registration-id` (uint): ID of the registration to reactivate

**Returns:** `(response bool uint)`

**Errors:**
- `err-not-found`: Registration doesn't exist
- `err-unauthorized`: Caller is not the owner

---

#### `set-registration-fee`
Updates the registration fee (owner only).

**Parameters:**
- `new-fee` (uint): New fee amount in microSTX

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only`: Caller is not the contract owner

---

#### `withdraw-fees`
Withdraws collected fees from the contract (owner only).

**Parameters:**
- `amount` (uint): Amount to withdraw in microSTX
- `recipient` (principal): Address to receive the funds

**Returns:** `(response bool uint)`

**Errors:**
- `err-owner-only`: Caller is not the contract owner
- `err-transfer-failed`: Transfer failed

---

### Read-Only Functions

#### `get-registration`
Retrieves registration details by ID.

**Parameters:**
- `registration-id` (uint): ID of the registration

**Returns:** `(response (optional registration-data) uint)`

---

#### `get-voice-actor-profile`
Retrieves a voice actor's profile.

**Parameters:**
- `actor` (principal): Address of the voice actor

**Returns:** `(response (optional profile-data) uint)`

---

#### `get-usage-rights`
Retrieves usage rights information for a specific licensee.

**Parameters:**
- `registration-id` (uint): ID of the registration
- `licensee` (principal): Address of the licensee

**Returns:** `(response (optional rights-data) uint)`

---

#### `has-active-rights`
Checks if a principal has active, non-expired usage rights.

**Parameters:**
- `registration-id` (uint): ID of the registration
- `licensee` (principal): Address to check

**Returns:** `(response bool uint)`

---

#### `get-transfer-history`
Retrieves ownership transfer history entry.

**Parameters:**
- `registration-id` (uint): ID of the registration
- `transfer-index` (uint): Index of the transfer

**Returns:** `(response (optional transfer-data) uint)`

---

#### `get-transfer-count`
Gets the total number of ownership transfers for a registration.

**Parameters:**
- `registration-id` (uint): ID of the registration

**Returns:** `(response uint uint)`

---

#### `get-actor-registration`
Gets a registration ID by actor and index.

**Parameters:**
- `actor` (principal): Address of the voice actor
- `index` (uint): Index in the actor's registration list

**Returns:** `(response (optional uint) uint)`

---

#### `get-registration-fee`
Returns the current registration fee.

**Returns:** `(response uint uint)`

---

#### `get-next-registration-id`
Returns the next registration ID to be assigned.

**Returns:** `(response uint uint)`

---

#### `get-contract-owner`
Returns the contract owner's principal.

**Returns:** `(response principal uint)`

---

#### `is-registration-owner`
Checks if a principal owns a specific registration.

**Parameters:**
- `registration-id` (uint): ID of the registration
- `caller` (principal): Address to check

**Returns:** `(response bool uint)`

---

## Deployment Guide

### Testnet Deployment

1. Configure your Stacks testnet account:
```bash
stx make_keychain -t > keychain.json
```

2. Fund your testnet account:
- Visit the [Stacks Testnet Faucet](https://explorer.stacks.co/sandbox/faucet)
- Request testnet STX tokens

3. Update `settings/Testnet.toml` with your deployment address

4. Deploy using Clarinet:
```bash
clarinet deployments generate --testnet
clarinet deployments apply -p deployments/default.testnet-plan.yaml
```

### Mainnet Deployment

1. Prepare production keychain:
```bash
stx make_keychain > mainnet-keychain.json
```

2. Secure your private key and ensure sufficient STX balance

3. Update `settings/Mainnet.toml` with deployment configuration

4. Review and test thoroughly on testnet before mainnet deployment

5. Generate and apply mainnet deployment:
```bash
clarinet deployments generate --mainnet
clarinet deployments apply -p deployments/default.mainnet-plan.yaml
```

### Post-Deployment

1. Verify contract on Stacks Explorer
2. Test all functions with small amounts
3. Document the deployed contract address
4. Set appropriate registration fees using `set-registration-fee`

## Security Notes

### Best Practices

1. **Ownership Verification**: All ownership-sensitive operations include authorization checks
2. **Fee Handling**: Registration fees are transferred atomically with registration creation
3. **Data Immutability**: Registrations maintain complete ownership history on-chain
4. **Soft Deletes**: Deactivation preserves data while preventing new operations
5. **Principal Validation**: Cannot transfer ownership to self

### Important Considerations

1. **Content Storage**: Store actual audio files off-chain (IPFS, Arweave, etc.) and only register content hashes on-chain
2. **Fee Management**: Contract owner should regularly monitor and withdraw accumulated fees
3. **Rights Expiration**: License expiration is based on block height, not wall-clock time
4. **Gas Costs**: Registration requires STX for both gas fees and the registration fee
5. **Irreversibility**: Blockchain transactions are permanent; test thoroughly before mainnet use

### Known Limitations

1. **No Automated Expiration**: Expired licenses are not automatically revoked; query `has-active-rights` to verify current status
2. **Linear Lookup**: Actor registration lookup by index requires knowing the total count
3. **No Batch Operations**: Each registration and transfer must be processed individually
4. **Content Hash Validation**: Contract does not verify content hash format or uniqueness

### Audit Recommendations

Before production use, consider:
- Professional smart contract security audit
- Comprehensive test coverage including edge cases
- Load testing for high-volume scenarios
- Legal review of IP rights implications
- Compliance verification for relevant jurisdictions

## License

This project's licensing terms should be specified by the repository owner.

## Contributing

Contributions are welcome. Please submit pull requests or open issues for bugs, features, or improvements.

## Support

For questions, issues, or support:
- Open an issue in the repository
- Review existing documentation and contract comments
- Test functions in Clarinet console before mainnet use

## Acknowledgments

Built with Clarity on the Stacks blockchain, leveraging Bitcoin's security for voice actor IP rights management.
