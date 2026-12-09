local M=GuildMarketTools
local panel,buyer,fields,status,quote,buy,refresh,updating,selectedKey,selectedText,allBox,budgetText,reconcile
local rows,results={},{}
local function coins(n) n=math.floor(n or 0);return string.format("%dg %02ds %02dc",math.floor(n/10000),math.floor(n/100)%100,n%100) end
local function getItem(id) local get=C_Item and C_Item.GetItemInfo or GetItemInfo; if get then return get(id) end end
local function clone(k) return {itemID=k.itemID,itemLevel=k.itemLevel or 0,itemSuffix=k.itemSuffix or 0,battlePetSpeciesID=k.battlePetSpeciesID or 0} end
function M.ParseLimitMoney(g,s,c)
    local function number(value) if type(value)=="string" and value:match("^%s*$") then return 0 end;return tonumber(value) end
    g,s,c=number(g),number(s),number(c)
    if not g or not s or not c or g<0 or s<0 or c<0 or s>99 or c>99 or g%1~=0 or s%1~=0 or c%1~=0 then return end
    return g*10000+s*100+c
end
local function searchKey(k,api)
    local key=clone(k)
    local info=api and api.GetItemKeyInfo and api.GetItemKeyInfo(key)
    local known=M.market and M.market.commodities and M.market.commodities[key.itemID]
    if key.itemSuffix==0 and key.battlePetSpeciesID==0 and
        ((info and info.isCommodity==true) or (known and (not info or info.isCommodity==nil))) then
        key.itemLevel=0
    end
    return key,info
