-- Keepbag: keeping protected items from being sold.
--
-- Two guards:
--  1. In Keepbag's window, at a vendor, a protected item can't be right-clicked (that is what
--     sells it): the window lays a guard over it that eats the click and says why (UI\Window.lua
--     asks Protect.Refuse). A left click still picks it up.
--  2. Whatever sells it anyway (the game's own bags, another addon's junk selling, a drag onto
--     the vendor), as soon as a protected item shows up on the vendor's buyback list it is
--     bought back, for the same money it was sold for, and chat says so. Only what was sold
--     during this visit is looked at, so an item protected after it was sold isn't bought back
--     behind the player's back.
local _, ns = ...
local Util = ns.Util

local Protect = {}
ns.Protect = Protect

-- The buyback list as it stood when last looked at: link -> how many entries have it
local known = {}

local function Entries()
    local list = {}
    local count = GetNumBuybackItems and GetNumBuybackItems() or 0
    for index = 1, count do
        list[index] = GetBuybackItemLink and GetBuybackItemLink(index) or false
    end
    return list
end

local function Remember()
    known = {}
    for _, link in ipairs(Entries()) do
        if link then known[link] = (known[link] or 0) + 1 end
    end
end

local function Name(link)
    return type(link) == "string" and (link:match("%[(.-)%]") and link) or "an item"
end

-- Looks for protected items new on the buyback list and buys them back, newest first
local busy = false
function Protect.Check()
    if busy or not ns.atMerchant or not ns.settings or not ns.settings.buyBack then return end
    local entries = Entries()
    local seen, fresh = {}, {}
    for index, link in ipairs(entries) do
        if link then
            seen[link] = (seen[link] or 0) + 1
            if seen[link] > (known[link] or 0) then fresh[#fresh + 1] = index end
        end
    end
    busy = true
    for i = #fresh, 1, -1 do
        local index = fresh[i]
        local link = entries[index]
        if ns.Data.IsProtected(Util.ItemKey(link)) then
            local _, _, price = GetBuybackItemInfo(index)
            if price and GetMoney and GetMoney() < price then
                ns.Print(Name(link) .. " is protected and was sold, but there isn't enough money to buy it back. It is on the vendor's Buyback tab.")
            else
                local ok = pcall(BuybackItem, index)
                if ok then
                    ns.Print(Name(link) .. " is protected: it was sold, so Keepbag bought it back.")
                else
                    ns.Print(Name(link) .. " is protected and was sold. Keepbag couldn't buy it back: it is on the vendor's Buyback tab.")
                end
            end
        end
    end
    busy = false
    Remember()
end

-- Said when a protected item is right-clicked in the window at a vendor
function Protect.Refuse(link)
    ns.Print(Name(link) .. " is protected, so it won't be sold. Take the protection off (Protect button) to sell it.")
end

ns.On("MERCHANT", function(open)
    if open then Remember() end
end)

local watcher = CreateFrame("Frame")
watcher:SetScript("OnEvent", function() Protect.Check() end)
ns.On("INIT", function()
    watcher:RegisterEvent("MERCHANT_UPDATE")
    watcher:RegisterEvent("BAG_UPDATE_DELAYED")
end)
