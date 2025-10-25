# Institutional Gateway Smart Contract

## Overview

The Institutional Gateway is a compliance-first smart contract built on the Stacks blockchain that enables traditional finance institutions to access Bitcoin options exposure through a regulated-friendly Layer 2 solution. This contract serves as an alternative to offshore exchanges, providing institutional-grade infrastructure with built-in compliance mechanisms.

## Purpose

Traditional financial institutions face significant barriers when seeking exposure to crypto derivatives:
- Regulatory uncertainty with offshore exchanges
- Lack of KYC/AML compliance frameworks
- Limited institutional-grade infrastructure
- Custody and settlement concerns

This smart contract addresses these challenges by providing a regulated gateway that maintains compliance standards while enabling institutions to participate in Bitcoin options markets.

## Architecture

### Core Components

**Whitelisting System**
- Institutions must be explicitly whitelisted by the contract administrator
- Prevents unauthorized access to the platform
- Provides a controlled entry point for verified entities

**KYC Verification**
- Each institution has a KYC status record
- Tracks verification status, jurisdiction, and tier level
- Required before any trading activity

**Options Positions**
- Supports CALL and PUT options
- Tracks strike price, expiry, size, and collateral
- Maintains position history and status

**Risk Management**
- Configurable minimum collateral ratios
- Collateral health monitoring
- Position-level risk assessment

## Contract Constants

```clarity
err-owner-only (u100) - Action requires contract owner privileges
err-not-authorized (u101) - User not authorized for this action
err-not-whitelisted (u102) - Institution not whitelisted
err-kyc-required (u103) - KYC verification required
err-insufficient-collateral (u104) - Collateral below minimum requirement
err-position-not-found (u105) - Position does not exist
err-invalid-amount (u106) - Invalid amount provided
```

## Configuration

**Minimum Collateral Ratio**: 150% (default)
- Ensures adequate backing for all positions
- Adjustable by contract owner

**Platform Fee**: 10 basis points (0.10%, default)
- Applied to position openings
- Adjustable by contract owner

## Administrative Functions

### add-to-whitelist
Adds an institution to the approved whitelist.

**Parameters:**
- `institution` (principal) - The institution's wallet address

**Access:** Contract owner only

**Returns:** `(ok bool)`

### remove-from-whitelist
Removes an institution from the whitelist.

**Parameters:**
- `institution` (principal) - The institution's wallet address

**Access:** Contract owner only

**Returns:** `(ok bool)`

### update-kyc
Updates or sets KYC information for an institution.

**Parameters:**
- `institution` (principal) - The institution's wallet address
- `jurisdiction` (string-ascii 3) - Three-letter country code (e.g., "USA", "GBR")
- `tier` (uint) - Institution tier level

**Access:** Contract owner only

**Returns:** `(ok bool)`

### set-min-collateral-ratio
Updates the minimum collateral ratio requirement.

**Parameters:**
- `new-ratio` (uint) - New collateral ratio (e.g., 150 for 150%)

**Access:** Contract owner only

**Returns:** `(ok bool)`

### set-platform-fee
Updates the platform fee in basis points.

**Parameters:**
- `new-fee-bps` (uint) - New fee in basis points (e.g., 10 for 0.10%)

**Access:** Contract owner only

**Returns:** `(ok bool)`

## Institution Functions

### open-option-position
Opens a new options position.

**Parameters:**
- `option-type` (string-ascii 4) - "CALL" or "PUT"
- `strike-price` (uint) - Strike price in smallest unit
- `expiry` (uint) - Expiry block height or timestamp
- `size` (uint) - Position size
- `premium` (uint) - Premium/collateral amount

**Requirements:**
- Institution must be whitelisted
- KYC must be verified
- Premium must meet minimum collateral requirements
- Size must be greater than zero

**Returns:** `(ok position-id)`

### close-position
Closes an active options position.

**Parameters:**
- `position-id` (uint) - ID of the position to close

**Requirements:**
- Caller must be the position owner
- Position must be active

**Returns:** `(ok bool)`

### add-collateral
Adds additional collateral to an existing position.

**Parameters:**
- `position-id` (uint) - ID of the position
- `amount` (uint) - Amount of collateral to add

**Requirements:**
- Caller must be the position owner
- Position must be active
- Amount must be greater than zero

**Returns:** `(ok bool)`