end
-- Search cached observations and the current native browse results without network requests.
function M.FindLimitItems(query,items,browse,api)
    query=(query or ""):lower();local id=tonumber(query) or tonumber(query:match("item:(%d+)"));local out,seen={},{}
    local function add(k,name)
        if not k or not k.itemID or (k.battlePetSpeciesID or 0)>0 then return end
        name=name or getItem(k.itemID)
        if type(name)~="string" or (id and id~=k.itemID) or (not id and not name:lower():find(query,1,true)) then return end
        k=searchKey(k,api)
        local token=table.concat({k.itemID,k.itemLevel or 0,k.itemSuffix or 0},":")
        if seen[token] then return end;seen[token]=true
        out[#out+1]={key=clone(k),name=name}
    end
    for _,r in ipairs(browse or {}) do local info=r.itemKey and api and api.GetItemKeyInfo and api.GetItemKeyInfo(r.itemKey);add(r.itemKey,info and info.itemName) end
    for _,r in pairs(items or {}) do add(r.key,r.name) end
    if id then local name,_,_,level=getItem(id);if name and type(level)=="number" then add({itemID=id,itemLevel=level},name) end end
    table.sort(out,function(a,b) if a.name~=b.name then return a.name<b.name end;if a.key.itemID~=b.key.itemID then return a.key.itemID<b.key.itemID end;if a.key.itemLevel~=b.key.itemLevel then return a.key.itemLevel<b.key.itemLevel end;return a.key.itemSuffix<b.key.itemSuffix end)
    return out
end
local function pick(k,name)
    if buyer.pending or buyer.spending.pending then return end
    buyer:Cancel();selectedKey=searchKey(k,C_AuctionHouse)
    k=selectedKey
    local _,_,_,_,_,_,_,_,_,icon=getItem(k.itemID)
    selectedText:SetText((icon and ("|T"..icon..":22|t ") or "")..(name or getItem(k.itemID) or ("Item "..k.itemID)).."  |  ilvl "..(k.itemLevel or 0).." / variant "..(k.itemSuffix or 0))
end
local function showMatches()
    if not fields or not fields.item then return end
    local api=C_AuctionHouse or {};local query=fields.item:GetText()
    if #query<2 then results={} else results=M.FindLimitItems(query,M.market and M.market.items,api.GetBrowseResults and api.GetBrowseResults() or {},api) end
    for i,b in ipairs(rows) do local r=results[i];b:SetShown(r~=nil);if r then b:SetText(r.name.."  ["..r.key.itemID..", ilvl "..r.key.itemLevel..", variant "..r.key.itemSuffix.."]") end end
    panel.matches:SetText(#query<2 and "Type at least two letters." or (#results==0 and "No cached matches. Search AH for fresh results." or ("Select a match ("..math.min(6,#results).." / "..#results.."). Narrow the name for more specific results.")))
end
local function render()
    if not panel or not buyer then return end
    status:SetText(buyer.message)
    local q=buyer.quote or buyer.pending
    quote:SetText(q and ("Quantity: "..q.count.."  |  Total: "..coins(q.cost).."\nMaximum unit price: "..coins(buyer.cap)) or "No current purchase quote.")
    budgetText:SetText("Spent / reserved: "..coins(buyer.spending.spent).."  (shared across Limit buy purchases)")
    buy:SetText("Preview only")
    buy:SetEnabled(not buyer.pending and not buyer.spending.pending and buyer.state~="searching" and buyer.state~="pricing")
    refresh:SetEnabled(not buyer.pending and not buyer.spending.pending and buyer.state~="searching" and buyer.state~="pricing")
    reconcile:SetShown(buyer.spending.pending~=nil)
    if not buyer.all and buyer.quantity and buyer.state=="idle" and buyer.message:find("Purchase confirmed",1,true) then updating=true;fields.quantity:SetText(tostring(buyer.quantity));updating=false end
end
function M.ShowLimitBuy(key)
    if not M.account then return end
    if not panel then
        panel=M.UI.Window("GuildMarketLimitBuy");panel:SetSize(710,655);panel:SetPoint("CENTER");panel:SetFrameStrata("FULLSCREEN_DIALOG")
        panel.TitleText:SetText("Guild Market Tools - Limit buy")
        panel:SetMovable(true);panel:EnableMouse(true);panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart",panel.StartMoving);panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
        table.insert(UISpecialFrames,"GuildMarketLimitBuy");fields={}
        local function label(text,x,y,w)
            local f=M.UI.Text(panel,13);f:SetPoint("TOPLEFT",x,y);f:SetWidth(w);f:SetText(text);return f
        end
        local function button(text,x,y,w,fn)
            local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");b:SetSize(w,26);b:SetPoint("TOPLEFT",x,y);b:SetText(text);b:SetScript("OnClick",fn);return M.UI.Button(b)
        end
        local function edit(id,title,x,y,w,default)
            label(title,x,y,w)
            local f=CreateFrame("EditBox",nil,panel,"InputBoxTemplate");f:SetSize(w,25);f:SetPoint("TOPLEFT",x,y-20);f:SetAutoFocus(false);f:SetText(default);fields[id]=f
            f:SetScript("OnTextChanged",function()
                if updating then return end
                if id=="item" then selectedKey=nil;selectedText:SetText("Select an item from the results.");showMatches() end
                if buyer then buyer:Cancel("Selection or limits changed. Refresh for a new quote.") end
            end)
            f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end);return f
        end
        label("1. Find an item   2. Set price and budget   3. Check price & buy",20,-40,670)
        edit("item","Search by name (ID / link also accepted)",20,-76,480,"")
        panel.matches=label("",20,-126,670)
        selectedText=label("Select an item from the results.",20,-307,670);selectedText:SetHeight(26)
        for i=1,6 do rows[i]=button("",20,-148-(i-1)*25,670,function() local r=results[i];if r then pick(r.key,r.name) end end) end
        local function searchAH()
            if buyer.pending or buyer.spending.pending then return end
            buyer:Cancel()
            local ok,msg=M.PrepareAHAction();if not ok then buyer.message=msg;render();return end
            local ah=AuctionHouseFrame;local text=fields.item:GetText()
            if #text<2 or not ah or not ah:IsShown() or InCombatLockdown() then buyer.message="Enter a name and open the AH outside combat.";render();return end
            local api=C_AuctionHouse
            if api.IsThrottledMessageSystemReady and not api.IsThrottledMessageSystemReady() then buyer.message="AH busy. Retry Search AH shortly.";render();return end
            local sent=pcall(function() ah:SetDisplayMode(AuctionHouseFrameDisplayMode.Buy);ah:GetCategoriesList():SetSelectedCategory(nil);ah:SetSearchText(text);ah.SearchBar:StartSearch() end)
            buyer.message=sent and "Searching AH by name. Select a result when it arrives." or "Native AH name search unavailable.";render()
        end
        button("Search AH",520,-96,170,searchAH);fields.item:SetScript("OnEnterPressed",searchAH)
        edit("gold","Max/unit: gold",20,-346,110,"0");edit("silver","Silver",145,-346,75,"0");edit("copper","Copper",235,-346,75,"0")
        edit("quantity","Quantity",330,-346,90,"1")
        allBox=CreateFrame("CheckButton",nil,panel,"UICheckButtonTemplate");allBox:SetSize(26,26);allBox:SetPoint("TOPLEFT",440,-364)
        label("All matching offers",470,-370,210)
        allBox:SetScript("OnClick",function() fields.quantity:SetEnabled(not allBox:GetChecked());buyer:Cancel("Quantity mode changed. Refresh again.") end)
        edit("budgetGold","Total cap: gold",20,-405,110,"0");edit("budgetSilver","Silver",145,-405,75,"0");edit("budgetCopper","Copper",235,-405,75,"0")
        button("Reset spent counter",440,-425,250,function() buyer:ResetSpending() end)
        budgetText=label("",20,-461,670)
        status=label("",20,-485,670);status:SetHeight(42)
        quote=label("",20,-530,670);quote:SetHeight(38)
        local function amount(prefix)
            return M.ParseLimitMoney(fields[prefix=="" and "gold" or "budgetGold"]:GetText(),fields[prefix=="" and "silver" or "budgetSilver"]:GetText(),fields[prefix=="" and "copper" or "budgetCopper"]:GetText())
        end
        local function run(buyNow)
            if not selectedKey then buyer:Cancel("Select a named item from the results first.");return end
            local cap,limit=amount(""),amount("budget")
            if not cap or not limit or cap<=0 or limit<=0 then buyer:Cancel("Set a positive unit price and total budget; silver/copper: 0-99.");return end
            buyer:Refresh(selectedKey,cap,allBox:GetChecked() and 1 or tonumber(fields.quantity:GetText()),limit,allBox:GetChecked()==true,buyNow)
        end
        refresh=button("Check price & buy",20,-575,210,function() run(true) end)
        buy=button("Preview only",250,-575,210,function() run(false) end)
        button("Cancel quote",480,-575,210,function() buyer:Cancel() end)
        label("One click = one order. All mode: loaded supply or a budget-sized batch. No retries.",20,-613,670)
        reconcile=button("I checked mail / gold: clear pending (keep cost)",20,-613,670,function() buyer:AcknowledgeOutcome() end)
        M.account.limitBuySpending=M.account.limitBuySpending or {spent=0}
        local api=C_AuctionHouse or {}
        buyer=M.CreateLimitBuyer(api,{spending=M.account.limitBuySpending,open=function() return AuctionHouseFrame and AuctionHouseFrame:IsShown() end,
            combat=InCombatLockdown,now=GetTime,money=GetMoney,after=C_Timer.After,changed=render,
            kind=M.AuctionItemKind})
        local events=CreateFrame("Frame")
        for _,event in ipairs({"AUCTION_HOUSE_BROWSE_RESULTS_UPDATED","AUCTION_HOUSE_BROWSE_RESULTS_ADDED","ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED","COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_SEARCH_RESULTS_ADDED","AUCTION_HOUSE_THROTTLED_SYSTEM_READY","COMMODITY_PRICE_UPDATED","COMMODITY_PRICE_UNAVAILABLE","COMMODITY_PURCHASE_SUCCEEDED","COMMODITY_PURCHASE_FAILED","AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_SHOW_ERROR","AUCTION_HOUSE_CLOSED","PLAYER_REGEN_DISABLED"}) do events:RegisterEvent(event) end
        events:SetScript("OnEvent",function(_,event,...) buyer:Event(event,...);if panel:IsShown() and event:find("BROWSE_RESULTS",1,true) then showMatches() end end)
        panel:SetScript("OnHide",function() buyer:Cancel() end)
        if hooksecurefunc then
            for _,method in ipairs({"SendSearchQuery","SendBrowseQuery","ReplicateItems","StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase","PlaceBid"}) do
                if api[method] then hooksecurefunc(api,method,function() if not buyer.ownCall then buyer:ExternalAction() end end) end
            end
        end
    end
    if key and key.itemID then pick(key) end
    panel:Show();showMatches();render()
end
SLASH_GMTLIMITBUY1="/gmtbuy";SlashCmdList.GMTLIMITBUY=function() M.ShowLimitBuy() end
