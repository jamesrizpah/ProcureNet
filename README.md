
ProcureNet is a blockchain-based procurement tracking system designed to prevent contract corruption and ensure transparency in the procurement process. The system provides an immutable record of all procurement activities, from initial tender publication to final contract award and execution.

## Features

### Core Functionality
- **Transparent Procurement Process**: All procurement activities are recorded on-chain for complete transparency
- **Anti-Corruption Measures**: Immutable records prevent tampering and provide audit trails
- **Multi-Stage Tracking**: Tracks procurement through all phases (Draft, Published, Bidding, Evaluation, Awarded, Completed, Cancelled)
- **Secure Bid Management**: Handles bid submissions, evaluations, and awards transparently
- **Authority Management**: Role-based access control for procurement officials
- **Audit Trail**: Complete history of all procurement activities and decisions

### Key Components
- **Procurement Contracts**: Create and manage procurement opportunities
- **Bid Management**: Handle vendor bids and evaluations
- **Authority Control**: Manage procurement officials and their permissions
- **Status Tracking**: Real-time status updates for all procurements
- **Anti-Corruption Features**: Prevent unauthorized modifications and ensure transparency

## Smart Contract Architecture

The system consists of a single comprehensive smart contract that manages:

1. **Procurement Lifecycle Management**
   - Create new procurement opportunities
   - Manage procurement phases and transitions
   - Track procurement status and history

2. **Bid Processing System**
   - Accept and validate bids from vendors
   - Score and evaluate bids transparently
   - Award contracts based on evaluation criteria

3. **Authority and Access Control**
   - Register and manage procurement authorities
   - Enforce role-based permissions
   - Maintain authority reputation scores

4. **Transparency and Audit Features**
   - Immutable procurement records
   - Public access to procurement information
   - Complete audit trail for all activities

## Data Structures

### Procurement Record
- Unique ID and title
- Authority (creator)
- Current status and phase
- Budget and requirements
- Important dates (creation, deadline, award)
- Bid count and winner information

### Bid Information
- Bidder identity
- Bid amount and proposal details
- Submission timestamp
- Evaluation score
- Status (submitted, evaluated, awarded, rejected)

### Authority Profile
- Authority principal
- Registration status
- Reputation score
- Active procurement count
- Registration timestamp

## Security Features

- **Immutable Records**: All procurement data is stored on-chain and cannot be altered
- **Role-Based Access**: Only authorized officials can create procurements
- **Transparent Bidding**: All bids and evaluations are recorded transparently
- **Anti-Tampering**: Blockchain ensures data integrity and prevents corruption
- **Public Auditability**: Anyone can verify procurement processes and outcomes

## Usage

### For Procurement Authorities
1. Register as an authority
2. Create procurement opportunities
3. Manage procurement phases
4. Evaluate bids transparently
5. Award contracts based on merit

### For Vendors
1. View available procurement opportunities
2. Submit bids for relevant procurements
3. Track bid status and evaluation
4. Access awarded contract information

### For Public/Auditors
1. View all procurement activities
2. Verify bid evaluations and awards
3. Track procurement completion
4. Access complete audit trails

## Benefits

- **Corruption Prevention**: Immutable blockchain records prevent data manipulation
- **Increased Transparency**: Public access to procurement information
- **Improved Efficiency**: Automated tracking and status management
- **Better Accountability**: Clear audit trails for all decisions
- **Enhanced Trust**: Blockchain-based transparency builds public confidence
- **Reduced Disputes**: Clear, transparent processes minimize conflicts

## Technical Specifications

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Data Storage**: On-chain immutable storage
- **Access Control**: Principal-based authentication
- **Testing**: Comprehensive test suite included

## Getting Started

1. Install Clarinet development tools
2. Clone the ProcureNet repository
3. Run `clarinet check` to validate contracts
4. Deploy to testnet for testing
5. Use the provided CLI tools or build a frontend interface

## Contributing

Contributions are welcome! Please ensure all contracts pass `clarinet check` validation before submitting pull requests.

## License

This project is open source and available under the MIT License.