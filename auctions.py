from DAP.Core import logIt
from CellFrame.Common import Datum
from CellFrame.Chain import Mempool
from settings import CONTRACT_PROVIDERS,PRIVATE_KEY_OWNER,Zero_chain,GOERLI_AUCTION_APPLICATION

from apscheduler.schedulers.background import BlockingScheduler

import json

sched = BlockingScheduler()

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


def create_datum_for_new_events(contract_provider, event_name):

    apply = contract_provider.all_events_from_last_try(event_name=event_name)
    for event in apply:
        if event_name == "Application":
            auctionID = event['args']['auctionID']
            participant = event['args']['participant']
            project_name = event['args']['project_name']
            project_type = event['args']['project_type']
            metaURI = event['args']['metaURI']
            tokenAddr = event['args']['sc_address']
            txHash = event['transactionHash'].hex()

            application = {
                    "type":"AUCTIONS",
                    "subtype": "APPLY",
                    "version":"1",
                    "data": {
                            "auctionID": auctionID,
                            "participant": participant,
                            "project_name": project_name,
                            "project_type": project_type,
                            "metaURI": metaURI,
                            "tokenAddr": tokenAddr,
                            "txHash": txHash
                        }
            }
            ###  sending to native blockchain  ###
            datumToMempool(application)
        else:
            for event in apply:
                projectID = event['args']['projectID']
                bidder = event['args']['bidder']
                timestamp = event['args']['timestamp']
                tokenAddress = event['args']['tokenAddress']
                amount = event['args']['amount']
                txHash = event['transactionHash'].hex()

                bidder_auction = {
                    "type":"AUCTIONS",
                    "subtype": "BID",
                    "version":"1",
                    "data": {
                            "projectID" : projectID,
                            "bidder" : bidder,
                            "timestamp" : timestamp,
                            "tokenAddress" : tokenAddress,
                            "amount" : amount,
                            "txHash": txHash
                            }
                     }

                ###  sending to native blockchain  ###
                datumToMempool(bidder_auction)



def init_periodic_chain_scan(contract_providers, event_name):
    print("asf")
    #for contract_provider in contract_providers:
    sched.add_job(
        create_datum_for_new_events,
        'cron',
        args=(contract_providers, event_name),
        second=3,
        id="tokens_search_{}_{}".format(contract_providers.name, event_name),
        replace_existing=True
    )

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

def datumToMempool(bidder):
    try:
        bidder = json.dumps(bidder).encode('utf-8')
        datum = Datum(0xFFFF, bidder)
        Mempool.addDatum(Zero_chain, datum)
        return True

    except:
        return False
def init():
    logIt.notice("Start plugin")
    init_periodic_chain_scan(GOERLI_AUCTION_APPLICATION, event_name="Apply")
    #init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="BID")
    sched.start()
    Zero_chain.addMempoolNotify(CallBackMempool, "Callback zerochain")
    return 0

