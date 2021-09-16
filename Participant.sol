// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract Participant {
    
    struct Fund {
        address voter;
        uint256 voteTime;
        uint256 value;
    }
    
    Fund[] public funds; // Fund events
    uint256 public voteCount = 0; // Number of votes until  the end of auction opening duration
    uint256 private f_voteCount = 0; // Number of votes until the real end of auction
    mapping(address => uint256) private fundsByVoter; // during auction duration
    mapping(address => uint256) private f_fundsByVoter; // funds collected after real end of auction until closing phase.
    uint256 public totalFundAmount = 0;
    uint256 private f_totalFundAmount = 0; // fundAmount that is collected by primary to choose winner
    address[] public voters;
    uint256 public numberOfVoters = 0;
    uint256 private f_numberOfVoters = 0; // number of voters who are really partipated to the auction. (until real end of auction)
    
    address public manager;
    address public primary;
    string public name;
    string public metaURI;
    uint public state; // 0 - pending, 1 - active, 2 - passed 3 - governance
    uint256 private _finishedTime;
    bool private _finished = false; // if the auction is finished (this means the secret end.)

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

    constructor(address creator, string memory _name, string memory _metaURI ) {
        manager = creator;
        primary = msg.sender;
        name = _name;
        metaURI = _metaURI;
    }

    function vote() public votable payable {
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
    
    function startAuction() external onlyPrimary {
        state = 1; // set the state to 'active'
    }
    
    function finishAuction(uint256 finishedTime_) external payable onlyPrimary {
        _finished = true;
        _finishedTime = finishedTime_;
        f_voteCount = voteCount;
        f_numberOfVoters = numberOfVoters;
    }
    
    // refund for the voters who vote after auction finished.
    function finishVoting() external payable onlyPrimary {
        state = 2; // set the state to 'passed'.
    }
    
    function auctionFailed() external onlyPrimary {
        state = 0; // set the state back to 'passed'
    }
    
    function auctionWinned() external onlyPrimary {
        state = 3; // set the state to 'governance'
    }
    
    function getFundOfVoter(address voter) external view returns(uint256 fundAmount) {
        fundAmount = fundsByVoter[voter] + f_fundsByVoter[voter];
    }
    
    function getRealFundAmount() external view afterEnd returns (uint256) {
        return f_totalFundAmount;
    }
    
    function getRealNumberOfVoters() external view afterEnd returns (uint256) {
        return f_numberOfVoters;
    }
    
    function getRealVoteCount() external view afterEnd returns (uint256) {
        return f_voteCount;
    }
    
    function getRealFundByVoter(address voter) external view afterEnd returns (uint256) {
        return fundsByVoter[voter];
    }
    
    function reFundAll() external {
        require(state == 0, 'Only able to fund on pending state');
        require(fundsByVoter[msg.sender] + f_fundsByVoter[msg.sender] > 0, 'No fund for you.');
        payable(msg.sender).transfer(fundsByVoter[msg.sender] + f_fundsByVoter[msg.sender]);
        fundsByVoter[msg.sender] = 0;
        f_fundsByVoter[msg.sender] = 0;
    }
    
    function reFundRemained() external {
        require(state == 2, 'Only able to fund on passed state');
        require(f_fundsByVoter[msg.sender] > 0, 'No fund for you.');
        payable(msg.sender).transfer(f_fundsByVoter[msg.sender]);
        f_fundsByVoter[msg.sender] = 0;
    }
}
