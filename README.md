# StoryDAO

Collaborative storytelling governance contract enabling community-driven plot voting and character decisions through narrative token mechanics and escrow-based content release.

## Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Technical Specifications](#technical-specifications)
- [Installation](#installation)
- [Usage](#usage)
- [Contract Functions](#contract-functions)
- [Deployment Guide](#deployment-guide)
- [Security Notes](#security-notes)
- [License](#license)

## Overview

StoryDAO is a decentralized autonomous organization built on the Stacks blockchain using Clarity smart contracts. It enables communities to collaboratively create stories through democratic governance, where token holders vote on plot directions, character fates, and content releases. The platform uses a dual-token system consisting of the STORY fungible token for governance and Story Chapter NFTs for content ownership.

## Features

### Governance System
- **Proposal Creation**: Token holders with sufficient balance can create proposals for plot decisions, character actions, content releases, and governance changes
- **Weighted Voting**: Voting power is determined by token holdings plus staked tokens
- **Quorum Requirements**: Proposals require 20% of total supply participation to pass
- **Automatic Execution**: Passed proposals can be executed after the voting period ends

### Token Economics
- **Narrative Token (STORY)**: Fungible governance token with 6 decimal places
- **Initial Supply**: 1,000,000 STORY tokens (1,000,000,000,000 with decimals)
- **Staking Mechanism**: Users can stake tokens to increase voting power while locking them in the contract
- **Contributor Rewards**: Successful proposal creators earn token rewards

### Story Management
- **Character Creation**: Token holders can create and manage story characters
- **Chapter Submissions**: Authors submit chapters with content hashes stored on-chain
- **Chapter NFTs**: Each submitted chapter mints an NFT to the author representing ownership

### Content Escrow System
- **Token Locking**: Creators lock tokens when creating content escrows
- **Time-Based Release**: Content releases based on block height conditions
- **Vote Requirements**: Escrows can specify minimum vote thresholds for release

## Technical Specifications

| Specification | Value |
|--------------|-------|
| Blockchain | Stacks |
| Language | Clarity |
| Token Standard | SIP-010 (Fungible), SIP-009 (NFT) |
| Token Symbol | STORY |
| Token Decimals | 6 |
| Initial Supply | 1,000,000 STORY |
| Voting Period | 144 blocks (~24 hours) |
| Proposal Threshold | 1,000,000 tokens (1 STORY) |
| Quorum | 20% of total supply |

### Proposal Types

| Type | ID | Description |
|------|-----|-------------|
| Plot | 1 | Decisions about story direction and plot events |
| Character | 2 | Character-related decisions and fate determinations |
| Content Release | 3 | Approval for releasing new chapters |
| Governance | 4 | Changes to DAO parameters and rules |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-NOT-AUTHORIZED | Caller lacks required permissions |
| u101 | ERR-ALREADY-INITIALIZED | Contract already initialized |
| u102 | ERR-NOT-INITIALIZED | Contract not yet initialized |
| u103 | ERR-INVALID-AMOUNT | Invalid token amount specified |
| u104 | ERR-INSUFFICIENT-BALANCE | Insufficient token balance |
| u105 | ERR-PROPOSAL-NOT-FOUND | Proposal ID does not exist |
| u106 | ERR-VOTING-ENDED | Voting period has concluded |
| u107 | ERR-VOTING-NOT-ENDED | Voting period still active |
| u108 | ERR-ALREADY-VOTED | User has already voted on proposal |
| u109 | ERR-CHAPTER-NOT-FOUND | Chapter ID does not exist |
| u110 | ERR-ESCROW-NOT-FOUND | Escrow ID does not exist |
| u111 | ERR-ESCROW-NOT-RELEASED | Escrow release conditions not met |
| u112 | ERR-CHARACTER-NOT-FOUND | Character ID does not exist |
| u113 | ERR-INVALID-PROPOSAL-TYPE | Invalid proposal type specified |
| u114 | ERR-PROPOSAL-NOT-PASSED | Proposal did not pass voting |
| u115 | ERR-ALREADY-EXECUTED | Proposal already executed |
| u116 | ERR-INVALID-CHARACTER-ID | Invalid character ID |

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) v1.0.0 or higher
- [Node.js](https://nodejs.org/) v16 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:

```bash
git clone https://github.com/your-org/StoryDAO.git
cd StoryDAO
```

2. Install dependencies:

```bash
cd StoryDAO_contract
npm install
```

3. Run tests:

```bash
clarinet test
```

4. Start the Clarinet console for local development:

```bash
clarinet console
```

## Usage

### Initializing the Contract

The contract owner must initialize the contract with story metadata before any operations:

```clarity
(contract-call? .StoryDAO initialize u"My Epic Story" u"A collaborative adventure created by the community")
```

### Token Operations

**Transfer tokens:**
```clarity
(contract-call? .StoryDAO transfer u1000000 tx-sender 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

**Stake tokens for increased voting power:**
```clarity
(contract-call? .StoryDAO stake-tokens u500000)
```

**Unstake tokens:**
```clarity
(contract-call? .StoryDAO unstake-tokens u500000)
```

### Creating Proposals

**Create a plot proposal:**
```clarity
(contract-call? .StoryDAO create-proposal
    u1
    u"The Hero's Journey Begins"
    u"Proposal to have the protagonist embark on their quest in chapter 3"
    none
    none)
```

**Create a character proposal:**
```clarity
(contract-call? .StoryDAO create-proposal
    u2
    u"Decide Villain's Fate"
    u"Vote on whether the antagonist should be redeemed or defeated"
    none
    (some u1))
```

### Voting

**Vote in favor of a proposal:**
```clarity
(contract-call? .StoryDAO vote u1 true)
```

**Vote against a proposal:**
```clarity
(contract-call? .StoryDAO vote u1 false)
```

### Content Management

**Create a character:**
```clarity
(contract-call? .StoryDAO create-character
    u"Aria Stormblade"
    u"A fearless warrior seeking redemption for her past misdeeds")
```

**Submit a chapter:**
```clarity
(contract-call? .StoryDAO submit-chapter
    u"Chapter 1: The Beginning"
    0x1234567890abcdef1234567890abcdef1234567890abcdef1234567890abcdef
    u1)
```

**Create content escrow:**
```clarity
(contract-call? .StoryDAO create-content-escrow u1 u100000 u1000 u50)
```

### Querying Data

**Get story information:**
```clarity
(contract-call? .StoryDAO get-story-info)
```

**Get proposal details:**
```clarity
(contract-call? .StoryDAO get-proposal u1)
```

**Check voting power:**
```clarity
(contract-call? .StoryDAO get-total-voting-power 'SP2J6ZY48GV1EZ5V2V5RB9MP66SW86PYKKNRV9EJ7)
```

## Contract Functions

### Public Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `initialize` | title, description | Initialize contract with story metadata |
| `transfer` | amount, sender, recipient | Transfer STORY tokens |
| `stake-tokens` | amount | Stake tokens for increased voting power |
| `unstake-tokens` | amount | Unstake previously staked tokens |
| `create-proposal` | proposal-type, title, description, related-chapter-id, related-character-id | Create a new governance proposal |
| `vote` | proposal-id, vote-for | Cast a vote on a proposal |
| `execute-proposal` | proposal-id | Execute a passed proposal |
| `create-character` | name, description | Create a new story character |
| `submit-chapter` | title, content-hash, chapter-number | Submit a new chapter |
| `create-content-escrow` | chapter-id, amount, release-block, required-votes | Create escrow for content release |
| `release-escrow` | escrow-id | Release content from escrow |
| `claim-rewards` | none | Claim accumulated contributor rewards |
| `update-character-fate` | character-id, proposal-id | Update character fate after proposal passes |

### Read-Only Functions

| Function | Parameters | Description |
|----------|------------|-------------|
| `get-balance` | account | Get token balance of an account |
| `get-staked-balance` | account | Get staked token balance |
| `get-total-voting-power` | account | Get combined voting power |
| `get-proposal` | proposal-id | Get proposal details |
| `get-user-vote` | proposal-id, voter | Get user's vote on a proposal |
| `get-character` | character-id | Get character details |
| `get-chapter` | chapter-id | Get chapter details |
| `get-escrow` | escrow-id | Get escrow details |
| `get-story-info` | none | Get story metadata and statistics |
| `get-contributor-rewards` | contributor | Get pending rewards for contributor |
| `is-voting-active` | proposal-id | Check if voting is active |
| `get-chapter-owner` | chapter-id | Get NFT owner of a chapter |
| `get-name` | none | Get token name |
| `get-symbol` | none | Get token symbol |
| `get-decimals` | none | Get token decimals |
| `get-total-supply` | none | Get total token supply |

## Deployment Guide

### Local Development (Devnet)

1. Ensure Clarinet is installed and configured
2. Run the local devnet:

```bash
cd StoryDAO_contract
clarinet integrate
```

3. Deploy contracts using the Clarinet console:

```bash
clarinet console
```

### Testnet Deployment

1. Configure your deployment settings in `settings/Testnet.toml`

2. Generate deployment plan:

```bash
clarinet deployments generate --testnet
```

3. Apply the deployment:

```bash
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Configure your deployment settings in `settings/Mainnet.toml`

2. Ensure you have sufficient STX for deployment fees

3. Generate and review the deployment plan:

```bash
clarinet deployments generate --mainnet
```

4. Apply the deployment:

```bash
clarinet deployments apply --mainnet
```

### Post-Deployment

After deploying the contract, the contract owner must initialize it:

1. Call `initialize` with the story title and description
2. Distribute initial tokens to community members
3. Create initial characters if needed
4. Begin accepting chapter submissions and proposals

## Security Notes

### Access Control
- Only the contract owner can initialize the contract
- Only the original sender can transfer their own tokens
- Proposal creation requires a minimum token threshold (1,000,000 tokens)

### Voting Security
- Users can only vote once per proposal
- Voting power is locked at the time of voting
- Quorum requirements prevent minority takeover

### Token Safety
- Staked tokens are locked in the contract and cannot be transferred
- Escrow tokens are locked until release conditions are met
- Reward tokens are minted only for successful proposal creators

### Content Integrity
- Chapter content is stored as 32-byte hashes (content stored off-chain)
- Chapter NFTs provide immutable ownership records
- Escrow system ensures content creators have skin in the game

### Known Limitations
- Voting period is fixed at 144 blocks (~24 hours)
- No delegation of voting power
- Character fate can only be updated once per passed proposal
- No mechanism to modify governance parameters after deployment

### Recommendations
- Store content hashes using IPFS or similar decentralized storage
- Implement a frontend that validates content against stored hashes
- Consider implementing timelock for governance proposals
- Monitor proposal activity to prevent spam attacks
- Keep private keys secure for the contract owner account

## License

This project is open source. See the LICENSE file for details.

---

Built with Clarity on Stacks Blockchain
