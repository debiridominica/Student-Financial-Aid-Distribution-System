# Student Financial Aid Distribution System

A comprehensive blockchain-based system for automating scholarship and grant disbursements, built on the Stacks blockchain using Clarity smart contracts.

## Overview

This system automates the distribution of financial aid to students while providing transparent tracking and conditional payment capabilities based on academic performance. It reduces administrative overhead and ensures proper fund allocation with full transparency for donors and funding agencies.

## System Architecture

The system consists of five interconnected smart contracts:

### 1. Financial Aid Registry (`financial-aid-registry.clar`)
- Central registry for students and aid programs
- Manages student enrollment and verification
- Tracks overall aid allocation per student

### 2. Scholarship Manager (`scholarship-manager.clar`)
- Creates and manages scholarship programs
- Handles eligibility criteria and application processing
- Manages scholarship fund pools

### 3. Grant Distributor (`grant-distributor.clar`)
- Processes grant distributions
- Tracks fund usage and remaining balances
- Handles direct payments to students

### 4. Performance Tracker (`performance-tracker.clar`)
- Records academic performance metrics
- Manages GPA requirements and milestones
- Triggers conditional payments based on performance

### 5. Reporting System (`reporting-system.clar`)
- Generates transparent reports for stakeholders
- Tracks fund utilization and distribution statistics
- Provides audit trails for all transactions

## Key Features

- **Automated Disbursements**: Smart contracts automatically distribute funds based on predefined criteria
- **Performance-Based Payments**: Conditional payments triggered by academic milestones
- **Transparent Tracking**: Complete audit trail of all fund movements
- **Donor Reporting**: Real-time visibility into fund utilization
- **Administrative Efficiency**: Reduced manual processing and oversight
- **Fraud Prevention**: Blockchain-based verification and immutable records

## Fund Flow

1. **Registration**: Students register in the system with verified credentials
2. **Program Creation**: Administrators create scholarship/grant programs with specific criteria
3. **Application**: Students apply for available aid programs
4. **Evaluation**: System evaluates eligibility and approves qualified applicants
5. **Distribution**: Funds are automatically distributed based on program rules
6. **Tracking**: Performance is monitored and conditional payments are triggered
7. **Reporting**: Stakeholders access real-time reports on fund utilization

## Error Codes

- `ERR-NOT-AUTHORIZED (u100)`: Caller lacks required permissions
- `ERR-STUDENT-NOT-FOUND (u101)`: Student not registered in system
- `ERR-PROGRAM-NOT-FOUND (u102)`: Aid program does not exist
- `ERR-INSUFFICIENT-FUNDS (u103)`: Not enough funds available for distribution
- `ERR-INVALID-AMOUNT (u104)`: Invalid payment amount specified
- `ERR-ALREADY-EXISTS (u105)`: Record already exists in system
- `ERR-INVALID-GPA (u106)`: GPA value outside valid range
- `ERR-PERFORMANCE-NOT-MET (u107)`: Academic performance requirements not satisfied
- `ERR-PROGRAM-INACTIVE (u108)`: Aid program is not currently active
- `ERR-INVALID-INPUT (u109)`: Invalid input parameters provided

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm for testing
- Stacks wallet for deployment

### Installation
1. Clone the repository
2. Run \`clarinet check\` to validate contracts
3. Run \`npm test\` to execute test suite
4. Deploy contracts using \`clarinet deploy\`

### Testing
The system includes comprehensive tests using Vitest:
\`\`\`bash
npm test
\`\`\`

## Security Considerations

- All financial operations require proper authorization
- Student data is protected with access controls
- Fund movements are tracked and auditable
- Performance data integrity is maintained
- Multi-signature requirements for large disbursements

## Future Enhancements

- Integration with external academic systems
- Multi-token support for different aid types
- Advanced reporting dashboards
- Mobile application interface
- Integration with traditional banking systems
 
