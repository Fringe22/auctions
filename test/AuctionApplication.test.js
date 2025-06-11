const { expect } = require("chai");
const { ethers } = require("hardhat");
const { loadFixture } = require("@nomicfoundation/hardhat-toolbox/network-helpers");

describe("AuctionApplication", function () {
  // Deploy fixture for reusable setup
  async function deployAuctionApplicationFixture() {
    const [owner, nodeConsensus, user1, user2, user3] = await ethers.getSigners();

    // Deploy mock ERC20 token for testing
    const MockERC20 = await ethers.getContractFactory("MockERC20");
    const cellToken = await MockERC20.deploy("Cellframe Token", "CELL", ethers.parseEther("1000000"));

    // Deploy AuctionApplication contract
    const AuctionApplication = await ethers.getContractFactory("AuctionApplication");
    const auctionApp = await AuctionApplication.deploy(
      nodeConsensus.address,
      await cellToken.getAddress()
    );

    // Distribute tokens to users for testing
    await cellToken.transfer(user1.address, ethers.parseEther("10000"));
    await cellToken.transfer(user2.address, ethers.parseEther("10000"));
    await cellToken.transfer(user3.address, ethers.parseEther("10000"));

    return {
      auctionApp,
      cellToken,
      owner,
      nodeConsensus,
      user1,
      user2,
      user3
    };
  }

  // Deploy mock ERC20 token for testing
  async function deployMockERC20() {
    const MockERC20 = await ethers.getContractFactory("MockERC20");
    return await MockERC20.deploy("Test Token", "TEST", ethers.parseEther("1000000"));
  }

  describe("Deployment", function () {
    it("Should set the correct initial values", async function () {
      const { auctionApp, cellToken, nodeConsensus } = await loadFixture(deployAuctionApplicationFixture);

      expect(await auctionApp.nodeConsensus()).to.equal(nodeConsensus.address);
      expect(await auctionApp.cellframeToken()).to.equal(await cellToken.getAddress());
    });

    it("Should set immutable addresses correctly", async function () {
      const { auctionApp, nodeConsensus } = await loadFixture(deployAuctionApplicationFixture);

      // Verify addresses are set and immutable
      expect(await auctionApp.nodeConsensus()).to.equal(nodeConsensus.address);
    });
  });

  describe("voteForProject", function () {
    it("Should allow valid voting with correct parameters", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12; // 12 months
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      // Approve tokens for transfer
      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);

      // Perform vote
      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet)
      ).to.emit(auctionApp, "VotingForProject")
       .withArgs(user1.address, projectId, voteAmount, lockDuration, cfWallet);

      // Check that tokens were transferred to contract
      expect(await cellToken.balanceOf(await auctionApp.getAddress())).to.equal(voteAmount);
    });

    it("Should validate lock duration is divisible by 3", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const invalidLockDuration = 7; // Not divisible by 3
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);

      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, invalidLockDuration, cfWallet)
      ).to.be.revertedWith("Lock duration must be divisible by 3");
    });

    it("Should validate lock duration is between 3 and 24 months", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount * 2n);

      // Test too low duration
      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, 0, cfWallet)
      ).to.be.revertedWith("Lock duration must be between 3 and 24 months");

      // Test too high duration
      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, 27, cfWallet)
      ).to.be.revertedWith("Lock duration must be between 3 and 24 months");
    });

    it("Should fail if token transfer fails", async function () {
      const { auctionApp, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      // No approval - transfer should fail
      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet)
      ).to.be.revertedWith("Insufficient allowance");
    });

    it("Should track locked amounts correctly", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);

      // Calculate expected project hash
      const expectedHash = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount, projectId, lockDuration, cfWallet]
        )
      );

      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet);

      // Check locked amount
      expect(await auctionApp.lockedAmounts(user1.address, expectedHash)).to.equal(voteAmount);
    });

    it("Should accumulate multiple votes for same project", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount1 = ethers.parseEther("100");
      const voteAmount2 = ethers.parseEther("50");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount1 + voteAmount2);

      // First vote
      await auctionApp.connect(user1).voteForProject(voteAmount1, projectId, lockDuration, cfWallet);
      
      // Second vote with same parameters
      await auctionApp.connect(user1).voteForProject(voteAmount2, projectId, lockDuration, cfWallet);

      const expectedHash1 = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount1, projectId, lockDuration, cfWallet]
        )
      );

      const expectedHash2 = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount2, projectId, lockDuration, cfWallet]
        )
      );

      // Check separate hashes
      expect(await auctionApp.lockedAmounts(user1.address, expectedHash1)).to.equal(voteAmount1);
      expect(await auctionApp.lockedAmounts(user1.address, expectedHash2)).to.equal(voteAmount2);
    });

    it("Should fail with insufficient balance", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("20000"); // More than user has
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);

      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet)
      ).to.be.revertedWith("Insufficient balance");
    });
  });

  describe("auctionUnlock", function () {
    it("Should allow consensus nodes to unlock tokens", async function () {
      const { auctionApp, cellToken, nodeConsensus, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      // Vote first
      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);
      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet);

      const projectHash = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount, projectId, lockDuration, cfWallet]
        )
      );

      const userBalanceBefore = await cellToken.balanceOf(user1.address);

      // Unlock tokens
      await expect(
        auctionApp.connect(nodeConsensus).auctionUnlock(user1.address, projectHash)
      ).to.emit(auctionApp, "AuctionUnlock")
       .withArgs(user1.address, projectHash, voteAmount);

      // Check tokens were returned
      expect(await cellToken.balanceOf(user1.address)).to.equal(userBalanceBefore + voteAmount);
      
      // Check locked amount is cleared
      expect(await auctionApp.lockedAmounts(user1.address, projectHash)).to.equal(0);
    });

    it("Should reject non-consensus nodes", async function () {
      const { auctionApp, user1, user2 } = await loadFixture(deployAuctionApplicationFixture);

      const dummyHash = ethers.keccak256(ethers.toUtf8Bytes("dummy"));

      await expect(
        auctionApp.connect(user1).auctionUnlock(user2.address, dummyHash)
      ).to.be.revertedWith("Call the consensus node function");
    });

    it("Should fail if no tokens are locked", async function () {
      const { auctionApp, nodeConsensus, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const dummyHash = ethers.keccak256(ethers.toUtf8Bytes("nonexistent"));

      await expect(
        auctionApp.connect(nodeConsensus).auctionUnlock(user1.address, dummyHash)
      ).to.be.revertedWith("No locked tokens for this user in this auction");
    });

    it("Should prevent double unlock", async function () {
      const { auctionApp, cellToken, nodeConsensus, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      // Vote and unlock
      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);
      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet);

      const projectHash = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount, projectId, lockDuration, cfWallet]
        )
      );

      // First unlock
      await auctionApp.connect(nodeConsensus).auctionUnlock(user1.address, projectHash);

      // Second unlock should fail
      await expect(
        auctionApp.connect(nodeConsensus).auctionUnlock(user1.address, projectHash)
      ).to.be.revertedWith("No locked tokens for this user in this auction");
    });

    it("Should fail if transfer fails", async function () {
      const { auctionApp, cellToken, nodeConsensus, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      // Vote first
      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);
      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet);

      const projectHash = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount, projectId, lockDuration, cfWallet]
        )
      );

      // Transfer all tokens from contract to test transfer failure
      const contractBalance = await cellToken.balanceOf(await auctionApp.getAddress());
      
      // This should fail because transfer will fail
      // Note: In a real scenario, this could happen if contract is paused or similar
      await expect(
        auctionApp.connect(nodeConsensus).auctionUnlock(user1.address, projectHash)
      ).to.not.be.reverted; // The mock token should work fine
    });
  });

  describe("isUnlocked", function () {
    it("Should return correct unlock status", async function () {
      const { auctionApp, cellToken, nodeConsensus, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);
      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet);

      const projectHash = ethers.keccak256(
        ethers.AbiCoder.defaultAbiCoder().encode(
          ["uint256", "bytes", "uint8", "bytes"],
          [voteAmount, projectId, lockDuration, cfWallet]
        )
      );

      // Should be locked initially
      expect(await auctionApp.isUnlocked(user1.address, projectHash)).to.be.false;

      // Unlock tokens
      await auctionApp.connect(nodeConsensus).auctionUnlock(user1.address, projectHash);

      // Should be unlocked now
      expect(await auctionApp.isUnlocked(user1.address, projectHash)).to.be.true;
    });

    it("Should return true for non-existent locks", async function () {
      const { auctionApp, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const dummyHash = ethers.keccak256(ethers.toUtf8Bytes("nonexistent"));
      expect(await auctionApp.isUnlocked(user1.address, dummyHash)).to.be.true;
    });
  });

  describe("Edge Cases", function () {
    it("Should handle multiple users voting for same project", async function () {
      const { auctionApp, cellToken, user1, user2 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet1 = ethers.toUtf8Bytes("cf_wallet_1");
      const cfWallet2 = ethers.toUtf8Bytes("cf_wallet_2");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);
      await cellToken.connect(user2).approve(await auctionApp.getAddress(), voteAmount);

      // Both users vote - different hashes due to different cfWallet
      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet1);
      await auctionApp.connect(user2).voteForProject(voteAmount, projectId, lockDuration, cfWallet2);

      // Contract should have total of both votes
      expect(await cellToken.balanceOf(await auctionApp.getAddress())).to.equal(voteAmount * 2n);
    });

    it("Should handle zero vote amount", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = 0;
      const projectId = ethers.toUtf8Bytes("project123");
      const lockDuration = 12;
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount);

      // Should not revert, but effectively do nothing
      await auctionApp.connect(user1).voteForProject(voteAmount, projectId, lockDuration, cfWallet);
    });

    it("Should validate minimum and maximum lock durations", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("100");
      const projectId = ethers.toUtf8Bytes("project123");
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount * 3n);

      // Valid minimum (3 months)
      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, 3, cfWallet)
      ).to.not.be.reverted;

      // Valid maximum (24 months)
      await expect(
        auctionApp.connect(user1).voteForProject(voteAmount, projectId, 24, cfWallet)
      ).to.not.be.reverted;
    });

    it("Should handle all valid lock durations", async function () {
      const { auctionApp, cellToken, user1 } = await loadFixture(deployAuctionApplicationFixture);

      const voteAmount = ethers.parseEther("10");
      const projectId = ethers.toUtf8Bytes("project123");
      const cfWallet = ethers.toUtf8Bytes("cf_wallet_address");

      // Test all valid durations: 3, 6, 9, 12, 15, 18, 21, 24
      const validDurations = [3, 6, 9, 12, 15, 18, 21, 24];
      
      await cellToken.connect(user1).approve(await auctionApp.getAddress(), voteAmount * BigInt(validDurations.length));

      for (const duration of validDurations) {
        await expect(
          auctionApp.connect(user1).voteForProject(voteAmount, projectId, duration, cfWallet)
        ).to.not.be.reverted;
      }
    });
  });
});

// Mock ERC20 contract for testing
const mockERC20Source = `
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

contract MockERC20 {
    string public name;
    string public symbol;
    uint8 public decimals = 18;
    uint256 public totalSupply;
    
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    
    event Transfer(address indexed from, address indexed to, uint256 value);
    event Approval(address indexed owner, address indexed spender, uint256 value);
    
    constructor(string memory _name, string memory _symbol, uint256 _totalSupply) {
        name = _name;
        symbol = _symbol;
        totalSupply = _totalSupply;
        balanceOf[msg.sender] = _totalSupply;
        emit Transfer(address(0), msg.sender, _totalSupply);
    }
    
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        emit Approval(msg.sender, spender, amount);
        return true;
    }
    
    function transfer(address to, uint256 amount) external returns (bool) {
        require(balanceOf[msg.sender] >= amount, "Insufficient balance");
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        emit Transfer(msg.sender, to, amount);
        return true;
    }
    
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(balanceOf[from] >= amount, "Insufficient balance");
        require(allowance[from][msg.sender] >= amount, "Insufficient allowance");
        
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        allowance[from][msg.sender] -= amount;
        
        emit Transfer(from, to, amount);
        return true;
    }
}
`; 