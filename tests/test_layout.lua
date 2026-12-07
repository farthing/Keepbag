-- The window's order (0.5.0): bag order, as the game shows its bags, with pins kept in their
-- cells and the rest flowing round them; special bags' rows.
local T = {}

local function Slot(bag, slot, item, kind)
    return { key = bag .. ":" .. slot, bag = bag, slot = slot, item = item, kind = kind }
end

local function Item(id, fields)
    local item = { id = id, key = tostring(id), name = "Item " .. id, quality = 1, count = 1 }
    for k, v in pairs(fields or {}) do item[k] = v end
    return item
end

-- What each cell shows: an item's id, "-" for an empty slot, "g<key>" for a kept place, "x" a gap
local function Picture(cells)
    local out = {}
    for i, cell in ipairs(cells) do
        if not cell then
            out[i] = "x"
        elseif cell.ghost then
            out[i] = "g" .. cell.ghost
        elseif cell.slot.item then
            out[i] = tostring(cell.slot.item.id)
        else
            out[i] = "-"
        end
    end
    return table.concat(out, " ")
end

function T.run(ns)
    local Layout = ns.Layout
    local check = Stub.check

    -- Bag order: each slot where it really is, the backpack first, then bag 1
    local slots = {
        Slot(0, 1, Item(10)),
        Slot(0, 2, nil),
        Slot(0, 3, Item(20)),
        Slot(0, 4, Item(30)),
        Slot(1, 1, Item(40)),
        Slot(1, 2, Item(50)),
        Slot(1, 3, Item(60)),
        Slot(1, 4, nil),
    }
    local cells, total = Layout.Arrange(slots, {})
    check(Picture(cells) == "10 - 20 30 40 50 60 -", "bag order: " .. Picture(cells))
    check(total == 8, "one cell per slot: " .. total)
    check(cells[5].slot.key == "1:1", "bag 1 starts after the backpack")

    -- An item sold leaves its slot's cell empty; one looted shows in the slot the game chose
    slots[7].item = nil
    slots[2].item = Item(70)
    cells = Layout.Arrange(slots, {})
    check(Picture(cells) == "10 70 20 30 40 50 - -", "the cells follow the bags: " .. Picture(cells))

    -- A pin: item 30 always in cell 1, the rest flows round it in bag order
    local pins = { ["30"] = 1 }
    cells = Layout.Arrange(slots, pins)
    check(Picture(cells) == "30 10 70 20 40 50 - -", "pinned to cell 1: " .. Picture(cells))
    check(cells[1].pinned == "30", "the cell knows its pin")

    -- Pinned further down: the slots before it keep their cells, those after shift round it
    pins = { ["10"] = 5 }
    cells = Layout.Arrange(slots, pins)
    check(Picture(cells) == "70 20 30 40 10 50 - -", "pinned to cell 5: " .. Picture(cells))

    -- Pinned beyond the last cell: the grid grows, with gaps up to it
    pins = { ["30"] = 11 }
    cells = Layout.Arrange(slots, pins)
    check(Picture(cells) == "10 70 20 40 50 - - x x x 30", "pinned past the end: " .. Picture(cells))

    -- The pinned item gone: its cell is kept for it, faded
    slots[4].item = nil
    pins = { ["30"] = 2 }
    cells = Layout.Arrange(slots, pins)
    check(Picture(cells) == "10 g30 70 20 - 40 50 - -", "a pinned item not in the bags keeps its cell: " .. Picture(cells))
    -- ... and when it comes back, wherever the game puts it, it is shown there
    slots[8].item = Item(30)
    cells = Layout.Arrange(slots, pins)
    check(cells[2].slot and cells[2].slot.key == "1:4", "back in its pinned cell from slot 1:4")

    -- Two stacks of a pinned item: the first in bag order takes the pin, the other stays put
    local stacks = {
        Slot(0, 1, Item(5, { count = 20 })),
        Slot(0, 2, Item(6)),
        Slot(0, 3, Item(5, { count = 3 })),
    }
    cells = Layout.Arrange(stacks, { ["5"] = 3 })
    check(Picture(cells) == "6 5 5", "two stacks: " .. Picture(cells))
    check(cells[3].slot.key == "0:1", "the first stack in bag order takes the pin")

    -- Bad saved pins are ignored
    cells = Layout.Arrange(stacks, { a = 0, b = "x", c = 1.5 })
    check(#cells == 3, "bad pins ignored")

    -- Two pins on one cell: one wins, the other item flows
    cells = Layout.Arrange(stacks, { ["5"] = 1, ["6"] = 1 })
    check(cells[1].pinned == "5", "lower key wins a shared cell")
    check(Layout.CellOf(cells, "0:2") ~= nil, "the other item is still shown")

    -- Sections: special bags after the normal ones, each on a new row, in bag order within
    local mixed = {
        Slot(0, 1, Item(1)),
        Slot(0, 2, nil),
        Slot(0, 3, Item(2)),
        Slot(3, 1, nil, "quiver"),
        Slot(3, 2, Item(9), "quiver"),
        Slot(5, 1, Item(8), "reagent"),
    }
    local all, count, mainTotal = Layout.Sections(mixed, {}, 4)
    check(mainTotal == 3, "three normal cells: " .. mainTotal)
    check(Picture(all) == "1 - 2 x 8 x x x - 9", "sections: " .. Picture(all))
    check(count == 10, "with the gaps that end each row")
    check(all[10].slot.key == "3:2", "the quiver's slots in bag order")
    local _, _, _, noHeads = Layout.Sections(mixed, {}, 4)
    check(next(noHeads) == nil, "item sections off: no headings")

    -- Item sections (0.8.0): which section an item belongs in
    check(Layout.Category(Item(1, { quest = true, class = 7 })) == "quest", "a quest item, whatever its class")
    check(Layout.Category(Item(1, { class = 12 })) == "quest", "the quest class")
    check(Layout.Category(Item(1, { class = 2 })) == "gear", "a weapon is gear")
    check(Layout.Category(Item(1, { class = 4 })) == "gear", "armour is gear")
    check(Layout.Category(Item(1, { class = 0, subclass = 5 })) == "food", "food and drink")
    check(Layout.Category(Item(1, { class = 0, subclass = 1 })) == nil, "a potion stays with the rest")
    check(Layout.Category(Item(1, { class = 7 })) == "profession", "trade goods are professions")
    check(Layout.Category(Item(1, { class = 9 })) == "profession", "recipes too")
    check(Layout.Category(Item(1, { class = 15 })) == nil, "miscellaneous stays with the rest")
    check(Layout.Category(nil) == nil, "an empty slot stays with the rest")

    -- With sections on: the rest (and empty slots, and pins) first, then each section on a new
    -- row with its heading, then the special bags (headed too)
    local grouped = {
        Slot(0, 1, Item(1, { class = 15 })),
        Slot(0, 2, Item(2, { class = 7 })),          -- profession
        Slot(0, 3, nil),
        Slot(0, 4, Item(3, { class = 4 })),          -- gear
        Slot(1, 1, Item(4, { class = 0, subclass = 5 })), -- food
        Slot(1, 2, Item(5, { quest = true })),       -- quest
        Slot(1, 3, Item(6, { class = 2 })),          -- gear
        Slot(1, 4, Item(7, { class = 7 })),          -- profession, pinned
        Slot(3, 1, Item(9), "quiver"),
    }
    local gcells, gcount, gmain, heads = Layout.Sections(grouped, { ["7"] = 3 }, 4, true)
    check(Picture(gcells) == "1 - 7 x 5 x x x 3 6 x x 4 x x x 2 x x x 9",
        "sections in order, the pinned profession item in its pin: " .. Picture(gcells))
    check(gmain == 3, "the main part: the rest, the empty slot and the pin")
    check(heads[1] == "Quest Items" and heads[2] == "Gear" and heads[3] == "Food and Drink"
        and heads[4] == "Professions" and heads[5] == "Quiver", "a heading on each section's first row")
    check(heads[0] == nil, "no heading over the main part")
    check(gcells[9].section == "gear", "the section is on its cells")
end

return T
