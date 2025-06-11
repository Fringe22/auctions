const hre = require("hardhat");
const deploymentArgs = require("../deployment-args.js");

// Network information for logging
const NETWORK_INFO = {
  ethereum: { name: "Ethereum Mainnet", explorer: "https://etherscan.io/address/" },
  bsc: { name: "BSC Mainnet", explorer: "https://bscscan.com/address/" },
  bscTestnet: { name: "BSC Testnet", explorer: "https://testnet.bscscan.com/address/" },
  hardhat: { name: "Hardhat Local", explorer: "Local deployment" }
};

async function main() {
  const networkName = hre.network.name;
  const networkInfo = NETWORK_INFO[networkName] || { name: networkName, explorer: "Unknown" };
  
  console.log(`🚀 Deploying AuctionApplication to ${networkInfo.name}...`);
  console.log(`📡 Network: ${networkName}`);
  console.log(`🔗 Chain ID: ${hre.network.config.chainId}`);
  
  // Get deployer account
  const [deployer] = await hre.ethers.getSigners();
  console.log(`👤 Deploying with account: ${deployer.address}`);
  
  // Check balance
  const balance = await deployer.provider.getBalance(deployer.address);
  console.log(`💰 Account balance: ${hre.ethers.formatEther(balance)} ETH`);
  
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
  
  try {
    const AuctionApplication = await hre.ethers.getContractFactory("AuctionApplication");
    
    // Deploy with constructor arguments
    const auctionApp = await AuctionApplication.deploy(
      nodeConsensus,
      cellframeToken
    );

    console.log("⏳ Waiting for deployment transaction to be mined...");
    await auctionApp.waitForDeployment();
    
    const contractAddress = await auctionApp.getAddress();
    const deploymentTx = auctionApp.deploymentTransaction();

    console.log(`✅ AuctionApplication deployed successfully!`);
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
      gasUsed: deploymentTx.gasLimit?.toString() || "N/A"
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

    console.log("\n🎉 Deployment completed successfully!");
    console.log("\n📋 Next Steps:");
    console.log("1. ✅ Update your frontend/backend with the contract address");
    console.log("2. ✅ Ensure consensus addresses have appropriate permissions");
    console.log("3. ✅ Test contract functionality on the deployed network");
    console.log("4. ✅ Consider setting up monitoring for the contract");

  } catch (error) {
    console.error("\n❌ Deployment failed!");
    console.error("Error:", error.message);
    
    if (error.message.includes("insufficient funds")) {
      console.error("💡 Solution: Fund the deployer account with ETH");
    } else if (error.message.includes("nonce")) {
      console.error("💡 Solution: Check if the account has pending transactions");
    } else if (error.message.includes("gas")) {
      console.error("💡 Solution: Increase gas limit or gas price");
    }
    
    process.exit(1);
  }
}

// Execute deployment
main()
  .then(() => process.exit(0))
  .catch((error) => {
    console.error("❌ Unexpected error during deployment:");
    console.error(error);
    process.exit(1);
  });
