import json
from web3.middleware import geth_poa_middleware
from web3 import Web3, HTTPProvider
from settings import PRIVATE_KEY

blockadd = 'wss://ws-mumbai.matic.today/'
web3 = Web3(Web3.WebsocketProvider(blockadd))
abi = '[ { "anonymous": false, "inputs": [ { "indexed": true, "internalType": "address", "name": "owner", "type": "address" }, { "indexed": true, "internalType": "address", "name": "spender", "type": "address" }, { "indexed": false, "internalType": "uint256", "name": "value", "type": "uint256" } ], "name": "Approval", "type": "event" }, { "anonymous": false, "inputs": [ { "indexed": true, "internalType": "address", "name": "from", "type": "address" }, { "indexed": true, "internalType": "address", "name": "to", "type": "address" }, { "indexed": false, "internalType": "uint256", "name": "value", "type": "uint256" } ], "name": "Transfer", "type": "event" }, { "inputs": [ { "internalType": "address", "name": "spender", "type": "address" }, { "internalType": "uint256", "name": "amount", "type": "uint256" } ], "name": "approve", "outputs": [ { "internalType": "bool", "name": "", "type": "bool" } ], "stateMutability": "nonpayable", "type": "function" }, { "inputs": [ { "internalType": "address", "name": "spender", "type": "address" }, { "internalType": "uint256", "name": "subtractedValue", "type": "uint256" } ], "name": "decreaseAllowance", "outputs": [ { "internalType": "bool", "name": "", "type": "bool" } ], "stateMutability": "nonpayable", "type": "function" }, { "inputs": [ { "internalType": "address", "name": "spender", "type": "address" }, { "internalType": "uint256", "name": "addedValue", "type": "uint256" } ], "name": "increaseAllowance", "outputs": [ { "internalType": "bool", "name": "", "type": "bool" } ], "stateMutability": "nonpayable", "type": "function" }, { "inputs": [ { "internalType": "address", "name": "recipient", "type": "address" }, { "internalType": "uint256", "name": "amount", "type": "uint256" } ], "name": "transfer", "outputs": [ { "internalType": "bool", "name": "", "type": "bool" } ], "stateMutability": "nonpayable", "type": "function" }, { "inputs": [ { "internalType": "address", "name": "sender", "type": "address" }, { "internalType": "address", "name": "recipient", "type": "address" }, { "internalType": "uint256", "name": "amount", "type": "uint256" } ], "name": "transferFrom", "outputs": [ { "internalType": "bool", "name": "", "type": "bool" } ], "stateMutability": "nonpayable", "type": "function" }, { "inputs": [ { "internalType": "string", "name": "name", "type": "string" }, { "internalType": "string", "name": "symbol", "type": "string" }, { "internalType": "uint256", "name": "totalSupply", "type": "uint256" } ], "stateMutability": "nonpayable", "type": "constructor" }, { "inputs": [ { "internalType": "address", "name": "owner", "type": "address" }, { "internalType": "address", "name": "spender", "type": "address" } ], "name": "allowance", "outputs": [ { "internalType": "uint256", "name": "", "type": "uint256" } ], "stateMutability": "view", "type": "function" }, { "inputs": [ { "internalType": "address", "name": "account", "type": "address" } ], "name": "balanceOf", "outputs": [ { "internalType": "uint256", "name": "", "type": "uint256" } ], "stateMutability": "view", "type": "function" }, { "inputs": [], "name": "decimals", "outputs": [ { "internalType": "uint8", "name": "", "type": "uint8" } ], "stateMutability": "view", "type": "function" }, { "inputs": [], "name": "name", "outputs": [ { "internalType": "string", "name": "", "type": "string" } ], "stateMutability": "view", "type": "function" }, { "inputs": [], "name": "symbol", "outputs": [ { "internalType": "string", "name": "", "type": "string" } ], "stateMutability": "view", "type": "function" }, { "inputs": [], "name": "totalSupply", "outputs": [ { "internalType": "uint256", "name": "", "type": "uint256" } ], "stateMutability": "view", "type": "function" } ]'
web3.middleware_onion.inject(geth_poa_middleware, layer=0)
contract = web3.eth.contract(address='0xcc0E6AF077Dd334BAbCebA84E10c93C614B86284',abi = abi)
LP = '0x49939aeD5D127C2d9a056CA1aB9aDe9F79fa8E81'
address = web3.eth.account.privateKeyToAccount(PRIVATE_KEY).address


def search(trnHash,owners):
    allTrans = web3.eth.get_transaction(trnHash)
    hashBlock = allTrans['blockHash'].hex()
    to = allTrans['from']
    we = web3.eth.get_block(hashBlock)
    timestamp = we['timestamp']
    blockNum = allTrans['blockNumber']
    eventes = contract.events.Transfer.createFilter(fromBlock=blockNum).get_all_entries()
    if len(eventes)>0:
        for ev in eventes:
            value = ev['args']['value']
            owner = ev['args']['to']
            print(to)
            print(owner)
        if owners == owner:
            if timestamp <= 1647943523:
                reward = value * 0.5

            tx = {
                'from': address,
                'nonce': web3.eth.getTransactionCount(address),
                'gas': 2000000,
                'gasPrice': web3.toWei('20', 'gwei')
            }
            # Formation of a transaction
            transaction = contract.functions.transfer(owner,int(reward)).buildTransaction(tx)
            # Signing and sending a transaction
            signed_txn = web3.eth.account.signTransaction(
                transaction, private_key=PRIVATE_KEY)
            tx_hash = web3.eth.sendRawTransaction(
                signed_txn.rawTransaction)
            web3.eth.waitForTransactionReceipt(tx_hash)
            print("SUCCESS")










