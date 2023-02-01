// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;


import "./VRFv2DirectFundingConsumer.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

interface ISlot{
    function mint(address slotOwner, uint256 rank) external;
    function burn(uint256 tokenId) external ;
}

contract TotalAuction is VRFv2DirectFundingConsumer {

    uint256[] public participants;

    uint256 public minimalCost;
    uint8 public maxRange;

    uint256 public startTimestamp;
    uint256 public midTimestamp;
    uint256 public endTimestamp;
    uint256 public finalTimestamp;

    uint8 public auctionState;
    address public slotContract;

    uint256 private reqId;

    

    struct BID {
        uint256 auctionID;
        uint256 projectID;
        address owner;
        uint256 timestamp;
        uint8 chainID;
        address tokenAddress;
        uint256 amount;
        uint256 score;
    }

    struct TokenFund {
        address owner;
        address token;
        uint256 amount;
        uint8 chainID;
    }

   

    TokenFund[] public lockingFunds;
    TokenFund[] public claimFunds;

    mapping(uint256 => uint256) scores;
    uint256 public maxScore;
    uint256 public winnerProjectID;

    mapping(address => mapping(address => uint256)) public lockingFundsIndex;
    mapping(address => mapping(address => uint256)) public claimFundsIndex;

    BID[] public bids;
    uint256 public totalBids;

    function addSlotContract(address _slot) public onlyOwner{
        slotContract = _slot;
    }


    constructor(address _slot)  {
    startTimestamp = block.timestamp;
    midTimestamp = startTimestamp + 100;
    addSlotContract(_slot);
    }

    

    /**
     * @notice starts candle auction for particular contract. only owner can do this.
     */
    function startAuction() external onlyOwner {
        delete bids;
        totalBids = 0;
        startTimestamp = block.timestamp;
        midTimestamp = startTimestamp + 250;
        auctionState = 1;
    }

    /**
    * @notice auction has finished and it doesn't accept votes anymore.
        It will determine the auction close time retroactively by choosing random moment during the ending phase duration.
   */
    function finishAuction() external onlyOwner {
        endTimestamp = block.timestamp + 500;
        auctionState = 2;
        reqId = requestRandomWords();
    
    }

    function addBid(
        uint256 auctionID,
        uint256 projectID,
        address owner,
        uint256 timestamp,
        uint8 chainID,
        address tokenAddress,
        uint256 amount,
        uint256 score
    ) external onlyOwner {
        require(auctionState == 1, 'auction not active');
        bids.push(
            BID(
                auctionID,
                projectID,
                owner,
                timestamp,
                chainID,
                tokenAddress,
                amount,
                score
            )
        );
        totalBids ++;
    }

    function finalAuction() external onlyOwner {
        (,,uint256[] memory randomW) = getRequestStatus(reqId);
        finalTimestamp = midTimestamp + (randomW[0] % (endTimestamp - midTimestamp));
        finalizeAuction();
        
    }

    /**
    * @notice selects winner after auction closed. The participant who bids hight cells will be the winner.
            mints a NFT for winner.
    */
    function finalizeAuction() internal {
        uint256 i;
        for (i = 0; i < totalBids; i++) {
            BID storage bid = bids[i];
            if (bid.timestamp > finalTimestamp) break;
            scores[bid.projectID] += bid.score;
            if (scores[bid.projectID] > maxScore) {
                maxScore = scores[bid.projectID];
                winnerProjectID = bid.projectID;
                ISlot(slotContract).mint(bid.owner,bid.score);
            }
        }
        for (i = 0; i < totalBids; i++) {
            BID storage bid = bids[i];
            if (
                bid.timestamp <= finalTimestamp && bid.projectID == winnerProjectID
            ) {
                if (lockingFundsIndex[bid.owner][bid.tokenAddress] > 0) {
                    lockingFunds[
                        lockingFundsIndex[bid.owner][bid.tokenAddress] - 1
                    ].amount += bid.amount;
                } else {
                    lockingFundsIndex[bid.owner][bid.tokenAddress] =
                        lockingFunds.length +
                        1;
                    lockingFunds.push(TokenFund(bid.owner, bid.tokenAddress, bid.amount, bid.chainID));
                }
            } else {
                if (claimFundsIndex[bid.owner][bid.tokenAddress] > 0) {
                    claimFunds[claimFundsIndex[bid.owner][bid.tokenAddress] - 1]
                        .amount += bid.amount;
                } else {
                    claimFundsIndex[bid.owner][bid.tokenAddress] =
                        claimFunds.length +
                        1;
                    claimFunds.push(TokenFund(bid.owner, bid.tokenAddress, bid.amount, bid.chainID));
                }
            }
        }

        auctionState = 3;
    }

    function burnSlot(uint slotId) public onlyOwner{
        ISlot(slotContract).burn(slotId);
    }


    function getClaimFunds() public view returns (TokenFund[] memory) {
        return claimFunds;
    }

    function getLockFunds() public view returns (TokenFund[] memory) {
        return lockingFunds;
    }
}
