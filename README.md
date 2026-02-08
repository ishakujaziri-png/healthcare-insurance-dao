A decentralized autonomous organization for collective healthcare coverage where members contribute funds to a shared pool and participate in democratic decision-making for medical claim approvals.

## Overview

This smart contract enables a community-driven healthcare insurance model built on the Stacks blockchain. Members stake STX tokens into a collective fund, submit medical claims with supporting documentation, and vote on whether claims should be approved for payout. The system operates transparently with configurable parameters and built-in safeguards.

## Core Features

### Membership Management
- Members join by staking a minimum amount of STX tokens
- Stake serves as commitment to the collective and voting weight
- Members can add additional funds to their contribution
- Withdrawal functionality with cooldown period to prevent abuse

### Claims Processing
- Members submit claims with amount requested and description
- Claims enter a pending state awaiting community review
- Voting period configurable by contract owner
- Multiple safeguards prevent duplicate claims and excessive requests

### Democratic Voting
- Each member votes to approve or reject claims
- Vote weight proportional to member's total contribution
- Claims require minimum approval threshold to pass
- Voting closes automatically after deadline
- Executed claims transfer funds directly to claimant

### Treasury Management
- Transparent tracking of total pooled funds
- Real-time balance monitoring
- Claim payouts deducted from shared pool
- Emergency pause functionality for contract owner

## Technical Architecture

### Data Structures
- **Members Map**: Tracks individual contributions and join timestamps
- **Claims Map**: Stores claim details, voting state, and execution status
- **Votes Map**: Records individual member votes on specific claims
- **Configuration**: Contract parameters for thresholds and timeframes

### Key Functions
- `join-dao`: Become a member with initial contribution
- `submit-claim`: Request funds for medical expenses
- `vote-on-claim`: Cast approval or rejection vote
- `execute-claim`: Finalize approved claims and distribute funds
- `add-contribution`: Increase personal stake in the pool
- `withdraw-stake`: Remove funds after cooldown period

### Security Measures
- Only members can submit claims and vote
- Duplicate voting prevented per claim
- Claims cannot exceed pool balance
- Cooldown periods prevent gaming the system
- Owner-controlled emergency pause mechanism

## Configuration Parameters

- **Minimum Stake**: 100 STX required to join
- **Voting Duration**: 1008 blocks (~7 days)
- **Approval Threshold**: 60% of weighted votes required
- **Withdrawal Cooldown**: 144 blocks (~1 day)
- **Maximum Claim Amount**: 100,000 STX per claim

## Usage Example

1. Join the DAO by calling `join-dao` with minimum stake
2. View member details with `get-member` queries
3. Submit medical claim using `submit-claim` with amount and details
4. Members review and vote using `vote-on-claim`
5. After voting period, execute approved claims with `execute-claim`
6. Monitor pool status with `get-pool-balance` and `get-dao-stats`

## Development

Built with Clarinet for local development and testing on Stacks blockchain.

### Requirements
- Clarinet CLI
- Stacks blockchain understanding
- Clarity smart contract knowledge

### Testing
Run `clarinet check` to validate contract syntax and structure.

## Governance

Contract owner maintains administrative privileges for:
- Emergency pause/unpause of contract operations
- Parameter adjustments for thresholds and timeframes
- Pool balance oversight and monitoring

## Future Enhancements

Potential upgrades could include:
- Reputation scoring for members
- Tiered membership levels
- Premium contribution rewards
- External oracle integration for claim verification
- Multi-signature approvals for large claims
- Automated recurring contributions
