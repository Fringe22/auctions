from DAP.Core import logIt
from CellFrame.Common import Datum
from CellFrame import AppCliServer
from CellFrame.Chain import Mempool
from settings import CONTRACT_PROVIDERS,zero_chain,net
from apscheduler.schedulers.background import BlockingScheduler
import json
from auction_database import GDBTable
import auctions

sched = BlockingScheduler()


GDB = ""
def create_datum_for_new_events(contract_provider, event_name):

    events = contract_provider.all_events_from_last_try(event_name=event_name)
    logIt.notice("event " + str(events))

    for event in events:
        if event_name == "Apply":
            data = {
                "auctionID": str(event['args']['auctionID']),
                "participant": event['args']['participant'],
                "project_name": event['args']['project_name'],
                "project_type": event['args']['project_type'],
                "metaURI": event['args']['metaURI'],
                "tokenAddr": event['args']['sc_address'],
                "tokenAmount": str(event['args']['amountTokenProject']),
                "timestamp": str(event['args']['timestamp']),
                "projectId": str(event['args']['projectId']),
                "txHash": str(event['transactionHash'].hex())
            }
            key = data["projectId"]
        elif event_name == "BID":
            data = {
                "auctionID": str(event['args']['auctionID']),
                "projectID": str(event['args']['projectID']),
                "bidder": event['args']['bidder'],
                "timestamp": str(event['args']['timestamp']),
                "tokenAddress": event['args']['tokenAddress'],
                "amount": str(event['args']['amount']),
                "txHash": str(event['transactionHash'].hex())
            }
            key = data["txHash"]
        else:
            logIt.error("DONT SEARCH EVENT")
            return False
        # Надо ли название базы данных добавить в db_data для того чтобы понимать в какой БД лежат эти данные?????????
        db_data = {
                "type":"AUCTIONS",
                "subtype": "EVENTS",
                "version": data["auctionID"],
                "data": data
        }
        DATA_BASE = GDBTable("auction.{}.{}".format(net, event_name))
        ###  sending to DataBase  ###
        DATA_BASE.set(key,db_data)
        ###  sending to native blockchain  ###
        #datumToMempool(db_data)
        test_get_db(event_name,key)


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
        return datum

    except:
        logIt.error("ERROR_SENDING_DATUM_TO_MEMPOOL")
        return False

def test_get_db(dbname,key):

    db = GDBTable("auction.{}.{}".format(net, dbname))
    data = db.get(key,"ERROR___404")
    logIt.notice(str(data))


def cli(argv, indexStrReply):
    if len(argv) == 3:
        dbname = argv[1]
        key = argv[2]
        test_get_db(dbname, key)

    else:
        AppCliServer.setReplyText("error cli_auction_add_participant ", indexStrReply)
def init():
    logIt.notice("______Start plugin AUCTION _______")

    init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="Apply")
    init_periodic_chain_scan(CONTRACT_PROVIDERS, event_name="BID")

    AppCliServer.cmdItemCreate("start_auction", auctions.cli_auction_start, "START_AUCTION", "")
    AppCliServer.cmdItemCreate("add_part", auctions.cli_auction_add_participant, "ADD_PART", "")
    AppCliServer.cmdItemCreate("add_score", auctions.cli_auction_add_score, "ADD_SCORE", "")
    AppCliServer.cmdItemCreate("stop_auc", auctions.cli_auction_stop, "STOP_AUCTION", "")
    AppCliServer.cmdItemCreate("get_db", cli, "STOP_AUCTION", "")
    AppCliServer.cmdItemCreate("del_part", auctions.cli_del_part, "DEL", "")

    sched.start()
    return 0

