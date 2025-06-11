// Simple deployment arguments for AuctionApplication contract
// Fill in the addresses below before deployment

module.exports = {
  // Node consensus address
  nodeConsensus: "0x0000000000000000000000000000000000000000", // Replace with actual address
  
  // Cellframe token addresses per network
  cellframeToken: {
    ethereum: "0x26c8afbbfe1ebaca03c2bb082e69d0476bffe099", // CELL ERC20
    bsc: "0xd98438889Ae7364c7E2A3540547Fad042FB24642", // CELL BEP20
    bscTestnet: "0x0000000000000000000000000000000000000000" // Replace with actual address
  }
}; 