from API_CellFrame import logItNotice, AppCliServer, ChainNetSrvDatum, ChainNet, ChainCsDagPoa, Chain
from web3 import Web3, HTTPProvider
from web3.middleware import geth_poa_middleware
from web3.auto import w3
from eth_account.messages import encode_defunct
from os import environ
from settings import PRIVATE_KEY
from threading import Timer
import eth_abi
import json
from threading import Thread
from multiprocessing import Pool, Process
import OldOwner

#ETH network setting
abi_chain1 = '[  {   "anonymous": false,   "inputs": [    {     "indexed": false,     "internalType": "uint256",     "name": "auctionID",     "type": "uint256"    },    {     "indexed": true,     "internalType": "address",     "name": "participant",     "type": "address"    },    {     "indexed": false,     "internalType": "bytes32",     "name": "project_name",     "type": "bytes32"    },    {     "indexed": false,     "internalType": "bool",     "name": "project_type",     "type": "bool"    },    {     "indexed": false,     "internalType": "uint256",     "name": "st_range",     "type": "uint256"    },    {     "indexed": false,     "internalType": "uint256",     "name": "end_range",     "type": "uint256"    },    {     "indexed": false,     "internalType": "bytes32",     "name": "metaURI",     "type": "bytes32"    },    {     "indexed": false,     "internalType": "address",     "name": "sc_address",     "type": "address"    }   ],   "name": "Apply",   "type": "event"  },  {   "anonymous": false,   "inputs": [    {     "indexed": false,     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "indexed": false,     "internalType": "address",     "name": "bidder",     "type": "address"    },    {     "indexed": false,     "internalType": "uint256",     "name": "timestamp",     "type": "uint256"    },    {     "indexed": false,     "internalType": "address",     "name": "tokenAddress",     "type": "address"    },    {     "indexed": false,     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "indexed": false,     "internalType": "uint8",     "name": "st_range",     "type": "uint8"    },    {     "indexed": false,     "internalType": "uint8",     "name": "end_range",     "type": "uint8"    }   ],   "name": "BID",   "type": "event"  },  {   "anonymous": false,   "inputs": [    {     "indexed": false,     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "indexed": false,     "internalType": "address",     "name": "receiver",     "type": "address"    }   ],   "name": "ReturnFund",   "type": "event"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "auctionID",     "type": "uint256"    },    {     "internalType": "string",     "name": "_name",     "type": "string"    },    {     "internalType": "bool",     "name": "_type",     "type": "bool"    },    {     "internalType": "uint8",     "name": "st_range",     "type": "uint8"    },    {     "internalType": "uint8",     "name": "end_range",     "type": "uint8"    },    {     "internalType": "string",     "name": "_metaURI",     "type": "string"    },    {     "internalType": "address",     "name": "token_address",     "type": "address"    }   ],   "name": "applyTo",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "internalType": "uint8",     "name": "st_range",     "type": "uint8"    },    {     "internalType": "uint8",     "name": "end_range",     "type": "uint8"    },    {     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "internalType": "address",     "name": "tokenAddress",     "type": "address"    }   ],   "name": "bid",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "string",     "name": "_owner",     "type": "string"    },    {     "internalType": "string",     "name": "_tokenAddress",     "type": "string"    },    {     "internalType": "uint256",     "name": "tokenAmount",     "type": "uint256"    },    {     "internalType": "bytes",     "name": "signature",     "type": "bytes"    }   ],   "name": "claimFund",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "internalType": "address",     "name": "receiver",     "type": "address"    }   ],   "name": "returnFund",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "address",     "name": "newOwner",     "type": "address"    }   ],   "name": "transferOwnership",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "stateMutability": "nonpayable",   "type": "constructor"  },  {   "inputs": [],   "name": "lastblockApply",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "lastblockBid",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "owner",   "outputs": [    {     "internalType": "address",     "name": "",     "type": "address"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "PLEDGE_AMOUNT",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  } ]'
run1 = True
url_chain1 = "wss://ws-mumbai.matic.today/"
w3_chain1 = Web3(Web3.WebsocketProvider(url_chain1))
address = w3_chain1.eth.account.privateKeyToAccount(PRIVATE_KEY).address
w3_chain1.middleware_onion.inject(geth_poa_middleware, layer=0)
conAddress_chain1 = '0x01224F98E377C9306b2f81f99E07caa458351c4D'
# conAddress = '0x7db1d851A842bE7745dAa2F2aa7181E5557cAC24'
contract_chain1 = w3_chain1.eth.contract(
    address=conAddress_chain1, abi=abi_chain1)

