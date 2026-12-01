local M=GuildMarketTools
local requested,lastResult
function M.FullScanBusy()
    if not requested then return false end
    local now=GetTime()
    if lastResult and now-lastResult>=5 then requested=nil;lastResult=nil;return false end
    -- A timeout is not proof of completion; stop our waiting queue instead.
    if now-requested>180 then
        if M.CancelRecipeRefresh then M.CancelRecipeRefresh() end
        M.SearchStatus="Full scan timed out / unknown. Close and reopen the AH before retrying."
    end
    return true
end
function M.PrepareAHAction()
    if M.FullScanBusy() then return false,"Waiting for another addon's full scan. Finish it first." end
    if M.PriceQueue and M.PriceQueue.active then return false,"Price refresh running. Cancel it before buying or browsing." end
    return true
end
if hooksecurefunc and C_AuctionHouse and C_AuctionHouse.ReplicateItems then
    hooksecurefunc(C_AuctionHouse,"ReplicateItems",function()
        requested=GetTime();lastResult=nil
        if M.CancelRecipeRefresh then M.CancelRecipeRefresh() end
        M.SearchStatus="External full scan detected; own searches paused."
    end)
end
local f=CreateFrame("Frame")
f:RegisterEvent("REPLICATE_ITEM_LIST_UPDATE");f:RegisterEvent("AUCTION_HOUSE_CLOSED")
f:SetScript("OnEvent",function(_,event)
    if event=="AUCTION_HOUSE_CLOSED" then requested=nil;lastResult=nil
    elseif requested then lastResult=GetTime() end
end)
