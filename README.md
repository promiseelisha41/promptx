
A decentralized marketplace for trading verified AI prompts on the Stacks blockchain, built with Clarity smart contracts.

## 🌟 Overview

PromptX enables users to buy, sell, and rate AI prompts in a trustless environment with built-in escrow, reputation systems, and quality verification. Create a marketplace where prompt engineers can monetize their expertise and users can find high-quality, tested prompts.

## ✨ Key Features

### 🛒 **Marketplace Core**
- **Create & List Prompts**: Upload AI prompts with metadata, categories, and pricing
- **Secure Transactions**: Built-in escrow system for safe payments
- **Ownership Tracking**: Digital ownership records for purchased prompts
- **Category System**: Organized by Writing, Coding, Creative, Business, Research, Educational

### 🏆 **Quality & Reputation**
- **Rating System**: 5-star rating system with written reviews
- **Verification Badge**: Automatic verification for prompts with 5+ ratings
- **Reputation Scoring**: User reputation based on sales, ratings, and activity
- **Minimum Standards**: Quality thresholds for sellers and prompt verification

### 💰 **Economics**
- **Platform Fees**: 2.5% fee on all transactions
- **Flexible Pricing**: Price range from 1 STX to 1M STX
- **Revenue Tracking**: Sales analytics for creators
- **Treasury Management**: Platform fee collection and management

### 👥 **User Features**
- **User Profiles**: Customizable profiles with reputation scores
- **Collections**: Favorite and bookmark prompts
- **Purchase History**: Track owned prompts and access counts
- **Seller Analytics**: Revenue and performance metrics

## 🏗️ Architecture

### Smart Contract Structure

```
prompt-market.clar (594 lines)
├── Constants & Error Codes
├── Data Variables (Global State)
├── Data Maps (Core Data Structures)
├── Private Helper Functions
├── Public Functions
│   ├── Prompt Management
│   ├── Marketplace Transactions
│   ├── Rating System
│   └── User Profile Management
└── Read-Only Functions (Data Queries)
```

### Core Data Structures

- **Prompts**: Title, description, category, price, content hash, ratings, sales data
- **User Profiles**: Reputation, sales history, verification status
- **Escrows**: Secure transaction records with buyer/seller details
- **Ratings**: 5-star reviews with written feedback
- **Collections**: User bookmarks and favorites

## 🚀 Quick Start

### Prerequisites
- [Clarinet CLI](https://docs.hiro.so/clarinet) installed
- Node.js and npm for testing

### Installation

```bash
# Clone and setup
cd promptx
npm install

# Check contract syntax
clarinet check

# Run tests
npm test

# Local development
clarinet console
```

### Deploy to Testnet

```bash
clarinet publish --testnet
```

## 📋 Usage Examples

### Create a Prompt
```clarity
(create-prompt 
  "GPT-4 Code Review Assistant" 
  "A comprehensive prompt for code review with security focus"
  u2  ;; CATEGORY-CODING
  u5000000  ;; 5 STX
  0x1234...  ;; IPFS content hash
  "Reviews code for bugs, security..."
  (list "coding" "security" "review")
)
```

### Purchase a Prompt
```clarity
(purchase-prompt u1)  ;; Buy prompt ID 1
```

### Rate a Prompt
```clarity
(rate-prompt u1 u5 "Excellent prompt, very detailed and effective!")
```

### Update Profile
```clarity
(update-profile "PromptMaster")
```

## 📊 Contract Functions

### Public Functions (15)
- `create-prompt` - Create new prompt listing
- `update-prompt` - Modify prompt details
- `purchase-prompt` - Buy a prompt with escrow
- `release-escrow` - Release payment to seller
- `rate-prompt` - Rate purchased prompts
- `update-profile` - Manage user profile
- `add-to-collection` - Bookmark prompts

### Read-Only Functions (12)
- `get-prompt` - Retrieve prompt details
- `get-user-profile` - Get user information
- `get-marketplace-stats` - Platform statistics
- `get-average-rating` - Calculate prompt ratings
- `check-ownership` - Verify prompt ownership
- `get-platform-fee` - Calculate transaction fees

## 🔧 Configuration

### Constants
```clarity
MIN-PRICE: 1 STX
MAX-PRICE: 1M STX
PLATFORM-FEE-RATE: 2.5%
VERIFICATION-THRESHOLD: 5 ratings
MIN-REPUTATION-TO-SELL: 100 points
```

### Categories
1. Writing
2. Coding
3. Creative
4. Business
5. Research
6. Educational
7. Other

## 🧪 Testing

The project includes comprehensive TypeScript tests:

```bash
npm test
```

Test coverage includes:
- Prompt creation and management
- Purchase transactions and escrow
- Rating and verification system
- User profile management
- Edge cases and error handling

## 🛡️ Security Features

- **Input Validation**: All user inputs validated
- **Authorization Checks**: Owner-only functions protected
- **Escrow System**: Secure payment handling
- **Reputation Gates**: Minimum reputation requirements
- **Error Handling**: Comprehensive error codes

## 📈 Roadmap

- [ ] Advanced search and filtering
- [ ] Bulk operations for power users
- [ ] Integration with AI model APIs
- [ ] Mobile-friendly web interface
- [ ] Advanced analytics dashboard
- [ ] Multi-language prompt support

## 🤝 Contributing

1. Fork the repository
2. Create your feature branch
3. Add tests for new functionality
4. Ensure `clarinet check` passes
5. Submit a pull request

## 📄 License

MIT License - see LICENSE file for details

## 🔗 Links

- [Stacks Documentation](https://docs.stacks.co/)
- [Clarity Language Guide](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)

---

**Built with ❤️ using Clarity on Stacks**