#BSC network setting
abi_chain2 = '[  {   "anonymous": false,   "inputs": [    {     "indexed": false,     "internalType": "uint256",     "name": "auctionID",     "type": "uint256"    },    {     "indexed": true,     "internalType": "address",     "name": "participant",     "type": "address"    },    {     "indexed": false,     "internalType": "bytes32",     "name": "project_name",     "type": "bytes32"    },    {     "indexed": false,     "internalType": "bool",     "name": "project_type",     "type": "bool"    },    {     "indexed": false,     "internalType": "uint256",     "name": "st_range",     "type": "uint256"    },    {     "indexed": false,     "internalType": "uint256",     "name": "end_range",     "type": "uint256"    },    {     "indexed": false,     "internalType": "bytes32",     "name": "metaURI",     "type": "bytes32"    },    {     "indexed": false,     "internalType": "address",     "name": "sc_address",     "type": "address"    }   ],   "name": "Apply",   "type": "event"  },  {   "anonymous": false,   "inputs": [    {     "indexed": false,     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "indexed": false,     "internalType": "address",     "name": "bidder",     "type": "address"    },    {     "indexed": false,     "internalType": "uint256",     "name": "timestamp",     "type": "uint256"    },    {     "indexed": false,     "internalType": "address",     "name": "tokenAddress",     "type": "address"    },    {     "indexed": false,     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "indexed": false,     "internalType": "uint8",     "name": "st_range",     "type": "uint8"    },    {     "indexed": false,     "internalType": "uint8",     "name": "end_range",     "type": "uint8"    }   ],   "name": "BID",   "type": "event"  },  {   "anonymous": false,   "inputs": [    {     "indexed": false,     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "indexed": false,     "internalType": "address",     "name": "receiver",     "type": "address"    }   ],   "name": "ReturnFund",   "type": "event"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "auctionID",     "type": "uint256"    },    {     "internalType": "string",     "name": "_name",     "type": "string"    },    {     "internalType": "bool",     "name": "_type",     "type": "bool"    },    {     "internalType": "uint8",     "name": "st_range",     "type": "uint8"    },    {     "internalType": "uint8",     "name": "end_range",     "type": "uint8"    },    {     "internalType": "string",     "name": "_metaURI",     "type": "string"    },    {     "internalType": "address",     "name": "token_address",     "type": "address"    }   ],   "name": "applyTo",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "internalType": "uint8",     "name": "st_range",     "type": "uint8"    },    {     "internalType": "uint8",     "name": "end_range",     "type": "uint8"    },    {     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "internalType": "address",     "name": "tokenAddress",     "type": "address"    }   ],   "name": "bid",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "string",     "name": "_owner",     "type": "string"    },    {     "internalType": "string",     "name": "_tokenAddress",     "type": "string"    },    {     "internalType": "uint256",     "name": "tokenAmount",     "type": "uint256"    },    {     "internalType": "bytes",     "name": "signature",     "type": "bytes"    }   ],   "name": "claimFund",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "internalType": "address",     "name": "receiver",     "type": "address"    }   ],   "name": "returnFund",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "address",     "name": "newOwner",     "type": "address"    }   ],   "name": "transferOwnership",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "stateMutability": "nonpayable",   "type": "constructor"  },  {   "inputs": [],   "name": "lastblockApply",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "lastblockBid",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "owner",   "outputs": [    {     "internalType": "address",     "name": "",     "type": "address"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "PLEDGE_AMOUNT",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  } ]'
url_chain2 = "https://rinkeby.infura.io/v3/edf29f805d3b48beb39a1eca1d2b93b8"
w3_chain2 = Web3(HTTPProvider(url_chain2))
w3_chain2.middleware_onion.inject(geth_poa_middleware, layer=0)
conAddress_chain2 = '0xdb0Bd43E6c8f75B24F6e279A47378593eDf6f7E4'
# conAddress = '0x7db1d851A842bE7745dAa2F2aa7181E5557cAC24'
contract_chain2 = w3_chain2.eth.contract(
    address=conAddress_chain2, abi=abi_chain2)

