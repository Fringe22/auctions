from DAP.Core import logIt
from CellFrame.Common import Datum
from CellFrame.Chain import Mempool
from settings import CONTRACT_PROVIDERS,zero_chain
from apscheduler.schedulers.background import BlockingScheduler
import json
from auction_database import APPLY_DB,BID_DB

sched = BlockingScheduler()

def create_datum_for_new_events(contract_provider, event_name):

    apply = contract_provider.all_events_from_last_try(event_name=event_name)
    logIt.notice("event " + str(apply))

    for event in apply:
        if event_name == "Apply":
            auctionID = event['args']['auctionID']
            participant = event['args']['participant']
            project_name = event['args']['project_name']
            project_type = event['args']['project_type']
            metaURI = event['args']['metaURI']
            tokenAddr = event['args']['sc_address']
            txHash = event['transactionHash']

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
                            "txHash": str(txHash)
                        }
            }

            logIt.notice(str(project_name))
            ###  sending to DataBase  ###
            APPLY_DB.set(str(txHash),application)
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

                application = {
                    "type":"AUCTIONS",
                    "subtype": "BID",
                    "version":"1",
                    "data": {
                            "projectID": projectID,
                            "bidder": bidder,
                            "timestamp": timestamp,
                            "tokenAddress": tokenAddress,
                            "amount": amount,
                            "txHash": str(txHash)
                            }
                     }
                ###  sending to DataBase  ###
                BID_DB.set(str(txHash), application)
                ###  sending to native blockchain  ###
                datumToMempool(application)



def init_periodic_chain_scan(contract_providers, event_name):
    for contract_provider in contract_providers:
        sched.add_job(
            create_datum_for_new_events,
            'cron',
            args=(contract_provider, event_name),
            second=3,
            id="tokens_search_{}_{}".format(contract_provider.name, event_name),
            replace_existing=True
        )

def datumToMempool(data):
    try:
        data = json.dumps(data).encode('utf-8')
        datum = Datum(0xFFFF, data)
        Mempool.addDatum(zero_chain, datum)
        logIt.notice("SENDING_DATUM_TO_MEMPOOL")
        return True

    except:
        logIt.error("ERROR_SENDING_DATUM_TO_MEMPOOL")
        return False

def init():
    logIt.notice("______Start plugin AUCTION _______")

    init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="Apply")
    init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="BID")

    sched.start()
    return 0

