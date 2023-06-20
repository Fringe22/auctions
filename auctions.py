import json

from auction_data import init,datumToMempool
from DAP.Core import logIt

from CellFrame.Common import Datum,DatumEmission
from CellFrame import AppCliServer
from CellFrame.Chain import Mempool,ChainAddr

from settings import (
    zero_chain,
    net,
    cert,
    GOERLI_AUCTION_APPLICATION,
    LP_TOKE_GOERLI,
    address_lp,
    address_cell
)

from auction_database import GDBTable
from datetime import timedelta, datetime
from random import randint

class Auction:
    def __init__(self, start_time, auction_id, final_time=None):
        self.start_time = int(start_time)
        self.mid_time = self.start_time + timedelta(seconds=1).total_seconds()
        self.auction_id = auction_id
        self.final_time = final_time

def notifyAtom(atomobj, size, arg):
    datums = zero_chain.atomGetDatums(atomobj, size)
#############################################


def add_slot(wallet, address, winner_time):
    cell_address = ChainAddr.fromStr(wallet)
    ems = DatumEmission(str(1), "AUCTION_WINNER", cell_address)

    ems.addTSD(1, winner_time.encode('utf-8'))
    ems.addTSD(2, address.encode('utf-8'))
    ems.addSign(cert)

    Mempool.emissionPlace(zero_chain, ems)

def stop_auc():
    auction_status = GDBTable("auction.{}.status".format(net))

    auction_db = auction_status.get("1", "NOT AUCTION")
    auction_db["status"] = "STOP"

    auction_id = auction_db["data"]["AUCTION_ID"]
    auction_time_start = auction_db["data"]["AUCTION_TIME_START"]

    auction = Auction(auction_time_start, auction_id)

    last_project_id = GOERLI_AUCTION_APPLICATION.functions.last_project().call()  # функция контракта которая выдает последний айди проекта
    auction.final_time = finish_auction(auction.mid_time)

    winner = winner_auction(int(auction.final_time), last_project_id)

    data = {
        "AUCTION_NUMBER_OF_PARTICIPANT": last_project_id,
        "AUCTION_STOP_TIMESTAMP": auction.final_time,
        "AUCTION_WINER": winner
    }

    auction_data_stop = {
        "type": "AUCTIONS",
        "subtype": "STATUS",
        "status": "STOP",
        "version": auction.auction_id,
        "data": data
    }

    datumToMempool(auction_data_stop)
    ##add_slot()
    auction_status.set(auction_id, auction_data_stop)

    logIt.notice("_________WINER__address___ = {}".format(winner))

#Нужна проверка не остановлен ли аукцион_-------------------


def auction_start(auction_id):
    auction_status = GDBTable("auction.{}.status".format(net))
    auction = Auction(datetime.now().timestamp(), auction_id)

    data = {
        "AUCTION_ID": auction.auction_id,
        "AUCTION_TIME_START": auction.start_time,
        "AUCTION_TIME_MID": auction.mid_time
    }

    auction_data_start = {
        "type": "AUCTIONS",
        "subtype": "STATUS",
        "status": "START",
        "version": auction_id,
        "data": data
    }

    auction_data_start["datum"] = str(datumToMempool(auction_data_start))
    auction_status.set(auction_id, auction_data_start)


    logIt.notice("[AUCTION STARTED][ID] = {}".format(auction_id))




# Функция для вычисления ретроактивного завершения
def finish_auction(mid_time):

    end_time = int(datetime.now().timestamp())
    return randint(mid_time, end_time)

#расчет проголосовавших лп токенами
def calculate_score(key,amount):

    #cell = количество села в лп паре в2
    #tsp = тотал саплай лп пары
    amount_cell = amount * (LP_TOKE_GOERLI.functions.getReserves().call()[0] / LP_TOKE_GOERLI.functions.totalSupply().call())
    logIt.notice("CHECKYOURINT____---{}".format(amount_cell))
    add_score_to_participant(key, amount_cell)


# добавление балов проекту после проверки каким токеном было проголосовано
def add_score_project(key,token_addr,amount):

    #CELLADDR
    if token_addr == address_cell:
        add_score_to_participant(key, int(amount))
    elif token_addr == address_lp:
        calculate_score(key, int(amount))
    else:
        return False


# Прямое добавление балов проекту
def add_score_to_participant(key, value):

    bd_participant = GDBTable("auction.{}.Participant".format(net))
    # Надо получить участника с бд или же с бч?????????????????
    db_obj = bd_participant.get(key, "NOT_PARTICIPANT KEY= {}".format(key))

    if not db_obj == "NOT_PARTICIPANT KEY= {}".format(key):

        logIt.notice("SCORE: {}".format(db_obj))
        db_obj["data"]["score"] = str(int(db_obj["data"]["score"]) + int(value))

        bd_participant.set(key, db_obj)
        datumToMempool(db_obj)
    else:
        logIt.error("NOT_THIS_PARTICIPANT")