#Total Auction setting
abi_chain3 = '[  {   "anonymous": false,   "inputs": [    {     "indexed": true,     "internalType": "address",     "name": "previousOwner",     "type": "address"    },    {     "indexed": true,     "internalType": "address",     "name": "newOwner",     "type": "address"    }   ],   "name": "OwnershipTransferred",   "type": "event"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "auctionID",     "type": "uint256"    },    {     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "internalType": "address",     "name": "owner",     "type": "address"    },    {     "internalType": "uint256",     "name": "timestamp",     "type": "uint256"    },    {     "internalType": "uint8",     "name": "chainID",     "type": "uint8"    },    {     "internalType": "address",     "name": "tokenAddress",     "type": "address"    },    {     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "internalType": "uint256",     "name": "score",     "type": "uint256"    }   ],   "name": "addBid",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "name": "finishAuction",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "name": "getClaimFunds",   "outputs": [    {     "components": [      {       "internalType": "address",       "name": "owner",       "type": "address"      },      {       "internalType": "address",       "name": "token",       "type": "address"      },      {       "internalType": "uint256",       "name": "amount",       "type": "uint256"      },      {       "internalType": "uint8",       "name": "chainID",       "type": "uint8"      }     ],     "internalType": "struct TotalAuction.TokenFund[]",     "name": "",     "type": "tuple[]"    }   ],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "name": "getLockFunds",   "outputs": [    {     "components": [      {       "internalType": "address",       "name": "owner",       "type": "address"      },      {       "internalType": "address",       "name": "token",       "type": "address"      },      {       "internalType": "uint256",       "name": "amount",       "type": "uint256"      },      {       "internalType": "uint8",       "name": "chainID",       "type": "uint8"      }     ],     "internalType": "struct TotalAuction.TokenFund[]",     "name": "",     "type": "tuple[]"    }   ],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "bytes32",     "name": "requestId",     "type": "bytes32"    },    {     "internalType": "uint256",     "name": "randomness",     "type": "uint256"    }   ],   "name": "rawFulfillRandomness",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "name": "renounceOwnership",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "name": "startAuction",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [    {     "internalType": "address",     "name": "newOwner",     "type": "address"    }   ],   "name": "transferOwnership",   "outputs": [],   "stateMutability": "nonpayable",   "type": "function"  },  {   "inputs": [],   "stateMutability": "nonpayable",   "type": "constructor"  },  {   "inputs": [],   "name": "auctionState",   "outputs": [    {     "internalType": "uint8",     "name": "",     "type": "uint8"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "name": "bids",   "outputs": [    {     "internalType": "uint256",     "name": "auctionID",     "type": "uint256"    },    {     "internalType": "uint256",     "name": "projectID",     "type": "uint256"    },    {     "internalType": "address",     "name": "owner",     "type": "address"    },    {     "internalType": "uint256",     "name": "timestamp",     "type": "uint256"    },    {     "internalType": "uint8",     "name": "chainID",     "type": "uint8"    },    {     "internalType": "address",     "name": "tokenAddress",     "type": "address"    },    {     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "internalType": "uint256",     "name": "score",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "name": "claimFunds",   "outputs": [    {     "internalType": "address",     "name": "owner",     "type": "address"    },    {     "internalType": "address",     "name": "token",     "type": "address"    },    {     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "internalType": "uint8",     "name": "chainID",     "type": "uint8"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [    {     "internalType": "address",     "name": "",     "type": "address"    },    {     "internalType": "address",     "name": "",     "type": "address"    }   ],   "name": "claimFundsIndex",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "endTimestamp",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "finalTimestamp",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "name": "lockingFunds",   "outputs": [    {     "internalType": "address",     "name": "owner",     "type": "address"    },    {     "internalType": "address",     "name": "token",     "type": "address"    },    {     "internalType": "uint256",     "name": "amount",     "type": "uint256"    },    {     "internalType": "uint8",     "name": "chainID",     "type": "uint8"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [    {     "internalType": "address",     "name": "",     "type": "address"    },    {     "internalType": "address",     "name": "",     "type": "address"    }   ],   "name": "lockingFundsIndex",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "maxRange",   "outputs": [    {     "internalType": "uint8",     "name": "",     "type": "uint8"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "maxScore",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "midTimestamp",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "minimalCost",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "owner",   "outputs": [    {     "internalType": "address",     "name": "",     "type": "address"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "name": "participants",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "startTimestamp",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "totalBids",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  },  {   "inputs": [],   "name": "winnerProjectID",   "outputs": [    {     "internalType": "uint256",     "name": "",     "type": "uint256"    }   ],   "stateMutability": "view",   "type": "function"  } ]'
url_chain3 = "https://rpc-mumbai.maticvigil.com/"
w3_chain3 = Web3(HTTPProvider(url_chain3))
w3_chain3.middleware_onion.inject(geth_poa_middleware, layer=0)
conAddress_chain3 = '0x90d6Be32fb06df7dA5a2dcCE032E8AE2508015b0'
# conAddress = '0x7db1d851A842bE7745dAa2F2aa7181E5557cAC24'
contract_chain3 = w3_chain3.eth.contract(
    address=conAddress_chain3, abi=abi_chain3)

