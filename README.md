# GrainMarket

A synthetic asset protocol for agricultural commodities on the Stacks blockchain. GrainMarket enables users to create synthetic exposure to traditional agricultural assets like wheat, corn, and soybeans without needing to own the underlying commodities.

## 🌾 Overview

GrainMarket is a decentralized protocol that allows users to mint, trade, and manage synthetic tokens representing agricultural commodities. The protocol is backed by STX collateral and maintains a 150% collateralization ratio to ensure system stability and security.

## ✨ Features

- **Synthetic Asset Creation**: Mint synthetic tokens for wheat, corn, and soybeans
- **Collateral Management**: Deposit and withdraw STX as collateral with overcollateralization requirements
- **Price Tracking**: Real-time price feeds for agricultural commodities
- **Debt Management**: Burn synthetic tokens to reduce debt positions
- **Token Transfers**: Transfer synthetic tokens between users
- **Position Health Monitoring**: Check collateralization ratios and position health
- **Market Controls**: Administrative controls for market operations

## 🔧 Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v2
- **Epoch**: 2.5
- **Collateralization Ratio**: 150% (1.5x)
- **Precision**: 1,000,000 (6 decimal places)
- **Supported Commodities**:
  - Wheat (ID: 1)
  - Corn (ID: 2)
  - Soybeans (ID: 3)

## 🚀 Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) v18 or higher
- [npm](https://www.npmjs.com/) or [yarn](https://yarnpkg.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd GrainMarket
```

2. Install dependencies:
```bash
cd GrainMarket_contract
npm install
```

3. Run tests:
```bash
npm test
```

4. Start Clarinet console:
```bash
clarinet console
```

## 📖 Usage Examples

### Deposit Collateral

```clarity
;; Deposit 1,000,000 micro-STX as collateral
(contract-call? .GrainMarket deposit-collateral u1000000)
```

### Mint Synthetic Assets

```clarity
;; Mint 100 synthetic wheat tokens (requires sufficient collateral)
(contract-call? .GrainMarket mint-synthetic u1 u100)

;; Mint 50 synthetic corn tokens
(contract-call? .GrainMarket mint-synthetic u2 u50)
```

### Transfer Synthetic Assets

```clarity
;; Transfer 25 wheat tokens to another user
(contract-call? .GrainMarket transfer-synthetic u1 u25 'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)
```

### Burn Synthetic Assets

```clarity
;; Burn 10 wheat tokens to reduce debt
(contract-call? .GrainMarket burn-synthetic u1 u10)
```

### Check Balances and Status

```clarity
;; Get user's collateral balance
(contract-call? .GrainMarket get-collateral-balance tx-sender)

;; Get synthetic wheat balance
(contract-call? .GrainMarket get-synthetic-balance tx-sender u1)

;; Check if position is healthy
(contract-call? .GrainMarket is-position-healthy tx-sender)
```

## 📋 Contract Functions

### Public Functions

#### Collateral Management
- `deposit-collateral(amount)` - Deposit STX as collateral
- `withdraw-collateral(amount)` - Withdraw STX collateral (if position allows)

#### Synthetic Asset Operations
- `mint-synthetic(commodity, amount)` - Mint synthetic tokens for a commodity
- `burn-synthetic(commodity, amount)` - Burn synthetic tokens to reduce debt
- `transfer-synthetic(commodity, amount, recipient)` - Transfer synthetic tokens

#### Administrative Functions
- `update-price(commodity, new-price)` - Update commodity prices (owner only)
- `set-market-status(open)` - Toggle market open/closed (owner only)

### Read-Only Functions

#### User Queries
- `get-collateral-balance(user)` - Get user's collateral balance
- `get-synthetic-balance(user, commodity)` - Get user's synthetic token balance
- `get-debt-balance(user, commodity)` - Get user's debt for a commodity
- `is-position-healthy(user)` - Check if user's position is properly collateralized

#### System Queries
- `get-price(commodity)` - Get current price for a commodity
- `get-total-supply(commodity)` - Get total supply of synthetic tokens
- `get-market-status()` - Check if market is open
- `get-total-collateral()` - Get total system collateral

### Error Codes

- `u401` - ERR_UNAUTHORIZED: Caller lacks required permissions
- `u402` - ERR_INSUFFICIENT_BALANCE: Insufficient token balance
- `u403` - ERR_INSUFFICIENT_COLLATERAL: Insufficient collateral for operation
- `u404` - ERR_INVALID_COMMODITY: Invalid commodity ID provided
- `u405` - ERR_MARKET_CLOSED: Market is currently closed
- `u406` - ERR_PRICE_TOO_OLD: Price data is outdated
- `u407` - ERR_LIQUIDATION_RATIO_TOO_LOW: Position below liquidation threshold

## 🚀 Deployment Guide

### Testnet Deployment

1. Configure your Clarinet.toml for testnet:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet deployments apply -p testnet
```

### Mainnet Deployment

1. Update configuration for mainnet in `settings/Mainnet.toml`

2. Deploy with production settings:
```bash
clarinet deployments apply -p mainnet
```

### Post-Deployment Steps

1. Initialize commodity prices:
```clarity
;; Set initial wheat price (1 STX per unit)
(contract-call? .GrainMarket update-price u1 u1000000)

;; Set initial corn price (0.8 STX per unit)
(contract-call? .GrainMarket update-price u2 u800000)

;; Set initial soybeans price (1.2 STX per unit)
(contract-call? .GrainMarket update-price u3 u1200000)
```

2. Open the market:
```clarity
(contract-call? .GrainMarket set-market-status true)
```

## 🔒 Security Considerations

### Collateralization
- **Overcollateralization**: 150% collateral ratio protects against price volatility
- **Position Monitoring**: Regular health checks prevent undercollateralized positions
- **Liquidation Prevention**: Users must maintain minimum collateral levels

### Access Control
- **Owner Functions**: Price updates and market controls restricted to contract owner
- **User Isolation**: Each user's collateral and positions are independently managed

### Best Practices

1. **Regular Price Updates**: Ensure commodity prices are updated frequently to reflect market conditions
2. **Position Monitoring**: Users should regularly check position health using `is-position-healthy`
3. **Gradual Operations**: Large minting/burning operations should be done gradually to minimize risk
4. **Market Monitoring**: Watch for market closure announcements and plan accordingly

### Known Limitations

- Price feeds require manual updates by contract owner
- No automatic liquidation mechanism implemented
- Market closure affects all operations simultaneously
- Fixed collateralization ratio cannot be adjusted dynamically

## 📊 Testing

Run the complete test suite:

```bash
npm test
```

Run tests with coverage:

```bash
npm run test:report
```

Watch for changes and re-run tests:

```bash
npm run test:watch
```

## 🤝 Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Ensure all tests pass
6. Submit a pull request

## 📄 License

This project is licensed under the ISC License.

## ⚠️ Disclaimer

This software is provided for educational and research purposes. Users should conduct their own security audits before deploying to mainnet. The authors are not responsible for any losses incurred through the use of this protocol.

---

**GrainMarket** - Bringing traditional agricultural markets to the blockchain.