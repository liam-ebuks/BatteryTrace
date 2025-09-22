# BatteryTrace

A comprehensive supply chain tracking smart contract for battery manufacturing and recycling built on the Stacks blockchain using Clarity.

## Overview

BatteryTrace provides end-to-end traceability for batteries throughout their complete lifecycle, from manufacturing to recycling. The system ensures transparency, accountability, and regulatory compliance in the battery supply chain by recording all movements, transfers, and status changes on the blockchain.

## Features

- **Complete Lifecycle Tracking**: Monitor batteries from manufacturing through recycling
- **Multi-Stage Supply Chain**: Support for 6 distinct lifecycle stages
- **Role-Based Access Control**: Authorized actors for different supply chain stages
- **Immutable Event Logging**: All transfers and status changes permanently recorded
- **Recycling Documentation**: Detailed tracking of materials recovery and disposal methods
- **Stage Validation**: Enforced progression rules to prevent invalid state transitions
- **Actor Authorization**: Granular permissions for manufacturers, distributors, retailers, and recyclers

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity 2.0
- **Contract Version**: 1.0.0
- **Epoch**: 2.5
- **Development Framework**: Clarinet

## Battery Lifecycle Stages

1. **Manufactured** (Stage 1): Initial production at manufacturing facility
2. **Distributed** (Stage 2): Transfer to distribution network
3. **Sold** (Stage 3): Retail sale to end customer
4. **In Use** (Stage 4): Active usage period
5. **Collected** (Stage 5): Collection for recycling
6. **Recycled** (Stage 6): Final recycling and material recovery

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0+
- [Node.js](https://nodejs.org/) v16+
- [Stacks CLI](https://docs.stacks.co/docs/command-line-interface)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd BatteryTrace
```

2. Navigate to the contract directory:
```bash
cd BatteryTrace_contract
```

3. Install dependencies:
```bash
npm install
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
clarinet test
```

## Usage Examples

### 1. Authorize Supply Chain Actors

Before any operations, the contract owner must authorize actors for specific stages:

```clarity
;; Authorize a manufacturer
(contract-call? .BatteryTrace authorize-actor
  'SP1234...MANUFACTURER
  "manufacturer"
  (list u1))  ;; Authorized for STAGE-MANUFACTURED

;; Authorize a distributor
(contract-call? .BatteryTrace authorize-actor
  'SP5678...DISTRIBUTOR
  "distributor"
  (list u2))  ;; Authorized for STAGE-DISTRIBUTED

;; Authorize a recycler
(contract-call? .BatteryTrace authorize-actor
  'SP9ABC...RECYCLER
  "recycler"
  (list u6))  ;; Authorized for STAGE-RECYCLED
```

### 2. Manufacture a Battery

Manufacturers can create new battery records:

```clarity
(contract-call? .BatteryTrace manufacture-battery
  "Model-X-2024"
  "Lithium-ion NMC811"
  u5000)  ;; 5000 mAh capacity
```

### 3. Transfer Battery Through Supply Chain

Transfer batteries between authorized actors:

```clarity
;; Transfer from manufacturer to distributor
(contract-call? .BatteryTrace transfer-battery
  u1                              ;; battery-id
  u2                              ;; to-stage (DISTRIBUTED)
  'SP5678...DISTRIBUTOR           ;; new-owner
  (some "Distribution Center A")   ;; location
  (some "Bulk shipment #123"))    ;; notes
```

### 4. Recycle Battery

Record detailed recycling information:

```clarity
(contract-call? .BatteryTrace recycle-battery
  u1                                    ;; battery-id
  "Lithium: 95%, Cobalt: 90%, Nickel: 88%" ;; materials-recovered
  u91                                   ;; recovery-percentage
  "Hydrometallurgical processing")      ;; disposal-method
```

## Contract Functions Documentation

### Public Functions

#### `manufacture-battery`
Creates a new battery record in the system.
- **Parameters**: `model`, `chemical-composition`, `capacity-mah`
- **Authorization**: Manufacturers only
- **Returns**: Battery ID on success

#### `transfer-battery`
Transfers battery to next stage in supply chain.
- **Parameters**: `battery-id`, `to-stage`, `new-owner`, `location`, `notes`
- **Authorization**: Current owner or stage-authorized actor
- **Returns**: Boolean success indicator

#### `recycle-battery`
Records battery recycling with detailed information.
- **Parameters**: `battery-id`, `materials-recovered`, `recovery-percentage`, `disposal-method`
- **Authorization**: Recyclers only
- **Returns**: Boolean success indicator

#### `authorize-actor`
Authorizes an actor for specific supply chain stages.
- **Parameters**: `actor`, `actor-type`, `authorized-stages`
- **Authorization**: Contract owner only
- **Returns**: Boolean success indicator

#### `deactivate-actor`
Deactivates an authorized actor.
- **Parameters**: `actor`
- **Authorization**: Contract owner only
- **Returns**: Boolean success indicator

### Read-Only Functions

#### `get-battery`
Retrieves complete battery information.
- **Parameters**: `battery-id`
- **Returns**: Battery data map or none

#### `get-recycling-data`
Retrieves recycling information for a battery.
- **Parameters**: `battery-id`
- **Returns**: Recycling data map or none

#### `get-supply-chain-event`
Retrieves specific supply chain event.
- **Parameters**: `event-id`
- **Returns**: Event data map or none

#### `is-authorized-for-stage`
Checks if actor is authorized for a specific stage.
- **Parameters**: `actor`, `stage`
- **Returns**: Boolean authorization status

#### `get-actor-authorization`
Retrieves actor authorization information.
- **Parameters**: `actor`
- **Returns**: Authorization data map or none

#### `get-battery-count`
Returns total number of batteries in system.
- **Returns**: Current battery count

#### `get-event-count`
Returns total number of supply chain events.
- **Returns**: Current event count

## Data Structures

### Battery Record
```clarity
{
  manufacturer: principal,
  model: (string-ascii 50),
  manufacture-date: uint,
  chemical-composition: (string-ascii 100),
  capacity-mah: uint,
  current-stage: uint,
  current-owner: principal,
  created-at: uint
}
```

### Supply Chain Event
```clarity
{
  battery-id: uint,
  from-stage: uint,
  to-stage: uint,
  actor: principal,
  timestamp: uint,
  location: (optional (string-ascii 100)),
  notes: (optional (string-ascii 200))
}
```

### Recycling Data
```clarity
{
  recycler: principal,
  recycling-date: uint,
  materials-recovered: (string-ascii 200),
  recovery-percentage: uint,
  disposal-method: (string-ascii 100)
}
```

## Deployment Guide

### Testnet Deployment

1. Configure Clarinet for testnet:
```bash
clarinet integrate
```

2. Deploy to testnet:
```bash
clarinet deploy --testnet
```

### Mainnet Deployment

1. Update mainnet configuration in `settings/Mainnet.toml`

2. Deploy to mainnet:
```bash
clarinet deploy --mainnet
```

3. Verify deployment:
```bash
stx call_read_only_function <contract-address> BatteryTrace get-battery-count
```

## Security Considerations

### Access Control
- Contract owner has exclusive authority over actor authorization
- Role-based permissions prevent unauthorized operations
- Stage progression validation prevents invalid state transitions

### Data Integrity
- All supply chain events are immutably recorded
- Timestamps are derived from blockchain time
- Battery ownership is strictly tracked and validated

### Error Handling
- Comprehensive error codes for all failure scenarios
- Input validation for all public functions
- Safe arithmetic operations to prevent overflow

### Best Practices
- Regularly audit authorized actors
- Monitor for unusual transaction patterns
- Implement additional off-chain verification for critical operations
- Consider multi-signature requirements for high-value batteries

## Error Codes

- `u100`: Owner-only operation attempted by non-owner
- `u101`: Requested resource not found
- `u102`: Resource already exists
- `u103`: Unauthorized operation attempt
- `u104`: Invalid status provided
- `u105`: Invalid stage transition attempted
- `u999`: Internal error (blockchain time unavailable)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Implement changes with tests
4. Submit a pull request

## License

This project is licensed under the terms specified in the repository license file.

## Support

For technical support or questions about the BatteryTrace smart contract, please open an issue in the repository or contact the development team.