local M=GuildMarketTools
local panel,buyer,fields,status,quote,buy,refresh,updating,selectedKey
local function coins(n) n=math.floor(n or 0);return string.format("%dg %02ds %02dc",math.floor(n/10000),math.floor(n/100)%100,n%100) end
local function render()
    if not panel or not buyer then return end
    status:SetText(buyer.message)
    local q=buyer.quote or buyer.pending
    local get=C_Item and C_Item.GetItemInfo or GetItemInfo
    local name=buyer.key and get and get(buyer.key.itemID)
    quote:SetText(q and ((name or "Selected item").."\nQuantity: "..q.count.."  |  Total: "..coins(q.cost).."\nMaximum unit price: "..coins(buyer.cap)) or "No current purchase quote.")
    buy:SetText(buyer.state=="offer" and "Check total" or buyer.state=="confirm" and "Confirm buy" or "Buy one")
    buy:SetEnabled(buyer.state=="offer" or buyer.state=="confirm" or buyer.state=="ready")
    refresh:SetEnabled(not buyer.pending and buyer.state~="searching" and buyer.state~="pricing")
    if buyer.quantity and buyer.state=="idle" and buyer.message:find("Purchase confirmed",1,true) then
        updating=true;fields.quantity:SetText(tostring(buyer.quantity));updating=false
    end
end
function M.ShowLimitBuy(key)
    if not panel then
        panel=M.UI.Window("GuildMarketLimitBuy");panel:SetSize(610,365);panel:SetPoint("CENTER");panel:SetFrameStrata("DIALOG")
        panel.TitleText:SetText("Guild Market Tools - Limit buy")
        panel:SetMovable(true);panel:EnableMouse(true);panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart",panel.StartMoving);panel:SetScript("OnDragStop",panel.StopMovingOrSizing)
        table.insert(UISpecialFrames,"GuildMarketLimitBuy")
        fields={}
        local function label(text,x,y,w)
            local f=M.UI.Text(panel,13);f:SetPoint("TOPLEFT",x,y);f:SetWidth(w);f:SetText(text);return f
        end
        local function edit(id,title,x,w,default)
            label(title,x,-78,w)
            local f=CreateFrame("EditBox",nil,panel,"InputBoxTemplate");f:SetSize(w,25);f:SetPoint("TOPLEFT",x,-101);f:SetAutoFocus(false);f:SetText(default)
            fields[id]=f
            f:SetScript("OnTextChanged",function() if id=="item" and not updating then selectedKey=nil end;if buyer and not updating then buyer:Cancel("Limits changed. Refresh for a new quote.") end end)
            f:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
            return f
        end
        edit("item","Item ID / item link",20,240,"")
        edit("gold","Gold",280,65,"0");edit("silver","Silver",355,65,"0");edit("copper","Copper",430,65,"0")
        edit("quantity","Quantity",505,80,"1")
        label("1. Set a ceiling per item   2. Refresh   3. Buy / confirm",20,-40,570)
        status=label("",20,-148,570);status:SetHeight(48)
        quote=label("",20,-205,570);quote:SetHeight(66)
        local function button(text,x,w,fn)
            local b=CreateFrame("Button",nil,panel,"UIPanelButtonTemplate");b:SetSize(w,28);b:SetPoint("TOPLEFT",x,-285);b:SetText(text);b:SetScript("OnClick",fn);return M.UI.Button(b)
        end
        refresh=button("Refresh offers",20,180,function()
            local text=fields.item:GetText();local id=tonumber(text) or tonumber(text:match("item:(%d+)"))
            local get=C_Item and C_Item.GetItemInfo or GetItemInfo
            local name,link,_,level
            if get and id then name,link,_,level=get(id) end
            if not name or type(level)~="number" then
                if id and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
                buyer:Cancel("Enter an item ID/link. If loading, retry shortly.");return
            end
            local g,s,c=tonumber(fields.gold:GetText()),tonumber(fields.silver:GetText()),tonumber(fields.copper:GetText())
            if not g or not s or not c or g<0 or s<0 or c<0 or s>99 or c>99 or g%1~=0 or s%1~=0 or c%1~=0 then buyer:Cancel("Use whole gold, silver and copper amounts; silver/copper: 0-99.");return end
            buyer:Refresh(selectedKey or {itemID=id,itemLevel=level,itemSuffix=0,battlePetSpeciesID=0},g*10000+s*100+c,tonumber(fields.quantity:GetText()))
        end)
        buy=button("Buy one",210,180,function() buyer:Click() end)
        button("Cancel quote",400,185,function() buyer:Cancel() end)
        label("No automatic buying. Item auctions buy one; commodities require a final quote.",20,-330,570)
        local api=C_AuctionHouse or {}
        buyer=M.CreateLimitBuyer(api,{open=function() return AuctionHouseFrame and AuctionHouseFrame:IsShown() end,
            combat=InCombatLockdown,now=GetTime,money=GetMoney,after=C_Timer.After,changed=render,
            kind=function(info)
                local kinds=Enum and Enum.ItemCommodityStatus
                if kinds and info.commodityStatus==kinds.Item then return "item" end
                if kinds and info.commodityStatus==kinds.Commodity then return "commodity" end
            end})
        local events=CreateFrame("Frame")
        for _,event in ipairs({"ITEM_SEARCH_RESULTS_UPDATED","ITEM_SEARCH_RESULTS_ADDED","COMMODITY_SEARCH_RESULTS_UPDATED","COMMODITY_PRICE_UPDATED","COMMODITY_PRICE_UNAVAILABLE","COMMODITY_PURCHASE_SUCCEEDED","COMMODITY_PURCHASE_FAILED","AUCTION_HOUSE_PURCHASE_COMPLETED","AUCTION_HOUSE_SHOW_ERROR","AUCTION_HOUSE_CLOSED","PLAYER_REGEN_DISABLED"}) do events:RegisterEvent(event) end
        events:SetScript("OnEvent",function(_,event,...) buyer:Event(event,...) end)
        panel:SetScript("OnHide",function() buyer:Cancel() end)
        if hooksecurefunc then
            for _,method in ipairs({"SendSearchQuery","ReplicateItems","StartCommoditiesPurchase","ConfirmCommoditiesPurchase","CancelCommoditiesPurchase","PlaceBid"}) do
                if api[method] then hooksecurefunc(api,method,function() if not buyer.ownCall then buyer:ExternalAction() end end) end
            end
        end
    end
    if key and key.itemID and not buyer.pending then buyer:Cancel();fields.item:SetText(tostring(key.itemID));selectedKey={itemID=key.itemID,itemLevel=key.itemLevel,itemSuffix=key.itemSuffix,battlePetSpeciesID=key.battlePetSpeciesID} end
    panel:Show();render()
end
SLASH_GMTLIMITBUY1="/gmtbuy";SlashCmdList.GMTLIMITBUY=function() M.ShowLimitBuy() end
