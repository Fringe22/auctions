// SPDX-License-Identifier: MIT

pragma solidity ^0.8.13;

//Interface for interacting with erc20
interface IERC20 {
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

contract Staking{
    address[] owners = [0x5B38Da6a701c568545dCfcB03FcB875f56beddC4,0x49939aeD5D127C2d9a056CA1aB9aDe9F79fa8E81];
    address[] tokens = [0x68Ce8643Bc288849C26Be2a4D7f97C0cf03bb993];
    uint8 nextToVote;
    bool pause;
    uint time;
    uint endTime;
    uint32 txId;
    uint32 constant months = 2629743;

    enum status {accumulated,filmed}

    struct Participant{
        uint timeLock;
        string addrCN;
        uint sum;
        uint timeUnlock;
        address token;
    }

    event staked(
        address owner,
        uint sum,
        uint8 countMonths,
        address token,
        string addrCN,
        uint timeStaking,
        uint timeUnlock,
        uint32 txId,
        uint accumulated
       

    );

    event unlocked(
        address sender,
        uint sumUnlock,
        address tokenAddr,
        uint filmed

    );


    Participant participant;
    //information about how much he took off how much he staked
    mapping(address => mapping(address => mapping(status => uint))) stakeInfo;
    // consensus information
    mapping(address => uint8) acceptance;
    // information Participant
    mapping(address => mapping(uint32 => Participant)) timeTokenLock;
    
    mapping(uint32 => Participant) checkPart;



    modifier Owners() {
        bool confirmation;
        for (uint8 i = 0; i < owners.length; i++){
            if(owners[i] == msg.sender){
                confirmation = true;
                break;
            }
        }
        require(confirmation ,"You are not on the list of owners");
        _;
    }

    modifier tokenSucces(address _token){
        bool success;
        //whether the address of the token is added to the contract
        for (uint16 i = 0; i < tokens.length; i++){
            if(tokens[i] == _token){
                success = true;
            }
        }

        require(success ,"No token in list");
        _;
    }



    function tyest() public Owners {
        
    }


    // @dev consensus
    function agree(uint8 _answer) external Owners returns(uint8){
        require(_answer <= 1,"Enter 0 or false 1 or yes");
        require(acceptance[msg.sender] == 0,"You voted");
        require(nextToVote < 3,"Consensus already reached");

        if(_answer == 1){
            nextToVote ++;
            acceptance[msg.sender] = nextToVote; 
            }
        else{
            nextToVote = 0;
        }
        return nextToVote;
    }


    function pauseLock(bool answer) external Owners returns(bool){
        pause = answer;
        return pause;
    }


    //@dev calculate months in unixtime
    function timeStaking(uint _time,uint8 countMonths) internal returns (uint){
        require(countMonths >=3 , "Minimal month 3");
        require(countMonths <=24 , "Maximal month 24");
        return _time + (months * countMonths);
    }

    

    function stake(uint _sum,uint8 count,string memory addrCN,address _token) public tokenSucces(_token) returns(uint32) {
        require(_sum > 0);
        require(_token != address(0));
        require(pause == false,"Staking paused");
        

        uint _timeUnlock = timeStaking(block.timestamp,count);

        //creating a staking participant
        participant = Participant(block.timestamp,addrCN,_sum,_timeUnlock,_token);

        //identifying a participant by three keys (address, transaction ID, token address)
        timeTokenLock[msg.sender][txId] = participant;

        checkPart[txId] = participant;

        //adding the accumulation amount
        stakeInfo[msg.sender][_token][status.accumulated] += _sum;

        IERC20(_token).transferFrom(msg.sender,address(this),_sum);
        
        emit staked(msg.sender,_sum,count,_token,addrCN,block.timestamp,
            _timeUnlock,txId,stakeInfo[msg.sender][_token][status.accumulated]); 
        txId ++;
        return txId -1;
    }

    function claimFund(uint _sumUnlock,uint32 _txID,address _token) public {
        require(block.timestamp >= timeTokenLock[msg.sender][_txID].timeUnlock,
           "The time has not yet come" );
        require(_sumUnlock <= stakeInfo[msg.sender][_token][status.accumulated],"not sum accomulated");
        require(_sumUnlock > 0,"amount >0");

        stakeInfo[msg.sender][_token][status.accumulated] -= _sumUnlock;

        stakeInfo[msg.sender][_token][status.filmed] += _sumUnlock;

        IERC20(_token).transfer(msg.sender,_sumUnlock);

        emit unlocked(msg.sender,_sumUnlock,_token,stakeInfo[msg.sender][_token][status.filmed]);


    }

    function urgentReturn(address sender,address _token,uint bidderSum) external Owners{
        require(sender != address(0) && _token != address(0));
        require(nextToVote >= 2);

        if (stakeInfo[sender][_token][status.accumulated] != 0){ 
            require(stakeInfo[sender][_token][status.accumulated] >= bidderSum);          
            stakeInfo[sender][_token][status.accumulated] -= bidderSum;
            stakeInfo[sender][_token][status.filmed] += bidderSum;
            emit unlocked(sender,bidderSum,_token,stakeInfo[sender][_token][status.filmed]);
        }
        nextToVote = 0;
        for (uint i = 0; i < owners.length; i++){
            acceptance[owners[i]] = 0;
        }
        IERC20(_token).transfer(sender,bidderSum);
    }    

    function seeStaked (uint32 txID) view public returns(uint timeLock,string memory addrCN,uint sum,uint timeUnlock,address token){
        return (checkPart[txID].timeLock,checkPart[txID].addrCN,checkPart[txID].sum,
                checkPart[txID].timeUnlock,checkPart[txID].token);
    }

    function addStakeAddrToken(address token) external Owners{
        require(nextToVote >= 1,"Not consencus");
        tokens.push(token);
        nextToVote = 0;
        for (uint i = 0; i < owners.length; i++){
            acceptance[owners[i]] = 0;
        }


        
    }

}
