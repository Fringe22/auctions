// SPDX-License-Identifier: MIT
pragma solidity ^0.8.4;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";

contract CellFrame is ERC20, Ownable {
    constructor(address node0,address node1,address node2) ERC20("CellFrame", "CELL") {
        _mint(msg.sender, 33000000 * 10 ** decimals());
        nods[0]= node0;
        nods[1]= node1;
        nods[2]= node2;

    }

    address[3] nods;

    uint timeChangeMaxAmount;
    uint maxMint;
    uint nextMint;
    uint8 nextToVote;

    mapping(address => uint8) acceptance;

    modifier onlyNods() {
        bool confirmation;
        for (uint8 i = 0; i < nods.length; i++){
            if(nods[i] == msg.sender){
                confirmation = true;
                break;
            }
        }
        require(confirmation ,"This node is not in the list");
        _;
    }

    function agree(uint8 _answer) public onlyNods returns(uint8){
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
    

    function maxAmount(uint _amount) public onlyOwner{
        require(_amount <= 100000 * 10 ** decimals(),"Too much amount");
        require(block.timestamp >= timeChangeMaxAmount,"Not enough time has passed");
        
        maxMint = _amount;
        timeChangeMaxAmount = block.timestamp + 365 days;
    }
    
    

    function mint(address to, uint256 amount) public  onlyNods {
        require(nextToVote >= 2,"Reach Consensus");
        require(block.timestamp >= nextMint,"You can make a mint once every 30 days");
        require(amount <= maxMint,"Too much to issue");
        
        _mint(to, amount);
        nextMint = block.timestamp + 30 days;

        for (uint i = 0; i < nods.length; i++){
            acceptance[nods[i]] = 0;
        }
        nextToVote = 0;
    }


    ////////////////        ////////////////       //                   //
    //                      //                     //                   //
    //                      //                     //                   //
    //                      //                     //                   //
    //                      //                     //                   //
    //                      ////////////////       //                   //
    //                      //                     //                   // 
    //                      //                     //                   //
    //                      //                     //                   //
    //                      //                     //                   //
    ////////////////        ////////////////       ////////////////     ////////////////  



}
