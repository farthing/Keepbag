-- Keepbag: selling the junk at a vendor (0.10.12; the owner: "i want us to incorporate junk
-- selling into the addon", in place of the junk-selling addon they ran beside Keepbag, which
-- knew nothing of Keepbag's own junk marks and so left marked items unsold).
--
-- What is sold is exactly what wears Keepbag's junk coin and has a price: grey items that sell,
-- plus what the player marked as junk, less the greys they chose to keep. A protected item is
-- never junk (Data.IsJunk), so it is never sold here.
--
--   Options > General > Junk > "Sell junk when a vendor opens"  (off unless switched on)
--   /kb selljunk                                                 at a vendor, whenever
--
-- Selling is the game's own right click on the item with a vendor open
-- (C_Container.UseContainerItem). The game takes a moment over each stack (its slot is marked
-- as moving until the vendor has it), so the bags are looked at again every STEP seconds and
-- what is still there and free is sold then, until nothing is left, the vendor is closed, or
-- the same stacks stay put (a vendor that won't take them).
--
-- Good to know: a vendor keeps only the last 12 things sold on its Buyback tab.
local _, ns = ...

local Sell = {}
ns.Sell = Sell

local STEP = 0.3       -- seconds between looks at the bags
local MAX_STALLS = 8   -- looks with nothing sold before giving up (about 2.5 s)
local MAX_PASSES = 80  -- looks in all, whatever happens

-- What a vendor pays for one of an item; 0 when the game doesn't say
local function Price(item)
    if not (C_Item and C_Item.GetItemInfo) then return 0 end
    local price = select(11, C_Item.GetItemInfo(item.link or item.id))
    return type(price) == "number" and price or 0
end

-- The junk that can be sold: each { bag, slot, value (copper, the whole stack), locked }, and
-- what it comes to
function Sell.List()
    local list, total = {}, 0
    for _, slot in ipairs(ns.Bags.Read()) do
        local item = slot.item
        if item and item.junk and not item.protected and not item.noValue and slot.bag ~= ns.Bags.KEYRING then
            local value = Price(item) * (item.count or 1)
            if value > 0 then
                list[#list + 1] = { bag = slot.bag, slot = slot.slot, value = value, locked = item.locked }
                total = total + value
            end
        end
    end
    return list, total
end

local job -- the sale under way: { count, total (as it started), passes, stalls, left, auto }

local function Money(copper)
    return ns.Window and ns.Window.MoneyText and ns.Window.MoneyText(copper) or (copper .. "c")
end

local function Finish()
    local run = job
    job = nil
    if not run then return end
    local list, total = Sell.List()
    local sold, earned = run.count - #list, run.total - total
    if sold > 0 and earned > 0 then
        ns.Print(("Sold %d junk %s for %s."):format(sold, sold == 1 and "stack" or "stacks", Money(earned)))
    end
    if #list > 0 and ns.atMerchant then
        ns.Print(("%d junk %s not sold: this vendor wouldn't take %s."):format(#list,
            #list == 1 and "stack was" or "stacks were", #list == 1 and "it" or "them"))
    end
end

local function Step()
    local run = job
    if not run then return end
    if not ns.atMerchant then return Finish() end
    local list = Sell.List()
    if #list == 0 then return Finish() end
    run.passes = run.passes + 1
    if #list < run.left then run.stalls = 0 else run.stalls = run.stalls + 1 end
    run.left = #list
    if run.stalls > MAX_STALLS or run.passes > MAX_PASSES then return Finish() end
    -- (something in the player's hand: a click on an item now would swap it in; wait)
    if not (GetCursorInfo and GetCursorInfo() ~= nil) then
        for _, entry in ipairs(list) do
            if not entry.locked then C_Container.UseContainerItem(entry.bag, entry.slot) end
        end
    end
    C_Timer.After(STEP, Step)
end

-- Sells the junk. auto: started by a vendor opening (says nothing when there is nothing to
-- sell or no vendor).
function Sell.Run(auto)
    if job then return true end
    if not ns.atMerchant then
        if not auto then ns.Print("Open a vendor first: junk is sold to a vendor.") end
        return false
    end
    if not (C_Container and C_Container.UseContainerItem) then return false end
    local list, total = Sell.List()
    if #list == 0 then
        if not auto then ns.Print("There is no junk in your bags to sell.") end
        return false
    end
    job = { count = #list, total = total, passes = 0, stalls = 0, left = #list + 1, auto = auto and true or false }
    Step()
    return true
end

-- (for the tests) whether a sale is under way
function Sell.Running() return job ~= nil end

ns.On("MERCHANT", function(open)
    if not open then
        if job then Finish() end
        return
    end
    if not (ns.settings and ns.settings.sellJunk) then return end
    -- (a moment later: the vendor's window and the bags are settled by then)
    C_Timer.After(STEP, function()
        if ns.atMerchant and ns.settings.sellJunk then Sell.Run(true) end
    end)
end)
