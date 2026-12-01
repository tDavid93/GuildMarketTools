from pathlib import Path
from lupa.lua51 import LuaRuntime

l = LuaRuntime()
l.execute('''
GuildMarketTools={};SlashCmdList={};frames={};timers={};reads=0;requests=0
GetTime=function() return 100 end;UnitName=function() return 'Test' end
CreateFrame=function()
 local f={RegisterEvent=function() end,SetScript=function(self,k,v) self[k]=v end}
 frames[#frames+1]=f;return f
end
C_Timer={After=function(_,f) timers[#timers+1]=f end}
C_AuctionHouse={GetNumReplicateItems=function() return 1000 end,
 GetReplicateItemInfo=function(i) reads=reads+1;return 'Item',nil,1,nil,nil,nil,nil,nil,nil,1 end,
 GetReplicateItemLink=function(i) return 'item:1' end}
C_Item={GetItemInfo=function() return 'Item' end}
function upvalue(f,name)
 for i=1,100 do local k,v=debug.getupvalue(f,i);if not k then break end;if k==name then return v end end
 error('Missing upvalue '..name)
end
function drain()
 local n=0
 while #timers>0 do n=n+1;assert(n<100);table.remove(timers,1)() end
end
''')
l.execute(Path('GuildMarketTools/VendorDeals.lua').read_text(encoding='utf-8-sig'))
l.execute('''
local event=frames[#frames].OnEvent
event(nil,'AUCTION_HOUSE_SHOW')
for i=1,500 do event(nil,'REPLICATE_ITEM_LIST_UPDATE') end
assert(reads==0 and #timers==0,'Hidden Vendor must not process a full-scan event storm')
local useCache=upvalue(GuildMarketTools.ShowVendor,'useCache')
useCache();assert(reads==100 and #timers==1)
for i=1,500 do event(nil,'REPLICATE_ITEM_LIST_UPDATE') end
drain();assert(reads==1000,'Events must not restart an explicitly requested cache read')
useCache();assert(reads==1100)
event(nil,'AUCTION_HOUSE_CLOSED');drain();assert(reads==1100,'Closing AH cancels pending batches')
''')
print('PASS: 500 full-scan events cause zero hidden reads/timers; explicit cache read finishes once; closing AH cancels work')
