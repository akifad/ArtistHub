# ArtistHub 🎨

A decentralized crowdfunding platform built on the Stacks blockchain, empowering artists and creators to fund their creative projects through community backing.

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Smart Contract Architecture](#smart-contract-architecture)
- [Getting Started](#getting-started)
- [Usage Guide](#usage-guide)
- [API Reference](#api-reference)
- [Data Structures](#data-structures)
- [Error Codes](#error-codes)
- [Platform Economics](#platform-economics)
- [Security Considerations](#security-considerations)
- [Development](#development)
- [Contributing](#contributing)

## 🌟 Overview

ArtistHub is a decentralized platform that connects creative individuals with supporters who believe in their artistic vision. Built on Stacks, it leverages the security of Bitcoin while providing smart contract functionality for transparent, trustless crowdfunding.

### Key Benefits

- **Decentralized**: No central authority controls the platform
- **Transparent**: All transactions and project details are on-chain
- **Low Fees**: Only 2% platform commission
- **Artist-Friendly**: Direct funding with no intermediaries
- **Community-Driven**: Supporters directly back projects they believe in

## ✨ Features

### For Artists
- Launch creative projects with custom funding goals
- Set project timelines and deadlines
- Receive funds directly upon project completion
- Pause projects if needed
- Track backer metrics and portfolio

### For Patrons
- Discover and back creative projects
- Track investment portfolio across multiple projects
- Transparent funding progress monitoring
- Build reputation as an art patron

### Platform Features
- Automated commission collection (2%)
- Emergency controls for platform safety
- Comprehensive metrics and analytics
- Event logging for transparency

## 🏗 Smart Contract Architecture

The ArtistHub contract is built with the following core components:

### Data Storage
- **Artistic Ventures**: Main project registry
- **Patron Pledges**: Individual backing records
- **Portfolio Tracking**: Patron investment history
- **Metrics System**: Project and platform analytics

### Access Control
- **Creator Controls**: Project management functions
- **Patron Functions**: Backing and portfolio access
- **Platform Curator**: Emergency controls and commission withdrawal

## 🚀 Getting Started

### Prerequisites
- Stacks wallet (Leather, Xverse, etc.)
- STX tokens for backing projects
- Basic understanding of blockchain transactions

### For Artists - Launching a Project

1. **Connect Your Wallet**: Connect your Stacks wallet to the platform
2. **Create Project**: Call `launch-creative-venture` with:
   - Project title (max 100 characters)
   - Description (max 500 characters)
   - Funding goal (in microSTX)
   - Timeline (in blocks)

3. **Manage Project**: Monitor progress and claim funds after deadline

### For Patrons - Backing Projects

1. **Browse Projects**: Use read-only functions to explore active projects
2. **Back Project**: Call `back-artwork` with project ID and pledge amount
3. **Track Portfolio**: Monitor your backing history and project outcomes

## 📖 Usage Guide

### Launching a Creative Project

```clarity
(launch-creative-venture 
    "My Digital Art Collection"
    "A series of 10 unique digital artworks exploring themes of nature and technology"
    u1000000000  ;; 1,000 STX funding goal
    u4320        ;; 30-day timeline (144 blocks/day * 30)
)
```

### Backing a Project

```clarity
(back-artwork u1 u50000000)  ;; Back project #1 with 50 STX
```

### Claiming Project Funds (Creator Only)

```clarity
(claim-artwork-rewards u1)  ;; Claim funds for completed project #1
```

## 🔧 API Reference

### Read-Only Functions

#### `get-artwork-details`
Returns complete project information including creator, goal, current backing, and status.

**Parameters:**
- `artwork-id` (uint): Project identifier

**Returns:**
- Project details object or `none`

#### `get-patron-pledge`
Get a patron's total pledge amount for a specific project.

**Parameters:**
- `artwork-id` (uint): Project identifier
- `patron` (principal): Patron's wallet address

**Returns:**
- Pledge amount in microSTX

#### `get-artwork-metrics`
Retrieve project statistics including patron count and pledge metrics.

**Parameters:**
- `artwork-id` (uint): Project identifier

**Returns:**
- Metrics object with patron count, mean pledge, and highest pledge

#### `get-patron-portfolio`
Get complete backing history for a patron.

**Parameters:**
- `patron` (principal): Patron's wallet address

**Returns:**
- List of backing records with project IDs, amounts, and timestamps

#### `is-artwork-accepting-pledges`
Check if a project is currently accepting new pledges.

**Parameters:**
- `artwork-id` (uint): Project identifier

**Returns:**
- Boolean indicating if project accepts pledges

### Public Functions

#### `launch-creative-venture`
Create a new crowdfunding project.

**Parameters:**
- `artwork-title` (string-ascii 100): Project title
- `creation-description` (string-ascii 500): Project description
- `goal-amount` (uint): Funding target in microSTX
- `creation-timeline` (uint): Project duration in blocks

**Returns:**
- Project ID on success

#### `back-artwork`
Pledge funds to support a creative project.

**Parameters:**
- `artwork-id` (uint): Project to support
- `pledge-amount` (uint): Amount to pledge in microSTX

**Returns:**
- Boolean success indicator

#### `claim-artwork-rewards`
Withdraw accumulated funds (creator only, after deadline).

**Parameters:**
- `artwork-id` (uint): Project to claim funds from

**Returns:**
- Amount claimed in microSTX

#### `pause-artwork`
Temporarily halt pledge acceptance (creator only).

**Parameters:**
- `artwork-id` (uint): Project to pause

**Returns:**
- Boolean success indicator

## 📊 Data Structures

### Artistic Venture
```clarity
{
    creator: principal,              ;; Project creator
    artwork-title: (string-ascii 100),
    creation-description: (string-ascii 500),
    goal-amount: uint,              ;; Funding target
    current-backing: uint,          ;; Current funds raised
    completion-block: uint,         ;; Project deadline
    rewards-distributed: bool,      ;; Whether funds were claimed
    venture-active: bool           ;; Project status
}
```

### Artwork Metrics
```clarity
{
    patron-count: uint,            ;; Number of unique backers
    mean-pledge: uint,             ;; Average pledge amount
    highest-pledge: uint           ;; Largest individual pledge
}
```

### Portfolio Entry
```clarity
{
    artwork-id: uint,              ;; Project identifier
    pledge-amount: uint,           ;; Amount pledged
    block-time: uint              ;; When pledge was made
}
```

## ⚠️ Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u300 | ERR_UNAUTHORIZED_ACCESS | Caller lacks required permissions |
| u301 | ERR_INVALID_PLEDGE | Invalid pledge amount or parameters |
| u302 | ERR_ARTWORK_NOT_FOUND | Project doesn't exist |
| u303 | ERR_ARTWORK_DEADLINE_PASSED | Project deadline has expired |
| u304 | ERR_ARTWORK_IN_PROGRESS | Project still active (for claiming) |
| u305 | ERR_FUNDING_GOAL_REACHED | Project has reached funding goal |
| u306 | ERR_INSUFFICIENT_FUNDS | Insufficient STX balance |
| u307 | ERR_REWARDS_CLAIMED | Funds already claimed for this project |

## 💰 Platform Economics

### Commission Structure
- **Platform Fee**: 2% of all pledges
- **Creator Receives**: 98% of pledged amounts
- **Fee Calculation**: `(pledge_amount * 200) / 10000`

### Example Transaction
For a 100 STX pledge:
- Platform commission: 2 STX
- Amount to project: 98 STX
- Total deducted from patron: 100 STX

### Gas Optimization
The contract is optimized for gas efficiency:
- Batch operations where possible
- Efficient data structures
- Minimal external calls

## 🔒 Security Considerations

### Access Controls
- **Creator Functions**: Only project creators can manage their projects
- **Platform Controls**: Only the platform curator can perform emergency actions
- **Patron Protection**: Funds are held securely until project completion

### Best Practices
- Always verify project details before pledging
- Check project deadlines and progress
- Understand that pledges are non-refundable
- Monitor project updates and creator communication

### Audit Status
This contract should undergo professional security auditing before mainnet deployment.

## 🛠 Development

### Local Setup

1. **Install Clarinet**
```bash
npm install -g @hirosystems/clarinet-cli
```

2. **Clone Repository**
```bash
git clone <repository-url>
cd artisthub
```

3. **Run Tests**
```bash
clarinet test
```

4. **Deploy Locally**
```bash
clarinet deploy
```

### Testing Strategy
- Unit tests for all public functions
- Integration tests for workflow scenarios
- Edge case testing for error conditions
- Gas usage optimization tests

### Contract Deployment
The contract can be deployed to:
- **Testnet**: For development and testing
- **Mainnet**: For production use

## 🤝 Contributing

We welcome contributions to ArtistHub! Here's how to get involved:

1. **Fork the Repository**
2. **Create Feature Branch** (`git checkout -b feature/amazing-feature`)
3. **Commit Changes** (`git commit -m 'Add amazing feature'`)
4. **Push to Branch** (`git push origin feature/amazing-feature`)
5. **Open Pull Request**

### Contribution Guidelines
- Follow Clarity coding standards
- Add comprehensive tests for new features
- Update documentation for any changes
- Ensure all tests pass before submitting

### Code of Conduct
- Be respectful and inclusive
- Focus on constructive feedback
- Help create a welcoming environment for all contributors

## 📞 Support

- **Documentation**: This README and inline code comments
- **Issues**: Use GitHub issues for bug reports and feature requests
- **Community**: Join our Discord server for discussions
- **Email**: support@artisthub.platform

## 🔄 Roadmap

### Version 1.0 (Current)
- ✅ Basic crowdfunding functionality
- ✅ Artist and patron management
- ✅ Platform commission system
- ✅ Emergency controls

### Version 1.1 (Planned)
- ⏳ Refund mechanisms for failed projects
- ⏳ Enhanced project categories
- ⏳ Reputation system for creators
- ⏳ Advanced analytics dashboard

### Version 2.0 (Future)
- ⏳ NFT integration for project rewards
- ⏳ Cross-chain functionality
- ⏳ Governance token for platform decisions
- ⏳ Mobile app integration

