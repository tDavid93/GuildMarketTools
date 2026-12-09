-- One click authorizes exactly one quoted purchase; no unattended repeat orders.
local M=GuildMarketTools
-- GetItemKeyInfo returns a boolean, unlike GetItemCommodityStatus(location).
function M.AuctionItemKind(info)
    if info and info.isCommodity==true then return "commodity" end
    if info and info.isCommodity==false then return "item" end
end
function M.CreateLimitBuyer(api,e)
    local spending=e.spending or {spent=0}
    local B={state="idle",message="Choose an item, unit-price ceiling and quantity.",spending=spending}
    local serial=0
    local function int(n) return type(n)=="number" and n==n and n>0 and n<1e10 and n%1==0 end
    local function same(a,b) return a and b and a.itemID==b.itemID and (a.itemLevel or 0)==(b.itemLevel or 0) and (a.itemSuffix or 0)==(b.itemSuffix or 0) and (a.battlePetSpeciesID or 0)==(b.battlePetSpeciesID or 0) end
    local function set(s,msg) B.state=s;B.message=msg;if e.changed then e.changed() end end
    local function allowed() return e.open() and not e.combat() and (not M.PrepareAHAction or M.PrepareAHAction()) end
    local function available() return math.max(0,math.min(e.money(),(B.limit or 0)-(spending.spent or 0))) end
    local function budget(cost) return int(cost) and cost<=available() end
    local function commodityAmount(target)
        local left,total,prices=target,0,{}
        for i=1,api.GetNumCommoditySearchResults(B.key.itemID) do
            local r=api.GetCommoditySearchResultInfo(B.key.itemID,i)
            if r and int(r.unitPrice) and int(r.quantity) and r.unitPrice<=B.cap then prices[#prices+1]=r end
        end
        table.sort(prices,function(a,b)return a.unitPrice<b.unitPrice end)
        for _,r in ipairs(prices) do
            local n=math.min(left,r.quantity,math.floor(math.max(0,available()-total)/r.unitPrice));total=total+n*r.unitPrice;left=left-n
            if left==0 then break end
        end
        return target-left,total
    end
    function B:ResetSpending()
        if self.pending or spending.pending then return end
        self:Cancel();spending.spent=0;if e.changed then e.changed() end
    end
    function B:AcknowledgeOutcome()
        -- Explicit user reconciliation only; keep the reserved cost in the budget.
        self.pending=nil;spending.pending=nil;self.uncertain=nil
        self:Cancel("Outcome checked manually. Reserved cost retained; Refresh to continue.")
    end
    local function call(fn,...)
        local previous=B.ownCall;B.ownCall=true;local ok=pcall(fn,...);B.ownCall=previous;return ok
    end
    function B:Cancel(msg)
        serial=serial+1;self.quote=nil;self.intent=nil;self.waitingPage=nil
        if self.state=="pricing" or self.state=="confirm" then call(api.CancelCommoditiesPurchase) end
        if self.pending then set("pending","Purchase outcome pending. No repeat purchase permitted.")
        else set("idle",msg or "Quote cleared. Refresh to continue.") end
    end
    function B:ExternalAction()
        -- The new server quote belongs to the other UI: never cancel it here.
        serial=serial+1;self.quote=nil;self.intent=nil;self.waitingPage=nil
        if self.pending then self.uncertain=true;set("pending","Another purchase/action intervened. Outcome uncertain; retry blocked.")
        else set("idle","Another AH action changed the quote. Refresh again.") end
    end
    local function later(state)
        local token=serial
        e.after(state=="pricing" and 8 or 30,function() if serial==token and B.state==state then B:Cancel(state=="searching" and "Search timed out before all results arrived. Refresh again." or "Quote timed out. Refresh again.") end end)
    end
    function B:Refresh(key,cap,quantity,limit,all,buyNow)
        if self.pending or spending.pending then set("pending","Unconfirmed purchase retained. Check mail/gold; no automatic retry.");return end
        self:Cancel()
        limit=limit or (int(cap) and int(quantity) and cap*quantity)
        if not key or not int(key.itemID) or not int(cap) or not int(quantity) or quantity>10000 or not int(limit) or (key.battlePetSpeciesID or 0)>0 then set("idle","Enter a valid item, price, budget and quantity (1-10000). Pets are unsupported.");return end
        if not allowed() then set("idle","Open the AH, leave combat and finish other scans first.");return end
        if not api.SendSearchQuery or not api.GetItemKeyInfo then set("idle","Search API unavailable.");return end
        if api.IsThrottledMessageSystemReady and not api.IsThrottledMessageSystemReady() then set("idle","AH busy. Try Refresh again shortly.");return end
        local info=api.GetItemKeyInfo(key)
        if not info or not e.kind(info) then set("idle","Item type not loaded. Search it in the native AH, then retry.");return end
        self.key={itemID=key.itemID,itemLevel=key.itemLevel,itemSuffix=key.itemSuffix,battlePetSpeciesID=key.battlePetSpeciesID}
        self.cap=cap;self.quantity=quantity;self.kind=e.kind(info);self.limit=limit;self.all=all==true
        if self.kind=="commodity" and (not api.StartCommoditiesPurchase or not api.ConfirmCommoditiesPurchase or not api.CancelCommoditiesPurchase) then set("idle","Commodity buying API unavailable.");return end
        if buyNow and self.kind=="commodity" then
            -- Request the fresh server price inside THIS hardware click, not a
            -- later search event. All mode starts with a batch affordable at cap.
            if available()<1 then self:Cancel("No remaining budget / gold. Nothing purchased.");return end
            if self.all then
                self.quantity=math.max(1,math.min(10000,math.floor(available()/self.cap)))
                if api.HasFullCommoditySearchResults and api.HasFullCommoditySearchResults(self.key.itemID) then
                    local loaded=commodityAmount(10000)
                    if loaded>0 then self.quantity=loaded end
                end
            end
            self.quote={cost=math.min(available(),self.cap*self.quantity),count=self.quantity,at=e.now()}
            set("offer","Checking live server price for this one limit order...")
            self:Click();return
        end
        if buyNow and self.kind=="item" and api.HasFullItemSearchResults and api.HasFullItemSearchResults(self.key) then
            set("searching","Checking loaded exact auction IDs...");self:Results(self.key)
            if self.state=="ready" then self:Click();return end
        end
        self.pages=0;set("searching","Searching fresh offers...")
        if not call(api.SendSearchQuery,self.key,{},true) then self:Cancel("Search rejected. Nothing purchased.");return end
        later("searching")
    end
    function B:MoreResults()
        if self.state~="searching" or not allowed() then return end
        if api.IsThrottledMessageSystemReady and not api.IsThrottledMessageSystemReady() then
            self.waitingPage=true;set("searching","Loading remaining offers: waiting for AH throttle...");return
        end
        self.waitingPage=nil
        local fn=api[self.kind=="commodity" and "RequestMoreCommoditySearchResults" or "RequestMoreItemSearchResults"]
        if not fn then self:Cancel("Results incomplete and pagination API unavailable. Use the native AH.");return end
        self.pages=self.pages+1
        if self.pages>50 then self:Cancel("Too many result pages. Narrow the search and refresh.");return end
        set("searching","Loading remaining offers (page "..(self.pages+1)..")...")
        if not call(fn,self.kind=="commodity" and self.key.itemID or self.key) then self:Cancel("Could not load remaining offers. Refresh again.") end
    end
    local function offer(i)
        local r=api.GetItemSearchResultInfo(B.key,i)
        if r and same(r.itemKey,B.key) and int(r.auctionID) and int(r.buyoutAmount) and not r.containsOwnerItem and not r.containsAccountItem and r.buyoutAmount<=B.cap and budget(r.buyoutAmount) then
            -- Forever item-result quantity is grouped supply; PlaceBid buys ONE.
            return {id=r.auctionID,cost=r.buyoutAmount,count=1,at=e.now()}
        end
    end
    function B:Results(arg)
        if self.state~="searching" or not allowed() then return end
        if self.kind=="commodity" then
            if arg~=self.key.itemID or not api.HasFullCommoditySearchResults then return end
            if not api.HasFullCommoditySearchResults(arg) then self:MoreResults();return end
            local count,total=commodityAmount(self.all and 10000 or self.quantity)
            if (not self.all and count<self.quantity) or not budget(total) then self:Cancel("Not enough affordable supply below your ceiling / remaining budget.");return end
            self.quantity=count
            self.quote={cost=total,count=self.quantity,at=e.now()};set("offer","Ready. Buy checks the server price and completes this purchase once within your limits.")
        else
            if not same(arg,self.key) or not api.PlaceBid or not api.HasFullItemSearchResults then return end
            if not api.HasFullItemSearchResults(self.key) then self:MoreResults();return end
            local best
            for i=1,api.GetNumItemSearchResults(self.key) do local q=offer(i);if q and (not best or q.cost<best.cost) then best=q end end
            if not best then self:Cancel("No offers below your ceiling. Refresh to check again.");return end
            self.quote=best;set("ready","Exact single-item buyout ready. Click Buy one.")
        end
        later(self.state)
    end
    function B:Click()
        if self.pending or not self.quote then return end
        if not allowed() or e.now()-self.quote.at>=(self.state=="confirm" and 8 or 30) or not budget(self.quote.cost) then self:Cancel("Quote expired, AH busy or funds changed. Refresh again.");return end
        if self.state=="offer" then
            self.intent={at=e.now(),count=self.quote.count,cost=self.quote.cost}
            set("pricing","Waiting for the server's final total...")
            if not call(api.StartCommoditiesPurchase,self.key.itemID,self.quantity) then self:Cancel("Quote request failed.");return end
            later("pricing");return
        end
        if self.state=="ready" then
            if not api.HasFullItemSearchResults(self.key) then self:Cancel("Results incomplete. Refresh again.");return end
            local found
            for i=1,api.GetNumItemSearchResults(self.key) do local q=offer(i);if q and q.id==self.quote.id and q.cost==self.quote.cost then found=q end end
            if not found then self:Cancel("Offer changed or sold. Nothing purchased.");return end
        elseif self.state~="confirm" then return end
        self.intent=nil
        self.pending=self.quote;self.quote=nil;serial=serial+1
        spending.spent=(spending.spent or 0)+self.pending.cost
        spending.pending={itemID=self.key.itemID,cost=self.pending.cost,count=self.pending.count}
        set("pending","Purchase submitted. Waiting for confirmation; do not retry.")
        local ok
        if self.kind=="commodity" then ok=call(api.ConfirmCommoditiesPurchase,self.key.itemID,self.quantity)
        else ok=call(api.PlaceBid,self.pending.id,self.pending.cost) end
        if not ok then set("pending","Submission uncertain. Check your gold/mail before reloading; retry blocked.") end
    end
    function B:Event(event,a,b)
        if event=="ITEM_SEARCH_RESULTS_UPDATED" or event=="ITEM_SEARCH_RESULTS_ADDED" or event=="COMMODITY_SEARCH_RESULTS_UPDATED" or event=="COMMODITY_SEARCH_RESULTS_ADDED" then self:Results(a)
        elseif event=="AUCTION_HOUSE_THROTTLED_SYSTEM_READY" and self.waitingPage then self:MoreResults()
        elseif event=="COMMODITY_PRICE_UPDATED" and (self.state=="pricing" or self.state=="confirm") then
            local intent=self.intent
            if not intent or e.now()-intent.at>=8 or intent.count~=self.quantity or not self.quote or not allowed() then self:Cancel("Purchase cancelled or quote expired. Nothing purchased.");return end
            if not int(a) or not int(b) or a>self.cap or b>self.cap*self.quantity or b>intent.cost or b>self.quote.cost or not budget(b) then self:Cancel("Server price increased or exceeds your ceiling. Nothing purchased.");return end
            self.quote.cost=b;self.quote.at=e.now();self.state="confirm"
            self:Click() -- Complete only the one purchase explicitly armed by Buy.
        elseif (event=="COMMODITY_PRICE_UNAVAILABLE" or event=="COMMODITY_PURCHASE_FAILED" or event=="AUCTION_HOUSE_SHOW_ERROR") then self:Cancel("AH rejected the request. Refresh before trying again.")
        elseif self.pending and not self.uncertain and ((event=="AUCTION_HOUSE_PURCHASE_COMPLETED" and self.kind=="item" and a==self.pending.id) or (event=="COMMODITY_PURCHASE_SUCCEEDED" and self.kind=="commodity")) then
            self.quantity=math.max(0,self.quantity-self.pending.count);self.pending=nil;spending.pending=nil;self:Cancel("Purchase confirmed. Remaining: "..self.quantity..". Refresh for the next offer.")
        elseif event=="AUCTION_HOUSE_CLOSED" or event=="PLAYER_REGEN_DISABLED" then self:Cancel() end
    end
    return B
end
