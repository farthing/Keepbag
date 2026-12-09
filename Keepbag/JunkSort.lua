-- Keepbag: the junk sort (0.10.9, a trial: the owner, "a second button for sorting, which sorts
-- only junk by value, click once it sorts ascending, click again descending ... just for testing
-- at this point").
--
-- Only junk moves, and only into slots junk already holds: every other item and every empty
-- slot stays where it is. The stacks of junk change places among themselves until, read in bag
-- order, they run from the cheapest to the dearest (or the other way round). "Value" is what a
-- vendor pays for the whole stack (price of one x how many), so it answers "which of these is
-- worth least to throw away". The window shows bag order (Layout.lua), so the items have to
-- really move: C_Container.PickupContainerItem on the one slot, then on the other, which swaps
-- the two, as a drag by hand does.
--
-- What is left alone:
--   - items pinned in the bags' window (a pin shows its item in its own cell wherever it is)
--   - bags hidden from the window
--   - junk in a special bag (quiver, profession bag, keyring ...) only changes places within
--     that bag, never with the normal bags (what it would swap with might not be allowed in)
--
-- One thing the game does by itself: a stack dropped on a part stack of the SAME item is poured
-- into it. So two part stacks of one junk item that have to change places end up as one fuller
-- stack (and the rest, if any). Nothing is lost; the next pass reads the bags afresh.
--
-- The planning (Plan) is pure logic: tests\test_junk_sort.lua runs it outside the game.
local _, ns = ...

local JunkSort = {}
ns.JunkSort = JunkSort

local STEP = 0.1        -- seconds between looks at the bags
local MAX_WAITS = 50    -- looks with a stack still marked as moving before giving up (5 s)
local MAX_STALLS = 10   -- looks with nothing changed after a pass before giving up (1 s)

-- ---------------------------------------------------------------------------------------------
-- Planning
-- ---------------------------------------------------------------------------------------------
-- Two stacks that may stand in each other's place: same worth, same item. (Stacks of one item
-- with the same count are the same thing; with a different count they differ in worth.)
local function Alike(a, b)
    return a.value == b.value and a.id == b.id
end