## Read-Only Functions

### get-min-collateral-ratio
Returns the current minimum collateral ratio.

**Returns:** `(ok uint)`

### get-platform-fee
Returns the current platform fee in basis points.

**Returns:** `(ok uint)`

### is-whitelisted
Checks if an institution is whitelisted.

**Parameters:**
- `institution` (principal)

**Returns:** `bool`

### get-kyc-status
Retrieves KYC information for an institution.

**Parameters:**
- `institution` (principal)

**Returns:** `(ok (optional {verified: bool, jurisdiction: string-ascii 3, tier: uint}))`

### get-position
Retrieves details of a specific position.

**Parameters:**
- `position-id` (uint)

**Returns:** `(ok (optional position-data))`

### get-institution-positions
Retrieves all position IDs for an institution.

**Parameters:**
- `institution` (principal)

**Returns:** `(ok (list 100 uint))`

### get-collateral-ratio
Calculates the collateral ratio for a position.

**Parameters:**
- `position-id` (uint)

**Returns:** `(ok uint)` - Ratio as a percentage (e.g., 150 for 150%)

## Data Structures

### KYC Status
```clarity
{
  verified: bool,
  jurisdiction: (string-ascii 3),
  tier: uint
}
```

### Option Position
```clarity
{
  institution: principal,
  option-type: (string-ascii 4),
  strike-price: uint,
  expiry: uint,
  collateral: uint,
  size: uint,
  premium-paid: uint,
  active: bool
}
```

## Usage Example

### For Contract Administrator

1. Deploy the contract
2. Whitelist an institution:
   ```clarity
   (contract-call? .institutional-gateway add-to-whitelist 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
   ```
3. Update KYC status:
   ```clarity
   (contract-call? .institutional-gateway update-kyc 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7 "USA" u1)
   ```

### For Institutions

1. Verify whitelisting status:
   ```clarity
   (contract-call? .institutional-gateway is-whitelisted tx-sender)
   ```
2. Open an options position:
   ```clarity
   (contract-call? .institutional-gateway open-option-position "CALL" u50000 u1000000 u100 u15000)
   ```
3. Monitor position health:
   ```clarity
   (contract-call? .institutional-gateway get-collateral-ratio u1)
   ```
4. Add collateral if needed:
   ```clarity
   (contract-call? .institutional-gateway add-collateral u1 u5000)
   ```
5. Close position:
   ```clarity
   (contract-call? .institutional-gateway close-position u1)
   ```

## Security Considerations

**Access Control**
- Administrative functions restricted to contract owner
- Position management restricted to position owners
- Whitelisting prevents unauthorized access

**Collateral Requirements**
- Minimum collateral ratio enforced on position opening
- Institutions can add collateral at any time
- Collateral ratio can be monitored for risk management

**KYC Compliance**
- All trading requires verified KYC status
- Jurisdiction tracking for regulatory compliance
- Tier system for different institution classifications

## Limitations

**Position Limits**
- Each institution can hold up to 100 positions
- This limit can be adjusted by modifying the list size in the contract

**Collateral Management**
- Contract does not automatically liquidate undercollateralized positions
- Manual monitoring and management required
- Consider implementing automated liquidation mechanisms for production use

**Settlement**
- Contract tracks positions but does not implement automatic settlement
- Settlement mechanisms should be implemented based on specific requirements

## Deployment

1. Deploy the contract to Stacks blockchain
2. Contract owner is automatically whitelisted and KYC verified
3. Configure minimum collateral ratio if different from default
4. Configure platform fee if different from default
5. Begin onboarding institutions through whitelisting and KYC processes

## Future Enhancements

Potential improvements for production deployment:

- Automated liquidation engine for undercollateralized positions
- Integration with price oracles for mark-to-market calculations
- Settlement mechanisms for expired options
- Multi-signature administrative controls
- Time-locked position modifications
- Batch position management
- Advanced reporting and analytics functions
- Integration with traditional finance settlement systems

## Compliance Notes

This contract provides infrastructure for regulated access but should be deployed in conjunction with:

- Legal framework for options trading
- Regulatory approval in target jurisdictions
- Custody solutions for underlying assets
- Audit trails and reporting systems
- Dispute resolution mechanisms

## Support

For questions, issues, or contributions related to this smart contract, please refer to the project repository or contact the development team.
