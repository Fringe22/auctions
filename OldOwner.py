import json
from web3.middleware import geth_poa_middleware
from web3 import Web3, HTTPProvider

blockadd = 'https://rpc-mumbai.maticvigil.com/'
web3 = Web3(Web3.HTTPProvider(blockadd))
web3.middleware_onion.inject(geth_poa_middleware, layer=0)

def search(transacHash):
    allTrans = web3.eth.get_transaction(transacHash)
    address_bidder = allTrans['to']
    hashBlock = allTrans['blockHash'].hex()
    we = web3.eth.get_block(hashBlock)
    timestamp = we['timestamp']
    blockNum = str(allTrans['blockNumber'])
    value = allTrans['value']
    print("To whom it was sent: " + address_bidder + "\nNumber to Block: " + blockNum + "\nSum: " + str(value) + "\nTime stamp: " + str(timestamp) + "\n")












