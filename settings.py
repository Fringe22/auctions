from CellFrame.Network import Net
from DAP import Crypto
from web3 import Web3, HTTPProvider
from web3.middleware import geth_poa_middleware
from cfhelpers.contract import ContractProvider

url_rpc_connect = 'https://eth-goerli.g.alchemy.com/v2/yri6erxLezvwpExVT5IPKPLzj-e64uzz'
net = Net.byName("kelvpn-minkowski")

cert = Crypto.Cert.load('node-addr-kelvpn-minkowski')
Main_chain = net.getChainByName("main")
Zero_chain = net.getChainByName("zerochain")

abiApplication = '[{"inputs":[{"internalType":"address","name":"_admin","type":"address"}],"stateMutability":"nonpayable","type":"constructor"},{"anonymous":false,"inputs":[{"indexed":false,"internalType":"uint256","name":"auctionID","type":"uint256"},{"indexed":true,"internalType":"address","name":"participant","type":"address"},{"indexed":false,"internalType":"string","name":"project_name","type":"string"},{"indexed":false,"internalType":"bool","name":"project_type","type":"bool"},{"indexed":false,"internalType":"string","name":"metaURI","type":"string"},{"indexed":false,"internalType":"address","name":"sc_address","type":"address"}],"name":"Apply","type":"event"},{"anonymous":false,"inputs":[{"indexed":false,"internalType":"uint256","name":"projectID","type":"uint256"},{"indexed":false,"internalType":"address","name":"bidder","type":"address"},{"indexed":false,"internalType":"uint256","name":"timestamp","type":"uint256"},{"indexed":false,"internalType":"address","name":"tokenAddress","type":"address"},{"indexed":false,"internalType":"uint256","name":"amount","type":"uint256"}],"name":"BID","type":"event"},{"anonymous":false,"inputs":[{"indexed":false,"internalType":"uint256","name":"projectID","type":"uint256"},{"indexed":false,"internalType":"address","name":"receiver","type":"address"}],"name":"ReturnFund","type":"event"},{"inputs":[],"name":"PLEDGE_AMOUNT","outputs":[{"internalType":"uint256","name":"","type":"uint256"}],"stateMutability":"view","type":"function"},{"inputs":[{"internalType":"uint256","name":"auctionID","type":"uint256"},{"internalType":"string","name":"_name","type":"string"},{"internalType":"bool","name":"_typeProject","type":"bool"},{"internalType":"string","name":"_metaURI","type":"string"},{"internalType":"address","name":"token_address","type":"address"}],"name":"applyTo","outputs":[],"stateMutability":"nonpayable","type":"function"},{"inputs":[{"internalType":"uint256","name":"projectID","type":"uint256"},{"internalType":"uint256","name":"amount","type":"uint256"},{"internalType":"address","name":"tokenAddress","type":"address"}],"name":"bid","outputs":[],"stateMutability":"nonpayable","type":"function"},{"inputs":[{"internalType":"uint256","name":"tokenAmount","type":"uint256"},{"internalType":"address","name":"tokenAddress","type":"address"}],"name":"claimFundsBid","outputs":[],"stateMutability":"nonpayable","type":"function"},{"inputs":[{"internalType":"uint256","name":"time","type":"uint256"}],"name":"endTimeVote","outputs":[],"stateMutability":"nonpayable","type":"function"},{"inputs":[],"name":"owner","outputs":[{"internalType":"address","name":"","type":"address"}],"stateMutability":"view","type":"function"},{"inputs":[{"internalType":"uint256","name":"projectID","type":"uint256"},{"internalType":"address","name":"receiver","type":"address"}],"name":"returnFund","outputs":[],"stateMutability":"nonpayable","type":"function"}]'
PRIVATE_KEY_OWNER = ''

GOERLI_AUCTION_APPLICATION = ContractProvider(name="Goerli",
                                   provider_url="https://eth-goerli.g.alchemy.com/v2/yri6erxLezvwpExVT5IPKPLzj-e64uzz",
                                   contract_address="0x798d66afc3Ea3fd0c275723Ab4a6D407b4f93c1d",
                                   abi=abiApplication
                                   )

CONTRACT_PROVIDERS = [
        GOERLI_AUCTION_APPLICATION

]
