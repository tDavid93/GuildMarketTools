from pathlib import Path
from lupa.lua51 import LuaRuntime
l=LuaRuntime();root=Path('GuildMarketTools')
l.execute("""
frames={};hooks={};clock=1000;SlashCmdList={};UISpecialFrames={}
time=function() return clock end; GetRealmName=function() return 'test' end
UnitFactionGroup=function() return 'Horde' end;UnitName=function() return 'Test' end
CreateFrame=function() local f={RegisterEvent=function() end,SetScript=function(self,k,v) self[k]=v end};frames[#frames+1]=f;return f end
C_Timer={After=function(_,f) f() end};C_Item={GetItemInfo=function() return 'Writ','item:1' end}
hooksecurefunc=function(_,name,fn) hooks[name]=fn end
key={itemID=1};result={itemKey=key,auctionID=7,quantity=35,buyoutAmount=1374}
C_AuctionHouse={PlaceBid=function() end,GetNumItemSearchResults=function() return 1 end,
 GetItemSearchResultInfo=function() return result end,HasFullItemSearchResults=function() return true end}
function fire(event,a,b) for _,f in ipairs(frames) do if f.OnEvent then f:OnEvent(event,a,b) end end end
""")
for n in ['MarketCore.lua','Market.lua']:
 l.execute((root/n).read_text(encoding='utf-8-sig'))
# The AUCTION_HOUSE_SHOW launcher requires the real UI. The test drives the
# same event handler with a minimal button helper instead of bypassing purchase.
l.execute("""
-- Provide only native frame methods touched by the launcher.
local old=CreateFrame
CreateFrame=function(...) local f=old(...);setmetatable(f,{__index=function(_,k) if k=='GetParent' then return function() return {GetFrameLevel=function() return 1 end} end else return function() end end end});return f end
GuildMarketTools.UI={Button=function(b) return b end};UIParent={}
fire('PLAYER_LOGIN');fire('AUCTION_HOUSE_SHOW');fire('ITEM_SEARCH_RESULTS_UPDATED',key)
local M=GuildMarketTools;assert(M.market.items['1:0:0:0'].price==1374)
hooks.PlaceBid(7,1374);fire('AUCTION_HOUSE_PURCHASE_COMPLETED',7)
assert(#M.account.ledger==1 and M.account.ledger[1].quantity==1 and M.account.ledger[1].cost==1374)
fire('AUCTION_HOUSE_PURCHASE_COMPLETED',7);assert(#M.account.ledger==1)
hooks.PlaceBid(7,1375);fire('AUCTION_HOUSE_PURCHASE_COMPLETED',7);assert(#M.account.ledger==1)
clock=1400;hooks.PlaceBid(7,1374);fire('AUCTION_HOUSE_PURCHASE_COMPLETED',7);assert(#M.account.ledger==1)
""")
print('PASS: passive grouped search -> PlaceBid -> confirmed single-item receipt, duplicate/changed/stale rejection')
