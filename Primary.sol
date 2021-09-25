// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import './Participant.sol';

import "@chainlink/contracts/src/v0.8/VRFConsumerBase.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

abstract contract CellSlotsInterface {
  function mint(uint256 slotId, address slotOwner) external payable virtual;
  function burn(uint256 slotId) external payable virtual;
}

/**
 * @title Primary
 * @dev This is a primary contract for cellchain slot candle auction. 
        Participants deploy their own participant contract through this contract.
        This starts and finishes auction, and selects the winner participant and mint slot NFT for it.
 */
contract Primary is VRFConsumerBase {
  Participant[] public deployedParticipants;
  address public owner;

  address public winnerAddress = address(0);

  bytes32 internal keyHash;
  uint256 internal fee;

  uint256 public auctionStartTime = 0;
  uint256 public auctionEndTime = 0;
  uint256 public auctionEndPhaseStartTime = 0;

  uint256 public auctionFinishTime = 0;

  bool public isPrimary = true;

  CellSlotsInterface public cellSlots;
  uint256 public slotId = 0;

  /**
   * @dev Throws if called by any account other than the owner.
   */
  modifier onlyOwner() {
    require(msg.sender == owner);
    _;
  }

  /**
    * Constructor inherits VRFConsumerBase
    * 
    * Network: Rinkeby
    * Chainlink VRF Coordinator address: 0xb3dCcb4Cf7a26f6cf6B120Cf5A73875B7BBc655B
    * LINK token address:                0xa36085F69e2889c224210F603D836748e7dC0088
    * Key Hash: 0x2ed0feb3e7fd2022120aa84fab1945545a9f2ffc9076fd6156fa96eaff4c1311

    * @param cellSlotsAddress_ Address of the cell slot NFT handle contract.
    * @param slotId_ Unique id that identifies this slot on the whole CellFrame.
    */
  constructor(address cellSlotsAddress_, uint256 slotId_) 
    VRFConsumerBase(
      0xb3dCcb4Cf7a26f6cf6B120Cf5A73875B7BBc655B, // VRF Coordinator
      0xa36085F69e2889c224210F603D836748e7dC0088 // LINK Token
    ){
    owner = msg.sender;
    keyHash = 0x2ed0feb3e7fd2022120aa84fab1945545a9f2ffc9076fd6156fa96eaff4c1311;
    fee = 0.1 * 10 ** 18; // 0.1 LINK (Varies by network)
    cellSlots = CellSlotsInterface(cellSlotsAddress_);
    slotId = slotId_;
  }

  function getRandomNumber() internal returns (bytes32 requestId) {
    require(LINK.balanceOf(address(this)) >= fee, "Not enough LINK - fill contract with faucet");
    return requestRandomness(keyHash, fee);
  }

  function fulfillRandomness(bytes32 /*requestId*/, uint256 randomness) internal override {
    auctionFinishTime = auctionEndPhaseStartTime + (randomness % (auctionEndTime-auctionEndPhaseStartTime));
  }

  /**
  * @notice A participant deploys it's own contract to participate in the auction.
  * @param _name name of the participant project
  * @param _type type of the project it could be primary or community.
  * @param _metaURI additional info for project like token name, bio for project, icon uri on ipfs etc.
  */
  function createParticipant(string memory _name, bool _type, uint st_range, uint end_range, string memory _metaURI) public {
    Participant newParticipant = new Participant(msg.sender, _name, _type, st_range, end_range, _metaURI);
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
   * @param startTime_ This is the time when the auction starts. Contributers can vote their funds from this time.
   * @param endPhaseStartTime_ From this time, the auction can be finished. Nobody knows. It will be determined randomly after auction has finished.
   */
  function startAuction(uint256 startTime_, uint256 endPhaseStartTime_) external onlyOwner {
    require(deployedParticipants.length > 0, "No participants for the auction");
    auctionStartTime = startTime_;
    auctionEndPhaseStartTime = endPhaseStartTime_;
    uint i;
    for (i = 0; i < deployedParticipants.length; i++)
      deployedParticipants[i].startAuction();
  }

  /**
   * @notice auction has finished and it doesn't accept votes anymore.
      It will determine the auction close time retroactively by choosing random moment during the ending phase duration.
   * @param endTime_ Time that the auction was ended. The real finished time will be determined randomly between endPhaseTime and endTime.
   */
  function finishVoting(uint256 endTime_) external onlyOwner {
    require(auctionStartTime != 0 && auctionEndPhaseStartTime != 0, "The auction did not started");
    auctionEndTime = endTime_;
    uint i;
    for (i = 0; i < deployedParticipants.length; i++)
      deployedParticipants[i].finishVoting();
    getRandomNumber();
  }

  /**
  * @notice selects winner after auction closed. The participant who bids hight cells will be the winner.
            mints a NFT for winner.
  */
  function selectWinner() external {
    require(auctionFinishTime != 0, 'Auction Finish Time is not determined yet.');
    uint winnerIndex = 0;
    uint winnerFundAmount = 0;
    uint i;
    for ( i = 0 ; i < deployedParticipants.length; i++ ) {
      uint256 totalFundAmount = deployedParticipants[i].finalizeAuction(auctionFinishTime);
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

    cellSlots.mint(slotId, winnerAddress);
  }

  /**
   * @notice Release the loaned slot. This slot will be free and can be auctioned again.
   */
  function releaseSlot() external onlyOwner {
    require(winnerAddress != address(0), "The slot is not loaned now.");
    winnerAddress = address(0);
    cellSlots.burn(slotId);
  }

  /**
   * @notice Transfer the ownership of the primary contract.
   */
  function transferOwnership(address newOwner) external onlyOwner {
    require(newOwner != address(0), "Owner address should be null");
    owner = newOwner;
  }

  /**
   * @notice Change the cellslots contract address
   */
  function setCellSlotsAddress(address newAddress) external onlyOwner {
    require(newAddress != address(0), "Address could not be null");
    cellSlots = CellSlotsInterface(newAddress);
  }

}