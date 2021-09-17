// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import './Participant.sol';

/**
 * @title Primary
 * @dev This is a primary contract for cellchain slot candle auction. 
        Participants deploy their own participant contract through this contract.
        This starts and finishes auction, and selects the winner participant and mint slot NFT for it.
 */
contract Primary {
  Participant[] public deployedParticipants;
  address public owner;

  address public nftContractAddress;
  address public winnerAddress;

  /**
   * @dev Throws if called by any account other than the owner.
   */
  modifier onlyOwner() {
    require(msg.sender == owner);
    _;
  }

  /**
  * @param _nftContractAddress contract address to the `special contract` that manages slot NFTs.
  */
  constructor(address _nftContractAddress) {
    owner = msg.sender;
    nftContractAddress = _nftContractAddress;
  }

  /**
  * @notice A participant deploys it's own contract to participate in the auction.
  * @param _name name of the participant project
  * @param _type type of the project it could be primary or community.
  * @param _metaURI additional info for project like token name, bio for project, icon uri on ipfs etc.
  */
  function createParticipant(string memory _name, bool _type, string memory _metaURI) public {
    Participant newParticipant = new Participant(msg.sender, _name, _type, _metaURI);
    deployedParticipants.push(newParticipant);
  }

  /**
   * @notice returns current deployed participant contracts
   * @return array of participant contract addresses
   * 
   */
  function getDeployedPartipants() external view returns (Participant[] memory) {
    return deployedParticipants;
  }

  /**
   * @notice starts candle auction for particular contract. only owner can do this.
   */
  function startAuction(uint index) external onlyOwner {
    deployedParticipants[index].startAuction();
  }

  /**
   * @notice the candle has burnt out. the auction finishes privately. participants don't know about this.
   */
  function finishAuction(uint index) external onlyOwner {
    deployedParticipants[index].finishAuction(block.timestamp);
  }

  /**
   * @notice the opening auction duration finishes and it doesn't accept votes anymore. The winner will be selected soon.
   */
  function finishVoting(uint index) external onlyOwner {
    deployedParticipants[index].finishVoting();
  }

  /**
  * @notice selects winner after auction closed. The participant who bids hight cells will be the winner.
            mints a NFT for winner.
  */
  function selectWinner() external {
    uint winnerIndex = 0;
    uint winnerFundAmount = -0;
    uint i = 0;
    for ( ; i < deployedParticipants.length; i++ ) {
      (uint256 totalFundAmount, ,) = deployedParticipants[i].getRealAuctionInfo();
      if (totalFundAmount > winnerFundAmount) {
        winnerIndex = i;
        winnerFundAmount = totalFundAmount;
      }
    }

    for (i = 0; i < deployedParticipants.length; i++) {
      if (i == winnerIndex) {
        deployedParticipants[i].auctionWinned();
      } else {
        deployedParticipants[i].auctionFailed();
      }
    }
    winnerAddress = address(deployedParticipants[winnerIndex]);
    mintNFTtoWinner();
  }

  function mintNFTtoWinner() internal pure returns (uint) {
    return 1;
  }
}