#Cellframe chain setting
net = ChainNet.byName("subzero")
chain = net.getChainByName("support")



def notifyRound(chain, event, arg):
    logItNotice("notifyRound")
    logItNotice("chain: "+str(chain))
    logItNotice("arg: "+str(arg))
    send_to_second_net(chain, arg) 

def notifyMempool(op_code, group, key, value, arg):
    logItNotice("notify mempool")
    logItNotice("op_code: "+op_code)
    logItNotice("group:" +group)
    logItNotice("key:" +key)
    logItNotice("value:" +str(value))
    logItNotice("arg:" +str(arg))




#args Blockchain ETH network  setting
def main(contract_chain1):
    #list of received events
    list_events_eth = []
    if run1:
        #last block of events
        block_filter_app = contract_chain1.functions.lastblockApply().call()
        block_filter_bid = contract_chain1.functions.lastblockBid().call()
        #search for changed events
        apply_filter = contract_chain1.events.Apply.createFilter(
            fromBlock=block_filter_app).get_all_entries()
        bid_filter = contract_chain1.events.BID.createFilter(
            fromBlock=block_filter_bid).get_all_entries()
        print(bid_filter)

        #receiving events
        if (len(apply_filter) > 0):
            for apply in apply_filter:
                auctionID = apply['args']['auctionID']
                owner = apply['args']['participant']
                projectName = str(apply['args']['project_name'].decode(
                    'utf-8')).replace('\x00', '')
                if apply['args']['project_type'] == True:
                    crowdloan = 1
                else:
                    crowdloan = 0
                st_range = apply['args']['st_range']
                end_range = apply['args']['end_range']
                referenceUrl = str(apply['args']['metaURI'].decode(
                    'utf-8')).replace('\x00', '')
                # tokenName = str(apply['args']['token_name'].decode(
                #     'utf-8')).replace('\x00', '')
                tokenAddr = apply['args']['sc_address']
                apply_hash = apply['transactionHash'].hex()

                #Search for old LP tokens
                try:
                    transLpHash = apply['args']['transLpHash']
                    OldOwner.search(transLpHash)
                except:
                    print("Transaction not found")

                tx_dict_apply = {"apply_hash": apply_hash,
                                 "auctionID": auctionID,
                                 "owner": owner,
                                 "projectName": projectName,
                                 "crowdloan": crowdloan,
                                 "st_range": st_range,
                                 "end_range": end_range,
                                 "referenceUrl": referenceUrl,
                                 "tokenAddr": tokenAddr}


                #byte conversion to send to mempool
                json_apply = json.dumps(tx_dict_apply).encode('utf-8')
                list_events_eth.append(json_apply)

        if (len(bid_filter) > 0):
            for bid in bid_filter:
                projectID = bid['args']['projectID']
                bidder = bid['args']['bidder']
                timestamp = bid['args']['timestamp']
                amount = bid['args']['amount']
                st_range = bid['args']['st_range']
                end_range = bid['args']['end_range']
                tokenAddress = bid['args']['tokenAddress']
                bid_hash = bid['transactionHash'].hex()

                tx_dict_bid = {"bid_hash": bid_hash,
                               "projectID": projectID,
                               "bidder": bidder,
                               "timestamp": timestamp,
                               "amount": amount,
                               "st_range": st_range,
                               "end_range": end_range,
                               "tokenAddress": tokenAddress}

                json_bid = json.dumps(tx_dict_bid).encode('utf-8')
                list_events_eth.append(json_bid)

        print(list_events_eth)

        #sending each event to mempool
        for i in list_events_eth:
            ChainNetSrvDatum.create(chain, i)
            print("ACCEPT ETH STATE")
            AppCliServer.cmdItemCreate("pyDatum", datumCMD, "Command for creation datum", """
                        Command for created and get info from custom datum:
                        create <net name> <chain name> <date in datum>
                        load <path for file>
                        """)



