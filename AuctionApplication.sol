// SPDX-License-Identifier: MIT
pragma solidity 0.8.11;

import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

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
    using Strings for uint256;
    event Apply(
        uint256 auctionID,
        address indexed participant,
        bytes32  project_name,
        bool project_type,
        uint256 st_range,
        uint256 end_range,
        bytes32 metaURI,
        address sc_address
    );

    event ReturnFund(uint256 projectID, address receiver);

    event BID(
        uint256 projectID,
        address bidder,
        uint256 timestamp,
        address tokenAddress,
        uint256 amount,
        uint8 st_range,
        uint8 end_range
    );

    uint256 public constant PLEDGE_AMOUNT = 1000 * (10**18);
    address public owner;

    address CELL = 0x0F6f1C32642cAC8d865FAF4e2ea87996f95515Cc;

    address ADMIN_ADDRESS = 0xBBC6232725EAf504c53A09cFf63b1186BCAc6316;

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
        uint256 auctionID,
        string memory _name,
        bool _type,
        uint8 st_range,
        uint8 end_range,
        string memory _metaURI,
        address token_address
    ) external {
        ERC20TokenInterface(CELL).transferFrom(
            msg.sender,
            address(this),
            PLEDGE_AMOUNT
        );

        emit Apply(
            auctionID,
            msg.sender,
            bytes32(bytes(_name)),
            _type,
            st_range,
            end_range,
            bytes32(bytes(_metaURI)),
            token_address
        );
    }

    /**
   * @notice Owner can approve or decline the applications. Approved applications can participate in the auction.
      The pledge will return back to applicant.
   */
    function returnFund(uint256 projectID, address receiver) external onlyOwner {
        ERC20TokenInterface(CELL).transfer(receiver, PLEDGE_AMOUNT);
        emit ReturnFund(projectID, receiver);
    }

    /**
     * @notice Vote funds to the project. if it is a private project, only the manager can vote to it.
     */
    function bid(
        uint256 projectID,
        uint8 st_range,
        uint8 end_range,
        uint256 amount,
        address tokenAddress
    ) external {
        require(
            st_range <= end_range,
            "End time must be bigger than start time"
        );
        require(amount > 0, "You should vote at least more than 0");

        ERC20TokenInterface bidToken = ERC20TokenInterface(tokenAddress);
        bidToken.transferFrom(
            msg.sender,
            address(this),
            amount * (10 ** bidToken.decimals())
        );

        emit BID(
            projectID,
            msg.sender,
            block.timestamp,
            tokenAddress,
            amount,
            st_range,
            end_range
        );
    }

    function claimFund(string memory _owner, string memory _tokenAddress, uint256 tokenAmount, bytes memory signature) external {
        string memory signMsg = string(abi.encodePacked(_owner, _tokenAddress, tokenAmount.toString()));
        bytes32 digest = keccak256(abi.encodePacked("\x19Ethereum Signed Message:\n", (bytes(signMsg).length).toString(), signMsg));
        address signer = ECDSA.recover(digest, signature);
        require(signer == ADMIN_ADDRESS, "Data verification error");
        address ownerAddress = parseAddr(_owner);
        address tokenAddress = parseAddr(_tokenAddress);
        uint256 decimals = ERC20TokenInterface(tokenAddress).decimals();
        ERC20TokenInterface(tokenAddress).transfer(ownerAddress, tokenAmount * 10**decimals);
    }

    /**
     * @notice Transfer the ownership of the primary contract.
     */
    function transferOwnership(address newOwner) external onlyOwner {
        require(newOwner != address(0), "Owner address should not be null");
        owner = newOwner;
    }

    function parseAddr(string memory _a) internal pure returns (address _parsedAddress) {
    bytes memory tmp = bytes(_a);
    uint160 iaddr = 0;
    uint160 b1;
    uint160 b2;
    for (uint i = 2; i < 2 + 2 * 20; i += 2) {
        iaddr *= 256;
        b1 = uint160(uint8(tmp[i]));
        b2 = uint160(uint8(tmp[i + 1]));
        if ((b1 >= 97) && (b1 <= 102)) {
            b1 -= 87;
        } else if ((b1 >= 65) && (b1 <= 70)) {
            b1 -= 55;
        } else if ((b1 >= 48) && (b1 <= 57)) {
            b1 -= 48;
        }
        if ((b2 >= 97) && (b2 <= 102)) {
            b2 -= 87;
        } else if ((b2 >= 65) && (b2 <= 70)) {
            b2 -= 55;
        } else if ((b2 >= 48) && (b2 <= 57)) {
            b2 -= 48;
        }
        iaddr += (b1 * 16 + b2);
    }
    return address(iaddr);
}
}
