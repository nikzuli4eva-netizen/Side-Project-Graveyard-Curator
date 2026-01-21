# Side-Project-Graveyard-Curator

Memorial service for abandoned repos with 3 commits from 2019

## Overview

The Side-Project-Graveyard-Curator is a Clarity smart contract system designed to catalog and commemorate abandoned software projects. This system provides a transparent, blockchain-based registry for tracking side projects that never quite made it to production, preserving them as digital artifacts of developer enthusiasm and ambition.

## Purpose

Every developer has experienced the thrill of starting a new side project with grand visions, only to abandon it after a few commits. This system serves as a permanent memorial for these projects, tracking their lifecycle from initial enthusiasm to eventual abandonment, and providing metrics on the common patterns of project decay.

## Features

### This-Will-Make-Me-Rich Delusion Meter
Tracks the enthusiasm decay from 'unicorn startup' to 'maybe later' by monitoring:
- Initial enthusiasm scores based on commit frequency and messaging
- Project confidence levels over time
- Reality check timestamps marking when ambitions shifted
- Delusion-to-reality ratio calculations
- Historical tracking of optimism decline patterns

### README-Only Project Classifier
Identifies repos where documentation outlived actual code by analyzing:
- Documentation-to-code ratios
- Projects with extensive READMEs but minimal implementation
- Classification of project types (vaporware, proof-of-concept, abandoned)
- Timeline tracking of when documentation stopped evolving
- Badge system for particularly impressive README-only projects

## Smart Contract Architecture

The system consists of two primary contracts:

1. **this-will-make-me-rich-delusion-meter.clar** - Manages project enthusiasm tracking and decay metrics
2. **readme-only-project-classifier.clar** - Handles documentation analysis and classification

Both contracts operate independently without cross-contract calls, maintaining simplicity and gas efficiency.

## Use Cases

- **Developer Reflection**: Track your own project abandonment patterns
- **Team Analysis**: Understand common pitfalls in project initiation
- **Historical Record**: Preserve the memory of ambitious but unfinished projects
- **Pattern Recognition**: Identify early warning signs of project abandonment
- **Community Building**: Share and celebrate the universal experience of side project graveyard maintenance

## Data Privacy

All project data is stored on-chain with optional anonymization. Users can choose to make their abandoned projects public or keep them private for personal reflection.

## Technical Stack

- **Language**: Clarity
- **Blockchain**: Stacks
- **Testing Framework**: Clarinet
- **Deployment**: Mainnet/Testnet compatible

## Installation

```bash
# Clone the repository
git clone https://github.com/nikzuli4eva-netizen/Side-Project-Graveyard-Curator.git

# Navigate to project directory
cd Side-Project-Graveyard-Curator

# Check contracts
clarinet check

# Run tests
clarinet test
```

## Contract Deployment

```bash
# Deploy to testnet
clarinet deploy --testnet

# Deploy to mainnet
clarinet deploy --mainnet
```

## Usage Examples

### Recording an Abandoned Project
Register a project with its initial enthusiasm level and track its decline over time.

### Classifying README-Only Projects
Submit a project for analysis to determine if documentation exceeded implementation.

### Viewing Historical Data
Query the blockchain to view patterns of project abandonment across the community.

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License - Feel free to use this system to memorialize your own side project graveyard.

## Acknowledgments

Dedicated to every developer who has ever started a side project with dreams of changing the world, only to let it gather digital dust. Your ambition is remembered here.

---

*"Here lies another great idea that was definitely going to be the next big thing" - Every Developer Ever*
