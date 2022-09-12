require("@nomicfoundation/hardhat-toolbox");
require('solidity-coverage');
require('@nomiclabs/hardhat-etherscan');

/** @type import('hardhat/config').HardhatUserConfig */

const DEFAULT_COMPILER_SETTINGS = {
  version: '0.7.6',
  settings: {
    evmVersion: 'istanbul',
    optimizer: {
      enabled: true,
      runs: 1_000_000,
    },
    metadata: {
      bytecodeHash: 'none',
    },
  },
}

module.exports = {
  solidity:{
    compilers: [DEFAULT_COMPILER_SETTINGS],
  },
  networks: {
    hardhat: {
    },
    goerli: {
      url: "https://eth-goerli.g.alchemy.com/v2/UgyRQ_MtUdMO3eaKPYOvEgVaZNVJx0UB",
      accounts: ['296c72a53ae432bf6a3eb7d03f04040da317e9b039b75423e5f9b7e7c22f9aa9'],
      
    }
   },
  etherscan:{
    apiKey: {
      goerli: "JJFD3XCQU6BQRRVFFY6SUQ516SJSUGFDEH"
    } 
  }
}
