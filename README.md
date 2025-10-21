
## Overview

EduChain is a blockchain-based textbook licensing platform built on Stacks using Clarity smart contracts. The system prevents textbook piracy by creating immutable digital licenses for educational content, ensuring authors and publishers maintain control over their intellectual property.

## Problem Statement

Traditional textbook distribution faces several challenges:
- **Piracy**: Unauthorized copying and distribution of educational content
- **License Tracking**: Difficulty tracking legitimate purchases and usage
- **Revenue Loss**: Authors and publishers lose income from illegal copies
- **Access Control**: No reliable way to verify legitimate ownership

## Solution

EduChain provides a decentralized solution using blockchain technology:
- **Immutable Licenses**: Digital licenses stored on blockchain cannot be forged
- **Access Control**: Only licensed users can access textbook content
- **Automated Royalties**: Smart contract handles royalty distribution
- **Ownership Verification**: Cryptographic proof of legitimate ownership

## Features

### Core Features
- **Textbook Registration**: Publishers can register new textbooks on the blockchain
- **License Purchase**: Students/institutions can purchase digital licenses
- **Access Verification**: Verify legitimate access to textbook content
- **License Transfer**: Transfer licenses between authorized parties
- **Royalty Distribution**: Automatic payment to authors and publishers

### Advanced Features
- **Bulk Licensing**: Support for institutional bulk purchases
- **Rental System**: Time-limited license rentals
- **Multi-tier Access**: Different access levels (view, print, download)
- **Usage Analytics**: Track legitimate usage patterns

## Smart Contract Architecture

### Main Contract: `textbook-licensing.clar`
- Manages textbook registration and licensing
- Handles license purchases and transfers
- Controls access permissions
- Distributes royalties

## Data Structures

### Textbook Registry
```clarity
{
  id: uint,
  title: string-ascii,
  author: principal,
  publisher: principal,
  price: uint,
  royalty-rate: uint,
  is-active: bool
}
```

### License Record
```clarity
{
  textbook-id: uint,
  owner: principal,
  purchase-date: uint,
  expiry-date: (optional uint),
  access-level: uint
}
```

## Usage

### For Publishers
1. Register textbook with metadata and pricing
2. Set royalty distribution rates
3. Monitor sales and revenue

### For Students/Institutions
1. Browse available textbooks
2. Purchase licenses using STX tokens
3. Access content with cryptographic verification

### For Authors
1. Receive automated royalty payments
2. Track textbook usage statistics
3. Update content and pricing

## Security Features

- **Immutable Records**: All transactions recorded on blockchain
- **Access Control**: Only licensed users can access content
- **Anti-Piracy**: Cryptographic verification prevents unauthorized access
- **Audit Trail**: Complete history of all licensing activities

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing
- Basic understanding of Clarity smart contracts

### Installation
```bash
git clone <repository-url>
cd educhain
clarinet check
```

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy
```

## Contract Functions

### Public Functions
- `register-textbook`: Register new textbook
- `purchase-license`: Buy textbook license
- `verify-access`: Check license validity
- `transfer-license`: Transfer ownership
- `update-textbook`: Modify textbook details

### Read-Only Functions
- `get-textbook`: Retrieve textbook information
- `get-license`: Get license details
- `check-ownership`: Verify ownership status
- `get-publisher-stats`: Publisher statistics

## Economic Model

### Pricing Structure
- Base license price set by publisher
- Royalty percentage distributed to authors
- Platform fee for maintenance and development

### Token Economics
- All transactions use STX tokens
- Automatic royalty distribution
- Transparent fee structure

## Legal Compliance

- Compatible with copyright laws
- Supports fair use policies
- Enables educational institution licensing
- Maintains audit trails for legal purposes

## Roadmap

### Phase 1 (Current)
- ✅ Basic licensing system
- ✅ Access control mechanisms
- ✅ Royalty distribution

### Phase 2 (Future)
- Multi-format support (PDF, EPUB, interactive)
- Mobile app integration
- Advanced analytics dashboard

### Phase 3 (Advanced)
- Cross-chain compatibility
- AI-powered piracy detection
- Decentralized content delivery

## Contributing

We welcome contributions to improve EduChain:
1. Fork the repository
2. Create a feature branch
3. Make changes and test thoroughly
4. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For technical support or questions:
- Create an issue on GitHub
- Join our Discord community
- Email: support@educhain.dev

## Acknowledgments

- Stacks Foundation for blockchain infrastructure
- Clarity language developers
- Educational community feedback

---

*Built with ❤️ for the educational community*