require("@nomicfoundation/hardhat-toolbox");
require("@nomicfoundation/hardhat-ledger");
require("dotenv").config();

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  solidity: {
    version: "0.8.18",
    settings: {
      optimizer: {
        enabled: true,
        runs: 200,
      },
    },
  },
  networks: {
    // Ethereum Mainnet
    ethereum: {
      url: process.env.ETHEREUM_RPC_URL || "https://eth-mainnet.g.alchemy.com/v2/YOUR_ALCHEMY_KEY",
      chainId: 1,
      gas: 6000000,
      gasPrice: 20000000000,
      // Support for private key deployment
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
      // Support for Ledger deployment
      ledgerAccounts: [
        // Replace with your actual Ledger addresses
        // Example: "0xa809931e3b38059adae9bc5455bc567d0509ab92"
      ],
    },
    // BSC Mainnet
    bsc: {
      url: process.env.BSC_RPC_URL || "https://bsc-dataseed1.binance.org/",
      chainId: 56,
      gas: 6000000,
      gasPrice: 5000000000, // 5 gwei
      // Support for private key deployment
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
      // Support for Ledger deployment
      ledgerAccounts: [
        // Replace with your actual Ledger addresses
      ],
    },
    // BSC Testnet
    bscTestnet: {
      url: process.env.BSC_TESTNET_RPC_URL || "https://data-seed-prebsc-1-s1.binance.org:8545/",
      chainId: 97,
      gas: 6000000,
      gasPrice: 10000000000, // 10 gwei
      // Support for private key deployment
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
      // Support for Ledger deployment
      ledgerAccounts: [
        // Replace with your actual Ledger addresses
      ],
    },
    // Hardhat local network for testing
    hardhat: {
      chainId: 31337,
    },
  },
  etherscan: {
    apiKey: {
      mainnet: process.env.ETHERSCAN_API_KEY,
      bsc: process.env.BSCSCAN_API_KEY,
      bscTestnet: process.env.BSCSCAN_API_KEY,
    },
  },
  paths: {
    sources: "./contracts",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts"
  },
};
