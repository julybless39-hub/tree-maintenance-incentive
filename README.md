
## Overview

This system creates a transparent and automated way to incentivize environmental conservation by distributing tokens to individuals who successfully plant and maintain trees over time. The contract tracks tree registration, verification checkpoints, and token rewards based on tree survival rates.

## Core Features

### Tree Registration
- Register newly planted trees with location metadata
- Assign unique identifiers to each tree
- Track planter ownership and responsibility
- Record initial planting date and species information

### Verification System
- Multi-stage verification checkpoints (30, 90, 180, 365 days)
- Authorized verifier roles for field inspections
- Health status tracking for each tree
- Immutable verification history

### Token Rewards
- Progressive reward structure based on survival milestones
- Automatic distribution upon successful verification
- Bonus multipliers for native species and difficult climates
- Accumulated rewards tracking per planter

### Governance
- Admin controls for verifier authorization
- Configurable reward parameters
- Emergency pause functionality
- Transparent audit trail

## Technical Architecture

Built on the Stacks blockchain using Clarity smart contracts, ensuring:
- Immutable verification records
- Transparent reward distribution
- Decentralized validation process
- No intermediary dependencies

## Verification Checkpoints

1. **Initial Registration** (Day 0): Tree planted and recorded
2. **First Check** (Day 30): Early survival verification - 10 tokens
3. **Second Check** (Day 90): Establishment phase - 25 tokens
4. **Third Check** (Day 180): Growth phase - 50 tokens
5. **Final Check** (Day 365): One year survival - 100 tokens

**Total Potential Rewards**: 185 tokens per tree

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for deployment
- Node.js for testing environment

### Installation

```bash
clarinet check
clarinet test
```

### Contract Deployment

Deploy to testnet or mainnet using Clarinet console or deployment plans.

## Usage Examples

### Register a Tree
Planters submit tree information including GPS coordinates, species, and planting date.

### Verify Tree Health
Authorized verifiers conduct field visits and record tree health status at designated checkpoints.

### Claim Rewards
Upon successful verification, tokens are automatically credited to the planter's account.

## Data Structures

- **Trees**: Complete registry with health status and verification history
- **Planters**: Accumulated statistics and reward balances
- **Verifiers**: Authorized personnel with verification counts
- **Checkpoints**: Timestamped verification events

## Security Considerations

- Only authorized verifiers can submit health confirmations
- Tree ownership is immutable after registration
- Verification timestamps prevent backdating
- Admin functions protected by contract deployer principal

## Future Enhancements

- Integration with satellite imagery for automated verification
- Carbon credit conversion mechanisms
- Community voting on verifier credentials
- Mobile app for field verification
- Species-specific reward adjustments

## License

MIT License - Open source for environmental impact

## Contributing

This project supports global reforestation efforts. Contributions welcome for feature enhancements and verification protocol improvements.
