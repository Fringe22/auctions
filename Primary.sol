// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import './Participant.sol';

import "@chainlink/contracts/src/v0.8/VRFConsumerBase.sol";
import "@openzeppelin/contracts/token/ERC721/ERC721.sol";

abstract contract CellSlotsInterface {
  function mint(uint256 slotId, address slotOwner, uint256 rank) external payable virtual;
  function burn(uint256 slotId) external payable virtual;
}

/**
 * @title Primary
 * @dev This is a primary contract for cellchain slot candle auction. 
        Participants deploy their own participant contract through this contract.
        This starts and finishes auction, and selects the winner participant and mint slot NFT for it.
 */
contract Primary is VRFConsumerBase {

  struct Application {
    string project_name;
    bool project_type;
    string link;
    string brief;
    uint256 start_range;
    uint256 end_range;
    uint256 applyTime;
    bool approved;
    bool declined;
  }

  uint256 public numOfApplicants = 0;
  address[] public applicants;
  mapping(address => Application) public applications;
  uint256 public constant PLEDGE_AMOUNT = 10;  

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

  uint256 public minimalCellSlotPrice = 0;

  CellSlotsInterface public cellSlots;
  uint256 public slotId = 0;
  address public slotOwner = address(0);

  uint256 public maxRange;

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
    * fee : 0.1 LINK

    * Network: Ropsten
    * Chainlink VRF Coordinator address: 0xf720CF1B963e0e7bE9F58fd471EFa67e7bF00cfb 
    * LINK token address: 0x20fE562d797A42Dcb3399062AE9546cd06f63280
    * Key Hash: 0xced103054e349b8dfb51352f0f8fa9b5d20dde3d06f9f43cb2b85bc64b238205
    * Key Hash: 1 LINK

    * @param cellSlotsAddress_ Address of the cell slot NFT handle contract.
    * @param slotId_ Unique id that identifies this slot on the whole CellFrame.
    */
  constructor(address cellSlotsAddress_, uint256 slotId_, uint256 maxRange_ ) 
    VRFConsumerBase(
      0xf720CF1B963e0e7bE9F58fd471EFa67e7bF00cfb, // VRF Coordinator
      0x20fE562d797A42Dcb3399062AE9546cd06f63280 // LINK Token
    ){
    require(maxRange_ >= 1 && maxRange_ <= 8, 'The range should be between 1 and 8.');
    maxRange = maxRange_;
    owner = msg.sender;
    keyHash = 0xced103054e349b8dfb51352f0f8fa9b5d20dde3d06f9f43cb2b85bc64b238205;
    fee = 1 * 10 ** 18; // 1 LINK (Varies by network)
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
   * @notice Applicants who want to own the slot should apply for the slot auction with pledge.
   */
  function applyTo(string memory _name, bool _type, uint st_range, uint end_range, string memory _metaURI, string memory _bio) external payable {
    require(end_range >= st_range && st_range >= 1 && end_range <= maxRange, 'Range not correct!!');
    require(msg.value == PLEDGE_AMOUNT, "The pledge should be PLEDGE_AMOUNT.");
    require(applications[msg.sender].applyTime == 0, "Already applied.");
    applicants.push(msg.sender);
    applications[msg.sender] = Application({
      project_name: _name,
      project_type: _type,
      link: _metaURI,
      brief: _bio,
      start_range: st_range,
      end_range: end_range,
      applyTime: block.timestamp,
      approved: false,
      declined: false
    });
    numOfApplicants++;
  }

  /**
   * @notice Owner can approve or decline the applications. Approved applications can participate in the auction.
      The pledge will return back to applicant.
   */
  function approve(address applicant) external payable onlyOwner {
    require(applications[applicant].applyTime != 0, "This applicant did not apply.");
    applications[applicant].approved = true;
    applications[applicant].declined = false;
    payable(applicant).transfer(PLEDGE_AMOUNT);
  }

  /**
   * @notice Owner can approve or decline the applications. Declined applications can't participate in the auction.
   */
  function decline(address applicant) external payable onlyOwner {
    require(applications[applicant].applyTime != 0, "This applicant did not apply.");
    applications[applicant].declined = true;
    applications[applicant].approved = false;
    delete applications[applicant];
    payable(applicant).transfer(PLEDGE_AMOUNT);
  }

  /**
   * @notice If the owner doesn't approve or decline the project for two weeks, the pledge goes back to the applicant.
   */
  function claimBack() external payable {
    require(applications[msg.sender].applyTime != 0, "This applicant did not apply.");
    require(applications[msg.sender].approved == false && applications[msg.sender].declined == false, 
          "Your application has already approved or declined");
    delete applications[msg.sender];
    payable(msg.sender).transfer(PLEDGE_AMOUNT);
  }

  /**
  * @notice A participant deploys it's own contract to participate in the auction.
  * @param _name name of the participant project
  * @param _type type of the project it could be primary or community.
  * @param _metaURI additional info for project like token name, bio for project, icon uri on ipfs etc.
  */
  function createParticipant(address _participant, string memory _name, bool _type, uint st_range, uint end_range, string memory _metaURI, string memory _bio) external onlyOwner {
    Participant newParticipant = new Participant(_participant, _name, _type, st_range, end_range, _metaURI, _bio);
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
    getRandomNumber();
  }

  /**
  * @notice selects winner after auction closed. The participant who bids hight cells will be the winner.
            mints a NFT for winner.
  */
  function selectWinner() external {
    require(auctionFinishTime != 0, 'Auction Finish Time is not determined yet.');
    uint winnerIndex = 0;
    uint256 winnerScore = 0;
    uint i;
    for ( i = 0 ; i < deployedParticipants.length; i++ ) {
      uint256 totalScore = deployedParticipants[i].finalizeAuction(auctionFinishTime);
      if (totalScore > winnerScore) {
        winnerIndex = i;
        winnerScore = totalScore;
      }
    }

    require(winnerScore >= minimalCellSlotPrice, "No one collected more than the minimal score.");
    for (i = 0; i < deployedParticipants.length; i++) {
      if (i == winnerIndex) {
        deployedParticipants[i].auctionWinned();
      } else {
        deployedParticipants[i].auctionFailed();
      }
    }
    winnerAddress = address(deployedParticipants[winnerIndex]);
    Application storage winnerApplication = applications[winnerAddress];
    uint256 rank = winnerApplication.end_range - winnerApplication.start_range + 1;
    mintSlotTo(slotId, winnerAddress, rank);
  }

  function mintSlotTo(uint256 _slotId, address ownerAddress, uint256 rank) public {
    slotOwner = ownerAddress;
    cellSlots.mint(_slotId, slotOwner, rank);
  }

  /**
   * @notice Release the loaned slot. This slot will be free and can be auctioned again.
   */
  function releaseSlot() external onlyOwner {
    require(slotOwner != address(0), "The slot is not loaned now.");
    slotOwner = address(0);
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

  function setMinimalCellSlotPrice(uint256 price) external onlyOwner {
    require(price > 0, "The price should be larger than 0.");
    minimalCellSlotPrice = price;
  }

}