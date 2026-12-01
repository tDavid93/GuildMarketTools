local M=GuildMarketTools
local frame,list,detail,status,summary,widgets,controls=nil,nil,nil,nil,nil,{},{}
local selected,notice,render=nil,"",nil
local function money(v) if v==nil then return "--" end return string.format("%s%dg %02ds %02dc",v<0 and "-" or "",math.floor(math.abs(v)/10000),math.floor(math.abs(v)/100)%100,math.floor(math.abs(v))%100) end
local function name(id) if M.RecipeItemName then return M.RecipeItemName(id,{}) end;local get=C_Item and C_Item.GetItemInfo or GetItemInfo;return get and get(id) or ("Item "..id) end
local function statusText()
    local state=M.SearchStatus or "AH idle"
    return state.." | Requests: "..(M.PriceQueue and M.PriceQueue.requests or 0)..(notice~="" and notice~=state and ("\n"..notice) or "")
end
local function prefs() M.account.workspace=M.account.workspace or {tab="Opportunities",filter=""};return M.account.workspace end
local function button(text,x,y,w,fn)
    local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(w,24);b:SetText(text);b:SetScript("OnClick",fn);M.UI.Button(b);return b
end
local function numberField(label,x,y,w,value)
    local l=M.UI.Text(frame,12);l:SetPoint("TOPLEFT",x,y);l:SetText(label)
    local e=CreateFrame("EditBox",nil,frame,"InputBoxTemplate");e.label=l;e:SetPoint("TOPLEFT",x,y-20);e:SetSize(w,24);e:SetAutoFocus(false);e:SetText(tostring(value));e:SetScript("OnEscapePressed",e.ClearFocus);return e
