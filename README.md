# Stacks Loot Box Smart Contract

A secure, transparent, and fair loot box implementation built on the Stacks blockchain using Clarity smart contracts. This contract enables the creation and management of digital loot boxes with configurable rarity distributions and transparent randomization.

## Features

### Core Functionality
- **Multiple Loot Box Types**: Create different categories of loot boxes with unique pricing and rarity configurations
- **Transparent Randomization**: Uses Stacks VRF (Verifiable Random Function) for provably fair item generation
- **Rarity System**: Four-tier rarity system (Common, Rare, Epic, Legendary) with configurable drop rates
- **Inventory Tracking**: Comprehensive user inventory management with detailed statistics
- **Supply Management**: Configurable maximum supply per loot box type with automatic sold-out protection

### Security Features
- **Owner-only Administration**: Critical functions restricted to contract owner
- **Balance Protection**: Secure STX handling with proper balance checks
- **Input Validation**: Comprehensive validation of all user inputs and contract states
- **Overflow Protection**: Safe arithmetic operations throughout the contract

## Contract Architecture

### Data Structures

#### Loot Boxes
Each loot box type contains:
- Name and pricing information
- Supply limits and current availability
- Rarity distribution (percentages totaling 100%)
- Active/inactive status

#### User Inventory
Tracks per-user statistics:
- Total boxes opened
- Items received by rarity tier
- Complete purchase history

#### Purchase Records
Immutable records of all transactions:
- Block height of purchase
- Items received with rarity classification
- Permanent audit trail

## Installation & Deployment

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Stacks wallet for testnet/mainnet deployment
- Basic understanding of Clarity smart contracts

### Local Development

1. **Clone and Setup**
```bash
git clone repo
cd loot-box-implementation
clarinet check
```

2. **Run Tests**
```bash
clarinet test
```

3. **Local Console Testing**
```bash
clarinet console
```

### Deployment

#### Testnet Deployment
```bash
clarinet deploy --testnet
```

#### Mainnet Deployment
```bash
clarinet deploy --mainnet
```

## Usage Guide

### For Contract Owners

#### Creating Loot Boxes
```clarity
(contract-call? .lootbox create-loot-box 
    "Starter Pack"     ;; name
    u1000000           ;; price in microSTX (1 STX)
    u10000             ;; max supply
    u7000              ;; common rate (70%)
    u2000              ;; rare rate (20%)  
    u800               ;; epic rate (8%)
    u200)              ;; legendary rate (2%)
```

#### Managing Box Status
```clarity
;; Disable a loot box
(contract-call? .lootbox toggle-box-status u1)

;; Withdraw earnings
(contract-call? .lootbox withdraw-balance u5000000)
```

### For Players

#### Opening Loot Boxes
```clarity
(contract-call? .lootbox open-loot-box u1)
```

#### Checking Inventory
```clarity
(contract-call? .lootbox get-user-inventory tx-sender)
```

#### Viewing Available Boxes
```clarity
(contract-call? .lootbox get-loot-box u1)
```

## Rarity System

The contract implements a weighted random system with four tiers:

- **Common (70-80% typical)**: Basic items like "Iron Sword", "Health Potion"
- **Rare (15-25% typical)**: Valuable items like "Silver Ring", "Ruby Stone"  
- **Epic (3-10% typical)**: Powerful items like "Magic Staff", "Steel Armor"
- **Legendary (0.5-2% typical)**: Ultimate items like "Dragon Sword", "Phoenix Wing"

Rarity rates are configurable per loot box type and must total exactly 100% (10,000 basis points).

## Randomization Algorithm

The contract uses a multi-source entropy approach:
1. **VRF Seed**: Stacks blockchain's verifiable random function
2. **Block Time**: Timestamp of the previous block
3. **Box Counter**: Current box ID for additional uniqueness

This combination ensures truly random, non-predictable, and verifiable outcomes.

## Economic Model

### Revenue Distribution
- Contract owner receives 100% of loot box sales
- No additional fees or royalties
- Owner can withdraw earnings at any time

### Pricing Flexibility
- Each loot box type has independent pricing
- Prices set in microSTX (1 STX = 1,000,000 microSTX)
- No minimum or maximum price restrictions

## API Reference

### Public Functions

| Function | Description | Parameters | Access |
|----------|-------------|------------|---------|
| `create-loot-box` | Create new loot box type | name, price, supply, rarities | Owner only |
| `open-loot-box` | Purchase and open a loot box | box-id | Anyone |
| `toggle-box-status` | Enable/disable loot box sales | box-id | Owner only |
| `withdraw-balance` | Withdraw contract earnings | amount | Owner only |

### Read-Only Functions

| Function | Description | Parameters | Returns |
|----------|-------------|------------|---------|
| `get-loot-box` | Get loot box details | box-id | Box configuration |
| `get-user-inventory` | Get user's inventory | user-principal | Inventory stats |
| `get-purchase-history` | Get specific purchase | box-id, user | Purchase details |
| `get-contract-balance` | Get contract STX balance | none | Balance in microSTX |
| `get-total-boxes` | Get number of box types | none | Total count |

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | `err-owner-only` | Function restricted to contract owner |
| u101 | `err-not-enough-stx` | Insufficient STX balance |
| u102 | `err-box-not-found` | Invalid or inactive loot box ID |
| u103 | `err-insufficient-balance` | Contract has insufficient balance |
| u104 | `err-invalid-price` | Invalid price or rarity configuration |
| u105 | `err-box-sold-out` | Loot box has reached maximum supply |

## Security Considerations

### Randomness
- Uses Stacks VRF for cryptographically secure randomization
- Multiple entropy sources prevent prediction attacks
- All randomization is verifiable on-chain

### Economic Security  
- Proper balance checks prevent double-spending
- Owner withdrawal controls prevent fund drainage
- Supply limits prevent infinite minting

### Access Control
- Critical functions restricted to contract owner
- Input validation on all user-provided data
- State checks before all state modifications

## Testing

The contract includes comprehensive test coverage:

```bash
# Run all tests
clarinet test

# Run specific test file
clarinet test tests/lootbox_test.ts

# Check contract syntax
clarinet check
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Commit your changes
5. Open a Pull Request

## Support

For questions, issues, or contributions:
- Create an issue in this repository
- Join our Discord community
- Follow us on Twitter for updates
