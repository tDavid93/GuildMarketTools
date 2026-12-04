local M=GuildMarketTools
local function whole(n) return M.Positive(n) and n%1==0 and n<=100000 end
local function clone(t) if type(t)~="table" then return t end local r={} for k,v in pairs(t) do r[k]=clone(v) end return r end
function M.TradePlan()
    M.account.tradePlan=M.account.tradePlan or {entries={},routes={},caps={},budget=100000,reserve=100000,share=.05,days=2}
    return M.account.tradePlan
end
function M.TradeRecipes()
    local out,seen={},{}
    for _,p in pairs(M.account.professions or {}) do for _,r in pairs(p.recipes or {}) do
        if not seen[r.id] then out[#out+1]=r;seen[r.id]=true end
    end end
    for _,r in pairs(M.account.alchemy or {}) do if not seen[r.id] then out[#out+1]=r end end
    table.sort(out,function(a,b) return (a.name or "")<(b.name or "") end)
    return out
end
function M.AddTradeRecipe(r,n)
    if not r or not r.learned or r.unsupported or not whole(r.count) or not whole(n) or not r.itemID then return false,"Choose a learned, supported recipe and a whole craft count." end
    local p=M.TradePlan()
    for _,e in ipairs(p.entries) do if e.recipe.id==r.id then
        if not whole(e.crafts+n) then return false,"Craft count too large." end
        e.crafts=e.crafts+n;return true
    end end
    p.entries[#p.entries+1]={recipe=clone(r),crafts=n};return true
end
function M.SetTradeCrafts(id,n)
    if not whole(n) then return false,"Enter a whole craft count from 1 to 100000." end
    for _,e in ipairs(M.TradePlan().entries) do if e.recipe.id==id then e.crafts=n;return true end end
    return false,"Select a recipe in the plan."
end
function M.RemoveTradeRecipe(id)
    for i,e in ipairs(M.TradePlan().entries) do if e.recipe.id==id then table.remove(M.TradePlan().entries,i);return true end end
    return false,"Select a recipe in the plan."
end
function M.TradeSnapshot(id)
    local best,key
    for k,s in pairs(M.current or {}) do
        local item=M.market.items[k];local ik=item and item.key
        if (ik and ik.itemID==id and (ik.itemSuffix or 0)==0 and (ik.battlePetSpeciesID or 0)==0)
            or k==tostring(id)..":0:0:0" then
            if not best or s.time>best.time then best=s;key=ik or {itemID=id} end
        end
    end
    return best,key
end
-- Non-commodity listings are indivisible stacks. Charge the whole stack,
-- expose excess, and never multiply one cheap unit across the entire demand.
function M.QuantityQuote(id,quantity,now,cap)
    local q={id=id,needed=quantity,filled=0,cost=0,excess=0,complete=false}
    if quantity==0 then q.complete=true;return q end
    if not whole(quantity) then q.reason="Invalid quantity";return q end
    local vendor=M.VendorMaterial and M.VendorMaterial(id)
    if vendor then
        q.vendor=true
        if not M.Positive(vendor.price) then q.reason="Vendor price unknown";return q end
        if cap and vendor.price>cap then q.reason="Above price cap";return q end
        q.cost=vendor.price*quantity;q.filled=quantity;q.complete=true;return q
    end
    local s=M.TradeSnapshot(id)
    if not s or now-s.time<0 or now-s.time>300 then q.reason="Refresh AH depth";return q end
    local rows={};for _,r in ipairs(s.rows or {}) do if not r.own and M.Positive(r.price) and whole(r.quantity) then rows[#rows+1]=r end end
    table.sort(rows,function(a,b) return a.price<b.price end)
    for _,r in ipairs(rows) do
        if q.filled>=quantity then break end
        if not cap or r.price<=cap then
            local take=r.auctionID and not r.grouped and r.quantity or math.min(r.quantity,quantity-q.filled)
            q.filled=q.filled+take;q.cost=q.cost+take*r.price;q.highest=r.price
        end
    end
    q.excess=math.max(0,q.filled-quantity);q.shortage=math.max(0,quantity-q.filled)
    q.complete=q.shortage==0 and s.full==true
    q.reason=not s.full and "Partial AH depth" or q.shortage>0 and "Not enough stock within cap" or nil
    return q
end
local function merge(a,b,factor) for id,n in pairs(b) do a[id]=(a[id] or 0)+n*(factor or 1) end end
local function needs(r,n,setup)
    local out={}
    for _,v in ipairs(r.mats or {}) do if not whole(v.count) then return nil end;out[v.id]=(out[v.id] or 0)+v.count*n end
    if setup and M.RecipeSetup then for _,v in ipairs(M.RecipeSetup(r) or {}) do out[v.id]=(out[v.id] or 0)+v.count end end
    return out
end
function M.ResolveTradeItem(id,n,now,options,path,depth)
    options=options or {};path=path or {};depth=depth or 0
    local q=M.QuantityQuote(id,n,now,options.caps and options.caps[id])
    local buy={cost=q.complete and q.cost or nil,needs={[id]=n},steps={},method="buy",reason=q.reason}
    if path[id] or depth>=8 then return {needs={[id]=n},steps={},method="buy",reason="Recipe cycle / depth limit"} end
    local route=options.routes and options.routes[id] or "auto"
    -- Keep existing intermediates in the demand list so the shared inventory
    -- deduction can consume them. Do not silently craft a second set of bolts.
    if route=="auto" and options.useOwned and (M.TradeOwned(id) or 0)>0 then return buy end
    if route=="buy" or q.vendor then return buy end
    local best=route=="craft" and nil or buy
    path[id]=true
    for _,r in ipairs(options.recipes or M.TradeRecipes()) do
        if r.itemID==id and r.learned and not r.unsupported and whole(r.count) and #(r.mats or {})>0
            and not (r.cooldownUntil and r.cooldownUntil>now) and not (M.RequirementsUnknown and M.RequirementsUnknown(r)) then
            local count=math.ceil(n/r.count);local required=needs(r,count,options.includeSetup~=false)
            if required then
                local candidate={cost=0,needs={},steps={},method="craft",recipe=r,crafts=count}
                for mat,qty in pairs(required) do
                    local c=M.ResolveTradeItem(mat,qty,now,options,path,depth+1)
                    merge(candidate.needs,c.needs)
                    for _,s in ipairs(c.steps) do candidate.steps[#candidate.steps+1]=s end
                    if c.cost and candidate.cost then candidate.cost=candidate.cost+c.cost else candidate.cost=nil;candidate.reason=c.reason end
                end
                candidate.steps[#candidate.steps+1]={recipe=r,crafts=count}
                if candidate.cost and (not best or not best.cost or candidate.cost<best.cost) then best=candidate end
            end
        end
    end
    path[id]=nil
    return best or {needs={[id]=n},steps={},method="craft",reason="No priced learned crafting route"}
end
function M.RecordedStock(id,n)
    local quantity,cost=0,0;local lots={}
    for _,lot in ipairs(M.account.ledger) do
        if lot.key.itemID==id and (lot.key.itemSuffix or 0)==0 and (lot.key.battlePetSpeciesID or 0)==0 then lots[#lots+1]=lot end
    end
    table.sort(lots,function(a,b) return a.time<b.time end)
    for _,lot in ipairs(lots) do local take=math.min(math.max(0,(M.Balance(lot))),n-quantity)
        if take>0 then quantity=quantity+take;cost=cost+take*lot.cost/lot.quantity end
    end
    return quantity,cost
end
function M.TradeOwned(id)
    local get=C_Item and C_Item.GetItemCount or GetItemCount
    if not get then return nil end
    local ok,n=pcall(get,id,false)
    return ok and type(n)=="number" and n>=0 and n or nil
end
function M.EvaluateTradePlan(plan,now)
    plan=plan or M.TradePlan()
    local out={materials={},routes={},steps={},needs={},cost=0,cash=0,revenue=0,complete=true,outputs={},warnings={}}
    local direct={};local recipes=M.TradeRecipes()
    for _,e in ipairs(plan.entries) do
        local r=e.recipe;local required=needs(r,e.crafts,plan.includeSetup~=false)
        local why=M.RequirementsUnknown and M.RequirementsUnknown(r)
        if not required or not r.learned or why or (r.cooldownUntil and r.cooldownUntil>now) then
            out.complete=false;out.warnings[#out.warnings+1]=r.name..": "..(why or "Recipe unavailable / cooldown")
        end
        if required then merge(direct,required) end
        out.outputs[r.itemID]=(out.outputs[r.itemID] or 0)+e.crafts*r.count
    end
    for id,n in pairs(direct) do
        local route=M.ResolveTradeItem(id,n,now,{routes=plan.routes,caps=plan.caps,recipes=recipes,includeSetup=plan.includeSetup,useOwned=true})
        out.routes[#out.routes+1]={id=id,needed=n,route=route}
        merge(out.needs,route.needs)
        for _,step in ipairs(route.steps) do out.steps[#out.steps+1]=step end
        if not route.cost then out.complete=false;out.warnings[#out.warnings+1]=(route.reason or "Missing cost").." ("..id..")" end
    end
    for id,n in pairs(out.needs) do
        local owned=M.TradeOwned(id);local use=math.min(n,owned or 0);local recorded,basis=M.RecordedStock(id,use)
        local q=M.QuantityQuote(id,n,now,plan.caps[id]);local cash=M.QuantityQuote(id,n-use,now,plan.caps[id])
        local row={id=id,needed=n,owned=owned,used=use,recorded=recorded,basis=recorded==use and basis or nil,quote=q,cash=cash}
        out.materials[#out.materials+1]=row;out.cost=out.cost+q.cost;out.cash=out.cash+cash.cost
        if not q.complete or not cash.complete or owned==nil then out.complete=false end
    end
    table.sort(out.materials,function(a,b) return a.id<b.id end)
    for id,n in pairs(out.outputs) do
        local q=M.QuantityQuote(id,1,now)
        if q.complete and not q.vendor and q.highest then
            out.revenue=out.revenue+q.highest*n*(1-(M.settings.fee or 5)/100)-(M.settings.deposit or 0)*n
        else out.complete=false;out.warnings[#out.warnings+1]="Refresh sale price ("..id..")" end
    end
    out.profit=out.complete and out.revenue-out.cost or nil
    local money=GetMoney and GetMoney() or 0
    out.withinBudget=out.complete and out.cash<=math.min(plan.budget,math.max(0,money-plan.reserve))
    return out
end
function M.TradeListed(id,now)
    local s=M.ownedTradeAuctions
    if not s or now-s.time>300 then return nil end
    return s.items[id] or 0
end
function M.RecommendTrade(r,now)
    if not r or not r.learned then return {crafts=0,reason="Recipe not learned"} end
    local p=M.TradePlan();local provider=M.AHledgerPrice and M.AHledgerPrice(r.itemID,now)
    if not provider or provider.stale or provider.snapshot or not provider.soldPerDay then return {crafts=0,reason="No fresh market sales estimate; choose a manual trial quantity"} end
    local owned=M.TradeOwned(r.itemID)
    if owned==nil then return {crafts=0,reason="Inventory unavailable"} end
    local listed=M.TradeListed(r.itemID,now)
    if listed==nil then return {crafts=0,reason="Open the AH Auctions tab to refresh your listed stock first"} end
    local target=math.floor(provider.soldPerDay*p.share*p.days)
    local n=math.min(100,math.floor(math.max(0,target-owned-listed)/r.count))
    if n==0 then return {crafts=0,reason="Target stock already met or market pace too low"} end
    local candidate={entries={{recipe=r,crafts=n}},routes=p.routes,caps=p.caps,budget=p.budget,reserve=p.reserve,includeSetup=p.includeSetup}
    local result=M.EvaluateTradePlan(candidate,now)
    if not result.profit or result.profit<(M.settings.minProfit or 0) or not result.withinBudget then return {crafts=0,reason="Incomplete prices, insufficient budget or profit below minimum"} end
    return {crafts=n,profit=result.profit,reason="Scenario: "..math.floor(p.share*100).."% market share for "..p.days.." days; not a sales forecast. Bags and your listed stock deducted."}
end
function M.TradeResults()
    local out={revenue=0,profit=0,stockCost=0,quantity=0,fees=0,invoiceProfit=0,invoiceRevenue=0,
        manualProfit=0,reviewCount=0,reviewCost=0,items={}}
    local byKey={}
    for _,lot in ipairs(M.account.ledger) do
        if lot.reviewRequired then out.reviewCount=out.reviewCount+1;out.reviewCost=out.reviewCost+lot.cost
        else
            local key=M.Key(lot.key);local row=byKey[key]
            if not row then row={id=key,name=lot.name,sold=0,revenue=0,cost=0,profit=0,stock=0,stockCost=0,invoiceProfit=0,manualProfit=0,wait=0};byKey[key]=row end
            local balance,profit,revenue=M.Balance(lot)
            row.stock=row.stock+balance;row.stockCost=row.stockCost+balance*lot.cost/lot.quantity
            out.quantity=out.quantity+balance;out.stockCost=out.stockCost+balance*lot.cost/lot.quantity
            out.profit=out.profit+profit;out.revenue=out.revenue+revenue
            for _,sale in ipairs(lot.sales or {}) do
                local cost=lot.cost*sale.quantity/lot.quantity;local gain=sale.net-cost
                row.sold=row.sold+sale.quantity;row.revenue=row.revenue+sale.net;row.cost=row.cost+cost;row.profit=row.profit+gain
                row.wait=row.wait+math.max(0,(sale.time or lot.time)-lot.time)*sale.quantity
                if sale.evidence=="invoice" then
                    row.invoiceProfit=row.invoiceProfit+gain;out.invoiceProfit=out.invoiceProfit+gain;out.invoiceRevenue=out.invoiceRevenue+sale.net
                else row.manualProfit=row.manualProfit+gain;out.manualProfit=out.manualProfit+gain end
            end
        end
    end
    for _,row in pairs(byKey) do row.averageHours=row.sold>0 and row.wait/row.sold/3600 or nil;out.items[#out.items+1]=row end
    table.sort(out.items,function(a,b) if a.profit==b.profit then return a.id<b.id end return a.profit>b.profit end)
    for _,f in ipairs(M.account.tradeExpenses or {}) do out.fees=out.fees+f.amount end
    out.profit=out.profit-out.fees;return out
end

local f=CreateFrame("Frame");f:RegisterEvent("OWNED_AUCTIONS_UPDATED")
f:SetScript("OnEvent",function()
    local api=C_AuctionHouse
    if not api or not api.GetNumOwnedAuctions or not api.GetOwnedAuctionInfo then return end
    local items={}
    for i=1,api.GetNumOwnedAuctions() do local r=api.GetOwnedAuctionInfo(i)
        if r and r.itemKey and (r.status==0 or Enum and Enum.AuctionStatus and r.status==Enum.AuctionStatus.Active) then
            items[r.itemKey.itemID]=(items[r.itemKey.itemID] or 0)+(r.quantity or 0)
        end
    end
    M.ownedTradeAuctions={time=time(),items=items}
end)
