-- Keepbag: Junk Seller. Selling the junk at a vendor (0.10.12; the owner: "i want us to
-- incorporate junk selling into the addon", in place of the junk-selling addon they ran beside
-- Keepbag, which knew nothing of Keepbag's own junk marks and so left marked items unsold).
--
-- A part of its own since 0.11.0 (the owner: "I want the junk seller to also be a sub"): this
-- folder is an addon beside Keepbag that the game's AddOns list can switch off, and with it
-- off nothing of Keepbag's sells anything. It reaches Keepbag only through KeepbagAPI
-- (Keepbag\Plugins.lua). Its two settings stay in Keepbag's saved settings under the names
-- they always had, so what was chosen before the split still holds.
--
-- What is sold is what wears Keepbag's junk mark and has a price: grey items that sell, what
-- the player marked as junk, what a rule of Keepbag's makes junk (JunkRules.lua), less the
-- greys they chose to keep. A protected item is never junk (Data.IsJunk), so never sold here.
--
--   Options > General > Junk > "Sell junk when a vendor opens"  (off unless switched on)
--   /kb selljunk                                                 at a vendor, whenever
--
-- Safety (0.10.13), after a look at what other junk sellers do (CREDITS.md):
--   * Never sold, junk mark or not: a quest item, an item that can still be handed back to
--     its vendor for what it cost (refundable), an item in an equipment set.
--   * 12 stacks at a time (setting sellLimit, on unless switched off): as many as a vendor's
--     Buyback tab holds, so everything one sale took can be bought back. /kb selljunk, or the
--     next visit, sells the next 12.
--   * Cheapest first: with the limit off, the stacks that drop off the Buyback tab first are
--     the ones worth least.
--   * A slot is looked at again just before it is sold: the same item, as many of it, still
--     junk, or it is left alone.
--
-- Selling is the game's own right click on the item with a vendor open
-- (C_Container.UseContainerItem). The game takes a moment over each stack (its slot is marked
-- as moving until the vendor has it), so the bags are looked at again every STEP seconds and
-- what is still there and free is sold then, until nothing is left, the vendor is closed, or
-- the same stacks stay put (a vendor that won't take them).
local _, ns = ...
local API = KeepbagAPI

local Sell = {}
ns.Sell = Sell

local STEP = 0.3       -- seconds between looks at the bags
local MAX_STALLS = 8   -- looks with nothing sold before giving up (about 2.5 s)
local MAX_PASSES = 80  -- looks in all, whatever happens
local LIMIT = 12       -- a vendor's Buyback tab holds this many
Sell.LIMIT = LIMIT

local NEVER = "Keepbag never sells quest items, items you can still hand back to their vendor, or items in an equipment set"

-- What a vendor pays for one of an item; 0 when the game doesn't say
local function Price(item)
    if not (C_Item and C_Item.GetItemInfo) then return 0 end
    local price = select(11, C_Item.GetItemInfo(item.link or item.id))
    return type(price) == "number" and price or 0
end

-- Can still be handed back to the vendor it was bought from, for what it cost
local function Refundable(bag, slot)
    local get = C_Container and C_Container.GetContainerItemPurchaseInfo
    if type(get) ~= "function" then return false end
    local ok, info, _, seconds = pcall(get, bag, slot, false)
    if not ok then return false end
    -- (a table on this client; older ones return the seconds third)
    if type(info) == "table" then seconds = info.refundSeconds end
    return (tonumber(seconds) or 0) > 0
end

-- Part of a saved equipment set
local function InSet(bag, slot)
    local get = C_Container and C_Container.GetContainerItemEquipmentSetInfo
    if type(get) ~= "function" then return false end
    local ok, inSet = pcall(get, bag, slot)
    return ok and inSet and true or false
end

-- Junk that is never sold all the same: quest items, refundable items, items in a set
local function Never(bag, slot, item)
    return item.quest or Refundable(bag, slot) or InSet(bag, slot)
end

-- The junk that can be sold, cheapest stack first: each { bag, slot, id, count, value (copper,
-- the whole stack), locked }; what it comes to; and how many junk stacks are held back
-- (quest items, refundable items, items in an equipment set).
function Sell.List()
    local list, total, kept = {}, 0, 0
    for _, slot in ipairs(API.Slots()) do
        local item = slot.item
        if item and item.junk and not item.protected and not item.noValue and slot.bag ~= API.KEYRING then
            local value = Price(item) * (item.count or 1)
            if value > 0 then
                if Never(slot.bag, slot.slot, item) then
                    kept = kept + 1
                else
                    list[#list + 1] = { bag = slot.bag, slot = slot.slot, id = item.id, count = item.count or 1,
                        value = value, locked = item.locked }
                    total = total + value
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.value ~= b.value then return a.value < b.value end
        if a.bag ~= b.bag then return a.bag < b.bag end
        return a.slot < b.slot
    end)
    return list, total, kept
end

local job -- the sale under way: { targets, more, kept, passes, stalls, left, auto }

local function Money(copper) return API.MoneyText(copper) end

-- The stacks of the sale that are still in their slots (the same item, as many of it): the list
-- of those that may still be sold, and { [target] = true } for every one that is there, also
-- those the player has come to keep or protect since.
local function Remaining(run)
    local now = {}
    for _, slot in ipairs(API.Slots()) do
        if slot.item then now[slot.bag .. ":" .. slot.slot] = slot.item end
    end
    local left, there = {}, {}
    for _, target in ipairs(run.targets) do
        local item = now[target.bag .. ":" .. target.slot]
        if item and item.id == target.id and (item.count or 1) == target.count then
            there[target] = true
            if item.junk and not item.protected and not Never(target.bag, target.slot, item) then
                target.locked = item.locked
                left[#left + 1] = target
            end
        end
    end
    return left, there
end

local function Finish()
    local run = job
    job = nil
    if not run then return end
    local left, there = Remaining(run)
    local sold, earned = 0, 0
    for _, target in ipairs(run.targets) do
        -- (one that went without having been put up for sale was moved by the player)
        if target.offered and not there[target] then
            sold = sold + 1
            earned = earned + target.value
        end
    end
    if sold > 0 then
        API.Print(("Sold %d junk %s for %s."):format(sold, sold == 1 and "stack" or "stacks", Money(earned)))
    end
    if #left > 0 and API.AtMerchant() then
        API.Print(("%d junk %s not sold: this vendor wouldn't take %s."):format(#left,
            #left == 1 and "stack was" or "stacks were", #left == 1 and "it" or "them"))
    end
    if run.more > 0 and API.AtMerchant() then
        API.Print(("%d more junk %s left: Keepbag sells %d at a time, as many as the vendor's Buyback tab holds. /kb selljunk sells the next ones (the limit is in Options > General > Junk).")
            :format(run.more, run.more == 1 and "stack is" or "stacks are", LIMIT))
    end
    if run.kept > 0 and not run.auto then
        API.Print(("%d junk %s kept: %s."):format(run.kept, run.kept == 1 and "stack was" or "stacks were", NEVER))
    end
end

local function Step()
    local run = job
    if not run then return end
    if not API.AtMerchant() then return Finish() end
    local left = Remaining(run)
    if #left == 0 then return Finish() end
    run.passes = run.passes + 1
    if #left < run.left then run.stalls = 0 else run.stalls = run.stalls + 1 end
    run.left = #left
    if run.stalls > MAX_STALLS or run.passes > MAX_PASSES then return Finish() end
    -- (something in the player's hand: a click on an item now would swap it in; wait)
    if not (GetCursorInfo and GetCursorInfo() ~= nil) then
        for _, target in ipairs(left) do
            if not target.locked then
                target.offered = true
                C_Container.UseContainerItem(target.bag, target.slot)
            end
        end
    end
    -- (only for this sale: with the vendor closed and opened again at once, the timer of the
    -- last sale would drive the next one as well, twice as fast, and it gave up too soon)
    C_Timer.After(STEP, function() if job == run then Step() end end)
end

-- Sells the junk. auto: started by a vendor opening (says nothing when there is nothing to
-- sell or no vendor).
function Sell.Run(auto)
    if job then return true end
    if not API.AtMerchant() then
        if not auto then API.Print("Open a vendor first: junk is sold to a vendor.") end
        return false
    end
    if not (C_Container and C_Container.UseContainerItem) then return false end
    local list, _, kept = Sell.List()
    if #list == 0 then
        if not auto then
            if kept > 0 then
                API.Print(("Nothing to sell: %d junk %s kept (%s)."):format(kept, kept == 1 and "stack is" or "stacks are", NEVER))
            else
                API.Print("There is no junk in your bags to sell.")
            end
        end
        return false
    end
    local targets, more = list, 0
    if API.Setting("sellLimit") ~= false and #list > LIMIT then
        targets = {}
        for index = 1, LIMIT do targets[index] = list[index] end
        more = #list - LIMIT
    end
    job = { targets = targets, more = more, kept = kept, passes = 0, stalls = 0, left = #targets + 1, auto = auto and true or false }
    Step()
    return true
end

-- (for the tests) whether a sale is under way
function Sell.Running() return job ~= nil end

API.On("MERCHANT", function(open)
    if not open then
        if job then Finish() end
        return
    end
    if not API.Setting("sellJunk") then return end
    -- (a moment later: the vendor's window and the bags are settled by then)
    C_Timer.After(STEP, function()
        if API.AtMerchant() and API.Setting("sellJunk") then Sell.Run(true) end
    end)
end)

API.AddCommand("selljunk", function() Sell.Run() end,
    "/kb selljunk  sells your junk (at a vendor); Options > General has the switch to do it whenever a vendor opens")
API.AddOption({ setting = "sellJunk", label = "Sell junk when a vendor opens",
    tooltip = "Everything with Keepbag's junk mark is sold as soon as you open a vendor: grey items that sell, and what you marked as junk yourself. Protected items and greys you chose to keep are never sold. /kb selljunk does it at a vendor whenever you like. Never sold: quest items, items you can still hand back to their vendor, items in an equipment set." })
API.AddOption({ setting = "sellLimit", label = "Sell 12 stacks at a time",
    tooltip = "A vendor's Buyback tab holds 12 things. With this on, one sale never takes more, so all of it can be bought back; /kb selljunk or the next visit sells the next 12. Off: all the junk goes at once. Either way the cheapest stacks go first." })
