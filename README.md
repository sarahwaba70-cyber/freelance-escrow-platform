
A decentralized escrow system built on the Stacks blockchain that protects freelancers and clients from fraudulent transactions. The platform holds BTC/STX payments in secure escrow until work is verified and approved, eliminating payment disputes and scams.

## Overview

This smart contract provides a trustless intermediary for freelance work payments. Clients deposit funds into escrow when creating a job, and freelancers can confidently complete work knowing payment is secured. Funds are only released upon client approval or through dispute resolution mechanisms.

## Core Features

### Job Management
- Create freelance jobs with detailed specifications and payment terms
- Set milestones with individual payment amounts
- Define job deadlines and completion requirements
- Track job status through the entire lifecycle

### Secure Escrow
- Client deposits full payment or milestone amounts upfront
- Funds locked in contract until completion or cancellation
- Automatic refunds for cancelled jobs before work begins
- Protection against payment fraud for both parties

### Milestone System
- Break large projects into smaller deliverable chunks
- Release payments incrementally as work progresses
- Each milestone has independent approval workflow
- Prevents disputes over partial work completion

### Dispute Resolution
- Either party can raise disputes on jobs or milestones
- Time-bound dispute windows for fairness
- Arbitrator role for neutral third-party resolution
- Evidence submission system for dispute claims

### Fee Collection
- Platform fee charged on successful job completions
- Transparent fee structure visible to all parties
- Fee withdrawal mechanism for platform operators
- Configurable fee percentages for different transaction sizes

## User Roles

**Clients**: Create jobs, deposit escrow funds, approve completed work
**Freelancers**: Accept jobs, complete deliverables, claim payments
**Arbitrators**: Resolve disputes fairly based on submitted evidence
**Contract Owner**: Manage platform settings, collect fees, assign arbitrators

## Security Features

- Principal-based authentication ensures only authorized actions
- Time-lock mechanisms prevent premature fund releases
- Immutable job records maintain complete audit trails
- Emergency pause functionality for critical security events

## Usage Workflow

1. Client creates job posting with payment amount and requirements
2. Freelancer accepts the job assignment
3. Client deposits payment into escrow contract
4. Freelancer completes work and marks job as finished
5. Client reviews and approves completed work
6. Platform releases payment minus platform fee
7. Freelancer withdraws earned funds

## Technical Details

- Built with Clarity smart contract language
- Deployed on Stacks blockchain for Bitcoin security
- Supports STX token payments natively
- Gas-optimized for cost-efficient transactions
- Comprehensive error handling with descriptive codes

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm/yarn
- Stacks wallet for testing

### Installation
```bash
npm install
clarinet check
clarinet test
```

### Testing
```bash
clarinet console
clarinet test
```

## Contract Functions

### Administrative
- `initialize-contract`: Set up initial platform parameters
- `set-platform-fee`: Adjust fee percentage
- `add-arbitrator`: Grant arbitration privileges
- `pause-contract`: Emergency stop mechanism

### Job Operations
- `create-job`: Post new freelance opportunity
- `accept-job`: Freelancer claims available job
- `complete-job`: Mark work as finished
- `approve-job`: Client confirms satisfactory completion
- `cancel-job`: Terminate job before work begins

### Escrow Operations
- `deposit-escrow`: Lock payment funds in contract
- `release-payment`: Transfer funds to freelancer
- `refund-client`: Return funds for cancelled jobs
- `withdraw-earnings`: Freelancer claims completed payments

### Milestone Operations
- `create-milestone`: Add deliverable checkpoint
- `complete-milestone`: Mark milestone finished
- `approve-milestone`: Approve individual milestone
- `release-milestone-payment`: Pay for approved milestone

### Dispute Operations
- `raise-dispute`: Initiate disagreement resolution
- `submit-evidence`: Provide dispute documentation
- `resolve-dispute`: Arbitrator makes final decision

## Development Roadmap

- Multi-signature escrow for high-value contracts
- Reputation scoring system for users
- Automated release timers for abandoned disputes
- Integration with decentralized storage for work proofs
- Mobile wallet compatibility
- Multi-token support beyond STX

## License

MIT License

## Contact

For questions, issues, or contributions, please open an issue in the repository.
