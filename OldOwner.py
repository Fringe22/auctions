import json
from web3.middleware import geth_poa_middleware
from web3 import Web3, HTTPProvider

blockadd = 'https://rpc-mumbai.maticvigil.com/'
web3 = Web3(Web3.HTTPProvider(blockadd))
web3.middleware_onion.inject(geth_poa_middleware, layer=0)
contract = web3.eth.contract(address='')
LP = '0x9C4CC862F51B1Ba90485De3502AA058CA4331F32'

def search(transacHash,owner):
    allTrans = web3.eth.get_transaction(transacHash)
    print(allTrans)
    addressLP = allTrans['from']
    address_bidder = allTrans['to']
    print(type(address_bidder))
    hashBlock = allTrans['blockHash'].hex()
    we = web3.eth.get_block(hashBlock)
    timestamp = we['timestamp']
    blockNum = str(allTrans['blockNumber'])
    value = allTrans['value']
    print("To whom it was sent: " + address_bidder + "\nNumber to Block: " + blockNum + "\nSum: " + str(value) + "\nTime stamp: " + str(timestamp) + "\n")
    if owner == address_bidder and LP == addressLP:
        reward = 0
        if timestamp <=1616366146:
            reward = value * 0.002
        if timestamp >= 1616366146 & timestamp <= 1620366146:
            reward = value * 0.003



























