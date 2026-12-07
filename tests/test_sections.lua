-- 0.8.0: item sections in the window (Options > "Sections for item types", off by default):
-- Quest Items, Gear, Food and Drink, Professions under the rest, each with a heading that
-- pushes its rows down.
local T = {}

function T.before()
    Stub.item(4001, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(4002, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.item(4003, { name = "Torn Letter", quality = 1, class = 12, quest = true })
    Stub.item(4004, { name = "Tough Jerky", quality = 1, class = 0, subclass = 5 })
    Stub.item(4005, { name = "Hearthstone", quality = 1, class = 15 })
    Stub.bags[0] = { size = 8 }
    Stub.put(0, 1, 4001)
    Stub.put(0, 2, 4002)
    Stub.put(0, 3, 4003)
    Stub.put(0, 4, 4004)
    Stub.put(0, 5, 4005)
end

local function Top(button)
    local point = button.points[#button.points]
    return point[5] -- (TOPLEFT, grid, TOPLEFT, x, y)
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window = ns.Window
    ns.settings.columns = 6
    Window.Show()
    Stub.advance(1)
    check(ns.settings.sections == false, "off by default")
    local heads = Window.Heads()
    check(next(heads) == nil, "no headings while off")
    local plainHeight = KeepbagWindow:GetHeight()

    ns.settings.sections = true
    ns.Fire("SETTINGS")
    Stub.advance(1)
    heads = Window.Heads()
    local names = {}
    for row, name in pairs(heads) do names[#names + 1] = row .. "=" .. name end
    table.sort(names)
    check(table.concat(names, ",") == "1=Quest Items,2=Gear,3=Food and Drink,4=Professions",
        "a heading on each section's row: " .. table.concat(names, ","))
    local _, texts = Window.Heads()
    local shown = 0
    for _, text in pairs(texts) do if text:IsShown() then shown = shown + 1 end end
    check(shown == 4, "four headings shown")
    -- The hearthstone and the empty slots stay first; the letter on row 1 under one heading
    local cover = Window.Cover("0:5")
    check(Top(cover) == 0, "the rest stays on the first row")
    check(Top(Window.Cover("0:3")) == -(41 + 16), "the quest item's row is one heading down")
    check(Top(Window.Cover("0:1")) == -(4 * 41 + 4 * 16), "professions: four rows and four headings down")
    check(KeepbagWindow:GetHeight() > plainHeight, "the window grew for the sections")

    -- Scrolling with headings: a row at a time, a heading shown with its row, and the last
    -- step stops at the bottom
    ns.Window.SetRows(2)
    Stub.advance(1)
    local view, grid = Window.View(), Window.Grid()
    check(view:GetHeight() == 2 * 41 - 4, "two rows shown")
    Window.Scroll(-1)
    check(view:GetVerticalScroll() == 41, "one row down: the quest heading at the top")
    Window.Scroll(-10)
    check(view:GetVerticalScroll() == grid:GetHeight() - view:GetHeight(), "all the way down: the bottom, no further")
    Window.Scroll(10)
    check(view:GetVerticalScroll() == 0, "and back to the top")
    ns.Window.SetRows(12)

    ns.settings.sections = false
    ns.Fire("SETTINGS")
    Stub.advance(1)
    check(next((Window.Heads())) == nil, "off again: no headings")
    check(Top(Window.Cover("0:3")) == 0, "and everything back in bag order")
end

return T
