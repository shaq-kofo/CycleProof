# CycleProof

A Clarity smart contract for minting tokens that represent verified recycled plastic materials, enabling on-chain tracking for circular economy metrics on the Stacks blockchain.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment](#deployment)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

CycleProof is a blockchain-based solution for tracking recycled plastic materials through a tokenized incentive system. The contract allows recyclers to register material batches, which authorized verifiers can then validate. Upon verification, CYCLE tokens are minted to the material owner, creating a transparent and immutable record of recycling activities.

The system supports tracking of all seven standard plastic resin identification codes, enabling granular analytics on recycling efforts across different material types.

## Features

- **Fungible Token (CYCLE)**: ERC-20-like token representing verified recycled materials
- **Material Registration**: Register recycled plastic batches with type, weight, and origin data
- **Verification System**: Multi-verifier authorization for validating material claims
- **Token Minting**: Automatic token distribution (10 CYCLE per kg) upon verification
- **Comprehensive Analytics**: Track metrics at user, material type, and global levels
- **Plastic Type Support**: All 7 standard resin codes (PET, HDPE, PVC, LDPE, PP, PS, Other)
- **Token Burning**: Redemption mechanism for converting tokens back to value
- **Transfer with Memo**: Standard token transfers with optional memo field

## Technical Specifications

| Attribute | Value |
|-----------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Version | 1.0.0 |
| Token Name | CycleProof Token |
| Token Symbol | CYCLE |
| Decimals | 0 |
| Token Rate | 10 CYCLE per kg |
| Max Verifiers | 10 |

### Supported Material Types

| Code | Type | Description |
|------|------|-------------|
| 1 | PET | Polyethylene Terephthalate |
| 2 | HDPE | High-Density Polyethylene |
| 3 | PVC | Polyvinyl Chloride |
| 4 | LDPE | Low-Density Polyethylene |
| 5 | PP | Polypropylene |
| 6 | PS | Polystyrene |
| 7 | Other | Other plastics |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-INVALID-AMOUNT | Invalid amount specified (zero or negative) |
| u102 | ERR-MATERIAL-NOT-FOUND | Material ID does not exist |
| u103 | ERR-ALREADY-VERIFIED | Material batch already verified |
| u104 | ERR-NOT-VERIFIED | Material batch not yet verified |
| u105 | ERR-INVALID-MATERIAL-TYPE | Material type outside valid range (1-7) |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/CycleProof.git
cd CycleProof
```

2. Install dependencies:

```bash
cd CycleProof_contract
npm install
```

3. Verify the installation:

```bash
clarinet check
```

### Running Tests

```bash
clarinet test
```

Or using Vitest:

```bash
npm test
```

## Usage

### Registering Recycled Materials

Users can register recycled plastic batches by specifying the material type, weight in kilograms, and origin location:

```clarity
(contract-call? .CycleProof register-material u1 u100 "Facility-A, City")
```

Parameters:
- `material-type`: uint (1-7, corresponding to plastic resin codes)
- `weight-kg`: uint (weight in kilograms, must be greater than 0)
- `origin-location`: string-ascii (max 64 characters)

Returns: Material ID on success

### Verifying and Minting Tokens

Authorized verifiers can verify material batches and automatically mint tokens:

```clarity
(contract-call? .CycleProof verify-and-mint u1)
```

This mints 10 CYCLE tokens per kilogram to the material owner.

### Transferring Tokens

```clarity
(contract-call? .CycleProof transfer u500 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 none)
```

Or with a memo:

```clarity
(contract-call? .CycleProof transfer u500 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 (some 0x48656C6C6F))
```

### Burning Tokens

```clarity
(contract-call? .CycleProof burn u100)
```

### Querying Data

```clarity
;; Get token balance
(contract-call? .CycleProof get-balance 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)

;; Get material details
(contract-call? .CycleProof get-material u1)

;; Get user statistics
(contract-call? .CycleProof get-user-stats tx-sender)

;; Get global metrics
(contract-call? .CycleProof get-global-metrics)

;; Get material type statistics
(contract-call? .CycleProof get-material-type-stats u1)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `register-material` | `material-type: uint`, `weight-kg: uint`, `origin-location: string-ascii` | Register a new recycled material batch |
| `verify-and-mint` | `material-id: uint` | Verify a material batch and mint tokens to owner |
| `transfer` | `amount: uint`, `sender: principal`, `recipient: principal`, `memo: optional buff` | Transfer CYCLE tokens |
| `add-verifier` | `verifier: principal` | Add an authorized verifier (owner only) |
| `remove-verifier` | `verifier: principal` | Remove an authorized verifier (owner only) |
| `burn` | `amount: uint` | Burn tokens from caller's balance |

### Read-Only Functions

| Function | Parameters | Returns |
|----------|------------|---------|
| `get-balance` | `account: principal` | Token balance |
| `get-total-supply` | none | Total token supply |
| `get-name` | none | Token name ("CycleProof Token") |
| `get-symbol` | none | Token symbol ("CYCLE") |
| `get-decimals` | none | Token decimals (0) |
| `get-material` | `material-id: uint` | Material batch details |
| `get-user-stats` | `user: principal` | User recycling statistics |
| `get-material-type-stats` | `material-type: uint` | Statistics by material type |
| `get-global-metrics` | none | Global recycling metrics |
| `get-total-materials` | none | Total registered materials count |
| `is-verifier` | `address: principal` | Check if address is authorized verifier |
| `get-verifiers` | none | List of authorized verifiers |
| `get-material-type-name` | `material-type: uint` | Human-readable material type name |

### Data Structures

#### Recycled Material Record

```clarity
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
```

#### User Statistics

```clarity
{
    total-weight: uint,
    total-batches: uint,
    total-tokens-earned: uint
}
```

#### Material Type Statistics

```clarity
{
    total-weight: uint,
    total-batches: uint
}
```

## Deployment

### Local Development (Devnet)

1. Start the Clarinet console:

```bash
cd CycleProof_contract
clarinet console
```

2. Deploy and interact with the contract in the REPL.

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Deploy to testnet:

```bash
clarinet deployments apply --testnet
```

3. Monitor the deployment transaction on the [Stacks Explorer](https://explorer.stacks.co/?chain=testnet)

### Mainnet Deployment

1. Ensure thorough testing on testnet

2. Configure `settings/Mainnet.toml` with appropriate settings

3. Deploy to mainnet:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment Setup

1. Add authorized verifiers:

```clarity
(contract-call? .CycleProof add-verifier 'SP_VERIFIER_ADDRESS)
```

2. Verify the contract state:

```clarity
(contract-call? .CycleProof get-verifiers)
(contract-call? .CycleProof get-global-metrics)
```

## Security Notes

### Access Control

- **Contract Owner**: The deployer address becomes the permanent contract owner with exclusive rights to manage verifiers
- **Authorized Verifiers**: Limited to 10 addresses; can verify materials and trigger token minting
- **General Users**: Can register materials, transfer tokens, and query data

### Important Considerations

1. **Immutable Owner**: The contract owner is set at deployment and cannot be changed. Ensure the deploying wallet is properly secured.

2. **Verifier Limit**: The contract supports a maximum of 10 verifiers. Plan verifier management accordingly.

3. **No Pause Mechanism**: The contract does not include a pause function. Once deployed, it cannot be stopped.

4. **Token Minting**: Tokens can only be minted through the verification process. There is no arbitrary minting function.

5. **Material Data Permanence**: Registered material records cannot be deleted or modified after creation.

6. **Verification Finality**: Once a material batch is verified, it cannot be unverified or re-verified.

### Audit Recommendations

Before mainnet deployment, consider:

- Professional smart contract audit
- Extensive testnet testing with realistic scenarios
- Community review of contract logic
- Verification of all mathematical operations for overflow handling

### Best Practices

- Store the contract owner private key securely (hardware wallet recommended)
- Implement off-chain verification processes before on-chain verification
- Monitor verifier activity through event logs
- Regularly audit the list of authorized verifiers
- Back up all deployment configurations and transaction records

## License

This project is licensed under the MIT License. See the LICENSE file for details.