#args Blockchain BSC network  setting
def main(contract_chain2):
    #list of received events
    list_events_eth = []
    if run1:
        #last block of events
        block_filter_app = contract_chain2.functions.lastblockApply().call()
        block_filter_bid = contract_chain2.functions.lastblockBid().call()
        #search for changed events
        apply_filter = contract_chain2.events.Apply.createFilter(
            fromBlock=block_filter_app).get_all_entries()
        bid_filter = contract_chain2.events.BID.createFilter(
            fromBlock=block_filter_bid).get_all_entries()
        print(bid_filter)

        #receiving events
        if (len(apply_filter) > 0):
            for apply in apply_filter:
                auctionID = apply['args']['auctionID']
                owner = apply['args']['participant']
                projectName = str(apply['args']['project_name'].decode(
                    'utf-8')).replace('\x00', '')
                if apply['args']['project_type'] == True:
                    crowdloan = 1
                else:
                    crowdloan = 0
                st_range = apply['args']['st_range']
                end_range = apply['args']['end_range']
                referenceUrl = str(apply['args']['metaURI'].decode(
                    'utf-8')).replace('\x00', '')
                # tokenName = str(apply['args']['token_name'].decode(
                #     'utf-8')).replace('\x00', '')
                tokenAddr = apply['args']['sc_address']
                apply_hash = apply['transactionHash'].hex()

                #Search for old LP tokens
                try:
                    transLpHash = apply['args']['transLpHash']
                    OldOwner.search(transLpHash)
                except:
                    print("Transaction not found")

                tx_dict_apply = {"apply_hash": apply_hash,
                                 "auctionID": auctionID,
                                 "owner": owner,
                                 "projectName": projectName,
                                 "crowdloan": crowdloan,
                                 "st_range": st_range,
                                 "end_range": end_range,
                                 "referenceUrl": referenceUrl,
                                 "tokenAddr": tokenAddr}


                #byte conversion to send to mempool
                json_apply = json.dumps(tx_dict_apply).encode('utf-8')
                list_events_eth.append(json_apply)

        if (len(bid_filter) > 0):
            for bid in bid_filter:
                projectID = bid['args']['projectID']
                bidder = bid['args']['bidder']
                timestamp = bid['args']['timestamp']
                amount = bid['args']['amount']
                st_range = bid['args']['st_range']
                end_range = bid['args']['end_range']
                tokenAddress = bid['args']['tokenAddress']
                bid_hash = bid['transactionHash'].hex()

                tx_dict_bid = {"bid_hash": bid_hash,
                               "projectID": projectID,
                               "bidder": bidder,
                               "timestamp": timestamp,
                               "amount": amount,
                               "st_range": st_range,
                               "end_range": end_range,
                               "tokenAddress": tokenAddress}

                json_bid = json.dumps(tx_dict_bid).encode('utf-8')
                list_events_eth.append(json_bid)

        print(list_events_eth)

        #sending each event to mempool
        for i in list_events_eth:
            ChainNetSrvDatum.create(chain, i)
            print("ACCEPT ETH STATE")
            AppCliServer.cmdItemCreate("pyDatum", datumCMD, "Command for creation datum", """
                        Command for created and get info from custom datum:
                        create <net name> <chain name> <date in datum>
                        load <path for file>
                        """)