end
local function selectedRecipe() return selected and (selected.recipe or selected.id and selected.mats and selected) end
local function refreshPrices()
    local ids,seen={},{}
    local function add(id) if not seen[id] then seen[id]=true;ids[#ids+1]=id end end
    local p=M.TradePlan();local e=M.EvaluateTradePlan(p,time())
    for id in pairs(e.needs) do add(id) end
    for id in pairs(e.outputs) do add(id) end
    -- Include learned intermediate routes so buy-vs-craft is based on refreshed data.
    local function walk(id,depth)
        if depth>8 then return end
        for _,r in ipairs(M.TradeRecipes()) do if r.itemID==id and r.learned then
            for _,v in ipairs(M.RecipeSetup and M.RecipeSetup(r) or {}) do add(v.id) end
            for _,v in ipairs(r.mats or {}) do if not seen[v.id] then add(v.id);walk(v.id,depth+1) end end
        end end
    end
    for _,v in ipairs(p.entries) do for _,m in ipairs(v.recipe.mats or {}) do add(m.id);walk(m.id,0) end end
    local r=selectedRecipe()
    if #ids==0 and r then add(r.itemID);for _,v in ipairs(M.RecipeSetup and M.RecipeSetup(r) or {}) do add(v.id) end;for _,v in ipairs(r.mats or {}) do add(v.id);walk(v.id,0) end end
    if #ids==0 then notice="Select a recipe or add one to the plan.";render();return end
    local ok,msg=M.RefreshTradeItems(ids,function(text) notice=text;if M.RefreshWorkspace then M.RefreshWorkspace() end end)
    notice=msg or (ok and "Refresh queued." or "Cannot start refresh.");render()
end
local function openMaterial()
    if not selected or not selected.needed then notice="Select a material.";render();return end
    if selected.routeOnly then notice="Set this intermediate's route to Buy first, then select its material row.";render();return end
    local p=M.TradePlan();local e=M.EvaluateTradePlan(p,time())
    local r={id=-2000001,itemID=1,count=1,name="Shared crafting plan",mats={}}
    for _,v in ipairs(e.materials) do r.mats[#r.mats+1]={id=v.id,count=v.needed} end
    local plan=M.StartCraftShopping(r,1)
    if not plan then notice="No material demand.";render();return end
    local ok,msg=M.OpenShoppingMaterial(selected.id);notice=msg or (ok and "Use the native AH to buy. Verified purchases enter the ledger." or "Cannot open item.")
    render()
end
render=function()
    if not frame or not frame:IsShown() or not M.account then return end
    local p=M.TradePlan();local ui=prefs();local result=M.EvaluateTradePlan(p,time())
    local rows,columns={},{{"Recipe",380},{"Crafts / skill",160}}
    if ui.tab=="Opportunities" then
        for _,r in ipairs(M.TradeRecipes()) do if r.learned and (r.name or ""):lower():find(ui.filter,1,true) then rows[#rows+1]=r end end
    elseif ui.tab=="Plan" then rows=p.entries
    elseif ui.tab=="Materials" then
        rows=result.materials
        for _,v in ipairs(result.routes) do if v.route.method=="craft" then
            local quote=M.QuantityQuote(v.id,v.needed,time(),p.caps[v.id])
            rows[#rows+1]={id=v.id,needed=v.needed,owned=M.TradeOwned(v.id),routeOnly=true,route=v.route,quote=quote,cash=quote}
        end end
        columns={{"Material",230},{"Need",60},{"Bags",60},{"Cash",120},{"State",70}}
    else
        columns={{"Recorded stock",300},{"Remaining",90},{"Cost basis",150}}
        for _,lot in ipairs(M.account.ledger) do if M.Balance(lot)>0 then rows[#rows+1]=lot end end
    end
    if ui.tab=="Materials" and selected then
        local id=selected.id;selected=nil
        for _,r in ipairs(rows) do if r.id==id then selected=r;break end end
    end
    M.UI.Headers(frame,columns,-178)
    for i=#columns+1,#(frame.gmtHeaders or {}) do frame.gmtHeaders[i]:Hide() end
    local shown=M.UI.Page(frame,rows,render)
    for i,row in ipairs(shown) do
        local values
        if ui.tab=="Materials" then values={(row.routeOnly and "[Route] " or "")..name(row.id),row.needed,row.owned or "?",row.cash.complete and money(row.cash.cost) or "--",row.routeOnly and "Craft" or row.cash.vendor and "Vendor" or row.cash.complete and "Ready" or "Refresh"}
        elseif ui.tab=="Results" then values={row.name,M.Balance(row),money(M.Balance(row)*row.cost/row.quantity)}
        else local r=row.recipe or row;values={r.name,row.crafts or r.minSkill or "--"} end
        local b=M.UI.Row(list,widgets,i,columns,values,row==selected)
        b:SetScript("OnClick",function() selected=row;ui.selectedID=(row.recipe or row).id or row.lotID;render() end)
    end
    for i=#shown+1,#widgets do widgets[i]:Hide() end
    list:SetHeight(math.max(1,#shown*32))
    summary:SetText("Plan: "..#p.entries.." recipes  |  Cash needed: "..(result.complete and money(result.cash) or "incomplete").."  |  Replacement cost: "..(result.complete and money(result.cost) or "incomplete").."  |  Est. profit: "..money(result.profit).."\n"..(result.withinBudget and "Within budget" or "Check prices / budget").."  -  Whole-stack costs included. Profit uses asking prices, not guaranteed sales.")
    for key,visible in pairs({add=ui.tab=="Opportunities",remove=ui.tab=="Plan",buy=ui.tab=="Materials",production=ui.tab=="Plan" or ui.tab=="Opportunities",invoices=ui.tab=="Results",setcap=ui.tab=="Materials",fee=ui.tab=="Results",undoFee=ui.tab=="Results",route=ui.tab=="Materials",setup=ui.tab=="Plan",suggest=ui.tab=="Opportunities"}) do
        if controls[key] then controls[key]:SetShown(visible) end
    end
    controls.setup:SetText(p.includeSetup==false and "Setup costs: OFF" or "Setup costs: ON")
    for _,key in ipairs({"share","days"}) do controls[key]:SetShown(ui.tab=="Opportunities");controls[key].label:SetShown(ui.tab=="Opportunities") end
    controls.saveScenario:SetShown(ui.tab=="Opportunities")
    controls.cap:SetShown(ui.tab=="Materials" or ui.tab=="Results")
    controls.cap.label:SetShown(ui.tab=="Materials" or ui.tab=="Results")
    controls.cap.label:SetText(ui.tab=="Results" and "Lost deposit (gold)" or "Plan cap / unit (gold)")
    local lines={}
    if selected and ui.tab=="Materials" and selected.needed then
        local r=selected
        lines={name(r.id),"Required: "..r.needed.." | In bags: "..tostring(r.owned or "unknown"),"Owned cost basis: "..money(r.basis),
            "Replacement quote: "..(r.quote.complete and money(r.quote.cost) or r.quote.reason or "unknown"),
            "Cash quote: "..(r.cash.complete and money(r.cash.cost) or r.cash.reason or "unknown"),"Extra units from whole stacks: "..(r.cash.excess or 0),
            "Planning cap / unit: "..money(p.caps[r.id]),"Caps filter estimates; native purchases still require you to check the price.",
            "Route: "..(p.routes[r.id] or "auto")..". Auto compares learned recipes against buying.","Bags exclude bank/mail. Recorded purchases may still be in the mailbox."}
        if r.routeOnly then lines[#lines+1]="Intermediate crafting cost: "..money(r.route.cost)..". This comparison row is not added to the shopping total." end
    elseif ui.tab=="Materials" then
        lines={"Select a material", "Need combines all recipes in the plan. Bags are deducted once; Cash is the remaining purchase estimate.","Select a row to inspect its price or open the native AH."}
    elseif ui.tab=="Results" then
        local totals=M.TradeResults()
        lines={"Recorded results","Net sale proceeds: "..money(totals.revenue),"Realized profit: "..money(totals.profit),"Unsold recorded basis: "..money(totals.stockCost),"Recorded lost deposits / fees: "..money(totals.fees),"Only journaled transactions are included; not all character income.",
            "At the mailbox, Read invoices matches completed sales to recorded stock. Repeated or ambiguous signatures require manual Ledger reconciliation."}
        if selected and selected.key then
            local unit=selected.cost/selected.quantity;local floor=M.CraftSaleEstimate(unit,1,nil,M.settings.fee,M.settings.deposit).breakEven
            lines[#lines+1]="Selected minimum sale / unit: "..money(floor)
        end
        for _,v in ipairs(M.invoiceReview or {}) do lines[#lines+1]=v.name..": "..v.status end
    else
        local r=selectedRecipe()
        if r then
            local recommendation=M.RecommendTrade(r,time());lines={r.name,"Suggested crafts: "..recommendation.crafts,recommendation.reason,
                "Choose count above, then Add to plan. Plan rows can be removed or completed from Production costs.","Setup costs included unless disabled below. Nearby stations and cooldowns still apply."}
        else lines={"Select a learned recipe", "Import professions from the Professions page first. Build one plan, buy its shared materials, then record completed crafts.","No automatic crafting or purchases."} end
        if #result.steps>0 then lines[#lines+1]="Intermediate crafts (before final recipes):";for _,s in ipairs(result.steps) do lines[#lines+1]=s.crafts.." x "..s.recipe.name end end
        for _,w in ipairs(result.warnings) do lines[#lines+1]=w end
    end
    detail:SetText(table.concat(lines,"\n\n"));frame.detailContent:SetHeight(math.max(1,detail:GetStringHeight()+12))
    status:SetText(statusText())
end
function M.ShowWorkspace(tab,recipe)
    if not M.account then return end
    if M.HideMarket then M.HideMarket() end;if M.HideAlchemy then M.HideAlchemy() end;if M.HideVendor then M.HideVendor() end
    if tab then prefs().tab=tab end
    if recipe then selected=recipe end
    if not frame then
        frame=M.UI.Window("GuildMarketWorkspace");frame:SetSize(1040,720);frame:SetPoint("RIGHT",UIParent,"RIGHT",-12,0);frame:SetFrameStrata("DIALOG")
        frame.TitleText:SetText("Guild Market Tools - Trading workspace")
        frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton");frame:SetScript("OnDragStart",frame.StartMoving);frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
        for i,label in ipairs({"Opportunities","Plan","Materials","Results"}) do button(label,16+(i-1)*142,-34,134,function() prefs().tab=label;selected=nil;if frame.gmtPager then frame.gmtPager.page=1 end;render() end) end
        button("Professions",610,-34,120,function() frame:Hide();M.ShowAlchemy() end)
        button("Deals / Ledger",740,-34,140,function() frame:Hide();M.OpenTab(prefs().tab=="Results" and "Ledger" or "Deals") end)
        button("Vendor",890,-34,110,function() frame:Hide();M.ShowVendor() end)
        controls.count=numberField("Crafts",16,-76,64,1)
        controls.budget=numberField("Budget (gold)",104,-76,110,M.TradePlan().budget/10000)
        controls.reserve=numberField("Keep (gold)",240,-76,100,M.TradePlan().reserve/10000)
        button("Save limits",362,-96,110,function()
            local a,b=tonumber(controls.budget:GetText()),tonumber(controls.reserve:GetText())
            if a and b and a==a and b==b and a>=0 and b>=0 and a<=100000 and b<=100000 then M.TradePlan().budget=math.floor(a*10000);M.TradePlan().reserve=math.floor(b*10000);notice="Limits saved." else notice="Invalid limits." end;render()
        end)
        local search=CreateFrame("EditBox",nil,frame,"InputBoxTemplate");search:SetSize(200,24);search:SetPoint("TOPLEFT",500,-96);search:SetAutoFocus(false);search:SetText(prefs().filter)
        search:SetScript("OnTextChanged",function(self) prefs().filter=self:GetText():lower();if frame.gmtPager then frame.gmtPager.page=1 end;render() end)
        button("Refresh missing prices",720,-96,180,refreshPrices)
        button("Cancel",910,-96,90,function() M.CancelRecipeRefresh();notice="Refresh cancelled.";render() end)
        summary=M.UI.Text(frame,13);summary:SetPoint("TOPLEFT",16,-132);summary:SetSize(1008,42)
        local scroll=CreateFrame("ScrollFrame",nil,frame,"UIPanelScrollFrameTemplate");frame.gmtScroll=scroll;scroll:SetPoint("TOPLEFT",16,-208);scroll:SetSize(550,340)
        list=CreateFrame("Frame",nil,scroll);list:SetSize(540,1);scroll:SetScrollChild(list)
        local ds=CreateFrame("ScrollFrame",nil,frame,"UIPanelScrollFrameTemplate");ds:SetPoint("TOPLEFT",600,-182);ds:SetSize(410,350)
        frame.detailContent=CreateFrame("Frame",nil,ds);frame.detailContent:SetSize(395,1);ds:SetScrollChild(frame.detailContent)
        detail=M.UI.Text(frame.detailContent,13);detail:SetPoint("TOPLEFT");detail:SetWidth(390)
        controls.add=button("Add to plan",16,-560,120,function() local ok,msg=M.AddTradeRecipe(selectedRecipe(),tonumber(controls.count:GetText()));notice=msg or (ok and "Added to shared plan." or "Select a recipe.");render() end)
        controls.remove=button("Remove",144,-560,90,function() for i,e in ipairs(M.TradePlan().entries) do if selected==e then table.remove(M.TradePlan().entries,i);selected=nil;break end end;render() end)
        controls.buy=button("Open material AH",242,-560,140,openMaterial)
        controls.production=button("Production costs",390,-560,150,function() local r=selectedRecipe();if r then M.ShowCraftCosts(r) else notice="Select a recipe / intermediate first.";render() end end)
        controls.invoices=button("Read invoices",600,-560,120,function() if not M.mailOpen then notice="Open the mailbox first." else local _,msg=M.ReadTradeInvoices();notice=msg end;render() end)
        controls.cap=numberField("Cap / fee (gold)",740,-542,110,0)
        controls.setcap=button("Set cap",864,-560,70,function() local v=tonumber(controls.cap:GetText());if selected and selected.needed and v and v>=0 and v<100000 then M.TradePlan().caps[selected.id]=v>0 and math.floor(v*10000) or nil end;render() end)
        controls.fee=button("Log fee",940,-560,70,function() local v=tonumber(controls.cap:GetText());if v then M.RecordTradeExpense(math.floor(v*10000),"Expired / cancelled deposit (manual)") end;render() end)
        controls.route=button("Route: auto/buy/craft",16,-596,180,function() if selected and selected.needed then local p=M.TradePlan();local v=p.routes[selected.id];p.routes[selected.id]=v=="buy" and "craft" or v=="craft" and "auto" or "buy" end;render() end)
        controls.setup=button("Toggle setup costs",204,-596,160,function() local p=M.TradePlan();p.includeSetup=p.includeSetup==false;render() end)
        controls.suggest=button("Use suggested count",372,-596,168,function() local r=selectedRecipe();if r then local v=M.RecommendTrade(r,time());controls.count:SetText(tostring(v.crafts));notice=v.reason end;render() end)
        controls.share=numberField("Market share (%)",600,-588,110,M.TradePlan().share*100)
        controls.days=numberField("Stock days",740,-588,110,M.TradePlan().days)
        controls.saveScenario=button("Save target",864,-608,136,function()
            local share,days=tonumber(controls.share:GetText()),tonumber(controls.days:GetText())
            if share and days and share>0 and share<=100 and days>0 and days<=30 then
                local p=M.TradePlan();p.share=share/100;p.days=days;notice="Stock scenario saved; this is not guaranteed demand."
            else notice="Share must be 0–100% and days 0–30 (both above zero)." end;render()
        end)
        controls.undoFee=button("Undo last fee",600,-596,120,function() local fees=M.account.tradeExpenses or {};table.remove(fees);render() end)
        status=M.UI.Text(frame,12);status:SetPoint("BOTTOMLEFT",16,40);status:SetSize(1000,40)
        local elapsed=0;frame:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+dt;if elapsed>=.5 then elapsed=0;status:SetText(statusText()) end end)
        table.insert(UISpecialFrames,"GuildMarketWorkspace")
    end
    frame:Show();render()
end
M.RefreshWorkspace=render
M.HideWorkspace=function() if frame then frame:Hide() end end
SLASH_GMTPLAN1="/gmplan";SlashCmdList.GMTPLAN=function() M.ShowWorkspace() end
local changes=CreateFrame("Frame");changes:RegisterEvent("BAG_UPDATE_DELAYED");changes:RegisterEvent("OWNED_AUCTIONS_UPDATED")
local queued=false
changes:SetScript("OnEvent",function()
    if queued or not frame or not frame:IsShown() then return end
    queued=true;C_Timer.After(.3,function() queued=false;render() end)
end)
