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

-- The buyback list as it stood when last looked at: each entry's link, how many and the price
-- in one word, oldest sale first
local known = {}

local function Entries()
    local list = {}
    local count = GetNumBuybackItems and GetNumBuybackItems() or 0
    for index = 1, count do
        list[index] = GetBuybackItemLink and GetBuybackItemLink(index) or false
    end
    return list
end

local function Words(entries)
    local words = {}
    for index, link in ipairs(entries) do
        local _, _, price, quantity
        if GetBuybackItemInfo then _, _, price, quantity = GetBuybackItemInfo(index) end
        words[index] = tostring(link) .. " " .. tostring(quantity) .. " " .. tostring(price)
    end
    return words
end

local function Remember()
    known = Words(Entries())
end

-- Which entries are new since the list was last looked at: { [index] = true }. The ones known
-- are still in the same order; a sale goes to the end, and past 12 it pushes the oldest off the
-- front. (Until now entries were only counted, link by link: with one of the same thing pushed
-- off as the protected one came on, the count stayed the same and the sale went unseen.)
local function New(entries)
    local new, from = {}, 1
    for index, word in ipairs(Words(entries)) do
        local at = from
        while known[at] and known[at] ~= word do at = at + 1 end
        if known[at] then from = at + 1 else new[index] = true end
    end
    return new
end

-- Whether a bag for anything has a free slot
local function Room()
    if not (C_Container and C_Container.GetContainerNumFreeSlots) then return true end
    for bag = 0, NUM_BAG_SLOTS or 4 do
        local free, kind = C_Container.GetContainerNumFreeSlots(bag)
        if (free or 0) > 0 and (kind or 0) == 0 then return true end
    end
    return false
end

local function Name(link)
    return type(link) == "string" and (link:match("%[(.-)%]") and link) or "an item"
end

-- Looks for protected items new on the buyback list and buys them back, newest first
local busy = false
function Protect.Check()
    if busy or not ns.atMerchant or not ns.settings or not ns.settings.buyBack then return end
    local entries = Entries()
    local new = New(entries)
    busy = true
    for index = #entries, 1, -1 do
        local link = entries[index]
        if new[index] and link and ns.Data.IsProtected(Util.ItemKey(link)) then
            local _, _, price = GetBuybackItemInfo(index)
            if price and GetMoney and GetMoney() < price then
                ns.Print(Name(link) .. " is protected and was sold, but there isn't enough money to buy it back. It is on the vendor's Buyback tab.")
            else
                local room = Room()
                local ok = pcall(BuybackItem, index)
                if ok and not room then
                    ns.Print(Name(link) .. " is protected and was sold, and your bags are full. If it didn't come back, it is on the vendor's Buyback tab.")
                elseif ok then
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
