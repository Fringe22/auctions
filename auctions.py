from auction_data import init
from DAP.Core import logIt
from CellFrame.Common import Datum
from CellFrame.Chain import Mempool
from settings import CONTRACT_PROVIDERS,zero_chain,net
from apscheduler.schedulers.background import BlockingScheduler
import json
from auction_database import GDBTable
from datetime import timedelta,datetime
from random import randint


class Auction:
    def __init__(self, start_time, auction_id, final_time=None):
        self.start_time = start_time
        self.mid_time = start_time + timedelta(days=30).total_seconds()
        self.auction_id = auction_id
        self.final_time = final_time

#request final auction
def auction_start(auction_id):
    auction = Auction(datetime.now().timestamp(), auction_id)

    requests = False

    if requests:
        auction.final_time = finish_auction(auction.mid_time)

def finish_auction(mid_time):
    end_time = int(datetime.now().timestamp())
    return randint(mid_time, end_time)

def calculate_score(key):
    bd_bid = GDBTable("auction.{}.BID".format(net))
    bd_bid_data = bd_bid.set(key, "NOT_BIDDERS KEY= {}".format(key))["data"]
    project_id = bd_bid_data["projectID"]
    token_addr = bd_bid_data["tokenAddr"]
    amount = bd_bid_data["amount"]
    add_score_to_participant(project_id,amount)

def add_score_to_participant(key,value):
    bd_participant = GDBTable("auction.{}.Participant".format(net))
    score = bd_participant.get(key, "NOT_PARTICIPANT KEY= {}".format(key))["data"]["score"]
    score += value
    bd_participant.set(key["data"]["score"], score)

def add_participant(key):
    bd_applicant = GDBTable("auction.{}.Apply".format(net))
    bd_participant = GDBTable("auction.{}.Participant".format(net))

    applicant_data = bd_applicant.get(key, "NOT_APPLICANT")["data"]

    applicant = {
        "project_id": applicant_data["projectId"],
        "address": applicant_data["participant"],
        "timestamp": applicant_data["timestamp"],
        "token_amount": applicant_data["tokenAmount"],
        "token_address": applicant_data["tokenAddr"],
        "project_name": applicant_data["project_name"],
        "project_type": applicant_data["project_type"],
        "meta_uri": applicant_data["metaURI"],
        "score": 0
    }

    db_data = {
        "type": "AUCTIONS",
        "subtype": "PARTICIPANT",
        "version": "1",
        "data": applicant
    }

    bd_participant.set(key,db_data)
    bd_applicant.delete(key)

    logIt.notice("APPLICANT_ADD: ", str(applicant))
auction_start()
init()