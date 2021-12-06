// SPDX-License-Identifier: MIT
pragma solidity 0.8.7;

interface IAuctionPrimary {
    function createParticipant(
        uint256 isActive,
        address _participant,
        string memory _name,
        bool _type,
        uint256 range,
        string memory _metaURI,
        bool hasGovernance,
        string memory token_name,
        uint256 max_supply,
        uint256 max_reward,
        uint256 mag
    ) external;

    function startAuction(uint256 startTime_, uint256 endPhaseStartTime_)
        external;

    function finishVoting() external;

    function createActiveAuction(uint256 range, uint256 price) external;
}

interface ERC20TokenInterface {
    function transferFrom(
        address sender,
        address recipient,
        uint256 amount
    ) external returns (bool);

    function transfer(address recipient, uint256 amount)
        external
        returns (bool);

    function balanceOf(address owner) external returns (uint256);
}

/**
 * @title AuctionApplication
 * @dev This is a primary contract for cellchain slot candle auction. 
        Participants deploy their own participant contract through this contract.
        This starts and finishes auction, and selects the winner participant and mint slot NFT for it.
 */
contract ApplicationPrimary {
    event Apply(
        uint256 isActive,
        address indexed participant,
        bytes32 project_name,
        bool project_type,
        uint256 range,
        bytes32 metaURI,
        bytes32 token_name,
        address sc_address
    );

    event Approve(uint256 projectId);
    event Decline(uint256 projectId);

    struct Application {
        uint256 index;
        address owner;
        uint16 range;
        bool project_type;
        uint8 state; //0 - not viewed, 1 - approved, 2 - declined, 3 - blocked
    }

    struct Auction {
        uint256 numOfApplicants;
        uint256[] applicants;
        uint8 maxRange;
        uint256 minimalCellSlotPrice;
        uint8 auctionState; // 0 - NO, 1 - pending, 2 - on auction, 3 - finished, 4 - winner selected
    }

    IAuctionPrimary public auctionPrimary;

    mapping(uint256 => Application) applications;
    uint256 public appIdx;
    Auction[2] public auctions;
    uint256 private actIdx = 0;

    uint256 public constant PLEDGE_AMOUNT = 1000 * (10**18);
    address public owner;

    address CELL = 0x26c8AFBBFE1EBaca03C2bB082E69D0476Bffe099;

    /**
     * @dev Throws if called by any account other than the owner.
     */
    modifier onlyOwner() {
        require(msg.sender == owner);
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    /**
     * @notice Applicants who want to own the slot should apply for the slot auction with pledge.
     */
    function applyTo(
        uint8 isActive,
        string memory _name,
        bool _type,
        uint8 st_range,
        uint8 end_range,
        string memory _metaURI,
        string memory token_name,
        address token_address
    ) external payable {
        require(isActive == 0 || isActive == 1, "Invalid isActive param.");
        uint8 idx = isActive == 0 ? actIdx : 1 - actIdx;
        Auction storage auction = auctions[idx];
        require(
            end_range >= st_range &&
                st_range >= 1 &&
                end_range <= auction.maxRange,
            "Range not correct!!"
        );
        ERC20TokenInterface(CELL).transferFrom(
            msg.sender,
            address(this),
            PLEDGE_AMOUNT
        );

        applications[appIdx] = Application({
            project_name: _name,
            project_type: _type,
            range: st_range * 100 + end_range,
            state: 0
        });
        auction.applicants.push(appIdx);
        auction.numOfApplicants++;
        appIdx++;

        emit Apply(
            _name,
            _type,
            _metaURI,
            st_range,
            end_range,
            token_name,
            token_address
        );
    }

    /**
   * @notice Owner can approve or decline the applications. Approved applications can participate in the auction.
      The pledge will return back to applicant.
   */
    function approve(uint256 projectId) external payable onlyOwner {
        Application storage application = auctions[idx].applications[projectId];
        require(application.range != 0, "This applicant did not apply.");
        application.state = 1;
        ERC20TokenInterface(CELL).transfer(applicant, PLEDGE_AMOUNT);
        emit Approve(projectId);
    }

    /**
     * @notice Owner can approve or decline the applications. Declined applications can't participate in the auction.
     */
    function decline(uint256 projectId) external payable onlyOwner {
        require(
            applications[projectId].range != 0,
            "This applicant did not apply."
        );
        applications[projectId].state = 2;
        ERC20TokenInterface(CELL).transfer(applicant, PLEDGE_AMOUNT);
        emit Decline(projectId);
    }

    /**
     * @notice If the owner doesn't approve or decline the project for two weeks, the pledge goes back to the applicant.
     */
    function claimBack(uint256 projectId) external payable {
        require(
            applications[projectId].owner == msg.sender,
            "This applicant did not apply."
        );
        require(
            applications[projectId].state == 0,
            "Your application has already approved or declined"
        );
        ERC20TokenInterface(CELL).transfer(msg.sender, PLEDGE_AMOUNT);
    }

    function createApprovedParticipant(
        uint256 isActive,
        address _participant,
        string memory _name,
        bool _type,
        uint256 st_range,
        uint256 end_range,
        string memory _metaURI,
        bytes32 memory token_name,
        address token_address
    ) external onlyOwner {
        require(isActive == 0 || isActive == 1, "Invalid isActive param.");
        uint256 idx = isActive == 0 ? actIdx : 1 - actIdx;
        Auction storage auction = auctions[idx];
        require(
            end_range >= st_range &&
                st_range >= 1 &&
                end_range <= auction.maxRange,
            "Range not correct!!"
        );
        // require(
        //     applications[_participant].range == 0,
        //     "Already applied."
        // );
        auction.applicants.push(appIdx);
        auction.numOfApplicants++;
        applications[appIdx] = Application({
            index: appIdx,
            owner: _participant,
            range: st_range * 100 + end_range,
            project_type: _type,
            state: 1
        });
        emit CreateApproved(
            appIdx,
            isActive,
            _participant,
            _name,
            _type,
            st_range,
            end_range,
            _metaURI,
            token_name,
            token_address
        );
        appIdx++;
    }

    /**
     * @notice starts candle auction for particular contract. only owner can do this.
     * @param startTime_ This is the time when the auction starts. Contributers can vote their funds from this time.
     * @param endPhaseStartTime_ From this time, the auction can be finished. Nobody knows. It will be determined randomly after auction has finished.
     */
    function startAuction(uint256 startTime_, uint256 endPhaseStartTime_)
        external
        onlyOwner
    {
        Auction storage auction = auctions[actIdx];
        auction.auctionState = 2;
    }

    /**
   * @notice auction has finished and it doesn't accept votes anymore.
      It will determine the auction close time retroactively by choosing random moment during the ending phase duration.
   */
    function finishVoting() external onlyOwner {
        auctions[actIdx].auctionState = 3;
    }

    /**
     * @notice Transfer the ownership of the primary contract.
     */
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Owner address should not be null");
        owner = newOwner;
    }

    function createActiveAuction(uint8 range, uint256 price)
        external
        onlyOwner
    {
        require(
            auctions[actIdx].auctionState == 0,
            "There is an active auction"
        );
        if (auctions[1 - actIdx].auctionState == 1) actIdx = 1 - actIdx;
        else {
            auctions[actIdx].auctionState = 1;
            auctions[actIdx].minimalCellSlotPrice = price;
            auctions[actIdx].maxRange = range;
        }
        // auctionPrimary.createActiveAuction(range, price);
    }

    function createFutureAuction(uint8 range, uint256 price)
        external
        onlyOwner
    {
        // auctionPrimary.createActiveAuction(range, price);
        require(
            auctions[1 - actIdx].auctionState == 0,
            "There is a future auction"
        );
        auctions[1 - actIdx].auctionState = 1;
        auctions[1 - actIdx].minimalCellSlotPrice = price;
        auctions[1 - actIdx].maxRange = range;
    }

    function clearAuction(uint256 idx) private {
        uint256 i;
        // Auction storage auction = auctions[idx];
        delete auctions[idx];
    }

    function getActiveAuction()
        external
        view
        returns (
            uint256 auctionState,
            uint256[] memory applicants,
            uint256 maxRange,
            uint256 minimalCellSlotPrice
        )
    {
        auctionState = auctions[actIdx].auctionState;
        applicants = auctions[actIdx].applicants;
        maxRange = auctions[actIdx].maxRange;
        minimalCellSlotPrice = auctions[actIdx].minimalCellSlotPrice;
    }

    function getFutureAuction()
        external
        view
        returns (
            uint256 auctionState,
            uint256[] memory applicants,
            uint256 maxRange,
            uint256 minimalCellSlotPrice
        )
    {
        auctionState = auctions[1 - actIdx].auctionState;
        applicants = auctions[1 - actIdx].applicants;
        maxRange = auctions[1 - actIdx].maxRange;
        minimalCellSlotPrice = auctions[1 - actIdx].minimalCellSlotPrice;
    }

    function getApplication(uint256 _appId)
        external
        view
        returns (Application memory)
    {
        return applications[_appId];
    }

    function setAuctionPrimary(address _auction) external onlyOwner {
        auctionPrimary = IAuctionPrimary(_auction);
    }

    function blockParticipant(uint256 projectId, bool blockedType_)
        external
        onlyOwner
    {
        uint256 idx = isActive == 0 ? actIdx : 1 - actIdx;
        applications[projectId].staet = 3;
    }
}

//TODO: Able to claim back funds after lock period
//Minimal Score
//TODO: there could be no winner.
//TODO: Claim back funds after auction finished
//TODO: Claim back PLEDGE funds after 2 weeks of apply
//TODO: Add bid manually (score)
//TODO: providing LP-tokens after auction wins
