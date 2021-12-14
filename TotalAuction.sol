// SPDX-License-Identifier: MIT
pragma solidity 0.8.9;

import "@chainlink/contracts/src/v0.8/VRFConsumerBase.sol";

contract TotalAuction is VRFConsumerBase {
    uint256[] public participants;

    uint256 minimalCost;
    uint8 maxRange;

    uint256 startblock;
    uint256 midblock;
    uint256 endblock;
    uint256 finalblock;

    bytes32 internal keyHash;
    uint256 internal fee;

    /**
     * Constructor inherits VRFConsumerBase
     *
     * Network: Ropsten
     * Chainlink VRF Coordinator address: 0xf720CF1B963e0e7bE9F58fd471EFa67e7bF00cfb
     * LINK token address: 0x20fE562d797A42Dcb3399062AE9546cd06f63280
     * Key Hash: 0xced103054e349b8dfb51352f0f8fa9b5d20dde3d06f9f43cb2b85bc64b238205
     * Key Hash: 1 LINK
     *
     * Network: Mainnet
     * Chainlink VRF Coordinator address: 0xf0d54349aDdcf704F77AE15b96510dEA15cb7952
     * LINK token address: 0x514910771AF9Ca656af840dff83E8264EcF986CA
     * Key Hash: 0xAA77729D3466CA35AE8D28B3BBAC7CC36A5031EFDC430821C02BC31A238AF445
     * Key Hash: 2 LINK
     */
    constructor()
        VRFConsumerBase(
            0xf0d54349aDdcf704F77AE15b96510dEA15cb7952, // VRF Coordinator
            0x514910771AF9Ca656af840dff83E8264EcF986CA // LINK Token
        )
    {
        keyHash = 0xAA77729D3466CA35AE8D28B3BBAC7CC36A5031EFDC430821C02BC31A238AF445;
        fee = 2 * 10**18; // 1 LINK (Varies by network)
    }

    /**
     * @notice A participant deploys it's own contract to participate in the auction.
     * @param _name name of the participant project
     * @param _type type of the project it could be primary or community.
     * @param _metaURI additional info for project like token name, bio for project, icon uri on ipfs etc.
     */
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
    ) private {
        require(isActive == 0 || isActive == 1, "Invalid isActive param.");
        uint256 idx = isActive == 0 ? actIdx : 1 - actIdx;
        Auction storage auction = auctions[idx];
        Participant newParticipant = new Participant(
            _participant,
            _name,
            _type,
            range / 100,
            range % 100,
            _metaURI
        );
        if (hasGovernance) {
            newParticipant.setGovernanceTokenInfo(
                token_name,
                max_supply,
                max_reward,
                mag
            );
        }
        if (auction.auctionState == 2) {
            newParticipant.startAuction();
        }
        auction.managerIndex[_participant] = auction
            .deployedParticipants
            .length;
        auction.deployedParticipants.push(newParticipant);
    }

    function getRandomNumber() internal returns (bytes32 requestId) {
        require(
            LINK.balanceOf(address(this)) >= fee,
            "Not enough LINK - fill contract with faucet"
        );
        return requestRandomness(keyHash, fee);
    }

    function fulfillRandomness(
        bytes32, /*requestId*/
        uint256 randomness
    ) internal override {
        auctionFinishTime =
            auctionEndPhaseStartTime +
            (randomness % (auctionEndTime - auctionEndPhaseStartTime));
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
        require(
            auction.deployedParticipants.length > 0,
            "No participants for the auction"
        );
        auctionStartTime = startTime_;
        auctionEndPhaseStartTime = endPhaseStartTime_;
        auction.auctionState = 2;
        uint256 i;
        for (i = 0; i < auction.deployedParticipants.length; i++)
            auction.deployedParticipants[i].startAuction();
    }

    /**
   * @notice auction has finished and it doesn't accept votes anymore.
      It will determine the auction close time retroactively by choosing random moment during the ending phase duration.
   * @param endTime_ Time that the auction was ended. The real finished time will be determined randomly between endPhaseTime and endTime.
   */
    function finishVoting(uint256 endTime_) external onlyOwner {
        require(
            auctionStartTime != 0 && auctionEndPhaseStartTime != 0,
            "The auction did not started"
        );
        require(
            endTime_ >= auctionEndPhaseStartTime,
            "It can be only finished during auction ending phase time."
        );
        auctionEndTime = endTime_;
        auctions[actIdx].auctionState = 3;
        getRandomNumber();
    }

    /**
  * @notice selects winner after auction closed. The participant who bids hight cells will be the winner.
            mints a NFT for winner.
  */
    function selectWinner() external {
        require(
            auctionFinishTime != 0,
            "Auction Finish Time is not determined yet."
        );
        Auction storage auction = auctions[actIdx];
        uint256 winnerIndex = 0;
        uint256 winnerScore = 0;
        uint256 i;
        for (i = 0; i < auction.deployedParticipants.length; i++) {
            uint256 totalScore = auction
                .deployedParticipants[i]
                .finalizeAuction(auctionFinishTime);
            if (
                totalScore > winnerScore &&
                totalScore >= auction.minimalCellSlotPrice
            ) {
                winnerIndex = i;
                winnerScore = totalScore;
            }
        }

        // require(winnerScore >= auction.minimalCellSlotPrice, "No one collected more than the minimal score.");
        for (i = 0; i < auction.deployedParticipants.length; i++) {
            if (i == winnerIndex) {
                auction.deployedParticipants[i].auctionWinned();
            } else {
                auction.deployedParticipants[i].auctionFailed();
            }
        }
        auction.auctionState = 4;
        address winnerAddress = address(
            auction.deployedParticipants[winnerIndex]
        );
        Application storage winnerApplication = auction.applications[
            winnerAddress
        ];
        uint256 start_range = winnerApplication.range / 100;
        uint256 end_range = winnerApplication.range % 100;
        uint256 rank = end_range - start_range + 1;
        mintSlotTo(winnerAddress, rank);
        auctionFinished(winnerAddress);
    }
}
