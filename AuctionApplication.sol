// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/security/ReentrancyGuard.sol";

/// @notice Thrown when caller is neither owner nor admin
error Unauthorized();
/// @notice Thrown when slot rental period is invalid (not a multiple of 3 or exceeds 24 months)
error InvalidSlotRental(uint8 count);
/// @notice Thrown when project with given ID does not exist
error ProjectNotFound(uint256 projectId);
/// @notice Thrown when pledge amount is insufficient
error InsufficientPledge();
/// @notice Thrown when an invalid token address is provided (not CELL_TOKEN or LP_TOKEN)
error InvalidToken(address token);
/// @notice Thrown when amount is zero
error ZeroAmount();
/// @notice Thrown when caller is not the participant of a private project
error NotParticipant(address user);
/// @notice Thrown when user has not paid or participated
error UserNotPaid(address user);
/// @notice Thrown when project has no associated token
error NoProjectToken(uint256 projectId);
/// @notice Thrown when users and amounts arrays have different lengths
error ArrayLengthMismatch();

/// @title AuctionApplication
/// @dev Primary contract for managing a slot auction system where participants apply and bid with CELL or LP tokens
contract AuctionApplication is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    /// @notice Amount of CELL tokens required as a pledge for applying to an auction
    uint256 public immutable PLEDGE_AMOUNT;
    /// @notice Address of the CELL token contract
    address public immutable CELL_TOKEN;
    /// @notice Address of the LP token contract (e.g., from a specific Uniswap V2 pool)
    address public immutable LP_TOKEN;

    /// @notice Address of the admin who can manage auctions alongside the owner
    address public admin;
    /// @notice Current project ID counter
    uint256 public projectID;

    /// @notice Structure representing an auction project
    struct Project {
        uint256 auctionID;          // ID of the auction this project belongs to
        address participant;        // Address of the participant who applied
        string projectName;         // Name of the project
        bool isPrivate;             // Whether the project is private (only participant can bid)
        string metaURI;             // Metadata URI for the project
        uint256 slotRental;         // Rental period in months
        address projectToken;       // Optional token associated with the project
        uint256 amountTokenProject; // Amount of project-specific tokens pledged
    }

    /// @notice Mapping of project ID to Project details
    mapping(uint256 => Project) public projectApply;
    /// @notice Tracks whether a participant has paid the pledge
    mapping(address => bool) public paidApplication;
    /// @notice Tracks ownership of project-specific tokens (user => token => amount)
    mapping(address => mapping(address => uint256)) public ownerProject;
    /// @notice Tracks bids made by users (user => projectId => token => amount)
    mapping(address => mapping(uint256 => mapping(address => uint256))) public paidBid;

    /// @notice Emitted when a participant applies to an auction
    event Apply(
        uint256 indexed auctionID,
        address indexed participant,
        bool indexed isPrivate,
        string projectName,
        string metaURI,
        uint256 slotRental,
        uint256 timestamp,
        address projectToken,
        uint256 amountTokenProject,
        uint256 projectId
    );
    /// @notice Emitted when funds are returned to a participant
    event ReturnFund(uint256 indexed projectID, address indexed receiver);
    /// @notice Emitted when a bid is placed on a project
    event Bid(
        uint256 indexed auctionID,
        uint256 indexed projectID,
        address indexed tokenAddress,
        uint256 amount,
        address bidder,
        uint256 timestamp,
        uint256 timeTokenUnlock
    );

    /// @dev Initializes the contract with admin, token addresses, and pledge amount
    /// @param _admin Address of the admin
    /// @param _cellToken Address of the CELL token
    /// @param _lpToken Address of the LP token
    /// @param _pledgeAmount Required pledge amount in CELL tokens
    constructor(address _admin, address _cellToken, address _lpToken, uint256 _pledgeAmount) Ownable() {
        if (_cellToken == address(0) || _lpToken == address(0)) revert ZeroAmount();
        if (_pledgeAmount == 0) revert ZeroAmount();

        admin = _admin;
        CELL_TOKEN = _cellToken;
        LP_TOKEN = _lpToken;
        PLEDGE_AMOUNT = _pledgeAmount;
    }

    /// @notice Allows a participant to apply to an auction with a project
    /// @param auctionID ID of the auction
    /// @param _projectName Name of the project
    /// @param _countSlotRental Rental period in months (must be multiple of 3, max 24)
    /// @param _isPrivate Whether the project is private
    /// @param _metaURI Metadata URI for the project
    /// @param tokenAddressProject Optional project-specific token address
    /// @param amountTokenProject Amount of project-specific tokens to pledge
    function applyTo(
        uint256 auctionID,
        string memory _projectName,
        uint8 _countSlotRental,
        bool _isPrivate,
        string memory _metaURI,
        address tokenAddressProject,
        uint256 amountTokenProject
    ) external nonReentrant {
        _validateSlotRental(_countSlotRental);
        uint256 newProjectId = _incrementProjectID();
        _createProject(newProjectId, auctionID, _projectName, _isPrivate, _metaURI, _countSlotRental, tokenAddressProject, amountTokenProject);
        _handlePledge(msg.sender);
        _handleProjectToken(msg.sender, tokenAddressProject, amountTokenProject);
        _emitApplyEvent(auctionID, _projectName, _isPrivate, _metaURI, _countSlotRental, tokenAddressProject, amountTokenProject, newProjectId);
    }

    /// @dev Validates that the slot rental period is a multiple of 3 and does not exceed 24 months
    /// @param count Number of months for slot rental
    function _validateSlotRental(uint8 count) private pure {
        if (count % 3 != 0 || count > 24) revert InvalidSlotRental(count);
    }

    /// @dev Increments the project ID counter
    /// @return The new project ID
    function _incrementProjectID() private returns (uint256) {
        unchecked {
            return ++projectID;
        }
    }

    /// @dev Creates a new project entry in the projectApply mapping
    /// @param projectId ID of the new project
    /// @param auctionID ID of the auction
    /// @param projectName Name of the project
    /// @param isPrivate Whether the project is private
    /// @param metaURI Metadata URI
    /// @param slotRental Rental period in months
    /// @param projectToken Optional project token address
    /// @param amountTokenProject Amount of project tokens pledged
    function _createProject(
        uint256 projectId,
        uint256 auctionID,
        string memory projectName,
        bool isPrivate,
        string memory metaURI,
        uint256 slotRental,
        address projectToken,
        uint256 amountTokenProject
    ) private {
        projectApply[projectId] = Project({
            auctionID: auctionID,
            participant: msg.sender,
            projectName: projectName,
            isPrivate: isPrivate,
            metaURI: metaURI,
            slotRental: slotRental,
            projectToken: projectToken,
            amountTokenProject: amountTokenProject
        });
    }

    /// @dev Handles the CELL token pledge for a participant
    /// @param participant Address of the participant
    function _handlePledge(address participant) private {
        paidApplication[participant] = true;
        IERC20(CELL_TOKEN).safeTransferFrom(participant, address(this), PLEDGE_AMOUNT);
    }

    /// @dev Handles the optional project-specific token pledge
    /// @param participant Address of the participant
    /// @param tokenAddressProject Address of the project token
    /// @param amountTokenProject Amount of project tokens
    function _handleProjectToken(address participant, address tokenAddressProject, uint256 amountTokenProject) private {
        if (tokenAddressProject != address(0)) {
            IERC20(tokenAddressProject).safeTransferFrom(participant, address(this), amountTokenProject);
            ownerProject[participant][tokenAddressProject] += amountTokenProject;
        }
    }

    /// @dev Emits the Apply event with project details
    /// @param auctionID ID of the auction
    /// @param projectName Name of the project
    /// @param isPrivate Whether the project is private
    /// @param metaURI Metadata URI
    /// @param slotRental Rental period in months
    /// @param projectToken Project token address
    /// @param amountTokenProject Amount of project tokens
    /// @param projectId ID of the new project
    function _emitApplyEvent(
        uint256 auctionID,
        string memory projectName,
        bool isPrivate,
        string memory metaURI,
        uint256 slotRental,
        address projectToken,
        uint256 amountTokenProject,
        uint256 projectId
    ) private {
        emit Apply(
            auctionID,
            msg.sender,
            isPrivate,
            projectName,
            metaURI,
            slotRental,
            block.timestamp,
            projectToken,
            amountTokenProject,
            projectId
        );
    }

    /// @notice Returns pledged funds to a participant and removes the project (management only)
    /// @param _projectID ID of the project to return funds for
    function returnFund(uint256 _projectID) external onlyManagement nonReentrant {
        Project memory project = _getProject(_projectID);
        _validateReturn(project.participant);
        _returnPledge(project.participant);
        _returnProjectToken(project);
        _cleanupProject(_projectID, project.participant);
    }

    /// @dev Retrieves project details from storage
    /// @param projectId ID of the project
    /// @return Project struct with details
    function _getProject(uint256 projectId) private view returns (Project memory) {
        Project memory project = projectApply[projectId];
        if (project.participant == address(0)) revert ProjectNotFound(projectId);
        return project;
    }

    /// @dev Validates that the participant has paid the pledge
    /// @param participant Address of the participant
    function _validateReturn(address participant) private view {
        if (!paidApplication[participant]) revert UserNotPaid(participant);
    }

    /// @dev Returns the CELL token pledge to the participant
    /// @param participant Address of the participant
    function _returnPledge(address participant) private {
        paidApplication[participant] = false;
        IERC20(CELL_TOKEN).safeTransfer(participant, PLEDGE_AMOUNT);
    }

    /// @dev Returns the project-specific token to the participant, if any
    /// @param project Project details
    function _returnProjectToken(Project memory project) private {
        if (project.projectToken != address(0)) {
            IERC20(project.projectToken).safeTransfer(project.participant, project.amountTokenProject);
            ownerProject[project.participant][project.projectToken] = 0;
        }
    }

    /// @dev Cleans up project data and emits the ReturnFund event
    /// @param projectId ID of the project
    /// @param participant Address of the participant
    function _cleanupProject(uint256 projectId, address participant) private {
        delete projectApply[projectId];
        emit ReturnFund(projectId, participant);
    }

    /// @notice Allows a user to bid on a project with CELL or LP tokens
    /// @param _auctionID ID of the auction
    /// @param _projectID ID of the project
    /// @param amount Amount of tokens to bid
    /// @param countMonths Lock period in months (must be multiple of 3, max 24)
    /// @param tokenAddress Address of the token (CELL_TOKEN or LP_TOKEN)
    function bid(
        uint256 _auctionID,
        uint256 _projectID,
        uint256 amount,
        uint8 countMonths,
        address tokenAddress
    ) external nonReentrant {
        _validateBid(amount, tokenAddress, _projectID);
        uint256 timeUnlock = _calculateUnlockTime(countMonths);
        _processBid(_auctionID, _projectID, amount, tokenAddress, timeUnlock);
    }

    /// @dev Validates bid parameters
    /// @param amount Amount of tokens
    /// @param tokenAddress Token address
    /// @param projectId Project ID
    function _validateBid(uint256 amount, address tokenAddress, uint256 projectId) private view {
        if (amount == 0) revert ZeroAmount();
        if (tokenAddress != CELL_TOKEN && tokenAddress != LP_TOKEN) revert InvalidToken(tokenAddress);

        Project memory project = projectApply[projectId];
        if (project.participant == address(0)) revert ProjectNotFound(projectId);
        if (project.isPrivate && msg.sender != project.participant) revert NotParticipant(msg.sender);
    }

    /// @dev Calculates the unlock time for a bid
    /// @param countMonths Number of months for the lock period
    /// @return Timestamp when tokens can be unlocked
    function _calculateUnlockTime(uint8 countMonths) private view returns (uint256) {
        if (countMonths % 3 != 0 || countMonths > 24) revert InvalidSlotRental(countMonths);
        return block.timestamp + (4 weeks * countMonths);
    }

    /// @dev Processes the bid and transfers tokens
    /// @param auctionID ID of the auction
    /// @param projectID ID of the project
    /// @param amount Amount of tokens
    /// @param tokenAddress Token address
    /// @param timeUnlock Unlock timestamp
    function _processBid(uint256 auctionID, uint256 projectID, uint256 amount, address tokenAddress, uint256 timeUnlock) private {
        paidBid[msg.sender][projectID][tokenAddress] += amount;
        IERC20(tokenAddress).safeTransferFrom(msg.sender, address(this), amount);
        emit Bid(auctionID, projectID, tokenAddress, amount, msg.sender, block.timestamp, timeUnlock);
    }

    /// @notice Allows management to claim bid funds for a user
    /// @param projectId ID of the project
    /// @param user Address of the user
    function claimFundsBid(uint256 projectId, address user) external onlyManagement nonReentrant {
        if (paidBid[user][projectId][CELL_TOKEN] == 0 && paidBid[user][projectId][LP_TOKEN] == 0) {
            revert UserNotPaid(user);
        }
        _claimToken(user, projectId, CELL_TOKEN);
        _claimToken(user, projectId, LP_TOKEN);
    }

    /// @dev Claims tokens of a specific type for a user
    /// @param user Address of the user
    /// @param projectId ID of the project
    /// @param token Token address (CELL_TOKEN or LP_TOKEN)
    function _claimToken(address user, uint256 projectId, address token) private {
        uint256 amount = paidBid[user][projectId][token];
        if (amount > 0) {
            delete paidBid[user][projectId][token];
            IERC20(token).safeTransfer(user, amount);
        }
    }

    /// @notice Distributes project-specific tokens to users (management only)
    /// @param projectId ID of the project
    /// @param users Array of user addresses
    /// @param amounts Array of amounts to distribute
    function distribution(uint256 projectId, address[] memory users, uint256[] memory amounts)
        external
        onlyManagement
        nonReentrant
    {
        if (users.length != amounts.length) revert ArrayLengthMismatch();
        address tokenProject = _validateDistribution(projectId);
        _distributeTokens(projectId, users, amounts, tokenProject);
    }

    /// @dev Validates distribution parameters
    /// @param projectId ID of the project
    /// @return Address of the project token
    function _validateDistribution(uint256 projectId) private view returns (address) {
        address tokenProject = projectApply[projectId].projectToken;
        if (tokenProject == address(0)) revert NoProjectToken(projectId);
        return tokenProject;
    }

    /// @dev Distributes tokens to users
    /// @param projectId ID of the project
    /// @param users Array of user addresses
    /// @param amounts Array of amounts
    /// @param tokenProject Project token address
    function _distributeTokens(uint256 projectId, address[] memory users, uint256[] memory amounts, address tokenProject) private {
        for (uint256 i = 0; i < users.length; i++) {
            address user = users[i];
            if (paidBid[user][projectId][CELL_TOKEN] == 0 && paidBid[user][projectId][LP_TOKEN] == 0) {
                revert UserNotPaid(user);
            }
            IERC20(tokenProject).safeTransfer(user, amounts[i]);
        }
    }

    /// @notice Sets a new admin address
    /// @param _newAdmin Address of the new admin
    function setAdmin(address _newAdmin) external onlyOwner {
        admin = _newAdmin;
    }

    /// @notice Returns the ID of the last created project
    /// @return The current projectID
    function lastProject() external view returns (uint256) {
        return projectID;
    }

    /// @dev Restricts access to owner or admin
    modifier onlyManagement() {
        if (msg.sender != owner() && msg.sender != admin) revert Unauthorized();
        _;
    }
}