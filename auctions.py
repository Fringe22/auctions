from auction_data import init
from DAP.Core import logIt
from CellFrame.Common import Datum
from CellFrame.Chain import Mempool
from settings import CONTRACT_PROVIDERS, zero_chain, net, GOERLI_AUCTION_APPLICATION
from auction_database import GDBTable
from datetime import timedelta, datetime
from random import randint

class Auction:
    def __init__(self, start_time, auction_id, final_time=None):
        self.start_time = start_time
        self.mid_time = start_time + timedelta(seconds=120).total_seconds()
        self.auction_id = auction_id
        self.final_time = final_time

#request final auction

requests = False
# Старт аукциона
def auction_start(auction_id):

    auction = Auction(datetime.now().timestamp(), auction_id)
    # какой то запрос который завершает аукциона
    if requests:
        last_project_id = GOERLI_AUCTION_APPLICATION.functions.last_project() # функция контракта которая выдает последний айди проекта
        auction.final_time = finish_auction(auction.mid_time)
        return winner_auction(auction.final_time, last_project_id)

# Функция для вычисления ретроактивного завершения
def finish_auction(mid_time):

    end_time = int(datetime.now().timestamp())
    return randint(mid_time, end_time)

#расчет проголосовавших лп токенами
def calculate_score(key,amount):

    #cell = количество села в лп паре в2
    #tsp = тотал саплай лп пары
    amount_cell = amount * CELL / TSP
    add_score_to_participant(key, amount_cell)

# добавление балов проекту после проверки каким токеном было проголосовано
def add_score_project(key):

    bd_bid = GDBTable("auction.{}.BID".format(net))
    bd_bid_data = bd_bid.set(key, "NOT_BIDDERS KEY= {}".format(key))["data"]

    project_id = bd_bid_data["projectID"]
    token_addr = bd_bid_data["tokenAddress"]
    amount = bd_bid_data["amount"]

    #CELLADDR
    if token_addr == "CELL_ADDRESS":
        add_score_to_participant(project_id, int(amount))
    elif token_addr == "LP_TOKE":
        calculate_score(key, amount)
    else:
        return False

# Прямое добавление балов проекту
def add_score_to_participant(key,value):

    bd_participant = GDBTable("auction.{}.Participant".format(net))
    score = int(bd_participant.get(key, "NOT_PARTICIPANT KEY= {}".format(key))["data"]["score"])
    score += value
    bd_participant.set(key["data"]["score"], score)

# Добавление участника проекта по ключу, участник обязательно должен быть в заявках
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
        "score": "0"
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

# Вычисление победителя аукциона
def winner_auction(final_time,last_key):

    bd_participant = GDBTable("auction.{}.Participant".format(net))
    max_score = 0
    auction_winner = ""

    for i in range(last_key):
        participant_data = bd_participant.get(i, "NOT_THIS_KEY")["data"]
        score = participant_data["score"]
        time_participant = participant_data["timestamp"]

        if time_participant <= final_time and score > max_score:
            auction_winner = participant_data["participant"]
            max_score = score

    return auction_winner

init()