def send_to_second_net(chain, arg):
    if arg[X?] == 1:
    # Standard for sending a transaction
        tx = {
            'from': address,
            'nonce': w3_chain3.eth.getTransactionCount(address),
            'gas': 2000000,
            'gasPrice': w3_chain3.toWei('2', 'gwei')
        }
        # Formation of a transaction
        transaction = contract_chain3.functions.addBid(
            auctionID, projectID, bidder, timestamp, chainId, tokenAddress, amount, score).buildTransaction(tx)

        # Signing and sending a transaction
        signed_txn = w3_chain3.eth.account.signTransaction(
            transaction, private_key=PRIVATE_KEY)
        tx_hash = w3_chain3.eth.sendRawTransaction(
            signed_txn.rawTransaction)
        w3_chain3.eth.waitForTransactionReceipt(tx_hash)
        logItNotice("Successful")
    elif arg[X?] == 56:
        tx = {
            'from': address,
            'nonce': w3_chain3.eth.getTransactionCount(address),
            'gas': 2000000,
            'gasPrice': w3_chain3.toWei('2', 'gwei')
        }
        # Formation of a transaction
        transaction = contract_chain3.functions.addBid(
            auctionID, projectID, bidder, timestamp, chainId, tokenAddress, amount, score).buildTransaction(tx)

        # Signing and sending a transaction
        signed_txn = w3_chain3.eth.account.signTransaction(
            transaction, private_key=PRIVATE_KEY)
        tx_hash = w3_chain3.eth.sendRawTransaction(
            signed_txn.rawTransaction)
        w3_chain3.eth.waitForTransactionReceipt(tx_hash)
        logItNotice("Successful")
    else:
        logItNotice("Error sending tx")
    
    return 0





def process1():
    for i in range(2):
        th = Thread(target=main(contract_chain1),args=(i, ))
        th.start()


def process2():
    for i in range(2):
        th2 = Thread(target=main(contract_chain2),args=(i, ))
        th2.start()


#loops for checking and sending datums to the mempool
def chainScan():
    p = Process(target=process1)
    p2 = Process(target=process2)
    p.start()
    p2.start()


def init():
    logItNotice("Start plugin customDatum")
    net = ChainNet.byName("subzero")
    chain = net.getChainByName("zerochain")
    ChainCsDagPoa.setPresign(chain, notifyRound, "data")
    chain.addMempoolNotify(notifyMempool, "data in arg")
    chainScan()
    return 0




"""
def datumCMD(argv, indexStrReply):
    if (len(argv) == 3 or len(argv) == 5):
        if (argv[1] == 'create'):
            net = ChainNet.byName("subzero")
            chain = net.getChainByName("support")
            res = ChainNetSrvDatum.cre
            ate(chain, dd.encode('utf-8'))
            AppCliServer.setReplyText("Return hash datum: " + str(res), indexStrReply)
        elif (argv[1] == 'load'):
            data = ChainNetSrvDatum.read(argv[2])
            AppCliServer.setReplyText("Return data: " + data, indexStrReply)




def send_transaction_TotalAuction(auctionID,projectID,bidder,timestamp,chainId,tokenAddress,amount,score):


"""