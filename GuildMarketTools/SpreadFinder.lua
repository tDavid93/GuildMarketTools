local M=GuildMarketTools
local function valid(n) return type(n)=="number" and n==n and n>=0 and n<1e12 end
function M.SpreadSettings()
    M.account.spread=M.account.spread or {minProfit=50000,minROI=20,budget=250000,reserve=500000,maxUnits=100}
    return M.account.spread
end
function M.SetSpreadSettings(p)
    if not p or not valid(p.minProfit) or not valid(p.minROI) or p.minROI>1000 or not valid(p.budget)
        or not valid(p.reserve) or not valid(p.maxUnits) or p.maxUnits<1 or p.maxUnits>10000 or p.maxUnits%1~=0 then return false end
    M.account.spread={minProfit=p.minProfit,minROI=p.minROI,budget=p.budget,reserve=p.reserve,maxUnits=p.maxUnits};return true
end
-- Sweep complete price levels. Every cheaper unit is paid for; grouped item
-- supply remains individually purchasable. Next ask is a scenario, not a sale.
function M.SpreadCandidates(now,options)
    local p=options or M.SpreadSettings();local out={};local eligible=0
    local cash=GetMoney and GetMoney() or 0
    local budget=math.min(p.budget,math.max(0,cash-p.reserve))
    local fee=1-(M.settings.fee or 5)/100;local deposit=M.settings.deposit or 0
    for id,snapshot in pairs(M.current or {}) do
        local item=M.market.items[id]
        if item and not item.needsPriceRefresh and snapshot.full and now>=snapshot.time and now-snapshot.time<=300 then
            eligible=eligible+1
            local d=M.DepthStats(snapshot);local cost,quantity=0,0;local best
            local reference,days=M.HistoryReference(item,now)
            local basis=reference and "Historical asks" or "Next ask only - demand unverified"
            for i=1,#d.levels-1 do
                local v=d.levels[i];cost=cost+v.price*v.quantity;quantity=quantity+v.quantity
                if cost>budget or quantity>p.maxUnits then break end
                local nextAsk=d.levels[i+1].price
                local target=math.floor(math.min(nextAsk,reference or nextAsk))
                local proceeds=math.floor(target*quantity*fee)
                local profit=proceeds-cost-deposit*quantity
                local stress=math.floor(target*.9*quantity*fee)-cost-deposit*quantity
                local roi=cost>0 and profit/cost*100 or 0
                if target>v.price and profit>=p.minProfit and roi>=p.minROI and stress>=0 then
                    local c={id=id,key=item.key,name=item.name,quantity=quantity,cost=cost,buyCap=v.price,
                        target=target,nextAsk=nextAsk,profit=profit,stress=stress,roi=roi,time=snapshot.time,
                        source=basis,historyDays=days,competition=d.units-quantity,
                        breakEven=math.ceil((cost+quantity*deposit)/(quantity*fee))}
                    if not best or c.profit>best.profit then best=c end
                end
            end
            if best then out[#out+1]=best end
        end
    end
    table.sort(out,function(a,b) if a.profit==b.profit then return a.id<b.id end return a.profit>b.profit end)
    return out,eligible,budget
end
-- User-requested, throttled refresh of tracked items and learned craft inputs /
-- outputs; no blind full-AH scan and no purchase or cancellation automation.
function M.SpreadRefreshIDs()
    local ids,seen={},{}
    local function add(id) if M.Positive(id) and not seen[id] then seen[id]=true;ids[#ids+1]=id end end
    for key in pairs(M.market.watch or {}) do local item=M.market.items[key];if item then add(item.key.itemID) end end
    for _,r in ipairs(M.TradeRecipes()) do
        if r.learned and not r.unsupported then add(r.itemID);for _,v in ipairs(r.mats or {}) do add(v.id) end end
    end
    table.sort(ids);return ids
end
local frame,widgets,fields,selected,notice=nil,{},{},nil,""
local function money(v) return string.format("%s%.2fg",v<0 and "-" or "",math.abs(v)/10000) end
local render
render=function()
    if not frame or not frame:IsShown() then return end
    local rows,n,budget=M.SpreadCandidates(time())
    frame.status:SetText(n.." fresh complete items | "..#rows.." scenarios | Available position budget: "..money(budget).."\n"..notice)
    local match
    for _,r in ipairs(rows) do if selected and selected.id==r.id then match=r end end;selected=match
    M.UI.Headers(frame,{{"Item",260},{"Units",65},{"Buy total",100},{"Sell / unit",105},{"Est. profit",105},{"ROI",70},{"-10% price",110}},-150)
    local visible=M.UI.Page(frame,rows,render)
    for i,r in ipairs(visible) do
        local b=M.UI.Row(frame.content,widgets,i,{{"Item",260},{"Units",65},{"Buy total",100},{"Sell / unit",105},{"Est. profit",105},{"ROI",70},{"-10% price",110}},
            {r.name,r.quantity,money(r.cost),money(r.target),money(r.profit),string.format("%.0f%%",r.roi),money(r.stress)},selected==r)
        b:SetScript("OnClick",function() selected=r;render() end)
    end
    for i=#visible+1,#widgets do widgets[i]:Hide() end
    frame.content:SetHeight(math.max(1,#visible*32))
    frame.detail:SetText(selected and (selected.name.." | Buy at most "..selected.quantity.." units up to "..money(selected.buyCap).." each; total "..money(selected.cost)..
        "\nBreak-even: "..money(selected.breakEven).." / unit | Remaining competing supply: "..selected.competition.." | "..selected.source..
        "\nAll bought units must sell for the displayed profit. Refresh depth before buying; stop if prices change.") or
        "Select a scenario for its buy ceiling and break-even. No results? Refresh tracked items or add an item to Watchlist.\nEach row uses the same budget independently. Do not buy every row as one basket.")
end
function M.ShowSpreads()
    if not M.account then return end
    if not frame then
        frame=M.UI.Window("GuildMarketSpreads");frame:SetSize(940,620);frame:SetPoint("CENTER");
        local w,h=UIParent:GetWidth(),UIParent:GetHeight();if type(w)=="number" and type(h)=="number" then frame:SetScale(math.min(1,(w-20)/940,(h-20)/620)) end
        frame.TitleText:SetText("Guild Market Tools - Spread finder")
        frame:SetMovable(true);frame:EnableMouse(true);frame:RegisterForDrag("LeftButton");frame:SetScript("OnDragStart",frame.StartMoving);frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
        table.insert(UISpecialFrames,"GuildMarketSpreads")
        local function button(label,x,y,w,fn)
            local b=CreateFrame("Button",nil,frame,"UIPanelButtonTemplate");b:SetPoint("TOPLEFT",x,y);b:SetSize(w,24);b:SetText(label);M.UI.Button(b);b:SetScript("OnClick",fn);return b
        end
        local p=M.SpreadSettings()
        for i,v in ipairs({{"minProfit","Min profit (g)",10000},{"minROI","Min ROI %",1},{"budget","Max position (g)",10000},{"reserve","Keep cash (g)",10000},{"maxUnits","Max units",1}}) do
            local x=16+(i-1)*155;local label=M.UI.Text(frame,12);label:SetPoint("TOPLEFT",x,-38);label:SetText(v[2])
            local e=CreateFrame("EditBox",nil,frame,"InputBoxTemplate");e:SetPoint("TOPLEFT",x,-58);e:SetSize(130,24);e:SetAutoFocus(false);e:SetText(tostring(p[v[1]]/v[3]));fields[v[1]]={edit=e,scale=v[3]}
            e:SetScript("OnEscapePressed",e.ClearFocus)
        end
        button("Apply",800,-58,100,function()
            local p={};for k,v in pairs(fields) do local n=tonumber(v.edit:GetText());p[k]=n and n*v.scale;v.edit:ClearFocus() end
            notice=M.SetSpreadSettings(p) and "Limits saved." or "Invalid limits.";render()
        end)
        button("Refresh tracked items",16,-94,190,function()
            local ids=M.SpreadRefreshIDs()
            if #ids==0 then notice="Add items to Watchlist or open your profession first.";render();return end
            local ok,msg=M.RefreshTradeItems(ids,function(text) notice=text;render() end);notice=msg or (ok and "Refresh queued." or "Cannot refresh.");render()
        end)
        button("Cancel refresh",216,-94,125,function() M.CancelRecipeRefresh();notice="Refresh cancelled.";render() end)
        button("Selected depth",351,-94,135,function() if selected then M.ShowMarketDepth(selected.key) end end)
        button("Results",496,-94,100,function() M.ShowWorkspace("Results") end)
        frame.status=M.UI.Text(frame,12);frame.status:SetPoint("TOPLEFT",16,-123);frame.status:SetWidth(900)
        local scroll=CreateFrame("ScrollFrame",nil,frame,"UIPanelScrollFrameTemplate");frame.gmtScroll=scroll;scroll:SetPoint("TOPLEFT",16,-180);scroll:SetSize(890,270)
        frame.content=CreateFrame("Frame",nil,scroll);frame.content:SetSize(875,1);scroll:SetScrollChild(frame.content)
        frame.detail=M.UI.Text(frame,13);frame.detail:SetPoint("TOPLEFT",16,-464);frame.detail:SetSize(900,80)
        local foot=M.UI.Text(frame,12);foot:SetPoint("TOPLEFT",16,-550);foot:SetWidth(900);foot:SetText("Estimated profit, not realized income. Includes AH cut and Settings relist reserve. 10% price-drop test required.\nOnly complete depth up to 5 minutes old. Demand and selling time are not inferred from disappearing listings.")
        local elapsed=0;frame:SetScript("OnUpdate",function(_,dt) elapsed=elapsed+dt;if elapsed>=1 then elapsed=0;render() end end)
    end
    frame:Show();render()
end
SLASH_GMTSPREAD1="/gmspread";SlashCmdList.GMTSPREAD=function() M.ShowSpreads() end
