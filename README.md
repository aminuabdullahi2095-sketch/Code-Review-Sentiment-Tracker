# Code Review Sentiment Tracker

A blockchain-based sentiment analysis system for monitoring team communication tone in pull requests. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

The Code Review Sentiment Tracker helps development teams maintain healthy communication patterns by analyzing sentiment in code reviews. The system monitors PR comments, flags potentially harsh language, and tracks positive feedback contributions across team members.

## Features

### Toxicity Detection
- **Real-time monitoring** of code review comments
- **Automated flagging** of harsh or aggressive language
- **Suggested rephrasings** for flagged content
- **Severity scoring** system (low, medium, high, critical)
- **Historical tracking** of flagged comments per user

### Appreciation Metrics
- **Positive feedback tracking** across all contributors
- **Recognition leaderboards** showing top contributors and receivers
- **Team health metrics** based on positive interaction frequency
- **Customizable appreciation categories** (helpful, thorough, creative, etc.)
- **Time-based analytics** for tracking improvement trends

## Architecture

The system consists of two main smart contracts:

1. **toxicity-detector.clar** - Handles detection and logging of potentially toxic language
2. **appreciation-metrics.clar** - Tracks and analyzes positive feedback patterns

### Data Structures

**Toxicity Detector:**
- Comment flags with severity levels
- User toxicity scores
- Rephrasing suggestions
- Timestamp tracking

**Appreciation Metrics:**
- Contributor recognition records
- Category-based appreciation counts
- Leaderboard rankings
- Team sentiment scores

## Smart Contract Features

### Security
- Principal-based access control
- Read-only data validation functions
- Immutable historical records
- Safe arithmetic operations

### Scalability
- Efficient data storage using maps
- Optimized query functions
- Minimal on-chain computation
- Batch processing capabilities

## Use Cases

1. **Team Lead Monitoring** - Track overall team communication health
2. **Developer Self-Awareness** - Individual feedback on communication style
3. **HR Integration** - Provide data for team culture assessments
4. **Onboarding Support** - Help new team members understand communication norms
5. **Recognition Programs** - Identify helpful team members for rewards

## Technical Stack

- **Blockchain:** Stacks
- **Language:** Clarity
- **Framework:** Clarinet
- **Testing:** Vitest
- **Development:** TypeScript support

## Getting Started

### Prerequisites
- Clarinet installed
- Node.js (for testing)
- Stacks wallet (for deployment)

### Installation

```bash
# Clone the repository
git clone <repository-url>

# Navigate to project directory
cd Code-Review-Sentiment-Tracker

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Start local devnet
clarinet integrate

# Run console
clarinet console
```

## Contract Deployment

The contracts can be deployed to:
- **Devnet** - Local testing environment
- **Testnet** - Stacks testnet for integration testing
- **Mainnet** - Production Stacks blockchain

Configuration files are provided in the `settings/` directory for each environment.

## Testing

Comprehensive test coverage includes:
- Unit tests for all public functions
- Integration tests for cross-contract interactions
- Edge case validation
- Error handling verification

Run tests with:
```bash
clarinet test
```

## API Reference

### Toxicity Detector

**Public Functions:**
- `flag-comment` - Log a potentially toxic comment
- `get-user-toxicity-score` - Retrieve user's toxicity metrics
- `get-flag-details` - Fetch details of a specific flag
- `update-rephrasing-suggestion` - Add suggested alternative phrasing

**Read-Only Functions:**
- `check-severity-level` - Validate severity classification
- `get-total-flags-count` - Retrieve total system flags
- `get-user-flag-history` - List all flags for a user

### Appreciation Metrics

**Public Functions:**
- `record-appreciation` - Log positive feedback
- `update-appreciation-category` - Modify category definitions
- `get-contributor-stats` - Retrieve user appreciation metrics
- `calculate-team-score` - Compute overall team health

**Read-Only Functions:**
- `get-leaderboard` - Fetch top contributors/receivers
- `get-category-breakdown` - Analyze appreciation by type
- `validate-appreciation-record` - Check record validity

## Contributing

Contributions are welcome! Please ensure:
- All tests pass with `clarinet check`
- Code follows Clarity best practices
- Documentation is updated
- Commit messages are descriptive

## License

MIT License - See LICENSE file for details

## Support

For issues, questions, or contributions:
- Open an issue on GitHub
- Contact the development team
- Review documentation at [docs link]

## Roadmap

- [ ] Integration with GitHub API
- [ ] GitLab support
- [ ] Machine learning sentiment analysis integration
- [ ] Multi-language support
- [ ] Dashboard UI
- [ ] Slack/Discord notifications
- [ ] Custom threshold configuration
- [ ] Team analytics reports

## Acknowledgments

Built with Clarity smart contracts on the Stacks blockchain. Special thanks to the Stacks developer community for their tools and support.

---

**Status:** Active Development  
**Version:** 1.0.0  
**Last Updated:** 2026-02-04
