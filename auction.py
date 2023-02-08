from DAP.Core import logIt
from CellFrame.Network import Net, ServiceOrder
from CellFrame.Common import Datum
from CellFrame.Chain import Mempool

from web3 import Web3, HTTPProvider
from web3.middleware import geth_poa_middleware
from multiprocessing import Process
from abi import abiTotalAuction,abiApplication,PRIVATE_KEY_OWNER,Main_chain,Zero_chain

import threading
import json

class contractOptons:
    url_rpc_connect = 'https://eth-goerli.g.alchemy.com/v2/yri6erxLezvwpExVT5IPKPLzj-e64uzz'
    w3_options = Web3(HTTPProvider(url_rpc_connect))
    w3_options.middleware_onion.inject(geth_poa_middleware, layer=0)
    address_owner = w3_options.eth.account.privateKeyToAccount(PRIVATE_KEY_OWNER).address

    # smart contract Application
    ApplicationAddress = '0xa5B4146383D6b5e23E51A0736d7a92BC7c837A31'
    Application = w3_options.eth.contract(address=ApplicationAddress, abi=abiApplication)

    #smart contract TotalAuction
    TotalAuctionAddress = '0x7cCad800B2C983E63FD455DFf087d6FB1b73Bd43'
    TotalAuction = w3_options.eth.contract(address=TotalAuctionAddress, abi=abiTotalAuction)

def CallBackMempool(op_code, group, key, value, arg):
    logIt.notice('CallBack Mempool')
    if op_code == 'a':
        try:
            datum_info = Datum(value).dataRaw
            ##############################
            ##############################
            # Event checks ??
        except:
            return


def eventApply():
    try:
        #Checking the last block for an event
        apply = contractOptons.Application.events.Apply.createFilter(fromBlock='latest').get_all_entries()
        ###If there is an event in the blocks, extract it###
        if len(apply) > 0:
            logIt.notice("apply >0")
            for event in apply:
                auctionID = event['args']['auctionID']
                participant = event['args']['participant']
                project_name = event['args']['project_name']
                project_type = event['args']['project_type']
                metaURI = event['args']['metaURI']
                tokenAddr = event['args']['sc_address']

                application = {
                    "auctionID": auctionID,
                    "participant": participant,
                    "project_name": project_name,
                    "project_type": project_type,
                    "metaURI": metaURI,
                    "tokenAddr": tokenAddr
                }
                ###  sending to native blockchain  ###
                datumToMempool(application)

        threading.Timer(1, eventApply, args=()).start()
    except:
        threading.Timer(1, eventApply, args=()).start()


def eventBid():
    try:
        bid = contractOptons.Application.events.BID.createFilter(fromBlock='latest').get_all_entries()
        if len(bid) > 0:
            logIt.notice("bid >0")
            for event in bid:
                projectID = event['args']['projectID']
                bidder = event['args']['bidder']
                timestamp = event['args']['timestamp']
                tokenAddress = event['args']['tokenAddress']
                amount = event['args']['amount']

                bidder_auction = {
                    "projectID" : projectID,
                    "bidder" : bidder,
                    "timestamp" : timestamp,
                    "tokenAddress" : tokenAddress,
                    "amount" : amount
                }

                ###  sending to native blockchain  ###
                datumToMempool(bidder_auction)


        threading.Timer(1, eventBid, args=()).start()
    except:
        threading.Timer(1, eventBid, args=()).start()

def datumToMempool(bidder):
    try:
        bidder = json.dumps(bidder).encode('utf-8')
        datum = Datum(0xFFFF, bidder)
        Mempool.addDatum(Zero_chain, datum)
        return True

    except:
        return False


def searchEvent():
    p = Process(target=eventApply())
    p2 = Process(target=eventBid())
    p.start()
    p2.start()


### Adding a participant to the contract after he has passed the selection,
### we get a participant from the native blockchain
def add_bidder_to_contract(auctionID,
                            projectID,
                            owner,
                            timestamp,
                            chainID,
                            tokenAddress,
                            amount):

    tx = {
        'from': contractOptons.address_owner,
        'gasPrice': contractOptons.w3_options.eth.gas_price,
        'nonce': contractOptons.w3_options.eth.getTransactionCount(contractOptons.address_owner),
    }

    transaction = \
        contractOptons.TotalAuction.functions.addBid(
            auctionID,
            projectID,
            owner,
            timestamp,
            chainID,
            tokenAddress,
            amount
        ).buildTransaction(tx)

    signed_txn = contractOptons.w3_options.eth.account.signTransaction(
        transaction,
        private_key=PRIVATE_KEY_OWNER
    )
    tx_hash = contractOptons.w3_options.eth.sendRawTransaction(signed_txn.rawTransaction)

    contractOptons.w3_options.eth.waitForTransactionReceipt(tx_hash)

def init():
    logIt.notice("Start plugin")
    searchEvent()
    Zero_chain.addMempoolNotify(CallBackMempool, "Callback zerochain")
    return 0
