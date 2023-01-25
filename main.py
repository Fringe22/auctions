from web3 import Web3, HTTPProvider
from web3.middleware import geth_poa_middleware
from multiprocessing import Process
from abi import abiTotalAuction,abiApplication,PRIVATE_KEY_OWNER
import threading

class contractOptons:
    url_rpc_connect = 'https://eth-goerli.g.alchemy.com/v2/yri6erxLezvwpExVT5IPKPLzj-e64uzz'
    w3_options = Web3(HTTPProvider(url_rpc_connect))
    w3_options.middleware_onion.inject(geth_poa_middleware, layer=0)
    address_owner = w3_options.eth.account.privateKeyToAccount(PRIVATE_KEY_OWNER).address

    ApplicationAddress = '0x119a17728B701BCbdFf7b7C9c1420D570443b9f9'
    Application = w3_options.eth.contract(address=ApplicationAddress, abi=abiApplication)

    TotalAuctionAddress = '0x4210f0054F56118dde70bd267c86a0Ab64c8B9fF'
    TotalAuction = w3_options.eth.contract(address=TotalAuctionAddress, abi=abiTotalAuction)


def eventApply():
    apply = contractOptons.Application.events.Apply.createFilter(fromBlock='latest').get_all_entries()
    for event in apply:
        if len(apply) > 0:
            print(apply)
            auctionID = event['args']['auctionID']
            participant = event['args']['participant']
            project_name = event['args']['project_name']
            project_type = event['args']['project_type']
            metaURI = event['args']['metaURI']
            tokenAddr = event['args']['sc_address']

            ###  sending to native blockchain  ###

    try:
        threading.Timer(1, eventApply, args=()).start()
    except:
        threading.Timer(1, eventApply, args=()).start()


def eventBid():
    print(biders)
    bid = contractOptons.Application.events.BID.createFilter(fromBlock='latest').get_all_entries()
    for event in bid:
        if len(bid) >0:
            projectID = event['args']['projectID']
            bidder = event['args']['bidder']
            timestamp = event['args']['timestamp']
            tokenAddress = event['args']['tokenAddress']
            amount = event['args']['amount']

            ###  sending to native blockchain  ###

    try:
        threading.Timer(1, eventBid, args=()).start()
    except:
        threading.Timer(1, eventBid, args=()).start()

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

    signed_txn = contractOptons.w3_options.eth.account.signTransaction(transaction, private_key=PRIVATE_KEY_OWNER)
    tx_hash = contractOptons.w3_options.eth.sendRawTransaction(signed_txn.rawTransaction)
    contractOptons.w3_options.eth.waitForTransactionReceipt(tx_hash)