# Добавление участника проекта по ключу, участник обязательно должен быть в заявках (в БД)
def add_participant(key):

    # Нужна какая то проверка между subtype = EVENTS и subtype = DATA_BASE на идентичность???
    # или же все данные класть исключительно с нашего бч ???

    bd_applicant = GDBTable("auction.{}.Apply".format(net))
    bd_participant = GDBTable("auction.{}.Participant".format(net))
    auction_status = GDBTable("auction.{}.status".format(net))

    applicant_data = bd_applicant.get(key, "NOT_APPLICANT")

    if applicant_data != "NOT_APPLICANT":

        applicant = {
            "project_id": applicant_data["data"]["projectId"],
            "auctionID": applicant_data["data"]["auctionID"],
            "address": applicant_data["data"]["participant"],
            "wallet": applicant_data["data"]["wallet"],
            "timestamp": applicant_data["data"]["timestamp"],
            "token_amount": applicant_data["data"]["tokenAmount"],
            "token_address": applicant_data["data"]["tokenAddr"],
            "project_name": applicant_data["data"]["project_name"],
            "project_type": applicant_data["data"]["project_type"],
            "meta_uri": applicant_data["data"]["metaURI"],
            "score": "0"
        }

        status = auction_status.get(applicant["auctionID"], "NOT_STATUS")
        try:
            timestart = int(status["data"]["AUCTION_TIME_START"])
        except:
            timestart = 0

        if status["status"] != "START" or int(applicant["timestamp"]) < timestart:
            logIt.notice("TIME_PARTICIPANT < START_TIME_AUCTION or AUCTION_STOPED")
            return


        db_data = {
            "type": "AUCTIONS",
            "subtype": "DATA_BASE",
            "version": "1",
            "data": applicant
        }

        bd_participant.set(key, db_data)
        bd_applicant.delete(key)

        logIt.notice("APPLICANT_ADD: ", str(applicant))
    else:
        return False




# Вычисление победителя аукциона
def winner_auction(final_time, last_key):
# Верно ли делать выявление победителя с БД? Или же надо искать всех участников в блокчейне??????????
    bd_participant = GDBTable("auction.{}.Participant".format(net))

    max_score = 0
    auction_winner = None
    winer_score = 0

    logIt.notice("FINALTIME= {}.LASTKEY= {}".format(final_time,last_key))

    for i in range(last_key +1):
        participant_data = bd_participant.get(str(i), "NOT_THIS_KEY")

        try:
            score = participant_data["data"]["score"]
            time_participant = participant_data["data"]["timestamp"]
            wallet = participant_data["data"]["wallet"]

            logIt.notice("time_participant = {}".format(int(time_participant)))
            logIt.notice("final_time = {}".format(int(final_time)))
            logIt.notice("max_score = {}".format(int(score)))
            logIt.notice("score = {}".format(int(score)))
        except TypeError:
            continue

        if int(time_participant) <= int(final_time) and int(score) > int(max_score):

            auction_winner = participant_data["data"]["address"]
            winer_score = int(score)

            add_slot(wallet, auction_winner, time_participant)

            logIt.notice("AUCTION_STOPED")




    logIt.notice("WINNER_AUCTION = {}".format(auction_winner))
    logIt.notice("SCORE_WINNER = {}".format(winer_score))

    return auction_winner
    ###### Что нужно делать с победителем?????????


def cli_auction_start(argv, indexStrReply):
    if len(argv) == 2 :
        id = argv[1]
        auction_start(id)
    else:
        AppCliServer.setReplyText("error cli_auction_start", indexStrReply)

def cli_auction_add_participant(argv, indexStrReply):
    if len(argv) == 2:
        key = argv[1]
        add_participant(key)
    else:
        AppCliServer.setReplyText("error cli_auction_add_participant ", indexStrReply)

def cli_del_part(argv, indexStrReply):
    if len(argv) == 2:
        key = argv[1]
        bd_participant = GDBTable("auction.{}.Participant".format(net))
        bd_participant.delete(key)
    else:
        AppCliServer.setReplyText("error cli_auction_del ", indexStrReply)


def cli_auction_add_score(argv,indexStrReply):
    if len(argv) == 3:
        key = argv[1]
        value = argv[2]

        add_score_to_participant(key, value)

    else:
        AppCliServer.setReplyText("error cli_auction_add_score", indexStrReply)
def cli_auction_stop(argv, indexStrReply):
    stop_auc()

init()

