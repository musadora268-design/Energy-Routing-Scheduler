# Energy-Routing-Scheduler

A blockchain-based smart contract system that matches tasks to your biochemical weather, leveraging the Stacks blockchain and Clarity smart contracts.

## Overview

Energy-Routing-Scheduler is an innovative system that learns your natural energy patterns and intelligently schedules tasks based on your physiological rhythms. The system consists of two interconnected smart contracts that work together to optimize your productivity by aligning tasks with your peak performance hours.

## Description

Matches tasks to your biochemical weather - understanding that human energy levels fluctuate throughout the day based on chronotype, circadian rhythms, and various environmental factors. This system doesn't just schedule tasks; it routes them to optimal time slots when you're naturally primed to complete them.

## Architecture

The system comprises two core smart contracts:

### 1. Chronotype-Curator Contract
**Purpose:** Learns your peak hours from typing cadence and yawns

This contract analyzes behavioral patterns to determine your chronotype and identify when you're at your most alert and productive:

- **Behavioral Tracking:** Monitors typing speed, error rates, and interaction patterns
- **Pattern Recognition:** Identifies consistent energy peaks and troughs
- **Chronotype Classification:** Determines whether you're a morning person, night owl, or somewhere in between
- **Dynamic Adjustments:** Updates preferences as patterns evolve over time

### 2. Task-Arousal-Matcher Contract
**Purpose:** Pairs low-energy chores with ambient beats, not algorithms

This contract intelligently matches task types with appropriate energy levels:

- **Task Classification:** Categories tasks by required cognitive load and energy demands
- **Energy Mapping:** Aligns task requirements with your current energy state
- **Context-Aware Scheduling:** Considers time of day, recent activity, and predicted energy levels
- **Human-Centric Approach:** Uses intuitive, ambient cues rather than rigid algorithmic enforcement

## Features

- **Decentralized Energy Tracking:** Your energy patterns are stored on-chain with privacy controls
- **Transparent Scheduling Logic:** All matching algorithms are verifiable on the blockchain
- **User Sovereignty:** You maintain full control over your data and scheduling preferences
- **Adaptive Learning:** The system improves its recommendations over time
- **No Central Authority:** Operates without requiring trust in a centralized service

## Smart Contract Capabilities

- Store and retrieve user chronotype profiles
- Record behavioral metrics (typing cadence, interaction patterns)
- Classify tasks by energy requirements
- Match tasks to optimal time slots
- Update preferences based on feedback
- Manage user permissions and data access

## Technology Stack

- **Blockchain:** Stacks
- **Smart Contract Language:** Clarity
- **Development Tool:** Clarinet
- **Testing Framework:** Clarinet/Vitest

## Use Cases

1. **Freelancers & Remote Workers:** Optimize your work schedule around natural energy patterns
2. **Students:** Schedule study sessions during peak cognitive performance hours
3. **Creative Professionals:** Align creative work with high-energy periods and admin tasks with low-energy windows
4. **Team Coordination:** Share chronotype data to schedule meetings during mutually optimal times
5. **Health & Wellness:** Track how sleep, exercise, and diet affect your energy patterns

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js and npm
- Git

### Installation

```bash
git clone https://github.com/musadora268-design/Energy-Routing-Scheduler.git
cd Energy-Routing-Scheduler
npm install
```

### Development

```bash
# Check contract syntax
clarinet check

# Run tests
npm test

# Open Clarinet console
clarinet console
```

## Contract Interactions

Users can interact with the contracts to:
- Register their chronotype profile
- Log behavioral metrics
- Add tasks with energy requirements
- Query optimal scheduling recommendations
- Update preferences and settings

## Privacy Considerations

While the system operates on a public blockchain, personal data is handled with privacy in mind:
- Behavioral metrics are hashed before storage
- Users can control visibility of their profiles
- Task details remain encrypted
- Only authorized parties can access detailed patterns

## Roadmap

- [ ] Initial contract deployment
- [ ] Basic chronotype detection
- [ ] Task-energy matching algorithm
- [ ] User feedback loop integration
- [ ] Mobile companion app
- [ ] Team coordination features
- [ ] AI-enhanced pattern recognition

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs and feature requests.

## License

MIT License

## Contact

For questions or collaboration opportunities, please open an issue on GitHub.

---

**Note:** This project is in active development. Smart contracts should be audited before production use.