-- entries: the junk stacks of one group, in bag order: { value = copper, id = item id, ... }
-- Returns the swaps that put them in order, each { i, j } (positions in entries, i < j), to be
-- done one after the other. A stack already standing where one like it belongs is not moved.
function JunkSort.Plan(entries, descending)
    local n = #entries
    local order = {}
    for i = 1, n do order[i] = i end
    table.sort(order, function(a, b)
        local x, y = entries[a], entries[b]
        if x.value ~= y.value then
            if descending then return x.value > y.value end
            return x.value < y.value
        end
        if x.id ~= y.id then return x.id < y.id end
        return a < b
    end)
    local at = {} -- position -> which stack stands there now, as the swaps so far leave it
    for i = 1, n do at[i] = i end
    local swaps = {}
    for i = 1, n do
        local want = entries[order[i]]
        if not Alike(entries[at[i]], want) then
            -- (from the far end: a stack like the wanted one that is itself out of place is
            -- always there, and it is the last of its like)
            for j = n, i + 1, -1 do
                if Alike(entries[at[j]], want) then
                    swaps[#swaps + 1] = { i, j }
                    at[i], at[j] = at[j], at[i]
                    break
                end
            end
        end
    end
    return swaps
end

-- ---------------------------------------------------------------------------------------------
-- Reading the junk
-- ---------------------------------------------------------------------------------------------
-- What a vendor pays for one of an item; 0 when the game doesn't say
local function SellPrice(item)
    if not (C_Item and C_Item.GetItemInfo) then return 0 end
    local price = select(11, C_Item.GetItemInfo(item.link or item.id))
    return type(price) == "number" and price or 0
end

-- The junk that takes part, in groups that may change places among themselves, each in bag
-- order; how many stacks in all; whether one of them is marked as moving
local function Read()
    local groups, list, count, locked = {}, {}, 0, false
    local pins = ns.Data.Pins()
    for _, slot in ipairs(ns.Bags.Read()) do
        local item = slot.item
        if item and item.junk and pins[item.key] == nil and not ns.Data.BagHidden(slot.bag) then
            local key = (slot.kind or "normal") == "normal" and "normal" or ("bag" .. slot.bag)
            if not groups[key] then
                groups[key] = {}
                list[#list + 1] = groups[key]
            end
            table.insert(groups[key], {
                bag = slot.bag, slot = slot.slot, id = item.id,
                value = SellPrice(item) * (item.count or 1),
            })
            count = count + 1
            if item.locked then locked = true end
        end
    end
    return list, count, locked
end

-- ---------------------------------------------------------------------------------------------
-- Moving
-- ---------------------------------------------------------------------------------------------
local job -- the sort under way: { descending, passes, waits, stalls, last }

local function OnCursor()
    return GetCursorInfo and GetCursorInfo() ~= nil
end

local function Words(descending)
    return descending and "most valuable first" or "cheapest first"
end

local function Stop(message)
    job = nil
    if message then ns.Print(message) end
end

-- Swaps the stacks in two slots. Returns false when the game didn't take the first one up.
local function Swap(a, b)
    C_Container.PickupContainerItem(a.bag, a.slot)
    if not OnCursor() then return false end
    C_Container.PickupContainerItem(b.bag, b.slot)
    -- (still holding something: the game refused the drop; put it back)
    if OnCursor() then
        ClearCursor()
        return false
    end
    return true
end

local function Step()
    local run = job
    if not run then return end
    -- Something in the player's hand: a pick-up now would drop it somewhere. Theirs comes first.
    if OnCursor() then
        return Stop("Keepbag stopped sorting junk: you are holding something.")
    end
    local groups, count, locked = Read()
    if locked then
        run.waits = run.waits + 1
        if run.waits > MAX_WAITS then
            return Stop("Keepbag stopped sorting junk: the game didn't answer.")
        end
        return C_Timer.After(STEP, Step)
    end
    run.waits = 0

    -- This pass: every swap whose two slots no earlier swap of the plan touches (those wait
    -- for the next pass, when the bags are read again)
    local todo, mark = {}, {}
    for _, entries in ipairs(groups) do
        local touched = {}
        for _, swap in ipairs(JunkSort.Plan(entries, run.descending)) do
            local i, j = swap[1], swap[2]
            if not touched[i] and not touched[j] then
                todo[#todo + 1] = { entries[i], entries[j] }
                -- (with what the stacks are worth: after the game has poured one stack into
                -- another, the same two slots may rightly be swapped once more)
                mark[#mark + 1] = ("%d:%d=%d>%d:%d=%d"):format(entries[i].bag, entries[i].slot, entries[i].value,
                    entries[j].bag, entries[j].slot, entries[j].value)
            end
            touched[i], touched[j] = true, true
        end
    end
    if #todo == 0 then
        if count == 0 then return Stop("There is no junk in your bags to sort.") end
        return Stop("Junk sorted, " .. Words(run.descending) .. ".")
    end

    -- The same swaps of the same stacks as last time: the bags haven't changed yet (the game's
    -- answer still on its way), or the game won't do them. Wait a little, then give up.
    local signature = table.concat(mark, " ")
    if signature == run.last then
        run.stalls = run.stalls + 1
        if run.stalls > MAX_STALLS then
            return Stop("Keepbag stopped sorting junk: the game wouldn't move an item.")
        end
        return C_Timer.After(STEP, Step)
    end
    run.last, run.stalls = signature, 0
    run.passes = run.passes + 1
    -- (every pass puts at least one stack where it belongs, so this is never reached unless
    -- something else keeps moving the junk)
    if run.passes > count + 10 then
        return Stop("Keepbag stopped sorting junk: the bags kept changing.")
    end
    for _, pair in ipairs(todo) do
        if not Swap(pair[1], pair[2]) then break end
    end
    C_Timer.After(STEP, Step)
end

-- Sorts the junk in the bags by what a vendor pays for each stack
function JunkSort.Run(descending)
    if not (C_Container and C_Container.PickupContainerItem) then
        ns.Print("This client can't move items for an addon.")
        return false
    end
    local running = job ~= nil
    job = { descending = descending and true or false, passes = 0, waits = 0, stalls = 0 }
    -- (a sort already under way goes on with the new direction, on its own timer)
    if not running then Step() end
    return true
end

-- The button: cheapest first on the first click, most valuable first on the next, and so on.
-- Returns the direction it sorted in ("up" or "down").
local nextDown = false
function JunkSort.Click()
    local descending = nextDown
    nextDown = not nextDown
    JunkSort.Run(descending)
    return descending and "down" or "up"
end

-- What the next click will do ("up": cheapest first)
function JunkSort.Next() return nextDown and "down" or "up" end

-- (for the tests) whether a sort is under way
function JunkSort.Running() return job ~= nil end
