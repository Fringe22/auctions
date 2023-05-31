// SPDX-License-Identifier: MIT
pragma solidity 0.8.11;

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

    function decimals() external returns (uint256);
}

/**
 * @title AuctionApplication
 * @dev This is a primary contract for cellchain slot candle auction.
        Participants deploy their own participant contract through this contract.
        This starts and finishes auction, and selects the winner participant and mint slot NFT for it.
 */
contract ApplicationPrimary {

    event Apply(
        uint256 indexed auctionID,
        address indexed participant,
        bool indexed project_type,
        string  project_name,
        string metaURI,
        uint slotRental,
        uint timestamp,
        address sc_address,
        uint amountTokenProject,
        uint projectId
    );

    event ReturnFund(uint256 projectID, address receiver);

    event BID(
        uint256 indexed auctionID,
        uint256 indexed projectID,
        address indexed tokenAddress,
        uint256 amount,
        address bidder,
        uint256 timestamp,
        uint256 timeTokenUnlock


    );

    struct Project{
        uint256 auctionID;
        address participant;
        string  project_name;
        bool project_type;
        string metaURI;
        uint256 slotRental;
        address projectToken;
        uint256 amountTokenProject;
    }


    uint256 public constant PLEDGE_AMOUNT = 1000 * (10**18);
    uint projectID;
    address public owner;
    address admin;
    address constant LP = 0xA60d51593f638628989EB855C599bBc16c5227f7;
    address constant CELL = 0x991C744431D5d7f258Ecd7E5bC11AE4BA2B939B5;

    mapping(uint => Project) public projectApply;


    mapping(address => mapping(address => uint)) ownerProject;
    mapping(address => mapping(uint => mapping(address => uint))) paidBid;
    mapping(address => bool) paidApplication;


    /**
     * @dev Throws if called by any account other than the owner.
     */
    modifier onlyManagment() {
        require(
            msg.sender == owner ||
            msg.sender == admin,
            "You are not in management"

            );
        _;
    }

    modifier onlyOwner() {
        require(msg.sender == owner,"You are not in owner");
        _;
    }

    Project project;

    constructor(address _admin) {
        owner = msg.sender;
        admin = _admin;
    }

    /**
     * @notice Applicants who want to own the slot should apply for the slot auction with pledge.
     */
    function applyTo(
        uint256 auctionID,
        string memory _projectName,
        uint8 _countSlotRental,
        bool _typeProject,
        string memory _metaURI,
        address tokenAddressProject,
        uint amountTokenProject
    ) external {
        require(
            _countSlotRental % 3 == 0 && _countSlotRental <= 24,
            "Slot rental minimal 3 months"
        );

        project = Project(
            auctionID,
            msg.sender,
            _projectName,
            _typeProject,
            _metaURI,
            _countSlotRental,
            tokenAddressProject,
            amountTokenProject
            );
        projectID ++;

        projectApply[projectID] = project;

        //айди проекта добавить в евент


        paidApplication[msg.sender] = true;

        ERC20TokenInterface(CELL).transferFrom( //После того как его добавили средства должны вернуться
            msg.sender,
            address(this),
            PLEDGE_AMOUNT
        );

        if (tokenAddressProject != address(0)) {

            ERC20TokenInterface(tokenAddressProject).transferFrom(
                msg.sender,
                address(this),
                amountTokenProject
            );
            ownerProject[msg.sender][tokenAddressProject] += amountTokenProject;
        }

        emit Apply(
            auctionID,
            msg.sender,
            _typeProject,
            _projectName,
            _metaURI,
            _countSlotRental,
            block.timestamp,
            tokenAddressProject,
            amountTokenProject,
            projectID
        );
    }

    /**
   * @notice Owner can approve or decline the applications. Approved applications can participate in the auction.
      The pledge will return back to applicant.
   */
    function returnFund(
        uint256 _projectID
        )external onlyManagment {

        address _owner = projectApply[_projectID].participant;
        address _tokenProject = projectApply[_projectID].projectToken;

        require(_owner != address(0),"Not project");

        require(
            paidApplication[_owner],
            "Receiver not paid"
            );

        paidApplication[_owner]= false;
        ERC20TokenInterface(CELL).transfer(_owner, PLEDGE_AMOUNT);

        if(_tokenProject != address(0)){
            uint balanceToken = projectApply[_projectID].amountTokenProject;

            ERC20TokenInterface(_tokenProject).transfer(
                _owner,
                balanceToken
                );
        }
        delete projectApply[_projectID];
        emit ReturnFund(_projectID, _owner);
    }

    /**
     * @notice Vote funds to the project. if it is a private project, only the manager can vote to it.
     */
     //голосовать только селами или лп селами
    function bid(
        uint256 _auctionID,
        uint256 _projectID,
        uint256 amount,
        uint8 countMonths,
        address tokenAddress
    ) external {

        require(
            amount > 0,
             "You should vote at least more than 0"
            );
        require(
            tokenAddress == CELL || tokenAddress == LP,
            "error token"
        );
//@notice Vote funds to the project. if it is a private project, only the manager can vote to it.

        bool typeProject = projectApply[_projectID].project_type;

        if (typeProject){
            require(
                msg.sender == projectApply[_projectID].participant,
                "if it is a private project, only the manager"
                );
        }

        paidBid[msg.sender][_projectID][tokenAddress] += amount;
        ERC20TokenInterface bidToken = ERC20TokenInterface(tokenAddress);

        bidToken.transferFrom(
            msg.sender,
            address(this),
            amount
        );

        uint timeUnlock = time(block.timestamp,countMonths);

        emit BID(
            _auctionID,
            _projectID,
            tokenAddress,
            amount,
            msg.sender,
            block.timestamp,
            timeUnlock

        );
    }

    function claimFundsBid(
        uint projectId,
        address user
        ) external onlyManagment  {

        require(
            paidBid[user][projectId][CELL] > 0 || paidBid[user][projectId][LP] > 0,
            "User not Paid"
            );

        if (paidBid[user][projectId][CELL] > 0){

            ERC20TokenInterface(CELL).transfer(
                user,
                paidBid[user][projectId][CELL]
                );

            delete paidBid[user][projectId][CELL];
        }

        if (paidBid[user][projectId][LP] > 0) {

            ERC20TokenInterface(LP).transfer(
                user,
                paidBid[user][projectId][LP]
                );

            delete paidBid[user][projectId][LP];
        }



    }

    function distribution(uint projectId,address[] memory users,uint[] memory amounts) external onlyManagment{
        require(
            users.length == amounts.length,
            "Arrays must be the same length."
            );

        address tokenProject = projectApply[projectId].projectToken;

        require(
            tokenProject != address(0),
            "The project does not have a token"
            );

        for(uint i; i < users.length; i ++){
            address user = users[i];
            uint amount = amounts[i];

            require(
                paidBid[user][projectId][CELL] > 0 || paidBid[user][projectId][LP] > 0,
                "User did not vote"
                );

            ERC20TokenInterface(tokenProject).transfer(user,amount);
        }
    }


    function time(uint _time,uint countMonths) internal pure returns (uint){
        require(
            countMonths % 3 == 0 && countMonths <= 24,
            "Number of months must be a multiple of 3"
            );
        return _time + (4 weeks * countMonths);
    }


    function setAdmin(address _newAdmin) external onlyOwner{
        admin = _newAdmin;
    }

    function last_project() external view returns(uint){
        return projectID;
    }


}
