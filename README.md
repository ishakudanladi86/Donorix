# Donorix - Tokenized Micro-Donations Platform

🗂️ **Donorix** is a decentralized micro-donations platform built on the Stacks blockchain using Clarity smart contracts. The platform enables transparent, efficient, and rewarding charitable giving where every small token counts.

## 🎯 Overview

Donorix revolutionizes charitable giving by creating a transparent, blockchain-based platform where donors can contribute small amounts (micro-donations) to various causes and campaigns. The platform features automated fund distribution, donor rewards, and complete transparency in how donations are used.

## 🚀 Key Features

### Micro-Donation System
- **Low Barrier to Entry**: Accept donations as small as 1 STX token
- **Transparent Tracking**: Every donation is recorded on-chain with full transparency
- **Campaign Management**: Organizations can create and manage fundraising campaigns
- **Milestone-Based Goals**: Campaigns with specific targets and achievement milestones

### Automated Distribution
- **Smart Fund Management**: Automated distribution based on campaign rules
- **Fee Structure**: Minimal platform fees (2%) to sustain operations
- **Emergency Withdrawals**: Campaign creators can withdraw funds early with penalties
- **Refund Mechanisms**: Automatic refunds if campaigns don't meet minimum goals

### Donor Rewards & Recognition
- **Achievement System**: Badges and levels for consistent donors
- **Reward Tokens**: Virtual rewards for reaching donation milestones
- **Leaderboards**: Recognition for top contributors (anonymous or public)
- **Impact Tracking**: Real-time updates on how donations make a difference

### Trust & Verification
- **Campaign Verification**: Verified status for legitimate organizations
- **Fund Transparency**: Real-time tracking of fund allocation and usage
- **Milestone Reporting**: Regular updates from campaign creators
- **Community Voting**: Donor input on campaign legitimacy and impact

## 📋 Smart Contracts

The system consists of two main smart contracts:

### 1. Donation Manager (`donation-manager.clar`)
The core contract handling all donation operations including:
- Campaign creation and management
- Donation processing and tracking
- Fund distribution and withdrawal
- Campaign milestone management
- Fee collection and platform operations

### 2. Reward System (`reward-system.clar`)
Manages donor rewards and recognition:
- Donor achievement tracking
- Reward token distribution
- Leaderboard management
- Badge and milestone systems
- Impact measurement and reporting

## 🔧 Technical Architecture

### Data Structures
- **Campaigns**: Complete campaign information with goals, descriptions, and status
- **Donations**: Individual donation records with amounts, timestamps, and donor info
- **Rewards**: Donor achievement levels, badges, and reward balances
- **Milestones**: Campaign progress tracking and reporting

### Donation Flow
1. **Campaign Creation**: Organizations create fundraising campaigns with goals
2. **Donation Processing**: Donors contribute any amount to active campaigns
3. **Fund Accumulation**: Donations accumulate toward campaign goals
4. **Milestone Tracking**: Automatic milestone achievement detection
5. **Fund Distribution**: Automated distribution when conditions are met
6. **Impact Reporting**: Regular updates on fund usage and impact

### Reward Mechanics
1. **Achievement Tracking**: Monitor donor activity and contribution patterns
2. **Level Progression**: Donors advance through Bronze, Silver, Gold, Platinum levels
3. **Badge System**: Special badges for various donation achievements
4. **Community Recognition**: Leaderboards and recognition systems
5. **Impact Visualization**: Real-time dashboards showing collective impact

## 🏗️ Project Structure

```
Donorix/
├── contracts/
│   ├── donation-manager.clar        # Main donation logic
│   └── reward-system.clar           # Rewards and achievements
├── tests/
│   ├── donation-manager.test.ts     # Donation contract tests
│   └── reward-system.test.ts        # Reward contract tests
├── settings/
│   ├── Devnet.toml                  # Development network config
│   ├── Testnet.toml                 # Test network config
│   └── Mainnet.toml                 # Main network config
├── Clarinet.toml                    # Project configuration
├── package.json                     # Node.js dependencies
└── README.md                        # This documentation
```

