from pathlib import Path
from lupa.lua51 import LuaRuntime
l=LuaRuntime();root=Path('GuildMarketTools')
l.execute('''
frames={};CreateFrame=function() local f={RegisterEvent=function() end,SetScript=function(s,k,v) s[k]=v end};frames[#frames+1]=f;return f end
function hooksecurefunc(t,k,f) local old=t[k];t[k]=function(...) old(...);f(...) end end
t=1000;GetTime=function() return t end;time=GetTime
C_AuctionHouse={ReplicateItems=function() end}
''')
for name in ['MarketCore.lua','SearchGuard.lua','ProfessionRefresh.lua']:
 l.execute((root/name).read_text(encoding='utf-8-sig'))
l.execute('''
local M=GuildMarketTools;M.Init({},'test','test',1000)
local tasks,requests={},{}
local api={SendSearchQuery=function(key) requests[#requests+1]=key.itemID end,
 HasFullItemSearchResults=function() return true end,GetNumItemSearchResults=function() return 0 end,GetItemSearchResultInfo=function() end}
local env={open=function() return true end,combat=function() return false end,now=time,
 after=function(delay,f) tasks[#tasks+1]={at=t+delay,fn=f} end,busy=function() return M.FullScanBusy() end}
local function step(dt)
 local target=t+dt;local count=0
 while true do local pick
  for i,v in ipairs(tasks) do if v.at<=target and (not pick or v.at<tasks[pick].at) then pick=i end end
  if not pick then break end
  local v=table.remove(tasks,pick);t=v.at;v.fn();count=count+1;assert(count<1000)
 end;t=target
end
local q=M.CreateProfessionRefresh(api,env);M.PriceQueue=q
M.CancelRecipeRefresh=function() q:Cancel() end
C_AuctionHouse.ReplicateItems();assert(M.FullScanBusy());assert(not M.PrepareAHAction())
assert(q:Enqueue({{key={itemID=1},name='One'}}));step(1);assert(#requests==0)
assert(q:Enqueue({{key={itemID=1},name='One'},{key={itemID=2},name='Two'}}))
frames[1].OnEvent(nil,'REPLICATE_ITEM_LIST_UPDATE');step(5.5);assert(#requests==1 and requests[1]==1)
q:Event('ITEM_SEARCH_RESULTS_UPDATED',{itemID=1});step(.4);assert(#requests==2 and requests[2]==2)
q:Event('ITEM_SEARCH_RESULTS_UPDATED',{itemID=2});step(.4);assert(not q.active)
assert(M.PrepareAHAction())
assert(q:Enqueue({{key={itemID=3},name='Three'}}));q:ExternalQuery();step(30);assert(not q.active and #requests==3)
C_AuctionHouse.ReplicateItems();assert(q:Enqueue({{key={itemID=4},name='Four'}}));step(181);assert(not q.active)
frames[1].OnEvent(nil,'AUCTION_HOUSE_CLOSED');assert(not M.FullScanBusy())
''')
print('PASS: shared deduplicated queue, full-scan wait/settle, interactive guard, external cancellation, timeout, AH-close reset')
