// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import '@openzeppelin/contracts/token/ERC721/extensions/ERC721Enumerable.sol';


contract CellSlots is ERC721Enumerable {

  using Strings for uint256;

  string _baseTokenURI;
  address  totalAuction;
  address owner;
  mapping (uint256 => uint256) rankOfToken;



  constructor()
    ERC721("Cellframe Network ChainSlot NFT", "CellSlot")  {
    owner = msg.sender;
    setBaseURI("https://ipfs.io/ipfs/QmUWKwTWyxnWqvHaoWBuNNAzkVBpUBr8DseCLceq4oPf6U/");
  }

    modifier onlyPrimary() {
    require(msg.sender == totalAuction, "Only Pr imary type contract can do this");
    _;
  }

  modifier onlyOwner() {
    require(msg.sender == owner);
    _;
  }

  function mint(address slotOwner, uint256 rank) external  onlyPrimary {

    require(slotOwner != address(0), "Owner address could not be null.");
    // checks if the given slot NFT exists.
    uint256 tokenId = totalSupply() + 1;
    _mint(slotOwner, tokenId);
    rankOfToken[tokenId] = rank;
  }

  function burn(uint256 tokenId) external  onlyOwner {
    require(_exists(tokenId) == true, "Slot NFT does not exist");
    _burn(tokenId);
    delete rankOfToken[tokenId];
  }

  function setAddressPrimary(address _primary) external onlyOwner{
    totalAuction = _primary;
  }

  function _baseURI() internal view virtual override returns (string memory) {
      return _baseTokenURI;
  }

  function setBaseURI(string memory baseURI) public onlyOwner {
      _baseTokenURI = baseURI;
  }

  function tokenURI(uint256 tokenId) public view override returns (string memory) {
    return string(abi.encodePacked(super.tokenURI(tokenId), ".json"));
  }

}
