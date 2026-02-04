## Overview

VoteEdu is a decentralized blockchain-based voting system designed for school governance. It enables students to participate transparently in school decisions through secure, immutable voting on the Stacks blockchain using Clarity smart contracts.

## Features

- **Student Registration**: Secure registration system for eligible students
- **Proposal Creation**: Students and administrators can create governance proposals
- **Voting Mechanism**: One student, one vote per proposal
- **Vote Delegation**: Students can delegate their voting power to representatives
- **Transparent Results**: Real-time, immutable vote counting
- **Time-Bound Voting**: Proposals have start and end times
- **Vote Privacy**: While results are transparent, individual votes are recorded securely
- **Admin Controls**: School administrators can manage the system

## System Components

### Student Management
- Register students with unique IDs
- Track voting eligibility
- Manage student status (active/inactive)

### Proposal System
- Create proposals with descriptions and voting periods
- Set proposal categories (budget, policy, event, etc.)
- Track proposal status (pending, active, passed, rejected)

### Voting Process
- Cast votes (for/against/abstain)
- Delegate voting power
- Prevent double voting
- Automatic vote tallying

### Results & Analytics
- Real-time vote counts
- Proposal outcome determination
- Historical voting records
- Participation statistics

## Technical Details

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Tool**: Clarinet
- **Contract Structure**: Single comprehensive contract

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone or navigate to project
cd vote-edu

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### For Students
1. Register with your student ID
2. Browse active proposals
3. Cast your vote or delegate to a representative
4. View results and participation history

### For Administrators
1. Register eligible students
2. Create governance proposals
3. Monitor voting participation
4. Review and implement passed proposals

## Security Features

- Immutable vote records
- Prevention of double voting
- Time-locked voting periods
- Role-based access control
- Transparent audit trail

## Governance Categories

- Budget allocation
- Policy changes
- Event planning
- Curriculum feedback
- Campus improvements
- Club funding

## Future Enhancements

- Multi-signature proposal approval
- Quorum requirements
- Weighted voting based on grade level
- Anonymous voting options
- Integration with student ID systems

## License

MIT License

## Contact

For questions or support, contact your school's technology department.
