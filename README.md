# Decision-Sandbox

**Test decisions with reversible trials**

## Overview

Decision-Sandbox is a Clarity smart contract system designed to enable reversible decision-making on the Stacks blockchain. The project provides a framework for testing changes with built-in rollback mechanisms, allowing users to experiment safely before committing to permanent actions.

## Project Description

This project implements two complementary smart contracts that work together to provide flexible, trial-based decision management:

### Core Concepts

- **Reversible Trials**: Apply changes that automatically revert after a specified time period
- **Explicit Commitment**: Test changes in a sandbox environment before finalizing
- **Time-Based Safety**: Built-in timer mechanisms prevent premature commitment
- **State Management**: Track trial status, rollback conditions, and commitment history

## Smart Contracts

### 1. reversible-defaults

This contract applies changes with automatic rollback timers. Key features include:

- **Auto-Rollback Timers**: Changes automatically revert after a specified duration
- **Trial State Tracking**: Monitor active trials and their expiration times
- **Emergency Rollback**: Manual rollback capabilities for critical situations
- **State Restoration**: Restore previous states when trials expire

### 2. try-then-commit

This contract requires explicit commitment after reviewing trial data. Key features include:

- **Trial Periods**: Define testing windows for proposed changes
- **Explicit Approval**: Changes only become permanent after user confirmation
- **Trial Data Storage**: Maintain complete history of trial outcomes
- **Commitment Guards**: Prevent accidental premature commits

## Use Cases

- **Configuration Testing**: Test new system configurations safely
- **Parameter Tuning**: Experiment with different parameter values
- **Feature Rollouts**: Trial new features before full deployment
- **Risk Mitigation**: Reduce the impact of incorrect decisions
- **A/B Testing**: Compare different approaches in a controlled manner

## Technical Architecture

The Decision-Sandbox system uses Clarity smart contracts deployed on the Stacks blockchain. Both contracts maintain independent state and use block height for time-based operations.

### Key Components

- **Trial Management**: Create, monitor, and manage trial states
- **Rollback Mechanisms**: Automatic and manual rollback capabilities
- **Commitment Logic**: Validation and enforcement of commitment rules
- **State Persistence**: Reliable storage of trial history and outcomes

## Getting Started

### Prerequisites

- [Clarinet](https://docs.hiro.so/clarinet) - Clarity smart contract development tool
- [Node.js](https://nodejs.org/) - JavaScript runtime for testing
- [Git](https://git-scm.com/) - Version control system

### Installation

```bash
# Clone the repository
git clone https://github.com/uglyvibe298-dot/Decision-Sandbox.git

# Navigate to project directory
cd Decision-Sandbox

# Install dependencies
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Start local development environment
clarinet console
```

## Contract API

### reversible-defaults

**Public Functions:**
- `create-trial`: Initialize a new trial with auto-rollback
- `check-trial-status`: Query current trial state
- `force-rollback`: Manually trigger rollback
- `get-trial-info`: Retrieve detailed trial information

### try-then-commit

**Public Functions:**
- `start-trial`: Begin a new trial period
- `commit-trial`: Finalize trial and apply changes permanently
- `cancel-trial`: Abort trial and discard changes
- `get-trial-data`: Access trial results and metrics

## Testing

The project includes comprehensive test coverage for all contract functions:

```bash
# Run all tests
npm test

# Run specific test file
npm test -- reversible-defaults.test.ts
```

## Security Considerations

- **Time-Lock Safety**: Trials cannot be committed before minimum duration
- **Ownership Validation**: Only authorized principals can modify trials
- **State Immutability**: Committed changes are permanently recorded
- **Error Handling**: Comprehensive error codes for all failure scenarios

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Acknowledgments

- Built with [Clarinet](https://docs.hiro.so/clarinet)
- Deployed on [Stacks Blockchain](https://www.stacks.co/)
- Inspired by the need for safe, reversible decision-making in decentralized systems

## Contact

- GitHub: [@uglyvibe298-dot](https://github.com/uglyvibe298-dot)
- Project Link: [https://github.com/uglyvibe298-dot/Decision-Sandbox](https://github.com/uglyvibe298-dot/Decision-Sandbox)

## Roadmap

- [ ] Add multi-signature trial approval
- [ ] Implement trial templates
- [ ] Create web-based dashboard for trial management
- [ ] Add integration with governance systems
- [ ] Expand test coverage to 100%

---

**Note**: This project is for testing and development purposes. Always audit smart contracts before deploying to production environments.
