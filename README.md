# Blockchain-Based Public Taxi and Rideshare Regulation System

A comprehensive smart contract system for regulating taxi and rideshare services using blockchain technology. This system ensures transparency, accountability, and compliance across all aspects of public transportation services.

## System Overview

This regulation system consists of five interconnected smart contracts that manage different aspects of taxi and rideshare operations:

### 1. Driver Licensing Contract (`driver-licensing.clar`)
- Issues and manages driver permits
- Tracks background check status and validity
- Maintains driver qualification records
- Handles license renewals and suspensions

### 2. Vehicle Inspection Certification Contract (`vehicle-inspection.clar`)
- Manages vehicle safety certifications
- Tracks maintenance schedules and compliance
- Issues inspection certificates
- Monitors vehicle condition standards

### 3. Fare Regulation Compliance Contract (`fare-regulation.clar`)
- Monitors pricing structures
- Ensures fair rate compliance
- Tracks surge pricing limits
- Manages fare dispute resolution

### 4. Airport and Transit Coordination Contract (`airport-coordination.clar`)
- Manages pickup and drop-off zones
- Coordinates queue systems at airports and transit hubs
- Tracks vehicle capacity and availability
- Handles zone-based permissions

### 5. Disability Accommodation Contract (`disability-accommodation.clar`)
- Ensures accessible vehicle availability
- Tracks ADA compliance requirements
- Manages specialized equipment certifications
- Monitors accommodation service quality

## Key Features

- **Transparency**: All regulatory actions are recorded on the blockchain
- **Immutable Records**: Driver licenses, inspections, and certifications cannot be tampered with
- **Real-time Compliance**: Automated monitoring of regulatory requirements
- **Public Accountability**: Citizens can verify compliance status of any vehicle or driver
- **Efficient Management**: Streamlined processes for renewals and updates

## Contract Architecture

Each contract operates independently with the following common features:
- Role-based access control (regulators, operators, public)
- Event logging for all major actions
- Error handling with descriptive messages
- Data validation and integrity checks

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Basic understanding of Clarity smart contracts

### Installation

1. Clone the repository
2. Install dependencies:
   \`\`\`bash
   npm install
   \`\`\`

3. Run tests:
   \`\`\`bash
   npm test
   \`\`\`

4. Deploy contracts:
   \`\`\`bash
   clarinet deploy
   \`\`\`

## Usage Examples

### Issuing a Driver License
\`\`\`clarity
(contract-call? .driver-licensing issue-license 'SP1234... "John Doe" u30 true)
\`\`\`

### Certifying Vehicle Inspection
\`\`\`clarity
(contract-call? .vehicle-inspection certify-inspection "ABC123" u2024 u12 u31)
\`\`\`

### Setting Fare Limits
\`\`\`clarity
(contract-call? .fare-regulation set-base-fare u250 u50)
\`\`\`

## Testing

The system includes comprehensive tests using Vitest:
- Unit tests for each contract function
- Integration tests for workflow scenarios
- Edge case and error condition testing

Run the test suite:
\`\`\`bash
npm test
\`\`\`

## Compliance Standards

This system adheres to:
- Americans with Disabilities Act (ADA) requirements
- Department of Transportation regulations
- Local municipal taxi and rideshare ordinances
- Data privacy and security standards

## Contributing

Please read the PR-DETAILS.md file for information about contributing to this project.

## License

This project is licensed under the MIT License - see the LICENSE file for details.
