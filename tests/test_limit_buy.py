from pathlib import Path
from lupa.lua51 import LuaRuntime
l=LuaRuntime()
l.execute('GuildMarketTools={}')
l.execute(Path('GuildMarketTools/LimitBuyer.lua').read_text(encoding='utf-8-sig'))
l.execute('''
function setup(kind)
 clock=0;money=10000;opened=true;combat=false;busy=false;full=true;throttle=true;calls={};timers={}
 key={itemID=123,itemLevel=10};rows={{auctionID=7,itemKey=key,buyoutAmount=90,quantity=50}}
 GuildMarketTools.PrepareAHAction=function()return not busy end
 api={GetItemKeyInfo=function()return {isCommodity=kind=='commodity'} end,SendSearchQuery=function()calls.search=(calls.search or 0)+1 end,
 IsThrottledMessageSystemReady=function()return throttle end,
 HasFullItemSearchResults=function()return full end,HasFullCommoditySearchResults=function()return full end,
 GetNumItemSearchResults=function()return #rows end,GetItemSearchResultInfo=function(_,i)return rows[i] end,
 GetNumCommoditySearchResults=function()return 1 end,GetCommoditySearchResultInfo=function()return {unitPrice=90,quantity=50} end,
 StartCommoditiesPurchase=function(id,n)calls.start=n end,CancelCommoditiesPurchase=function()calls.cancel=true end,
 ConfirmCommoditiesPurchase=function(id,n)calls.confirm=n end,PlaceBid=function(id,cost)calls.buy=(calls.buy or 0)+1;calls.id=id;calls.cost=cost end}
 b=GuildMarketTools.CreateLimitBuyer(api,{kind=GuildMarketTools.AuctionItemKind,open=function()return opened end,
 combat=function()return combat end,now=function()return clock end,money=function()return money end,
 after=function(_,f)timers[#timers+1]=f end})
end
function search(kind) b:Refresh(key,100,3);b:Results(kind=='commodity' and 123 or key) end
assert(GuildMarketTools.AuctionItemKind({isCommodity=true})=='commodity')
assert(GuildMarketTools.AuctionItemKind({isCommodity=false})=='item')
assert(GuildMarketTools.AuctionItemKind({})==nil and GuildMarketTools.AuctionItemKind(nil)==nil)
setup();api.GetItemKeyInfo=function()return {} end;search();assert(not calls.search)
setup();search();assert(b.state=='ready' and b.quote.count==1 and not calls.buy)
b:Click();b:Click();assert(calls.buy==1 and calls.cost==90)
b:Event('AUCTION_HOUSE_PURCHASE_COMPLETED',8);assert(b.pending)
b:Event('AUCTION_HOUSE_PURCHASE_COMPLETED',7);assert(not b.pending and b.quantity==2)
setup();search();rows[1].buyoutAmount=95;b:Click();assert(not calls.buy)
setup();search();rows={};b:Click();assert(not calls.buy)
setup();search();rows[1].auctionID=8;b:Click();assert(not calls.buy)
setup();rows[1].containsOwnerItem=true;search();assert(b.state=='idle')
setup();rows[1].containsAccountItem=true;search();assert(b.state=='idle')
setup();rows[1].buyoutAmount=101;search();assert(b.state=='idle')
setup();search();clock=8;b:Click();assert(not calls.buy)
setup();search();money=89;b:Click();assert(not calls.buy)
setup();search();combat=true;b:Click();assert(not calls.buy)
setup();busy=true;search();assert(not calls.search)
setup();throttle=false;search();assert(not calls.search)
setup();search();full=false;b:Click();assert(not calls.buy)
setup();full=false;search();assert(b.state=='searching');timers[1]();assert(b.state=='idle')
setup();search();b:Cancel();b:Click();assert(not calls.buy)
setup();search();api.PlaceBid=function()error('uncertain')end;b:Click();b:Refresh(key,100,3);assert(b.pending and b.state=='pending')
setup('commodity');search('commodity');assert(b.state=='offer' and not calls.start and not calls.confirm)
b:Click();assert(calls.start==3 and b.state=='pricing' and not calls.confirm)
b:Event('COMMODITY_PRICE_UPDATED',90,270);assert(b.state=='confirm' and not calls.confirm)
b:Click();b:Click();assert(calls.confirm==3 and b.pending)
b:Event('COMMODITY_PURCHASE_SUCCEEDED');assert(not b.pending and b.quantity==0)
setup('commodity');search('commodity');b:Click();b:Event('COMMODITY_PRICE_UPDATED',101,303);b:Click();assert(not calls.confirm and calls.cancel)
setup('commodity');search('commodity');b:Click();b:Event('COMMODITY_PRICE_UPDATED',95,285);assert(b.state=='idle')
setup('commodity');search('commodity');b:Click();b:Event('COMMODITY_PRICE_UPDATED',90,270);b:Event('COMMODITY_PRICE_UPDATED',100,300);b:Click();assert(not calls.confirm)
setup('commodity');search('commodity');b:Click();b:ExternalAction();b:Event('COMMODITY_PRICE_UPDATED',90,270);b:Click();assert(not calls.confirm and not calls.cancel)
setup('commodity');search('commodity');b:Click();b:Event('COMMODITY_PRICE_UPDATED',90,270);b:Click();b:ExternalAction();b:Event('COMMODITY_PURCHASE_SUCCEEDED');assert(b.pending)
setup('commodity');b:Refresh(key,100,100);b:Results(123);assert(b.state=='idle')
setup();b:Refresh(key,0,3);assert(not calls.search)
setup();b:Refresh(key,100,0);assert(not calls.search)
setup();search();b:Event('AUCTION_HOUSE_CLOSED');b:Click();assert(not calls.buy)
-- Cheapest tiers first, all-mode partial fills, per-unit ceiling and cumulative budget.
setup('commodity')
local tiers={{unitPrice=100,quantity=10},{unitPrice=80,quantity=2},{unitPrice=101,quantity=100}}
api.GetNumCommoditySearchResults=function()return #tiers end
api.GetCommoditySearchResultInfo=function(_,i)return tiers[i] end
b:Refresh(key,100,1,450,true);b:Results(123)
assert(b.state=='offer' and b.quote.count==4 and b.quote.cost==360 and not calls.start)
b:Click();b:Event('COMMODITY_PRICE_UPDATED',100,360);b:Click()
assert(calls.confirm==4 and b.spending.spent==360 and b.spending.pending)
b:ResetSpending();assert(b.spending.spent==360)
b:Event('COMMODITY_PURCHASE_SUCCEEDED');assert(not b.spending.pending)
b:Refresh(key,100,1,450,true);b:Results(123);assert(b.quote.count==1 and b.quote.cost==80)
setup();b:Refresh(key,100,3,180,true);b:Results(key);b:Click()
b:Event('AUCTION_HOUSE_PURCHASE_COMPLETED',7)
b:Refresh(key,100,3,180,true);b:Results(key);b:Click()
b:Event('AUCTION_HOUSE_PURCHASE_COMPLETED',7)
b:Refresh(key,100,3,180,true);b:Results(key);assert(not b.quote and b.spending.spent==180)
b:ResetSpending();assert(b.spending.spent==0)
setup();b.spending.spent=90;b.spending.pending={cost=90}
b:Refresh(key,100,3,500,true);assert(not calls.search and b.state=='pending')
b:ResetSpending();assert(b.spending.spent==90)
b:AcknowledgeOutcome();assert(not b.spending.pending and b.spending.spent==90)
b:Refresh(key,100,3,500,true);assert(calls.search==1)
setup('commodity');money=179;b:Refresh(key,100,1,500,true);b:Results(123)
assert(b.quote.count==1 and b.quote.cost==90)
''')
print('PASS: limit buying: manual submission, exact IDs/prices, limits, supply, budget, expiry, scan contention, commodity confirmation, external quote interference and uncertain outcomes')
