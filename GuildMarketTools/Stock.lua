local M=GuildMarketTools
local function valid(n) return type(n)=="number" and n==n and n>=0 and n<1e12 end
local function notify() if M.RefreshStock then M.RefreshStock() end end
-- Lost deposits remain a separate cost pool for the unsold portion of a lot.
function M.StockQuote(lot)
    if type(lot)~="table" then return end
    local remaining=M.Balance(lot)
    if remaining<=0 or not valid(lot.cost) or not M.Positive(lot.quantity) then return end
    local loss=lot.unsoldDeposit or 0
    local fee=M.settings.fee or 5
    if not valid(loss) or not valid(fee) or fee>=100 then return end
    local unit=lot.cost/lot.quantity
    return {quantity=remaining,unitCost=unit,lost=loss,breakEven=math.ceil((unit+loss/remaining)/(1-fee/100))}
end
function M.AddLotDeposit(lot,amount)
    if not valid(amount) or amount<1 or amount%1~=0 or not M.StockQuote(lot) then return false,"Select recorded stock and enter the actual lost deposit." end
    local found=false;for _,v in ipairs(M.account.ledger) do if v==lot then found=true end end
    if not found then return false,"Lot no longer exists." end
    if not M.RecordTradeExpense(amount,"Lost deposit: "..lot.name) then return false,"Invalid deposit." end
    lot.unsoldDeposit=(lot.unsoldDeposit or 0)+amount
    local entry=M.account.tradeExpenses[#M.account.tradeExpenses]
    if not lot.lotID then M.account.nextLotID=(M.account.nextLotID or 0)+1;lot.lotID=M.account.nextLotID end
    entry.stockLotID=lot.lotID;entry.stockLoss=true;entry.depositSales=lot.depositSales or 0
    notify();return true,"Lost deposit assigned to this remaining stock."
end
function M.UndoTradeExpense()
    local list=M.account.tradeExpenses or {};local e=list[#list]
    if not e then return false,"No expense to undo." end
    if e.stockLoss then
        local lot;for _,v in ipairs(M.account.ledger) do if v.lotID==e.stockLotID then lot=v;break end end
        if not lot or (lot.depositSales or 0)>(e.depositSales or 0) then return false,"Stock has sold since this deposit; retain its audit record." end
        lot.unsoldDeposit=math.max(0,(lot.unsoldDeposit or 0)-e.amount)
    end
    table.remove(list);notify();return true,"Last expense removed."
end
local sale=M.Sale
function M.Sale(lot,quantity,net,now,evidence)
    local before=M.Balance(lot);local loss=lot.unsoldDeposit or 0
    local ok=sale(lot,quantity,net,now,evidence)
    if ok and loss>0 then
        local allocated=quantity==before and loss or loss*quantity/before
        lot.unsoldDeposit=loss-allocated;lot.depositSales=(lot.depositSales or 0)+1
        lot.sales[#lot.sales].depositLoss=allocated
    end
    if ok then notify() end
    return ok
end
local recordCraft=M.RecordCraftBatch
function M.RecordCraftBatch(recipe,crafts,output,now,evidence)
    local batch,msg=recordCraft(recipe,crafts,output,now)
    if batch then
        local review=M.reviewingCraft
        if evidence~="observed" and review and review.recipe.id==recipe.id and review.crafts==crafts then
            for i,v in ipairs(M.account.craftReview or {}) do if v==review then table.remove(M.account.craftReview,i);break end end
            M.reviewingCraft=nil
        end
        notify()
    end
    return batch,msg
end
-- Only an observed planned craft, exact bag deltas, and complete receipts
-- may move material costs into output automatically. No bag-only inference.
function M.CaptureCraft(recipe,counts)
    if not recipe or not recipe.learned or not recipe.itemID or not M.Positive(recipe.count) then return end
    return {recipe=recipe,before=counts,crafts=0,casts={}}
end
function M.FinishObservedCraft(o,after)
    if not o or o.crafts<1 then return false,"No completed craft observed." end
    local r=o.recipe;local output=(after[r.itemID] or 0)-(o.before[r.itemID] or 0)
    if output~=o.crafts*r.count then return false,"Output count differs; confirm actual output in Record crafts." end
    local needed={}
    for _,v in ipairs(r.mats or {}) do needed[v.id]=(needed[v.id] or 0)+v.count*o.crafts end
    for id,n in pairs(needed) do
        if (o.before[id] or 0)-(after[id] or 0)~=n then return false,"Materials changed unexpectedly; review the craft." end
    end
    local batch,err=M.RecordCraftBatch(r,o.crafts,output,time(),"observed")
    if not batch then return false,err end
    batch.evidence="observed-cast-and-bags";notify();return batch
end
local observed,ticket=nil,0
local function counts(r)
    local get=C_Item and C_Item.GetItemCount or GetItemCount
    if not get then return end
    local result={[r.itemID]=get(r.itemID,false,false,false)}
    for _,v in ipairs(r.mats or {}) do result[v.id]=get(v.id,false,false,false) end
    return result
end
local function finish()
    if not observed then return end
    local o=observed;observed=nil
    if o.crafts<1 then return end
    local after=counts(o.recipe);local ok,msg
    if after then ok,msg=M.FinishObservedCraft(o,after) end
    if not ok then
        M.account.craftReview=M.account.craftReview or {}
        table.insert(M.account.craftReview,{recipe=o.recipe,crafts=o.crafts,reason=msg or "Inventory unavailable",time=time()})
    end
    notify()
end
local frame,rows,selected,note,feeField,details=nil,{},nil,"",nil,nil
local function money(v) if not v then return "--" end;local n=math.ceil(math.abs(v));return string.format("%s%dg %02ds %02dc",v<0 and "-" or "",math.floor(n/10000),math.floor(n/100)%100,n%100) end
local function button(text,x,y,w,fn)
    local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(w,26);b:SetText(text);b:SetScript("OnClick",fn);M.UI.Button(b);return b
end
function M.RefreshStock()
    if not frame or not frame:IsShown() or not M.account then return end
    local data={};for _,lot in ipairs(M.account.ledger) do if M.StockQuote(lot) then data[#data+1]=lot end end
    table.sort(data,function(a,b) return (a.time or 0)>(b.time or 0) end)
    local columns={{"Item / batch",270},{"Left",55},{"Paid / unit",130},{"Lost deposits",130},{"Min AH / unit",145},{"AH / unit",130}}
    M.UI.Headers(frame,columns,-118)
    local visible=M.UI.Page(frame,data,M.RefreshStock)
    local prices=M.AlchemyPrices(M.market.items,M.unavailable)
    for i,lot in ipairs(visible) do
        local q=M.StockQuote(lot);local p=(lot.key.itemSuffix or 0)==0 and (lot.key.battlePetSpeciesID or 0)==0 and prices[lot.key.itemID]
        local price=p and not p.unavailable and p.price
        local b=M.UI.Row(frame.content,rows,i,columns,{lot.name,q.quantity,money(q.unitCost),money(q.lost),money(q.breakEven),money(price)},selected==lot)
        b:SetScript("OnClick",function() selected=lot;M.RefreshStock() end)
    end
    for i=#visible+1,#rows do rows[i]:Hide() end
    frame.content:SetHeight(math.max(1,#visible*32))
    local q=selected and M.StockQuote(selected)
    local lines={#data==0 and "No recorded stock. Plan > buy materials > craft. Confirmed crafts will appear here." or "Minimum price includes recorded material costs, lost deposits and the configured AH cut. Per unit, rounded up."}
    if q then
        local p=(selected.key.itemSuffix or 0)==0 and (selected.key.battlePetSpeciesID or 0)==0 and prices[selected.key.itemID];local price=p and not p.unavailable and p.price
        lines[#lines+1]=selected.name.." | Remaining cost: "..money(q.quantity*q.unitCost).." | Lost deposits: "..money(q.lost)
        lines[#lines+1]="Sell without loss from "..money(q.breakEven).." / unit. AH cut: "..M.settings.fee.."%."
        if price then lines[#lines+1]="At observed AH: "..money((price*(1-M.settings.fee/100)-q.unitCost)*q.quantity-q.lost).." for remaining stock | Price age: "..math.max(0,math.floor((time()-p.time)/60)).."m (asking price, not guaranteed sale)." end
    end
    local unallocated=0;for _,e in ipairs(M.account.tradeExpenses or {}) do if not e.stockLoss then unallocated=unallocated+e.amount end end
    if unallocated>0 then lines[#lines+1]="Unallocated historical expenses: "..money(unallocated).." (not included in batch minimums)." end
    local reviews=M.account.craftReview or {}
    if #reviews>0 then lines[#lines+1]="Crafts to confirm: "..#reviews..". Next: "..reviews[1].recipe.name.." - "..reviews[1].reason end
    local unresolved=0;for _,v in ipairs(M.invoiceReview or {}) do if v.status~="Recorded" and v.status~="Previously recorded" then unresolved=unresolved+1 end end
    if unresolved>0 then lines[#lines+1]="Mail invoices needing review: "..unresolved.." (Results / Ledger)." end
    lines[#lines+1]="Lost deposits require confirmation: expired/cancelled auctions cannot be reliably matched from disappearing listings."
    lines[#lines+1]=note;details:SetText(table.concat(lines,"\n"))
end
function M.ShowStock()
    if not M.account then return end
    if M.HideWorkspace then M.HideWorkspace() end
    if M.HideMarket then M.HideMarket() end;if M.HideAlchemy then M.HideAlchemy() end
    if not frame then
        frame=M.UI.Window("GuildMarketStock");frame:SetSize(1020,650);frame:SetPoint("CENTER");frame.TitleText:SetText("Guild Market Tools - Ready to sell")
        frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton");frame:SetScript("OnDragStart",frame.StartMoving);frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
        local w,h=UIParent:GetWidth(),UIParent:GetHeight();if type(w)=="number" and type(h)=="number" then frame:SetScale(math.min(1,(w-20)/1020,(h-20)/650)) end
        button("1. Professions",16,-38,145,function() frame:Hide();M.ShowAlchemy() end)
        button("2. Crafting plan",169,-38,145,function() frame:Hide();M.ShowWorkspace("Plan") end)
        button("3. Ready to sell",322,-38,145,function() end):Disable()
        button("4. Results / mail",475,-38,150,function() frame:Hide();M.ShowWorkspace("Results") end)
        button("Refresh stock prices",16,-78,180,function()
            local ids,seen={},{};for _,lot in ipairs(M.account.ledger) do if M.StockQuote(lot) and not seen[lot.key.itemID] then seen[lot.key.itemID]=true;ids[#ids+1]=lot.key.itemID end end
            if #ids==0 then note="No recorded stock." else local _,msg=M.RefreshTradeItems(ids,function(msg) note=msg;M.RefreshStock() end);note=msg or "Refresh queued." end;M.RefreshStock()
        end)
        button("Review next craft",205,-78,170,function()
            local r=M.account.craftReview and M.account.craftReview[1]
            if r then M.reviewingCraft=r;M.ShowCraftCosts(r.recipe,r.crafts) else note="No crafts awaiting confirmation.";M.RefreshStock() end
        end)
        button("Dismiss reviewed craft",385,-78,185,function() if M.account.craftReview then table.remove(M.account.craftReview,1) end;M.RefreshStock() end)
        local scroll=CreateFrame("ScrollFrame",nil,frame,"UIPanelScrollFrameTemplate");scroll:SetPoint("TOPLEFT",16,-148);scroll:SetSize(980,250);frame.gmtScroll=scroll
        frame.content=CreateFrame("Frame",nil,scroll);frame.content:SetSize(960,1);scroll:SetScrollChild(frame.content)
        details=M.UI.Text(frame,12);details:SetPoint("TOPLEFT",16,-415);details:SetWidth(980)
        local label=M.UI.Text(frame,12);label:SetPoint("TOPLEFT",16,-568);label:SetText("Lost deposit TOTAL (gold) for selected batch")
        feeField=CreateFrame("EditBox",nil,frame,"InputBoxTemplate");feeField:SetPoint("TOPLEFT",16,-590);feeField:SetSize(120,24);feeField:SetAutoFocus(false);feeField:SetText("")
        button("Assign loss",150,-588,130,function()
            local n=tonumber(feeField:GetText());local ok,msg=M.AddLotDeposit(selected,n and math.floor(n*10000+.5))
            note=msg;if ok then feeField:SetText("") end;M.RefreshStock()
        end)
        button("Undo last loss",290,-588,145,function() local _,msg=M.UndoTradeExpense();note=msg;M.RefreshStock() end)
        button("Market depth",445,-588,145,function()
            if selected and M.ShowRecipeDepth then M.ShowRecipeDepth({itemID=selected.key.itemID,name=selected.name}) else note="Select a batch first.";M.RefreshStock() end
        end)
    end
    frame:Show();M.RefreshStock()
end
M.HideStock=function() if frame then frame:Hide() end end
local f=CreateFrame("Frame")
for _,event in ipairs({"UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_SUCCEEDED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","MAIL_INBOX_UPDATE","MAIL_SHOW","PLAYER_LOGOUT"}) do f:RegisterEvent(event) end
local mailQueued=false
f:SetScript("OnEvent",function(_,event,unit,a,b,c)
    if not M.account then return end
    if event=="MAIL_SHOW" or event=="MAIL_INBOX_UPDATE" then
        if not mailQueued then mailQueued=true;C_Timer.After(.5,function() mailQueued=false;if M.mailOpen then M.ReadTradeInvoices();notify() end end) end
    elseif event=="UNIT_SPELLCAST_SENT" and unit=="player" then
        local spellID=c;local r
        for _,e in ipairs(M.TradePlan().entries) do if e.recipe.id==spellID then r=e.recipe;break end end
        if not r then return end
        if observed and observed.recipe.id~=r.id then finish() end
        if not observed then local before=counts(r);if before then observed=M.CaptureCraft(r,before) end end
        if observed and b then observed.casts[b]=false;ticket=ticket+1 end
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" and unit=="player" then
        if observed and observed.recipe.id==b and observed.casts[a]==false then
            observed.casts[a]=true;observed.crafts=observed.crafts+1;ticket=ticket+1;local t=ticket
            C_Timer.After(1,function() if t==ticket then finish() end end)
        end
    elseif (event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED") and unit=="player" then
        ticket=ticket+1;local t=ticket;C_Timer.After(.5,function() if t==ticket then finish() end end)
    elseif event=="PLAYER_LOGOUT" then finish() end
end)
SLASH_GMTSTOCK1="/gmstock";SlashCmdList.GMTSTOCK=M.ShowStock
