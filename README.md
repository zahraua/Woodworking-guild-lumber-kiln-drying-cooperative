# Woodworking Guild Lumber Kiln Drying Cooperative

A blockchain-based platform for managing shared kiln usage, tracking wood moisture content, and coordinating drying schedules among woodworking artisans.

## Overview

The Woodworking Guild Lumber Kiln Drying Cooperative is an artisan collective platform designed to facilitate fair and efficient sharing of kiln resources. It enables members to schedule kiln usage, monitor moisture levels throughout the drying process, track drying progress, allocate costs fairly, and optimize lumber quality.

## Features

### Kiln Scheduling
- Reserve kiln time slots for members
- Manage kiln capacity and availability
- Prevent scheduling conflicts
- Track kiln usage history

### Moisture Monitoring
- Record initial and target moisture levels
- Track moisture content throughout drying cycle
- Document moisture readings at regular intervals
- Ensure optimal drying conditions

### Cost Allocation
- Calculate usage costs based on kiln time and energy consumption
- Fair cost distribution among cooperative members
- Track member balances and payments
- Generate cost reports

### Lumber Tracking
- Register lumber batches with species and dimensions
- Monitor drying progress and completion status
- Track lumber location within kilns
- Document lumber quality metrics

### Member Management
- Register cooperative members
- Track member contributions and usage
- Maintain member standing and privileges
- Coordinate between artisans

## Smart Contract: Lumber Drying Coordinator

The core smart contract manages all aspects of the cooperative kiln drying system:

- **Kiln Management**: Register kilns and track availability
- **Schedule Coordination**: Book time slots and prevent conflicts
- **Moisture Tracking**: Monitor moisture levels and drying progress
- **Cost Management**: Calculate and allocate usage costs
- **Quality Optimization**: Track conditions for optimal lumber quality

## Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Version Control**: Git

## Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone https://github.com/zahraua/Woodworking-guild-lumber-kiln-drying-cooperative.git

# Navigate to project directory
cd Woodworking-guild-lumber-kiln-drying-cooperative

# Install dependencies
npm install

# Run contract checks
clarinet check
```

### Running Tests

```bash
# Run all tests
npm test

# Run specific test file
npm test lumber-drying-coordinator
```

## Contract Structure

```
contracts/
└── lumber-drying-coordinator.clar
```

## Usage Examples

### Registering a Kiln
```clarity
;; Register a new kiln
(contract-call? .lumber-drying-coordinator register-kiln
  kiln-name
  capacity
  energy-cost-per-hour)
```

### Scheduling Kiln Usage
```clarity
;; Book a kiln time slot
(contract-call? .lumber-drying-coordinator schedule-kiln-usage
  kiln-id
  start-time
  duration
  lumber-batch-id)
```

### Recording Moisture Levels
```clarity
;; Record moisture reading
(contract-call? .lumber-drying-coordinator record-moisture-reading
  lumber-batch-id
  moisture-percentage
  reading-timestamp)
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

This project is licensed under the MIT License.

## Contact

For questions or support, please open an issue in the GitHub repository.

## Acknowledgments

Special thanks to the woodworking artisan community for their dedication to quality craftsmanship and collaborative resource sharing.