## 🛠️ Development Setup

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development toolkit
- [Node.js](https://nodejs.org/) - For running tests and tooling
- [VS Code](https://code.visualstudio.com/) - Recommended IDE with Clarity support

### Installation
1. Clone the repository
2. Install dependencies: `npm install`
3. Check contract syntax: `clarinet check`
4. Run tests: `clarinet test`

### Development Commands
```bash
# Check contract syntax
clarinet check

# Run all tests
clarinet test

# Start local blockchain
clarinet integrate

# Deploy to testnet
clarinet deploy --testnet
```

## 💰 Campaign Types

### Individual Campaigns
- Personal fundraisers for specific causes
- Medical emergency funding
- Educational expense support
- Community project funding

### Organizational Campaigns
- Registered charity fundraising
- Non-profit project funding
- Community initiative support
- Disaster relief campaigns

### Recurring Campaigns
- Monthly charitable giving
- Subscription-based support
- Long-term project funding
- Ongoing operational support

## 🏆 Donor Recognition System

### Achievement Levels
- **Bronze Donor**: First donation completed
- **Silver Donor**: 10+ donations or 100+ STX total
- **Gold Donor**: 50+ donations or 500+ STX total  
- **Platinum Donor**: 100+ donations or 1000+ STX total

### Special Badges
- **First Donor**: First to donate to a new campaign
- **Goal Achiever**: Helped a campaign reach its goal
- **Consistent Giver**: Monthly donations for 6+ months
- **Impact Champion**: Donated to 10+ different campaigns
- **Community Builder**: Referred 5+ new donors

### Rewards & Benefits
- **Priority Access**: Early access to new campaigns
- **Reduced Fees**: Lower platform fees for high-level donors
- **Exclusive Campaigns**: Access to special donor-only campaigns
- **Impact Reports**: Detailed reports on donation impact
- **Community Recognition**: Featured on platform leaderboards

## 🔒 Security & Transparency

### Fund Safety
- All donations held in secure smart contracts
- Multi-signature controls for large withdrawals
- Time-locked fund releases for accountability
- Emergency recovery mechanisms for edge cases

### Transparency Features
- Real-time donation tracking
- Public campaign progress updates
- Open fund allocation records
- Community oversight mechanisms

### Privacy Protection
- Optional anonymous donations
- Donor privacy controls
- Secure personal information handling
- GDPR compliance considerations

## 📊 Platform Economics

### Fee Structure
- **Platform Fee**: 2% of all donations
- **Payment Processing**: Minimal blockchain transaction fees
- **Withdrawal Fee**: 1% for early campaign withdrawals
- **Verification Fee**: One-time fee for organization verification

### Revenue Distribution
- **Development**: 40% for platform development and maintenance
- **Operations**: 30% for platform operations and support
- **Marketing**: 20% for user acquisition and campaign promotion
- **Reserve Fund**: 10% for emergency operations and improvements

## 🌐 Network Deployment

### Testnet
- Campaign testing and validation
- Donation flow verification
- Smart contract integration testing

### Mainnet
- Production deployment
- Real donation processing
- Full platform functionality

## 📈 Future Enhancements

### Advanced Features
- Multi-token support (beyond STX)
- Integration with traditional payment systems
- Mobile application for easy donations
- AI-powered campaign recommendation system
- Cross-chain compatibility for broader reach

### Social Features
- Donor community forums
- Campaign creator networking
- Social sharing and viral campaigns
- Gamification elements for increased engagement
- Corporate partnership programs

### Analytics & Insights
- Advanced donation analytics
- Impact measurement tools
- Predictive campaign success modeling
- Donor behavior insights
- Market trend analysis

## 🤝 Contributing

We welcome contributions to Donorix! Whether you're:
- **Developers**: Contributing code, fixing bugs, or adding features
- **Campaign Creators**: Testing the platform and providing feedback
- **Donors**: Using the platform and sharing experiences
- **Community**: Spreading awareness and building the ecosystem

## 📄 License

This project is licensed under the MIT License - see the LICENSE file for details.

## 📞 Support & Community

### Get Help
- **Documentation**: Comprehensive guides and tutorials
- **Community Forum**: Connect with other users and developers
- **Support Tickets**: Direct support for technical issues
- **Video Tutorials**: Step-by-step platform usage guides

### Stay Connected
- **Twitter**: @DonorixPlatform
- **Discord**: Join our community server
- **Blog**: Regular updates and impact stories
- **Newsletter**: Weekly platform updates and success stories

---

**Donorix** - Where every small token counts toward making a big difference! 💝✨

*Empowering transparent, efficient, and rewarding charitable giving through blockchain technology.*