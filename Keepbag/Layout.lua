-- Keepbag: where each bag slot is shown in the window. Pure logic, no frames: tests\test_layout.lua
-- runs it outside the game.
--
-- The window is one grid of cells, and every bag slot of the character (full or empty) has one.
-- Since 0.5.0 they are shown in bag order, as the game shows its own bags: the backpack's slots
-- first, then bag 1's, bag 2's and so on, each slot where it really is. (Up to 0.4.x the window
-- kept an order of its own, made by its Sort button; the owner found it chaotic: "each bag
-- should be loaded and displayed in sequence. pretty much how the normal game does".) Sorting
-- is now the game's own Clean Up Bags, which really moves the items, so the window still shows
-- them in bag order afterwards.
--
-- Pins: an item can be pinned to a cell. Wherever it really is, one stack of it is always shown
-- in that cell, and nothing else goes there; while none is in the bags the cell stays free and
-- shows a faded picture of it, so the place is kept for it. The other slots flow round the pins
-- in bag order. Other stacks of a pinned item are shown like any other item.
local _, ns = ...

local Layout = {}
ns.Layout = Layout

-- ---------------------------------------------------------------------------------------------
-- Arranging
-- ---------------------------------------------------------------------------------------------
-- slots: every bag slot, in bag order: { key = "bag:slot", item = { key = item key, ... } or nil }
-- pins:  { [item key] = cell number }
-- keep: optional, function(slot) -> whether a slot not shown by a pin flows here (the others
-- are returned, in bag order, for sections of their own)
-- Returns the cells (cell number -> { slot = slot } | { ghost = item key } | false for a gap
-- before a pin far down the grid), how many cells there are, and the slots not kept.
function Layout.Arrange(slots, pins, keep)
    -- Which cell each pin takes, and which stack goes there. Two pins on one cell: the lower
    -- item key wins (Keepbag never makes two, but saved data might hold them). The pin takes
    -- the first stack in bag order.
    local pinAt, pinKeys = {}, {}
    for itemKey, cell in pairs(pins or {}) do
        cell = tonumber(cell)
        if cell and cell >= 1 and cell == math.floor(cell) then
            pinKeys[#pinKeys + 1] = { itemKey = itemKey, cell = cell }
        end
    end
    table.sort(pinKeys, function(a, b) return tostring(a.itemKey) < tostring(b.itemKey) end)
    local taken = {} -- slot name -> true for a stack shown in a pin's cell
    for _, pin in ipairs(pinKeys) do
        if not pinAt[pin.cell] then
            local chosen
            for _, slot in ipairs(slots) do
                if slot.item and slot.item.key == pin.itemKey and not taken[slot.key] then
                    chosen = slot
                    break
                end
            end
            if chosen then
                taken[chosen.key] = true
                pinAt[pin.cell] = { slot = chosen, pinned = pin.itemKey }
            else
                pinAt[pin.cell] = { ghost = pin.itemKey, pinned = pin.itemKey }
            end
        end
    end

    local flow, rest = {}, {}
    for _, slot in ipairs(slots) do
        if not taken[slot.key] then
            if keep == nil or keep(slot) then
                flow[#flow + 1] = slot
            else
                rest[#rest + 1] = slot
            end
        end
    end
    local pinCount, lastPin = 0, 0
    for cell in pairs(pinAt) do
        pinCount = pinCount + 1
        if cell > lastPin then lastPin = cell end
    end
    local total = math.max(#flow + pinCount, lastPin)

    local cells, nextFlow = {}, 1
    for cell = 1, total do
        if pinAt[cell] then
            cells[cell] = pinAt[cell]
        elseif flow[nextFlow] then
            cells[cell] = { slot = flow[nextFlow] }
            nextFlow = nextFlow + 1
        else
            cells[cell] = false
        end
    end
    return cells, total, rest
end

-- ---------------------------------------------------------------------------------------------
-- Item sections (0.8.0, the owner: "the option to create sub sections in the bag window that
-- shows Quest Items, Gear, Food and Drink, Professions", off by default: Options > General >
-- Window > "Sections for item types"). With it on, items of these types in the normal bags are
-- shown in sections of their own under the rest, each with a heading, in bag order. Pinned
-- items stay in their pinned cells and empty slots stay in the main part, so turning it on
-- moves nothing that was pinned. What's in a special bag stays in that bag's section.
-- ---------------------------------------------------------------------------------------------
Layout.CATEGORIES = {
    { key = "quest", name = "Quest Items" },
    { key = "gear", name = "Gear" },
    { key = "food", name = "Food and Drink" },
    { key = "profession", name = "Professions" },
}

-- The section an item belongs in, or nil. Item classes (Enum.ItemClass): 0 consumable (its
-- subclass 5 food and drink), 2 weapon, 3 gem, 4 armour, 5 reagent, 7 trade goods, 9 recipe,
-- 12 quest, 19 profession (tools and gear).
local PROFESSION_CLASSES = { [3] = true, [5] = true, [7] = true, [9] = true, [19] = true }
function Layout.Category(item)
    if not item then return nil end
    if item.quest or item.class == 12 then return "quest" end
    if item.class == 2 or item.class == 4 then return "gear" end
    if item.class == 0 and item.subclass == 5 then return "food" end
    if PROFESSION_CLASSES[item.class] then return "profession" end
    return nil
end

-- ---------------------------------------------------------------------------------------------
-- Sections. Normal bags fill the window; with item sections on, the items of those types
-- follow; then each kind of special bag (reagent bag, quiver, ammo pouch, soul bag, profession
-- bag, keyring) has rows of its own at the bottom, in the order of Bags.KINDS: what goes in
-- them is kept apart from the rest. Every section starts on a new row; within one, bag order.
-- Pins are for the normal part only.
-- grouped: item sections on. Returns the cells (as Arrange; the gaps that end a row before a
-- section are false), how many there are, how many belong to the normal part, and the headings:
-- { [row] = name } for each section that starts on that row (0-based; only with grouped on).
-- ---------------------------------------------------------------------------------------------
function Layout.Sections(slots, pins, columns, grouped)
    columns = math.max(1, columns or 10)
    local main, special = {}, {}
    for _, slot in ipairs(slots) do
        local kind = slot.kind or "normal"
        if kind == "normal" then
            main[#main + 1] = slot
        else
            special[kind] = special[kind] or {}
            table.insert(special[kind], slot)
        end
    end
    local keep
    if grouped then
        keep = function(slot) return Layout.Category(slot.item) == nil end
    end
    local cells, mainTotal, rest = Layout.Arrange(main, pins, keep)
    local heads = {}
    local function Section(list, key, name)
        while #cells % columns ~= 0 do cells[#cells + 1] = false end
        if grouped then heads[#cells / columns] = name end
        for _, slot in ipairs(list) do cells[#cells + 1] = { slot = slot, section = key } end
    end
    if grouped then
        local byCategory = {}
        for _, slot in ipairs(rest) do
            local key = Layout.Category(slot.item)
            byCategory[key] = byCategory[key] or {}
            table.insert(byCategory[key], slot)
        end
        for _, category in ipairs(Layout.CATEGORIES) do
            local list = byCategory[category.key]
            if list then Section(list, category.key, category.name) end
        end
    end
    local kinds = (ns.Bags and ns.Bags.KINDS) or {}
    for _, kind in ipairs(kinds) do
        local list = special[kind.key]
        if list and #list > 0 then Section(list, kind.key, kind.name) end
    end
    return cells, #cells, mainTotal, heads
end

-- The cell a slot is shown in, or nil
function Layout.CellOf(cells, slotKey)
    for cell, entry in ipairs(cells) do
        if entry and entry.slot and entry.slot.key == slotKey then return cell end
    end
end
