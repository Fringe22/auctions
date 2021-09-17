// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import './Participant.sol';

contract Primary {
  Participant[] public deployedParticipants;
  address public owner;

  address public nftContractAddress;
  address public winnerAddress;

  modifier onlyOwner() {
    require(msg.sender == owner);
    _;
  }

  constructor(address _nftContractAddress) {
    owner = msg.sender;
    nftContractAddress = _nftContractAddress;
  }

  function createParticipant(string memory _name, bool _type, string memory _metaURI) public {
    Participant newParticipant = new Participant(msg.sender, _name, _type, _metaURI);
    deployedParticipants.push(newParticipant);
  }

  function getDeployedPartipants() external view returns (Participant[] memory) {
    return deployedParticipants;
  }

  function startAuction(uint index) external onlyOwner {
    deployedParticipants[index].startAuction();
  }

  function finishAuction(uint index) external onlyOwner {
    deployedParticipants[index].finishAuction(block.timestamp);
  }

  function finishVoting(uint index) external onlyOwner {
    deployedParticipants[index].finishVoting();
  }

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