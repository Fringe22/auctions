/**
 *Submitted for verification at BscScan.com on 2024-07-31
*/

// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;


interface IERC20 {
    function transferFrom(address sender,address recipient,uint256 amount) external returns (bool);
    function transfer(address recipient, uint256 amount) external returns (bool);
    function balanceOf(address owner) external returns (uint256);
}

contract AuctionApplication{
    
    address immutable public nodeConsensus;
    
    IERC20 public cellframeToken;
    
    // Mapping to track locked amounts per user per auction for unlock
    mapping(address => mapping(bytes32 => uint256)) public lockedAmounts; // user => auction_hash => amount

    constructor(address _nodeConsensus, address _cellframeToken) {
        nodeConsensus = _nodeConsensus;
        cellframeToken = IERC20(_cellframeToken);
    }

    modifier onlyConsensusNodes(){
        require(msg.sender == nodeConsensus,"Call the consensus node function");
        _;
    }


   
    event VotingForProject(address voter, bytes projectId, uint256 cellAmount, uint8 lockDuration, bytes cfWallet);
    event AuctionUnlock(address user, bytes32 projectHash, uint256 amount);

    // Enhanced voting function with lock duration parameter
    function voteForProject(uint256 value, bytes calldata projectId, uint8 lockDuration, bytes calldata cfWallet) external {
        require(cellframeToken.transferFrom(msg.sender, address(this), value), "transfer Cellframe token fail");
        
        // Validate lock duration: must be divisible by 3 and max 24 months
        require(lockDuration % 3 == 0, "Lock duration must be divisible by 3");
        require(lockDuration >= 3 && lockDuration <= 24, "Lock duration must be between 3 and 24 months");
        
        // Create auction hash from projectId for tracking locked amounts
        bytes32 projectHash = keccak256(abi.encode(value, projectId, lockDuration, cfWallet));
        
        // Remember locked amount for this user and auction for future unlock
        lockedAmounts[msg.sender][projectHash] += value;
        
        emit VotingForProject(msg.sender, projectId, value, lockDuration, cfWallet);
    }

    // Auction unlock function as specified in documentation (auctionUnlock(address, auction_hash))
    function auctionUnlock(address user, bytes32 hash) external onlyConsensusNodes {
        uint256 amount = lockedAmounts[user][hash];
        require(amount > 0, "No locked tokens for this user in this auction");
        
        // Clear the locked amount
        lockedAmounts[user][hash] = 0;
        
        // Transfer tokens back to user
        require(cellframeToken.transfer(user, amount), "Transfer failed");
        
        emit AuctionUnlock(user, hash, amount);
    }


    function isUnlocked(address user, bytes32 hash) public view returns(bool) {
        return lockedAmounts[user][hash] == 0;
    }
}