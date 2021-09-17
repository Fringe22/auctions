// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title Participant
 * @dev This is a participant contract for cellchain slot candle auction.
 */
contract Participant {
    
    struct Fund {
        address voter;
        uint256 voteTime;
        uint256 value;
    }

    /**
    * @notice describes whether it's type is private or community. false - community, true - private
    */
    bool public participant_type = false;

    /**
    * @notice Hold all funds that voters voted.
    */
    Fund[] public funds;

    uint256 public voteCount = 0; // Number of votes until  the end of auction opening duration
    uint256 private real_voteCount = 0; // Number of votes until the real end of auction
    mapping(address => uint256) private fundsByVoter; // during auction duration
    mapping(address => uint256) private f_fundsByVoter; // funds collected after real end of auction until closing phase.
    uint256 public totalFundAmount = 0;
    uint256 private real_totalFundAmount = 0; // fundAmount that is collected by primary to choose winner
    address[] public voters;
    uint256 public numberOfVoters = 0;
    uint256 private real_numberOfVoters = 0; // number of voters who are really partipated to the auction. (until real end of auction)
    
    address public manager;
    address public primary;
    string public name;
    string public metaURI;
    uint public state; // 0 - pending, 1 - active, 2 - passed 3 - governance
    uint256 private _finishedTime;
    bool private _finished = false; // if the auction is finished (this means the secret end.)

    uint256 public totalGoverns = 0;
    mapping(address => uint256) public governsByVoter;

    modifier onlyManager() {
      require(msg.sender == manager);
      _;
    }
    
    modifier onlyPrimary() {
        require(msg.sender == primary);
        _;
    }
    
    modifier votable() {
        require(state == 1, 'Auction has not started or already finished.');
        _;
    }
    
    modifier afterEnd() {
        require (state > 1, 'Unable before the auction ends');
        _;
    }

    /**
    * @notice initialize the project with it's manager, project name, project type and link to additional metainfo.
    * @param creator The address to the manager(creator) of this project
    */
    constructor(address creator, string memory _name, bool _type, string memory _metaURI ) {
        manager = creator;
        primary = msg.sender;
        name = _name;
        metaURI = _metaURI;
        participant_type = _type;
    }

    /**
    * @notice Vote funds to the project. if it is a private project, only the manager can vote to it.
    */
    function vote() public votable payable {
        if (participant_type == true) {
            require(msg.sender == manager, "This is private project. You can't vote to this project.");
        }
        if (fundsByVoter[msg.sender] == 0 || f_fundsByVoter[msg.sender] == 0) {
            voters.push(msg.sender);
            numberOfVoters++;
        }
        if (_finished == false) {
            fundsByVoter[msg.sender] += msg.value;
        } else {
            f_fundsByVoter[msg.sender] += msg.value;
        }
        totalFundAmount += msg.value;
        Fund memory newFund = Fund({
            voter: msg.sender,
            voteTime: block.timestamp,
            value: msg.value
        });
        funds.push(newFund);
        voteCount++;
    }
    
    function changeState(uint _state) public onlyPrimary {
        state = _state;
    }
    
    /**
    * @notice chain slot auction started. Voters are able to vote to the project.
    */
    function startAuction() external onlyPrimary {
        state = 1; // set the state to 'active' Only primary can do this.
    }
    
    /**
    * @notice Finish auction secretly. Only primary can do this.
    */
    function finishAuction(uint256 finishedTime_) external payable onlyPrimary {
        _finished = true;
        _finishedTime = finishedTime_;
        real_voteCount = voteCount;
        real_numberOfVoters = numberOfVoters;
        real_totalFundAmount = totalFundAmount;
    }

    /**
    * @notice Close Auction. refund for the voters who vote after auction finished.
    */
    function finishVoting() external payable onlyPrimary {
        state = 2; // set the state to 'passed'.
    }
    
    function auctionFailed() external onlyPrimary {
        state = 0; // set the state back to 'passed'
    }
    
    /**
     * @notice Won in the auction. Proceeds to `governane` state and mints governance tokens for contributers.
     */
    function auctionWinned() external onlyPrimary {
      state = 3; // set the state to 'governance'

      uint i;
      for(i = 0; i < real_numberOfVoters; i++) {
        uint256 governs = fundsByVoter[voters[i]] / 10000000000;
        totalGoverns += governs;
        governsByVoter[voters[i]] = governs;
      }
    }
    
    /**
     * @notice get fund amount of a voter during the auction.
     * @param voter address to the voter
     * @return fundAmount of the given voter
     */
    function getFundOfVoter(address voter) external view returns(uint256 fundAmount) {
      fundAmount = fundsByVoter[voter] + f_fundsByVoter[voter];
    }
    
    /**
     * @notice returns auction information after the auction finished.
     * @return total fund amount for the project and number of voters and vote count during the auction.
     */
    function getRealAuctionInfo() external view afterEnd returns (uint256, uint256, uint256) {
      return (
        real_totalFundAmount,
        real_numberOfVoters,
        real_voteCount
      );
    }
    
    /**
     * @notice retrievs the fund amount of a given voter to the project.
     * @param voter address to the voter
     */
    function getRealFundByVoter(address voter) external view afterEnd returns (uint256) {
        return fundsByVoter[voter];
    }
    
    /**
     * @notice refunds all the funds that voter contributes to the project during the auction open phase.
       this would be happen in the case which the project failed in the auction
     */
    function reFundAll() external {
        require(state == 0, 'Only able to fund on pending state');
        require(fundsByVoter[msg.sender] + f_fundsByVoter[msg.sender] > 0, 'No fund for you.');
        payable(msg.sender).transfer(fundsByVoter[msg.sender] + f_fundsByVoter[msg.sender]);
        fundsByVoter[msg.sender] = 0;
        f_fundsByVoter[msg.sender] = 0;
    }
    
    /**
     * @notice refunds the fund that voter votes during the auction but after the auction ends secretly.
     */
    function reFundRemained() external {
        require(state != 1, 'Unable to refund while auction duration.');
        require(f_fundsByVoter[msg.sender] > 0, 'No fund for you.');
        payable(msg.sender).transfer(f_fundsByVoter[msg.sender]);
        f_fundsByVoter[msg.sender] = 0;
    }
}
