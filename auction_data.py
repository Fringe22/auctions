from DAP.Core import logIt
from CellFrame.Common import Datum
from CellFrame.Chain import Mempool
from settings import CONTRACT_PROVIDERS,zero_chain,net
from apscheduler.schedulers.background import BlockingScheduler
import json
from auction_database import GDBTable
import auctions

sched = BlockingScheduler()

def create_datum_for_new_events(contract_provider, event_name):

    events = contract_provider.all_events_from_last_try(event_name=event_name)
    logIt.notice("event " + str(events))

    for event in events:
        if event_name == "Apply":
            data = {
                "auctionID": event['args']['auctionID'],
                "participant": event['args']['participant'],
                "project_name": event['args']['project_name'],
                "project_type": event['args']['project_type'],
                "metaURI": event['args']['metaURI'],
                "tokenAddr": event['args']['sc_address'],
                "tokenAmount": event['args']['amountTokenProject'],
                "timestamp": event['args']['timestamp'],
                "projectId": event['args']['projectId'],
                "txHash": str(event['transactionHash'].hex())
            }
            key = data["projectId"]
        elif event_name == "BID":
            data = {
                "projectID": event['args']['projectID'],
                "bidder": event['args']['bidder'],
                "timestamp": event['args']['timestamp'],
                "tokenAddress": event['args']['tokenAddress'],
                "amount": event['args']['amount'],
                "txHash": str(event['transactionHash'].hex())
            }
            key = data["txHash"]
        else:
            logIt.error("DONT SEARCH EVENT")
            return False

        db_data = {
                "type":"AUCTIONS",
                "subtype": "APPLY",
                "version":"1",
                "data": data
        }
        DATA_BASE = GDBTable("auction.{}.{}".format(net, event_name))
        ###  sending to DataBase  ###
        DATA_BASE.set(key,db_data)
        ###  sending to native blockchain  ###
        datumToMempool(db_data)
        test_get_db(DATA_BASE,data["txHash"])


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

def test_get_db(db,txhash):
    data = db.get(txhash,"ERROR___404")
    logIt.notice(str(data))
    auctions.add_participant(txhash)
def init():
    logIt.notice("______Start plugin AUCTION _______")

    init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="Apply")
    init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="BID")

    sched.start()
    return 0

