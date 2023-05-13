from CellFrame.Chain import GlobalDB
from cfhelpers.helpers import json_dump, json_load
from settings import net
class GDBTable:
    def __init__(self, table):
        self.table = table

    def set(self, key, value):
        # try to jsonify
        if isinstance(value, set):
            value = list(value)

        GlobalDB.set(key, self.table, json_dump(value).encode("utf-8"))

    def get(self, key, default):
        return json_load(GlobalDB.get(key, self.table)) or default

    def delete(self, key):
        GlobalDB.delete(key, self.table)

    def group_list(self):
        return json_load(GlobalDB.grLoad(self.table))


APPLY_DB = GDBTable("auction.{}.applications".format(net))
BID_DB = GDBTable("auction.{}.biders".format(net))