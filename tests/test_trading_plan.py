from pathlib import Path
from lupa.lua51 import LuaRuntime
l=LuaRuntime();root=Path('GuildMarketTools')
l.execute('''
time=function() return 1000 end; stock={};GetItemCount=function(id) return stock[id] or 0 end
GetMoney=function() return 1000000 end
CreateFrame=function() return {RegisterEvent=function() end,SetScript=function() end} end
''')
for name in ['MarketCore.lua','TradingPlan.lua','TradeReceipts.lua','CraftCosts.lua']:
 l.execute((root/name).read_text(encoding='utf-8-sig'))
l.execute('''
local M=GuildMarketTools;M.Init({},'test','test',1000)
M.settings.minProfit=1
local function depth(id,rows,full,at) M.Detail({itemID=id},rows,full~=false,at or 1000,'Item '..id) end
depth(1,{{price=10,quantity=2},{price=18,quantity=18}})
local q=M.QuantityQuote(1,20,1000);assert(q.complete and q.cost==344)
q=M.QuantityQuote(1,20,1000,10);assert(not q.complete and q.shortage==18)
q=M.QuantityQuote(1,21,1000);assert(not q.complete and q.shortage==1)
q=M.QuantityQuote(1,1,1400);assert(not q.complete)
depth(2,{{price=10,quantity=10,auctionID=11}})
q=M.QuantityQuote(2,1,1000);assert(q.complete and q.cost==100 and q.excess==9)
depth(3,{{price=10,quantity=100}},false);assert(not M.QuantityQuote(3,1,1000).complete)
M.VendorMaterial=function(id) if id==4 then return {price=5} end end
assert(M.QuantityQuote(4,3,1000).cost==15)
assert(not M.QuantityQuote(4,3,1000,2).complete)
local bolt={id=10,itemID=10,count=1,name='Bolt',learned=true,mats={{id=1,count=2}}}
local robe={id=11,itemID=11,count=1,name='Robe',learned=true,mats={{id=10,count=2},{id=4,count=1}}}
M.account.professions={[1]={recipes={bolt,robe}}}
depth(10,{{price=100,quantity=100}});depth(11,{{price=1000,quantity=100}})
local route=M.ResolveTradeItem(10,2,1000);assert(route.method=='craft' and route.needs[1]==4 and route.cost==56)
route=M.ResolveTradeItem(10,2,1000,{routes={[10]='buy'}});assert(route.method=='buy' and route.cost==200)
assert(M.AddTradeRecipe(robe,1));assert(M.AddTradeRecipe(robe,1));assert(#M.TradePlan().entries==1)
assert(not M.SetTradeCrafts(11,0));assert(not M.SetTradeCrafts(11,1.5));assert(not M.SetTradeCrafts(11,100001))
assert(not M.SetTradeCrafts(99,1));assert(not M.RemoveTradeRecipe(99))
assert(M.SetTradeCrafts(11,5));assert(M.TradePlan().entries[1].crafts==5)
assert(M.RemoveTradeRecipe(11));assert(#M.TradePlan().entries==0)
assert(M.AddTradeRecipe(robe,2))
local p=M.TradePlan();p.includeSetup=false
local e=M.EvaluateTradePlan(p,1000);assert(e.complete and e.needs[1]==8 and e.needs[4]==2 and e.cost==138 and e.profit==1762)
stock[1]=2;e=M.EvaluateTradePlan(p,1000);assert(e.cash==102 and e.cost==138)
assert(e.materials[1].basis==nil) -- unrecorded owned materials are not free
M.Purchase({itemID=1},2,16,900,'test');e=M.EvaluateTradePlan(p,1000);assert(e.materials[1].basis==16)
stock[10]=4;e=M.EvaluateTradePlan(p,1000);assert(e.needs[10]==4 and not e.needs[1])
stock[10]=nil;stock[1]=nil
local cycle={id=20,itemID=20,count=1,name='Cycle',learned=true,mats={{id=20,count=1}}}
M.account.professions[1].recipes[#M.account.professions[1].recipes+1]=cycle
assert(not M.ResolveTradeItem(20,1,1000).cost)
M.AHledgerPrice=function() return {soldPerDay=100,stale=false} end
assert(M.RecommendTrade(robe,1000).crafts==0) -- owned auctions not yet observed
M.ownedTradeAuctions={time=1000,items={[11]=9}}
assert(M.RecommendTrade(robe,1000).crafts==1)
M.ownedTradeAuctions.items[11]=10;assert(M.RecommendTrade(robe,1000).crafts==0)
M.RequirementsUnknown=function() return 'Unknown station' end
assert(not M.EvaluateTradePlan(p,1000).complete);M.RequirementsUnknown=nil
M.account.ledger={}
M.Purchase({itemID=10},4,80,900,'test');M.Purchase({itemID=4},2,10,900,'test')
local batch=M.RecordCraftBatch(robe,1,1,1000)
assert(batch and p.entries[1].crafts==1)
assert(M.UndoCraftBatch(batch) and p.entries[1].crafts==2)
M.account.ledger={};local lot=M.Purchase({itemID=11},4,400,900,'test');lot.name='Robe'
local v=M.InvoiceCandidate({kind='seller',name='Robe',buyer='Buyer',quantity=2,gross=1000,fee=50,deposit=20,money=970})
assert(v.net==950);assert(M.ApplyInvoice(v));assert(not M.ApplyInvoice(v))
assert(M.Balance(lot)==2);assert(M.TradeResults().profit==750)
assert(M.RecordTradeExpense(50,'expired'));assert(M.TradeResults().profit==700)
assert(not M.InvoiceCandidate({kind='seller_temp_invoice',name='Robe',quantity=2,gross=1000,fee=50,deposit=20,money=970}))
assert(not M.InvoiceCandidate({kind='seller',name='Robe',quantity=2,gross=10,fee=50,deposit=100,money=60}))
assert(not M.ApplyInvoice({quantity=1,net=-1,signature='bad'}))
local other=M.Purchase({itemID=11,itemSuffix=1},1,100,900,'test');other.name='Robe'
v.signature='variant';assert(not M.ApplyInvoice(v))
''')
print('PASS: quantity depth, whole stacks, caps, freshness, vendor, recursion/cycles, shared demand, inventory basis, restock, invoices, dedupe, variants, fees')
