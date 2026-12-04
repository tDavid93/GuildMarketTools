from pathlib import Path
from lupa.lua51 import LuaRuntime
l=LuaRuntime();root=Path('GuildMarketTools')
l.execute("""
time=function() return 1000 end;GetMoney=function() return 1000000 end
CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end
SlashCmdList={}
""")
for n in ['MarketCore.lua','MarketDepth.lua','TradingPlan.lua','TradeReceipts.lua','SpreadFinder.lua','CraftCosts.lua']:
 l.execute((root/n).read_text(encoding='utf-8-sig'))
l.execute("""
local M=GuildMarketTools
M.Init({},'test','test',1000)
local key={itemID=264073};local raw={itemKey=key,quantity=15,buyoutAmount=1400,auctionID=7}
local row=M.NormalizeAuctionResult(raw,false)
assert(row.price==1400 and row.quantity==15 and row.purchaseQuantity==1 and row.grouped)
-- Old behavior: 15 purchased for 1400 and 93.33c/unit. New: 1 for 1400.
M.Detail(key,{row},true,1000,'Test writ')
assert(M.auctions[7].quantity==1 and M.auctions[7].cost==1400)
assert(M.QuantityQuote(264073,2,1000).cost==2800)
assert(M.QuantityQuote(264073,2,1000).excess==0)
assert(M.NormalizeAuctionResult({quantity=15,unitPrice=1400},true).price==1400)
assert(not M.NormalizeAuctionResult({quantity=0,buyoutAmount=5},false))
assert(not M.NormalizeAuctionResult({quantity=1},false))
-- Persisted historical corruption is quarantined, not rewritten or reused.
local old={key=key,name='Test writ',quantity=15,cost=1400,time=900,source='Confirmed AH purchase',sales={},lotID=1,craftUsed=1}
local output={key={itemID=2},name='Craft',quantity=1,cost=100,time=950,source='Crafted: Craft',sales={},lotID=2}
local db={characters={test={ledger={old,output},seen={},craftBatches={{outputLotID=2,allocations={{lotID=1}}}}}},markets={test={items={['264073:0:0:0']={key=key,price=93,time=900,history={{day=1,price=93}}}},watch={}}}}
M.Init(db,'test','test',1000)
assert(old.reviewRequired and output.reviewRequired and old.quantity==15)
assert(M.TradeResults().reviewCount==2 and M.TradeResults().stockCost==0)
assert(M.market.items['264073:0:0:0'].needsPriceRefresh)
assert(#M.market.items['264073:0:0:0'].legacyHistory==1)
assert(not M.CorrectPurchase(old,1,1400,1000))
old.craftUsed=nil;assert(M.CorrectPurchase(old,1,1400,1000))
assert(old.quantity==1 and old.corrections[1].quantity==15)
M.Init(db,'test','test',1000);assert(not old.reviewRequired)
-- Complete-depth candidate pays all cheaper levels; threshold is total gold.
M.Init({},'test','test',1000);local p={minProfit=50000,minROI=20,budget=250000,reserve=500000,maxUnits=100}
M.Detail({itemID=3},{{price=10000,quantity=10},{price=15000,quantity=10},{price=25000,quantity=100}},true,1000,'Potion')
local rows=M.SpreadCandidates(1000,p)
assert(#rows==1 and rows[1].quantity==20 and rows[1].cost==250000 and rows[1].profit==225000 and rows[1].stress==177500)
p.budget=100000;assert(#M.SpreadCandidates(1000,p)==0) -- only 42500 profit on first layer
p.minProfit=30000;rows=M.SpreadCandidates(1000,p);assert(#rows==1 and rows[1].quantity==10)
assert(#M.SpreadCandidates(1301,p)==0 and #M.SpreadCandidates(999,p)==0)
M.current['3:0:0:0'].full=false;assert(#M.SpreadCandidates(1000,p)==0)
M.current['3:0:0:0'].full=true
GetMoney=function() return 500000 end;assert(#M.SpreadCandidates(1000,p)==0)
GetMoney=function() return 1000000 end
M.settings.deposit=5000;assert(#M.SpreadCandidates(1000,p)==0);M.settings.deposit=0
assert(not M.SetSpreadSettings({}))
-- Historical asks cap extravagant reset targets.
M.HistoryReference=function() return 11000,3 end
assert(#M.SpreadCandidates(1000,p)==0)
-- Actual realized profit: returned deposit is not income; partial inventory
-- retains basis, manual sales and invoices stay distinguishable.
M.Init({},'test','test',1000)
local lot=M.Purchase({itemID=4},10,10000,900,'test');lot.name='Potion'
local inv=M.InvoiceCandidate({kind='seller',name='Potion',buyer='B',quantity=2,gross=10000,fee=500,deposit=200,money=9700})
assert(inv.net==9500 and M.ApplyInvoice(inv));assert(not M.ApplyInvoice(inv))
assert(M.Sale(lot,1,3000,1000));assert(M.RecordTradeExpense(100,'expired'))
local t=M.TradeResults();assert(t.invoiceProfit==7500 and t.manualProfit==2000 and t.profit==9400 and t.stockCost==7000)
assert(t.items[1].sold==3 and t.items[1].profit==9500 and t.items[1].stock==7)
local bad=M.Purchase({itemID=4},2,1000,900,'test');bad.name='Potion';bad.reviewRequired='test'
inv.signature='another';assert(not M.ApplyInvoice(inv))
-- Cost transfer does not realize income, then only sold output realizes cost.
M.Init({},'test','test',1000)
M.Purchase({itemID=5},4,4000,900,'test')
local recipe={id=5,itemID=6,name='Craft',learned=true,count=1,mats={{id=5,count=2}}}
local batch=M.RecordCraftBatch(recipe,2,2,1000);assert(batch)
assert(M.TradeResults().stockCost==4000 and M.TradeResults().profit==0)
local crafted=M.account.ledger[1];assert(M.Sale(crafted,1,3500,1001,'invoice'))
assert(M.TradeResults().profit==1500 and M.TradeResults().stockCost==2000)
""")
print('PASS: grouped unit prices/purchases, legacy quarantine/correction, full-depth spread budgets/stress, invoice/manual profit and craft basis')
