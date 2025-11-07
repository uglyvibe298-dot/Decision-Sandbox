## Overview

This pull request introduces the core smart contract functionality for the Decision-Sandbox system, implementing two complementary contracts that enable safe, reversible decision-making on the Stacks blockchain.

## Changes

### Smart Contracts Added

#### 1. `reversible-defaults.clar` (262 lines)

A Clarity smart contract that implements automatic rollback functionality for trial decisions.

**Key Features:**
- **Automatic Rollback Timers**: Trials automatically revert to original values after expiration
- **Trial Management**: Create, monitor, and manage multiple trials with unique IDs
- **Force Rollback**: Manual rollback capability for trial owners
- **Trial Extension**: Ability to extend active trials before expiration
- **History Tracking**: Complete audit trail of all trial activities
- **Contract Statistics**: Real-time metrics for trials and rollbacks

**Public Functions:**
- `create-trial`: Initialize new trial with auto-rollback timer
- `check-and-rollback`: Automatically rollback expired trials
- `force-rollback`: Manually trigger rollback before expiration
- `extend-trial`: Extend trial duration for active trials
- `get-current-value`: Retrieve current effective value for a trial
- `cleanup-expired-trials`: Batch process for cleaning up multiple expired trials

**Read-Only Functions:**
- `get-trial-info`: Retrieve complete trial information
- `get-trial-status`: Check current trial status (active/inactive/expired)
- `is-trial-expired`: Boolean check for trial expiration
- `get-remaining-blocks`: Calculate blocks remaining until expiration
- `get-contract-stats`: Access contract-level statistics
- `get-trial-history`: Query historical trial records

#### 2. `try-then-commit.clar` (296 lines)

A Clarity smart contract that requires explicit user commitment after reviewing trial data.

**Key Features:**
- **Explicit Commitment Model**: Changes only become permanent after manual approval
- **Minimum Trial Duration**: Enforced waiting period before commitment is allowed
- **Commitment Cooldown**: Additional safety period to prevent hasty decisions
- **Trial Metrics**: Track success/failure data points during trial period
- **Trial Cancellation**: Ability to cancel trials and revert to original state
- **Commitment History**: Complete record of all committed trials

**Public Functions:**
- `start-trial`: Begin new trial with defined parameters
- `commit-trial`: Finalize trial and make changes permanent
- `cancel-trial`: Abort trial and discard changes
- `record-trial-result`: Log success/failure metrics during trial
- `get-final-value`: Retrieve final committed or original value

**Read-Only Functions:**
- `get-trial-info`: Fetch complete trial details
- `get-trial-metrics`: Access trial performance metrics
- `get-commitment`: Query commitment records by owner
- `can-commit`: Check if trial is eligible for commitment
- `get-trial-progress`: Monitor trial progression and timing
- `get-contract-stats`: View contract-level statistics

### Configuration Updates

- **Clarinet.toml**: Updated with both contract definitions
- **Test Files**: Scaffolding for TypeScript unit tests created for both contracts

## Technical Details

### Data Structures

**reversible-defaults:**
- Trial map with owner, values, blocks, status, and metadata
- Trial history tracking with outcomes
- Counters for trials and rollbacks

**try-then-commit:**
- Trial map with extended metadata and commitment tracking
- Trial metrics for success/failure analysis
- Commitment records linked to owners
- Multiple counters for comprehensive statistics

### Safety Features

- **Authorization Checks**: Only trial owners can modify their trials
- **Time Validation**: Enforced minimum and maximum duration constraints
- **State Management**: Strict status checks prevent invalid operations
- **Value Limits**: Maximum value constraints to prevent overflow
- **Cooldown Periods**: Built-in delays to encourage thoughtful decisions

### Error Handling

Both contracts implement comprehensive error codes:
- Authorization errors (u100-u108, u200-u208)
- State validation errors
- Timing constraint violations
- Data validation failures

## Testing

Contracts validated with `clarinet check`:
- ✔ 2 contracts checked
- All syntax validation passed
- Ready for integration testing

## Code Quality

- **Line Count**: 
  - reversible-defaults: 262 lines
  - try-then-commit: 296 lines
  - Total: 558 lines of Clarity code
- **Code Style**: Clean, well-commented, following Clarity best practices
- **No External Dependencies**: Self-contained contracts with no trait usage
- **No Cross-Contract Calls**: Independent functionality for maximum reliability

## Use Cases

### reversible-defaults
- Testing configuration changes with automatic safety net
- Time-bound experiments that auto-revert
- A/B testing with automatic rollback
- Risk mitigation for production changes

### try-then-commit
- Feature rollouts requiring explicit approval
- Changes needing stakeholder review
- Data-driven decisions based on trial metrics
- Critical updates requiring deliberate commitment

## Impact

This implementation provides a robust foundation for safe decision-making in decentralized applications. Users can:

1. Test changes without permanent consequences
2. Gather data during trial periods
3. Make informed commit decisions
4. Maintain complete audit trails
5. Automatically protect against forgotten trials

## Next Steps

After merge, the recommended follow-up tasks include:

- [ ] Comprehensive TypeScript unit test implementation
- [ ] Integration testing between contracts
- [ ] Performance benchmarking on testnet
- [ ] Security audit of contract logic
- [ ] Documentation of common usage patterns
- [ ] Example dApp integration guide

## Notes

- All contracts use LF line endings for Clarinet compatibility
- Block height references use `stacks-block-height` for proper Clarity syntax
- Contracts are designed to be deployed independently
- No token functionality included (by design)
- String sizes optimized for gas efficiency

---

**Checklist:**
- [x] Contracts pass `clarinet check`
- [x] Code follows Clarity conventions
- [x] 150+ lines per contract requirement met
- [x] No cross-contract calls or traits
- [x] Comprehensive error handling
- [x] Read-only functions for data access
- [x] Public functions for state modification
- [x] Comments and documentation included
