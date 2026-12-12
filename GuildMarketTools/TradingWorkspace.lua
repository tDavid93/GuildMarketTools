local M=GuildMarketTools
local frame,status,summary,widgets,controls=nil,nil,nil,{},{}
local selected,selectedEntry,notice,render=nil,nil,"",nil
local recipePane,materialPane,advanced,recipeInfo,materialInfo
local recipeWidgets,materialWidgets={},{}
local visibleItems={}
local function money(v) if v==nil then return "--" end return string.format("%s%dg %02ds %02dc",v<0 and "-" or "",math.floor(math.abs(v)/10000),math.floor(math.abs(v)/100)%100,math.floor(math.abs(v))%100) end
local function name(id) if M.RecipeItemName then return M.RecipeItemName(id,{}) end;local get=C_Item and C_Item.GetItemInfo or GetItemInfo;return get and get(id) or ("Item "..id) end
local function statusText()
    local state=M.SearchStatus or "AH idle"
    return state.." | Requests: "..(M.PriceQueue and M.PriceQueue.requests or 0)..(notice~="" and notice~=state and ("\n"..notice) or "")
end
local function prefs() M.account.workspace=M.account.workspace or {tab="Plan",filter=""};return M.account.workspace end
local function button(text,x,y,w,fn)
    local b=CreateFrame("Button",nil,advanced or frame,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(w,24);b:SetText(text);b:SetScript("OnClick",fn);M.UI.Button(b);return b
end
local function numberField(label,x,y,w,value)
    local l=M.UI.Text(advanced or frame,12);l:SetPoint("TOPLEFT",x,y);l:SetText(label)
    local e=CreateFrame("EditBox",nil,advanced or frame,"InputBoxTemplate");e.label=l;e:SetPoint("TOPLEFT",x,y-20);e:SetSize(w,24);e:SetAutoFocus(false);e:SetText(tostring(value));e:SetScript("OnEscapePressed",e.ClearFocus);return e
end
local function selectedRecipe() return selectedEntry and selectedEntry.recipe end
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

local function pane(x,width)
    local f=CreateFrame("Frame",nil,frame);f:SetPoint("TOPLEFT",x,-174);f:SetSize(width,278)
    local scroll=CreateFrame("ScrollFrame",nil,f,"UIPanelScrollFrameTemplate");f.gmtScroll=scroll;scroll:SetPoint("TOPLEFT",16,-30);scroll:SetSize(width-42,198)
    f.content=CreateFrame("Frame",nil,scroll);f.content:SetSize(width-48,1);scroll:SetScrollChild(f.content)
    return f
end
local function drawRows(parent,rows,columns,cache,current,values,click)
    M.UI.Headers(parent,columns,0)
    for i=#columns+1,#(parent.gmtHeaders or {}) do parent.gmtHeaders[i]:Hide() end
    local shown=M.UI.Page(parent,rows,render)
    for i,row in ipairs(shown) do local b=M.UI.Row(parent.content,cache,i,columns,values(row),row==current);b:SetScript("OnClick",function() click(row);render() end) end
    for i=#shown+1,#cache do cache[i]:Hide() end
    parent.content:SetHeight(math.max(1,#shown*32))
end
local function saveCount()
    local ok,msg=M.SetTradeCrafts(selectedEntry and selectedEntry.recipe.id,tonumber(controls.count:GetText()))
    notice=ok and "Plan updated; materials recalculated." or msg;controls.count:ClearFocus();render()
end
render=function()
    if not frame or not frame:IsShown() or not M.account then return end
    local p=M.TradePlan();local ui=prefs();local result=M.EvaluateTradePlan(p,time());local results=ui.tab=="Results"
    controls.planTab:SetEnabled(results);controls.resultsTab:SetEnabled(not results)
    frame.TitleText:SetText(results and "Guild Market Tools - Results" or "Guild Market Tools - Crafting plan")
    -- Saved old Opportunities / Materials tabs now lead to the single editable plan.
    if not results then ui.tab="Plan" end
    if selectedEntry then local id=selectedEntry.recipe.id;selectedEntry=nil;for _,e in ipairs(p.entries) do if e.recipe.id==id then selectedEntry=e end end end
    local materials={};visibleItems={};for _,r in ipairs(result.materials) do materials[#materials+1]=r;visibleItems[r.id]=true end
    for _,v in ipairs(result.routes) do if v.route.method=="craft" then
        local quote=M.QuantityQuote(v.id,v.needed,time(),p.caps[v.id])
        materials[#materials+1]={id=v.id,needed=v.needed,owned=M.TradeOwned(v.id),routeOnly=true,route=v.route,quote=quote,cash=quote}
    end end
    if selected then local id=selected.id;selected=nil;for _,r in ipairs(materials) do if r.id==id then selected=r end end end
    summary:SetText(results and "Completed sales and remaining recorded stock" or
        (#p.entries==0 and "Your crafting plan is empty. Choose a learned recipe in Professions, then Plan craft." or
        #p.entries.." recipes  |  Cash needed: "..(result.complete and money(result.cash) or "incomplete").."  |  Est. profit: "..money(result.profit)))
    frame.hint:SetText(results and "Read invoices at the mailbox; ambiguous sales remain in Ledger for review." or "Choose recipes > buy materials > craft. Verified planned crafts are recorded automatically; review uncertain crafts in Ready to sell.")
    recipePane:SetShown(not results);materialPane:SetShown(not results);frame.resultsPane:SetShown(results)
    recipeInfo:SetShown(not results);materialInfo:SetShown(not results)
    controls.count:SetShown(not results);controls.count.label:SetShown(not results)
    for _,key in ipairs({"apply","remove","production","buy","refresh","cancel","advanced"}) do controls[key]:SetShown(not results) end
    controls.invoices:SetShown(results);controls.ledger:SetShown(results)
    local expanded=not results and ui.advanced==true
    frame.advancedPanel:SetShown(expanded)
    local height=expanded and 750 or 650;frame:SetHeight(height)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight();if type(w)=="number" and type(h)=="number" then frame:SetScale(math.min(1,(w-20)/1040,(h-20)/height)) end
    frame.notes:ClearAllPoints();frame.notes:SetPoint("TOPLEFT",16,expanded and -682 or -582)
    controls.advanced:SetText(ui.advanced and "Hide advanced options" or "Advanced options")
    controls.apply:SetEnabled(selectedEntry~=nil);controls.remove:SetEnabled(selectedEntry~=nil);controls.production:SetEnabled(selectedEntry~=nil)
    controls.buy:SetEnabled(selected~=nil and not selected.routeOnly and not selected.cash.vendor)
    if not results then
        drawRows(recipePane,p.entries,{{"Planned recipe",290},{"Crafts",68},{"Output",70}},recipeWidgets,selectedEntry,
            function(e) return {e.recipe.name,e.crafts,e.crafts*(e.recipe.count or 1)} end,
            function(e) selectedEntry=e;controls.count:SetText(tostring(e.crafts)) end)
        drawRows(materialPane,materials,{{"Shared materials",235},{"Need",56},{"Bags",56},{"Buy cost",125}},materialWidgets,selected,
            function(r) return {(r.routeOnly and "[Craft] " or "")..name(r.id),r.needed,r.owned or "?",r.routeOnly and "Intermediate" or r.cash.complete and money(r.cash.cost) or "Refresh"} end,
            function(r) selected=r;controls.cap:SetText(tostring((p.caps[r.id] or 0)/10000)) end)
        recipeInfo:SetText(selectedEntry and selectedEntry.recipe.name or "Select a planned recipe to edit its craft count.")
        local r=selected
        materialInfo:SetText(r and (name(r.id).."\n"..(r.routeOnly and "Craft this intermediate before the final recipes." or r.cash.vendor and "Vendor material - buy from a supplier." or r.cash.complete and ("To buy: "..r.cash.needed.." | Whole-stack excess: "..(r.cash.excess or 0)) or r.cash.reason or "Refresh this plan's prices.")) or "Select a material to inspect it or open its AH listings.\nBag stock is deducted once across the whole plan.")
        controls.setup:SetText(p.includeSetup==false and "Setup costs: OFF" or "Setup costs: ON")
        frame.notes:SetText("Replacement cost: "..(result.complete and money(result.cost) or "incomplete").." | "..(result.withinBudget and "Within budget" or "Check prices / budget")..". Asking prices do not guarantee sales."..(#result.warnings>0 and ("\n"..#result.warnings.." price / requirement issues - hover here for details.") or ""))
        frame.notesArea.warnings=result.warnings
    else
        local t=M.TradeResults()
        drawRows(frame.resultsPane,t.items,{{"Item / variant",220},{"Sold",48},{"Left",48},{"Realized P/L",150}},widgets,nil,
            function(r) return {r.name,r.sold,r.stock,money(r.profit)} end,function(r)
                notice=r.name..": net proceeds "..money(r.revenue).." | Sold cost "..money(r.cost).." | Stock cost "..money(r.stockCost)..
                    " | Avg purchase-to-record "..(r.averageHours and string.format("%.1fh",r.averageHours) or "--")
            end)
        local lines={"Net sale proceeds: "..money(t.revenue),"Realized profit after logged expenses: "..money(t.profit),
            "Invoice-backed profit: "..money(t.invoiceProfit).." | Manual / legacy: "..money(t.manualProfit),
            "Unsold cost basis: "..money(t.stockCost).." | Lost deposits: "..money(t.fees),
            "Excluded for review: "..t.reviewCount.." lots (recorded cost "..money(t.reviewCost)..")",
            "Item P/L excludes unallocated expenses. Invoice profit excludes returned deposits. Only recorded transactions included."}
        for _,v in ipairs(M.invoiceReview or {}) do lines[#lines+1]=v.name..": "..v.status end
        frame.resultsText:SetText(table.concat(lines,"\n\n"));frame.resultsText:SetShown(true)
        frame.notesArea.warnings=nil
        frame.notes:SetText("Lost auction deposits are entered manually in the fee controls below.")
    end
    frame.resultsText:SetShown(results)
    for _,key in ipairs({"fee","undoFee"}) do controls[key]:SetShown(results) end
    controls.feeAmount:SetShown(results);controls.feeAmount.label:SetShown(results)
    status:SetText(statusText())
end
function M.ShowWorkspace(tab,recipe)
    if M.HideStock then M.HideStock() end
    if not M.account then return end
    if M.HideMarket then M.HideMarket() end;if M.HideAlchemy then M.HideAlchemy() end;if M.HideVendor then M.HideVendor() end
    prefs().tab=tab=="Results" and "Results" or "Plan"
    if recipe then for _,e in ipairs(M.TradePlan().entries) do if e.recipe.id==recipe.id then selectedEntry=e end end end
    if not frame then
        frame=M.UI.Window("GuildMarketWorkspace");frame:SetSize(1040,750);frame:SetPoint("RIGHT",UIParent,"RIGHT",-12,0);frame:SetFrameStrata("DIALOG")
        local w,h=UIParent:GetWidth(),UIParent:GetHeight();if type(w)=="number" and type(h)=="number" then frame:SetScale(math.min(1,(w-20)/1040,(h-20)/750)) end
        frame.TitleText:SetText("Guild Market Tools - Crafting plan")
        frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton");frame:SetScript("OnDragStart",frame.StartMoving);frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
        button("Professions",16,-34,140,function() frame:Hide();M.ShowAlchemy() end)
        controls.planTab=button("Crafting plan",166,-34,150,function() prefs().tab="Plan";render() end)
        controls.resultsTab=button("Results",326,-34,110,function() prefs().tab="Results";render() end)
        button("Spread finder",546,-34,90,function() M.ShowSpreads() end)
        button("Ready to sell",446,-34,96,function() frame:Hide();M.ShowStock() end)
        button("Deals / history",646,-34,150,function() frame:Hide();M.OpenTab("Deals") end)
        button("Vendor deals",806,-34,150,function() frame:Hide();M.ShowVendor() end)
        summary=M.UI.Text(frame,16);summary:SetPoint("TOPLEFT",16,-82);summary:SetSize(1008,26)
        frame.hint=M.UI.Text(frame,12);frame.hint:SetPoint("TOPLEFT",16,-115);frame.hint:SetWidth(1008)
        controls.refresh=button("Refresh plan prices",16,-144,180,refreshPrices)
        controls.cancel=button("Cancel refresh",206,-144,130,function() M.CancelRecipeRefresh();notice="Refresh cancelled.";render() end)
        recipePane=pane(0,480);materialPane=pane(496,528)
        frame.resultsPane=pane(0,540);frame.resultsPane:SetHeight(350);frame.resultsPane.gmtScroll:SetHeight(270)
        frame.resultsText=M.UI.Text(frame,13);frame.resultsText:SetPoint("TOPLEFT",570,-200);frame.resultsText:SetSize(440,300)
        recipeInfo=M.UI.Text(frame,13);recipeInfo:SetPoint("TOPLEFT",16,-458);recipeInfo:SetSize(460,22)
        materialInfo=M.UI.Text(frame,12);materialInfo:SetPoint("TOPLEFT",512,-458);materialInfo:SetSize(490,52)
        controls.count=numberField("Crafts",20,-486,65,1);frame.count=controls.count
        controls.count:SetScript("OnEnterPressed",saveCount)
        controls.apply=button("Apply",98,-506,72,saveCount)
        controls.remove=button("Remove recipe",180,-506,120,function()
            local ok,msg=M.RemoveTradeRecipe(selectedEntry and selectedEntry.recipe.id);notice=ok and "Recipe removed from the plan." or msg;selectedEntry=nil;render()
        end)
        controls.production=button("Record crafts...",310,-506,150,function() if selectedEntry then M.ShowCraftCosts(selectedEntry.recipe,selectedEntry.crafts) end end)
        controls.buy=button("Open material AH",512,-518,180,openMaterial)
        controls.advanced=button("Advanced options",16,-550,190,function() prefs().advanced=not prefs().advanced;render() end)
        controls.invoices=button("Read invoices",16,-550,150,function() if not M.mailOpen then notice="Open the mailbox first." else local _,msg=M.ReadTradeInvoices();notice=msg end;render() end)
        controls.ledger=button("Open ledger",180,-550,150,function() frame:Hide();M.OpenTab("Ledger") end)
        controls.feeAmount=numberField("Lost deposit (gold)",570,-540,110,0)
        controls.fee=button("Log fee",700,-560,90,function() local v=tonumber(controls.feeAmount:GetText());if v then M.RecordTradeExpense(math.floor(v*10000),"Expired / cancelled deposit (manual)") end;render() end)
        controls.undoFee=button("Undo last fee",800,-560,120,function() if M.UndoTradeExpense then local _,msg=M.UndoTradeExpense();notice=msg else table.remove(M.account.tradeExpenses or {}) end;render() end)
        advanced=CreateFrame("Frame",nil,frame);frame.advancedPanel=advanced;advanced:SetPoint("TOPLEFT",0,-580);advanced:SetSize(1024,92)
        controls.budget=numberField("Budget (g)",20,0,90,M.TradePlan().budget/10000)
        controls.reserve=numberField("Keep (g)",120,0,90,M.TradePlan().reserve/10000)
        controls.share=numberField("Market share %",230,0,105,M.TradePlan().share*100)
        controls.days=numberField("Stock days",345,0,80,M.TradePlan().days)
        button("Save limits",440,-20,110,function()
            local a,b,c,d=tonumber(controls.budget:GetText()),tonumber(controls.reserve:GetText()),tonumber(controls.share:GetText()),tonumber(controls.days:GetText())
            if a and b and c and d and a>=0 and a<=100000 and b>=0 and b<=100000 and c>0 and c<=100 and d>0 and d<=30 then
                local p=M.TradePlan();p.budget=math.floor(a*10000);p.reserve=math.floor(b*10000);p.share=c/100;p.days=d;notice="Planning limits saved."
            else notice="Invalid limits: gold 0-100000, share above 0 up to 100%, days above 0 up to 30." end;render()
        end)
        controls.setup=button("Toggle setup costs",570,-20,160,function() local p=M.TradePlan();p.includeSetup=p.includeSetup==false;render() end)
        controls.suggest=button("Suggest crafts",740,-20,140,function() if selectedEntry then local v=M.RecommendTrade(selectedEntry.recipe,time());controls.count:SetText(tostring(v.crafts));notice=v.reason.." Review the count, then Apply." else notice="Select a planned recipe first." end;render() end)
        controls.cap=numberField("Selected material cap / unit (g)",20,-46,190,0)
        button("Set cap",220,-66,90,function() local n=tonumber(controls.cap:GetText());if selected and n and n>=0 and n<=100000 then M.TradePlan().caps[selected.id]=n>0 and math.floor(n*10000) or nil;notice="Planning cap saved; verify native AH purchase prices separately." else notice="Select a material and enter a non-negative cap." end;render() end)
        button("Route: auto / buy / craft",330,-66,220,function() if selected then local p=M.TradePlan();local v=p.routes[selected.id];p.routes[selected.id]=v=="buy" and "craft" or v=="craft" and "auto" or "buy";notice="Material route: "..p.routes[selected.id] end;render() end)
        button("Record intermediate...",570,-66,180,function() if selected and selected.routeOnly then M.ShowCraftCosts(selected.route.recipe,selected.route.crafts) else notice="Select a [Craft] intermediate row first.";render() end end)
        advanced=nil
        frame.notesArea=CreateFrame("Frame",nil,frame);frame.notesArea:EnableMouse(true)
        frame.notesArea:SetScript("OnEnter",function(self) if self.warnings and #self.warnings>0 then GameTooltip:SetOwner(self,"ANCHOR_TOP");GameTooltip:SetText("Plan issues");for _,warning in ipairs(self.warnings) do GameTooltip:AddLine(warning,1,.85,.5,true) end;GameTooltip:Show() end end)
        frame.notesArea:SetScript("OnLeave",function() GameTooltip:Hide() end)
        frame.notes=M.UI.Text(frame,12);frame.notes:SetPoint("TOPLEFT",16,-682);frame.notes:SetSize(1008,26);frame.notesArea:SetAllPoints(frame.notes)
        status=M.UI.Text(frame,12);status:SetPoint("BOTTOMLEFT",16,8);status:SetSize(1008,30)
        local elapsed=0;frame:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+dt;if elapsed>=.5 then elapsed=0;status:SetText(statusText()) end end)
        frame:SetScript("OnShow",function() render() end)
        table.insert(UISpecialFrames,"GuildMarketWorkspace")
    end
    if selectedEntry then controls.count:SetText(tostring(selectedEntry.crafts)) end
    frame:Show();render()
end
M.RefreshWorkspace=render
M.HideWorkspace=function() if frame then frame:Hide() end end
SLASH_GMTPLAN1="/gmplan";SlashCmdList.GMTPLAN=function() M.ShowWorkspace("Plan") end
local changes=CreateFrame("Frame");changes:RegisterEvent("BAG_UPDATE_DELAYED");changes:RegisterEvent("OWNED_AUCTIONS_UPDATED");changes:RegisterEvent("GET_ITEM_INFO_RECEIVED")
local queued=false
changes:SetScript("OnEvent",function(_,event,id,success)
    if event=="GET_ITEM_INFO_RECEIVED" and (not success or not visibleItems[id]) then return end
    if queued or not frame or not frame:IsShown() then return end
    queued=true;C_Timer.After(.3,function() queued=false;render() end)
end)
