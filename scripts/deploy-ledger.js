const hre = require("hardhat");
const deploymentArgs = require("../deployment-args.js");

// Network information for logging
const NETWORK_INFO = {
  ethereum: { name: "Ethereum Mainnet", explorer: "https://etherscan.io/address/" },
  bsc: { name: "BSC Mainnet", explorer: "https://bscscan.com/address/" },
  bscTestnet: { name: "BSC Testnet", explorer: "https://testnet.bscscan.com/address/" },
};

// Deployment checklist
const LEDGER_CHECKLIST = [
  "✓ Ledger device connected via USB",
  "✓ Ledger device unlocked with PIN",
  "✓ Ethereum app opened on Ledger",
  "✓ Blind Signing enabled in Ethereum app settings",
  "✓ No other wallet (MetaMask, etc.) connected to Ledger",
  "✓ Sufficient ETH/BNB balance for gas fees",
  "✓ Correct network selected",
];

async function main() {
  const networkName = hre.network.name;
  const networkInfo = NETWORK_INFO[networkName] || { name: networkName, explorer: "Unknown" };
  
  console.log(`🔐 Ledger Deployment - AuctionApplication`);
  console.log(`📡 Network: ${networkInfo.name} (${networkName})`);
  console.log(`🔗 Chain ID: ${hre.network.config.chainId}`);
  
  // Display pre-deployment checklist
  console.log("\n📋 Pre-deployment Checklist:");
  LEDGER_CHECKLIST.forEach(item => console.log(`  ${item}`));
  
  console.log("\n⚠️  IMPORTANT NOTES:");
  console.log("   • Confirm EACH transaction on your Ledger device");
  console.log("   • Do NOT disconnect Ledger during deployment");
  console.log("   • Deployment may take several minutes");
  
  // Wait for user confirmation
  console.log("\n⏳ Press ENTER when ready to proceed...");
  await new Promise(resolve => {
    process.stdin.once('data', resolve);
  });
  
  // Get Ledger accounts
  const accounts = await hre.ethers.getSigners();
  if (accounts.length === 0) {
    console.log("❌ No Ledger accounts configured!");
    console.log("Please add your Ledger addresses to hardhat.config.js");
    process.exit(1);
  }
  
  const deployer = accounts[0];
  console.log(`👤 Deploying with Ledger account: ${deployer.address}`);
  
  // Check balance
  const balance = await deployer.provider.getBalance(deployer.address);
  console.log(`💰 Account balance: ${hre.ethers.formatEther(balance)} ${networkName === 'ethereum' ? 'ETH' : 'BNB'}`);
  
  if (balance === 0n) {
    console.log("❌ Account has zero balance! Please fund the account.");
    process.exit(1);
  }

  // Get deployment arguments from config file
  const nodeConsensus = deploymentArgs.nodeConsensus;
  const cellframeToken = deploymentArgs.cellframeToken[networkName];

  // Validate arguments
  if (!cellframeToken || cellframeToken === "0x0000000000000000000000000000000000000000") {
    console.log(`❌ Cellframe token address not configured for network: ${networkName}`);
    console.log("Please update deployment-args.js with correct token address");
    process.exit(1);
  }

  console.log("\n📋 Deployment Parameters:");
  console.log(`🔐 Node Consensus: ${nodeConsensus}`);
  console.log(`🪙 Cellframe Token: ${cellframeToken}`);

  // Deploy AuctionApplication contract
  console.log("\n📦 Deploying AuctionApplication contract...");
  console.log("🔐 CONFIRM DEPLOYMENT TRANSACTION ON YOUR LEDGER DEVICE");
  
  try {
    const AuctionApplication = await hre.ethers.getContractFactory("AuctionApplication");
    
    // Deploy with constructor arguments
    console.log("⏳ Waiting for Ledger confirmation...");
    const auctionApp = await AuctionApplication.deploy(
      nodeConsensus,
      cellframeToken
    );

    console.log("⏳ Transaction sent! Waiting for confirmation...");
    await auctionApp.waitForDeployment();
    
    const contractAddress = await auctionApp.getAddress();
    const deploymentTx = auctionApp.deploymentTransaction();

    console.log(`\n✅ AuctionApplication deployed successfully!`);
    console.log(`📍 Contract Address: ${contractAddress}`);
    console.log(`📋 Transaction Hash: ${deploymentTx.hash}`);
    console.log(`🔍 Block Explorer: ${networkInfo.explorer}${contractAddress}`);

    // Verify deployment by reading contract state
    console.log("\n🔍 Verifying deployment...");
    const deployedNodeConsensus = await auctionApp.nodeConsensus();
    const deployedCellToken = await auctionApp.cellframeToken();

    console.log(`✓ Node Consensus: ${deployedNodeConsensus}`);
    console.log(`✓ Cellframe Token: ${deployedCellToken}`);

    // Save deployment information
    const deploymentInfo = {
      network: networkName,
      chainId: hre.network.config.chainId,
      contractAddress: contractAddress,
      transactionHash: deploymentTx.hash,
      deployer: deployer.address,
      nodeConsensus: deployedNodeConsensus,
      cellframeToken: deployedCellToken,
      timestamp: new Date().toISOString(),
      deploymentMethod: "Ledger Hardware Wallet"
    };

    console.log("\n📊 Deployment Summary:");
    console.log(JSON.stringify(deploymentInfo, null, 2));

    // Contract verification on block explorer (if not local network)
    if (networkName !== "hardhat" && (process.env.ETHERSCAN_API_KEY || process.env.BSCSCAN_API_KEY)) {
      console.log("\n🔍 Attempting contract verification...");
      try {
        await hre.run("verify:verify", {
          address: contractAddress,
          constructorArguments: [nodeConsensus, cellframeToken],
        });
        console.log("✅ Contract verified on block explorer");
      } catch (error) {
        console.log("❌ Contract verification failed:", error.message);
        console.log("You can verify manually later with the constructor arguments above");
      }
    }

    console.log("\n🎉 Ledger Deployment completed successfully!");
    console.log("\n📋 Next Steps:");
    console.log("1. ✅ Save the contract address and transaction hash");
    console.log("2. ✅ Update your frontend/backend with the contract address");
    console.log("3. ✅ Test contract functionality");
    console.log("4. ✅ Consider setting up monitoring for the contract");
    console.log("\n🔐 Your private keys remained secure on the Ledger device!");

  } catch (error) {
    console.error("\n❌ Ledger Deployment failed!");
    console.error("Error:", error.message);
    
    if (error.message.includes("insufficient funds")) {
      console.error("💡 Solution: Fund the Ledger account with ETH/BNB");
    } else if (error.message.includes("rejected")) {
      console.error("💡 Solution: User rejected transaction on Ledger device");
    } else if (error.message.includes("transport")) {
      console.error("💡 Solution: Check Ledger connection and Ethereum app");
    } else if (error.message.includes("blind signing")) {
      console.error("💡 Solution: Enable Blind Signing in Ethereum app settings");
    }
    
    process.exit(1);
  }
}

// Execute deployment
main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Unexpected error during Ledger deployment:");
    console.error(error);
    process.exit(1);
  }); 