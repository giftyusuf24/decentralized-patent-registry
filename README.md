
A blockchain-based intellectual property registration system that allows inventors to establish proof of creation and ownership for their innovations through cryptographic verification and immutable record-keeping.

## Overview

This smart contract provides inventors with a trustless mechanism to register patents, document their intellectual property claims, and maintain verifiable proof of creation timestamps on the Stacks blockchain. The system eliminates intermediaries while ensuring transparent, tamper-proof records of patent ownership and transfer history.

## Core Features

### Patent Registration
- Record invention details with comprehensive metadata
- Establish blockchain-verified creation timestamps
- Generate unique patent identifiers for each submission
- Store cryptographic proof hashes of invention documentation

### Ownership Management
- Track patent owner addresses with full transparency
- Enable ownership transfers between parties
- Maintain complete historical record of ownership changes
- Verify current ownership status at any time

### Patent Status Control
- Manage active, expired, and revoked patent states
- Allow patent owners to update patent status as needed
- Enforce status-based access controls
- Query patent validity and current standing

### Prior Art Documentation
- Link related patents and prior innovations
- Build chains of derivative works
- Establish clear innovation lineage
- Support comprehensive patent searches

## Technical Architecture

The contract utilizes Clarity's data structure capabilities to maintain:
- Maps for patent records indexed by unique identifiers
- Ownership tracking with principal verification
- Status management through enumerated types
- Comprehensive metadata storage for each patent filing

## Security Model

- Only patent owners can modify their patents
- Creation timestamps are immutable once set
- Ownership transfers require explicit authorization
- All state changes emit verifiable events

## Use Cases

1. **Independent Inventors**: Register innovations before public disclosure
2. **Research Institutions**: Document research outputs and discoveries
3. **Startups**: Protect intellectual property during early development
4. **Open Source Projects**: Establish creation proof while maintaining openness
5. **Patent Attorneys**: Provide clients with blockchain-verified documentation

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Development

```bash
# Check contract syntax
clarinet check

# Run test suite
clarinet test

# Launch console for interactive testing
clarinet console
```

## Contract Functions

### Read-Only Functions
- Get patent details by ID
- Verify ownership
- Check patent status
- Query total registered patents
- Search by owner address

### Public Functions
- Register new patents
- Transfer ownership
- Update patent status
- Add prior art references
- Revoke patents

## Data Privacy

While patent records are publicly readable, inventors can choose to store sensitive technical details off-chain and only register cryptographic hashes as proof, maintaining confidentiality while establishing verifiable creation dates.

## License

This project is open source and available for use in accordance with the included license terms.
