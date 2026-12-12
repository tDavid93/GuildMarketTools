from pathlib import Path
from lupa.lua51 import LuaRuntime
l=LuaRuntime();root=Path('GuildMarketTools')
l.execute('''
SlashCmdList={};time=function() return 1000 end
events={};CreateFrame=function() local f={RegisterEvent=function()end,SetScript=function(self,k,v) self[k]=v end};events[#events+1]=f;return f end
''')
for n in ['MarketCore.lua','CraftCosts.lua','TradeReceipts.lua','Stock.lua']:
 l.execute((root/n).read_text(encoding='utf-8-sig'))
l.execute('''
local M=GuildMarketTools;M.Init({},'test','test',1000)
local lot=M.Purchase({itemID=20},10,100000,1000,'test');lot.name='Potion'
assert(M.StockQuote(lot).breakEven==10527)
assert(M.AddLotDeposit(lot,5000))
assert(M.StockQuote(lot).breakEven==11053)
assert(M.Sale(lot,4,44000,1001))
assert(M.StockQuote(lot).quantity==6 and M.StockQuote(lot).lost==3000)
assert(M.StockQuote(lot).breakEven==11053)
assert(not M.UndoTradeExpense()) -- already allocated to sales
assert(M.AddLotDeposit(lot,6000));assert(M.StockQuote(lot).breakEven==12106)
assert(M.UndoTradeExpense());assert(M.StockQuote(lot).lost==3000)
assert(not M.AddLotDeposit(nil,50));assert(not M.AddLotDeposit(lot,0/0))
M.settings.fee=100;assert(not M.StockQuote(lot));M.settings.fee=5
local recipe={id=100,itemID=30,name='Craft',count=1,learned=true,mats={{id=10,count=2}}}
M.Purchase({itemID=10},8,8000,1000,'test')
local o=M.CaptureCraft(recipe,{[10]=8,[30]=0});o.crafts=2
local b=M.FinishObservedCraft(o,{[10]=4,[30]=2});assert(b and b.cost==4000)
local other=M.CaptureCraft(recipe,{[10]=4,[30]=2});other.crafts=1
assert(not M.FinishObservedCraft(other,{[10]=2,[30]=4})) -- ambiguous output
assert(not M.FinishObservedCraft(other,{[10]=4,[30]=3})) -- mats not consumed
local missing=M.CaptureCraft({id=101,itemID=31,name='Unknown',count=1,learned=true,mats={{id=999,count=1}}},{[999]=1,[31]=0});missing.crafts=1
assert(not M.FinishObservedCraft(missing,{[999]=0,[31]=1}))
assert(#M.account.craftBatches==1)
-- Reload-safe expense association uses a lot ID, not a Lua table reference.
assert(M.AddLotDeposit(lot,100));local e=M.account.tradeExpenses[#M.account.tradeExpenses]
assert(e.stockLotID==lot.lotID and e.stockLot==nil)
assert(M.UndoTradeExpense())
''')
print('PASS: stock break-even, per-lot lost deposits, partial sales, undo guards, confirmed craft and uncertain-craft rejection')

l.execute("""
local M=GuildMarketTools
local recipe={id=200,itemID=50,name='Auto potion',count=1,learned=true,mats={{id=40,count=2}}}
M.account.tradePlan={entries={{recipe=recipe,crafts=1}}}
M.TradePlan=function() return M.account.tradePlan end
M.Purchase({itemID=40},2,1000,1000,'receipt')
local bag={[40]=2,[50]=0};C_Item={GetItemCount=function(id) return bag[id] or 0 end}
local timers={};C_Timer={After=function(_,fn) timers[#timers+1]=fn end}
local event=events[#events]
event:OnEvent('UNIT_SPELLCAST_SENT','player','target','cast-1',200)
bag[40]=0;bag[50]=1
event:OnEvent('UNIT_SPELLCAST_SUCCEEDED','player','cast-1',200)
event:OnEvent('UNIT_SPELLCAST_SUCCEEDED','player','cast-1',200)
for _,fn in ipairs(timers) do fn() end
assert(#M.account.craftBatches==2 and #M.account.tradePlan.entries==0)
assert(M.account.craftBatches[1].evidence=='observed-cast-and-bags')
local calls=0;M.ReadTradeInvoices=function() calls=calls+1 end;M.mailOpen=true;timers={}
event:OnEvent('MAIL_SHOW');event:OnEvent('MAIL_INBOX_UPDATE')
assert(#timers==1);timers[1]();assert(calls==1)
""")
print('PASS: observed craft event flow, duplicate success guard, plan reduction and mailbox debounce')

l.execute("""
local M=GuildMarketTools;local batch=M.account.craftBatches[1];local output
for _,lot in ipairs(M.account.ledger) do if lot.lotID==batch.outputLotID then output=lot end end
assert(output and M.AddLotDeposit(output,50));assert(not M.UndoCraftBatch(batch))
assert(M.UndoTradeExpense());assert(M.UndoCraftBatch(batch))
""")
print('PASS: craft undo cannot orphan assigned deposit costs')
