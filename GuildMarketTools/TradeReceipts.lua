local M=GuildMarketTools
local function valid(n) return type(n)=="number" and n==n and n>=0 and n<1e12 end
-- The native invoice has no stable auction ID. Repeated signatures are held
-- for review rather than silently posting the same sale twice after reload.
function M.InvoiceCandidate(v)
    if v.kind~="seller" or not v.name or not valid(v.money) or v.money<=0 or not valid(v.deposit)
        or not valid(v.fee) or not valid(v.gross) or not M.Positive(v.quantity) or v.quantity%1~=0
        or v.gross<v.fee or v.money~=v.gross-v.fee+v.deposit then return nil,"Incomplete / pending invoice" end
    local signature=table.concat({v.name,v.buyer or "",v.quantity,v.gross,v.deposit,v.fee},"|")
    return {signature=signature,name=v.name,quantity=v.quantity,net=v.money-v.deposit,time=time(),status="Review"}
end
function M.ApplyInvoice(v)
    if not v or not M.Positive(v.quantity) or v.quantity%1~=0 or not valid(v.net) or type(v.signature)~="string" then return false,"Invalid invoice" end
    M.account.tradeReceipts=M.account.tradeReceipts or {}
    if M.account.tradeReceipts[v.signature] then return false,"Already seen / repeated signature; reconcile manually in Ledger." end
    local lots,key,available={},nil,0
    for _,lot in ipairs(M.account.ledger) do
        if lot.name==v.name and lot.reviewRequired then return false,"Purchase quantity needs Ledger review first." end
        if lot.name==v.name and M.Balance(lot)>0 then
            local k=M.Key(lot.key)
            if key and key~=k then return false,"Ambiguous item variants; use Ledger." end
            key=k;lots[#lots+1]=lot;available=available+M.Balance(lot)
        end
    end
    if available<v.quantity then return false,"Not enough recorded stock; reconcile in Ledger." end
    table.sort(lots,function(a,b) return a.time<b.time end)
    local left,net=v.quantity,v.net
    for _,lot in ipairs(lots) do
        local n=math.min(left,(M.Balance(lot)))
        if n>0 then local amount=n==left and net or math.floor(v.net*n/v.quantity)
            M.Sale(lot,n,amount,v.time,"invoice");left=left-n;net=net-amount
        end
    end
    M.account.tradeReceipts[v.signature]={time=v.time,quantity=v.quantity,net=v.net}
    return true
end
function M.ReadTradeInvoices()
    M.invoiceReview={}
    if not GetInboxNumItems or not GetInboxInvoiceInfo or not GetInboxHeaderInfo or not M.account then return false,"Open your mailbox first." end
    local count=GetInboxNumItems();local grouped={}
    for i=1,count do
        local kind,name,buyer,bid,buyout,deposit,fee,delay,_,_,quantity=GetInboxInvoiceInfo(i)
        local _,_,_,_,money=GetInboxHeaderInfo(i)
        local v=M.InvoiceCandidate({kind=kind,name=name,buyer=buyer,gross=bid,money=money,deposit=deposit,fee=fee,quantity=quantity})
        if v then local group=grouped[v.signature] or {};grouped[v.signature]=group;group[#group+1]=v end
    end
    local imported=0
    for _,group in pairs(grouped) do
        local v=group[1]
        if M.account.tradeReceipts and M.account.tradeReceipts[v.signature] then v.status="Previously recorded"
        elseif #group>1 then v.status="Identical invoices: manual reconciliation required"
        else local ok,msg=M.ApplyInvoice(v);if ok then imported=imported+1;v.status="Recorded" else v.status=msg end end
        M.invoiceReview[#M.invoiceReview+1]=v
    end
    return true,"Recorded "..imported.." unambiguous sale invoices. Repeated / unmatched invoices need Ledger review."
end
function M.RecordTradeExpense(amount,reason)
    if not M.Positive(amount) or amount%1~=0 or type(reason)~="string" or reason=="" then return false end
    M.account.tradeExpenses=M.account.tradeExpenses or {}
    table.insert(M.account.tradeExpenses,{amount=amount,reason=reason,time=time()});return true
end
local f=CreateFrame("Frame");f:RegisterEvent("MAIL_SHOW");f:RegisterEvent("MAIL_INBOX_UPDATE");f:RegisterEvent("MAIL_CLOSED")
local opened=false
f:SetScript("OnEvent",function(_,event)
    if event=="MAIL_SHOW" then opened=true elseif event=="MAIL_CLOSED" then opened=false end
    -- Capture only on user request from Results; never alter mail or collect money.
    M.mailOpen=opened
end)
