# Small-Talk-Autopilot

A Clarity smart contract system that generates weather-adjacent commentary with zero awkward silences, providing conversational navigation and graceful exit strategies.

## Overview

Small-Talk-Autopilot is a blockchain-based conversation management system designed to help users navigate social interactions with ease. The system consists of two core smart contracts that work together to manage conversation topics and provide escape routes from uncomfortable discussions.

## Description

Generates weather-adjacent commentary with zero awkward silences.

## Features

- **Topic Safety Navigation**: Keeps conversations away from sports teams you don't follow
- **Graceful Exit Planning**: Finds the nearest 'anyway, I should...' escape ramp
- Blockchain-based conversation state management
- Immutable conversation history
- Decentralized topic validation

## Smart Contracts

### 1. topic-safezone-navigator
Keeps conversation away from sports teams you don't follow. This contract manages safe conversation topics and filters out potentially awkward subjects.

**Key Functions:**
- Topic registration and validation
- Safe zone boundary management
- Topic risk assessment
- Real-time conversation routing

### 2. graceful-exit-plotter
Finds the nearest 'anyway, I should...' escape ramp. This contract provides intelligent exit strategies for conversations.

**Key Functions:**
- Exit phrase generation
- Timing optimization
- Context-aware escape routes
- Natural conversation termination

## Architecture

The system uses Clarity smart contracts deployed on the Stacks blockchain, ensuring:
- Transparency in conversation management rules
- Immutable topic safety records
- Decentralized validation of conversation states
- Secure storage of user preferences

## Technology Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Development Framework**: Clarinet
- **Testing**: Clarinet Test Framework

## Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js (for testing utilities)
- Git

## Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Small-Talk-Autopilot

# Check contract syntax
clarinet check
```

## Usage

### Development

```bash
# Create a new contract
clarinet contract new <contract-name>

# Check all contracts
clarinet check

# Run tests
clarinet test
```

### Deployment

```bash
# Deploy to devnet
clarinet integrate

# Deploy to testnet (configure settings/Testnet.toml first)
clarinet deploy --testnet
```

## Contract Interactions

### Topic Safezone Navigator

```clarity
;; Register a safe topic
(contract-call? .topic-safezone-navigator register-safe-topic "weather")

;; Check if a topic is safe
(contract-call? .topic-safezone-navigator is-topic-safe "sports")
```

### Graceful Exit Plotter

```clarity
;; Request an exit phrase
(contract-call? .graceful-exit-plotter get-exit-phrase)

;; Log a successful exit
(contract-call? .graceful-exit-plotter record-exit u1)
```

## Testing

Run the test suite:

```bash
clarinet test
```

## Configuration

Edit `Clarinet.toml` to configure:
- Contract deployment order
- Network settings
- Account configurations

Network-specific settings in:
- `settings/Devnet.toml`
- `settings/Testnet.toml`
- `settings/Mainnet.toml`

## Project Structure

```
Small-Talk-Autopilot/
├── contracts/          # Clarity smart contracts
├── tests/             # Contract tests
├── settings/          # Network configurations
├── Clarinet.toml      # Project configuration
├── package.json       # Node dependencies
└── README.md          # This file
```

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Run `clarinet check` to validate
5. Submit a pull request

## Security Considerations

- All contracts undergo syntax validation
- Test coverage for critical functions
- Immutable conversation rules prevent tampering
- Decentralized validation ensures fairness

## License

MIT License

## Contact

For questions or support, please open an issue in the repository.

## Roadmap

- [ ] Enhanced topic detection algorithms
- [ ] Multi-language support for exit phrases
- [ ] Integration with social platforms
- [ ] Advanced conversation analytics
- [ ] Mobile SDK for real-time assistance

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain.
