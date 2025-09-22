# SmartBitcoin

SmartBitcoin is a cross-chain Automated Market Maker (AMM) liquidity pool that brings advanced DeFi functionality to Bitcoin through the Stacks blockchain. This project implements a decentralized exchange protocol that enables Bitcoin-based liquidity provision, token swapping, and cross-chain asset management.

## Features

- **Automated Market Maker (AMM)**: Constant product formula-based token swapping with dynamic pricing
- **Liquidity Pools**: Create and manage liquidity pools for token pairs with proportional rewards
- **Cross-Chain Functionality**: Bridge Bitcoin addresses with Stacks addresses for seamless asset transfer
- **SmartBitcoin Token (SBTC)**: Native fungible token with mint/burn capabilities for cross-chain operations
- **Fee Collection**: 0.3% trading fee (30 basis points) distributed to liquidity providers
- **Slippage Protection**: Built-in slippage tolerance for all trading and liquidity operations
- **Position Management**: Track and manage individual liquidity provider positions
- **Security Features**: Owner-only functions and authorization mechanisms

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity
- **Version**: 1.0.0
- **Clarity Version**: 2
- **Epoch**: 2.5
- **Fee Structure**: 0.3% (30 basis points) on all swaps
- **Minimum Liquidity**: 1,000 units to prevent division by zero

## Architecture

### Core Components

1. **Liquidity Pools**: Dual-token reserves with automated price discovery
2. **Position Tracking**: Individual liquidity provider position management
3. **Token Authorization**: Whitelist system for cross-chain compatible tokens
4. **Bitcoin Bridge**: Address mapping for cross-chain operations
5. **Fee Distribution**: Proportional fee sharing among liquidity providers

### Smart Contract Functions

#### Public Functions

**Pool Management**
- `initialize()`: Initialize the contract (owner only)
- `create-pool(token-a, token-b, amount-a, amount-b)`: Create new liquidity pool
- `add-liquidity(token-a, token-b, amount-a, amount-b, min-liquidity)`: Add liquidity to existing pool
- `remove-liquidity(token-a, token-b, liquidity-tokens, min-amount-a, min-amount-b)`: Remove liquidity

**Trading**
- `swap(token-in, token-out, amount-in, min-amount-out)`: Execute token swap with slippage protection

**Cross-Chain Operations**
- `register-bitcoin-address(bitcoin-addr)`: Register Bitcoin address for cross-chain functionality
- `mint-smart-bitcoin(recipient, amount)`: Mint SBTC tokens (owner only)
- `burn-smart-bitcoin(amount)`: Burn SBTC tokens

**Authorization**
- `add-authorized-token(token)`: Add token to authorized list (owner only)

#### Read-Only Functions

- `get-pool-info(token-a, token-b)`: Retrieve pool reserves and metrics
- `get-user-liquidity(user, token-a, token-b)`: Get user's liquidity position
- `get-amount-out(amount-in, reserve-in, reserve-out)`: Calculate swap output
- `get-bitcoin-address(stacks-addr)`: Get associated Bitcoin address
- `is-authorized-token(token)`: Check token authorization status
- `get-smart-bitcoin-balance(user)`: Get SBTC balance
- `get-smart-bitcoin-total-supply()`: Get total SBTC supply

## Installation

### Prerequisites

- [Clarinet CLI](https://github.com/hirosystems/clarinet)
- Node.js (v16 or higher)
- TypeScript

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd SmartBitcoin
```

2. Install dependencies:
```bash
cd SmartBitcoin_contract
npm install
```

3. Verify Clarinet installation:
```bash
clarinet --version
```

4. Check contract syntax:
```bash
clarinet check
```

5. Run tests:
```bash
npm test
```

## Usage Examples

### Creating a Liquidity Pool

```clarity
;; Create a new pool with 1000 token-a and 2000 token-b
(contract-call? .SmartBitcoin create-pool
  'SP1234...TOKEN-A
  'SP5678...TOKEN-B
  u1000
  u2000)
```

### Adding Liquidity

```clarity
;; Add liquidity to existing pool
(contract-call? .SmartBitcoin add-liquidity
  'SP1234...TOKEN-A
  'SP5678...TOKEN-B
  u500
  u1000
  u100) ;; minimum liquidity tokens expected
```

### Token Swapping

```clarity
;; Swap 100 token-a for token-b with 5% slippage tolerance
(contract-call? .SmartBitcoin swap
  'SP1234...TOKEN-A
  'SP5678...TOKEN-B
  u100
  u95) ;; minimum 95 tokens out (5% slippage)
```

### Cross-Chain Registration

```clarity
;; Register Bitcoin address for cross-chain operations
(contract-call? .SmartBitcoin register-bitcoin-address
  "bc1qxy2kgdygjrsqtzq2n0yrf2493p83kkfjhx0wlh")
```

### Querying Pool Information

```clarity
;; Get pool reserves and metrics
(contract-call? .SmartBitcoin get-pool-info
  'SP1234...TOKEN-A
  'SP5678...TOKEN-B)
```

## Deployment Guide

### Local Deployment

1. Start Clarinet console:
```bash
clarinet console
```

2. Deploy contract:
```clarity
::deploy_contracts
```

3. Initialize contract:
```clarity
(contract-call? .SmartBitcoin initialize)
```

### Testnet Deployment

1. Configure network in `Clarinet.toml`:
```toml
[network]
name = "testnet"
node_rpc_address = "https://stacks-node-api.testnet.stacks.co"
```

2. Deploy to testnet:
```bash
clarinet deployments apply --network testnet
```

### Mainnet Deployment

1. Configure mainnet network:
```toml
[network]
name = "mainnet"
node_rpc_address = "https://stacks-node-api.mainnet.stacks.co"
```

2. Deploy with production settings:
```bash
clarinet deployments apply --network mainnet
```

## Security Considerations

### Access Controls
- **Owner-Only Functions**: Critical functions like initialization, token authorization, and SBTC minting are restricted to contract owner
- **Authorization System**: Token whitelist prevents unauthorized cross-chain operations

### Financial Security
- **Slippage Protection**: All trading functions include minimum output parameters
- **Minimum Liquidity**: 1,000 unit minimum prevents division by zero attacks
- **Integer Overflow Protection**: Clarity's built-in integer safety prevents overflow attacks

### Operational Security
- **Pool Validation**: Comprehensive checks for pool existence and sufficient reserves
- **Balance Verification**: User balance checks before liquidity removal
- **Fee Calculation**: Precise fee calculation prevents value extraction attacks

### Recommended Practices
- Always use slippage protection in frontend applications
- Implement proper input validation in client applications
- Monitor pool reserves and liquidity ratios
- Use time-based constraints for large operations
- Implement emergency pause mechanisms for production use

### Known Limitations
- No flashloan protection (consider implementing reentrancy guards)
- Pool creation is permissionless (consider governance for production)
- No automatic pool fee adjustment mechanism
- Cross-chain bridge operations require external validation

## Development

### Testing

Run the test suite:
```bash
npm test
```

### Code Analysis

Check contract with Clarinet:
```bash
clarinet check contracts/SmartBitcoin.clar
```

### Contributing

1. Fork the repository
2. Create a feature branch
3. Add comprehensive tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

This project is open source. Please review the license file for specific terms and conditions.

## Support

For questions, issues, or contributions, please refer to the project's issue tracker or documentation.