-- 0.10.9: the junk sort. A second sort button that moves only the junk, into the
-- slots junk already holds, by what a vendor pays for each stack: cheapest first on the first
-- click, most valuable first on the next.
local T = {}

function T.before()
    -- Junk (grey, quality 0) with a vendor price, and things that are not junk
    Stub.item(9001, { name = "Broken Fang", quality = 0, sell = 10 })
    Stub.item(9002, { name = "Cracked Shell", quality = 0, sell = 300 })
    Stub.item(9003, { name = "Torn Pelt", quality = 0, sell = 45 })
    Stub.item(9004, { name = "Bent Sword", quality = 0, sell = 800, class = 2 })
    Stub.item(9005, { name = "Old Bone", quality = 0, sell = 5, stack = 20 })
    Stub.item(9006, { name = "Chipped Claw", quality = 0, sell = 45 })
    Stub.item(9010, { name = "Linen Cloth", quality = 1, sell = 13, class = 7 })
    Stub.item(9011, { name = "Hearthstone", quality = 1, sell = 0 })
    Stub.item(9012, { name = "Fine Ring", quality = 2, sell = 5000, class = 4 })
    Stub.item(9020, { name = "Rough Arrow", quality = 0, sell = 2 })
    Stub.item(9021, { name = "Split Arrow", quality = 0, sell = 1 })
    Stub.bags[0] = { size = 8 }
    Stub.bags[1] = { size = 6 }
    Stub.bags[2] = { size = 4, family = 1 } -- a quiver
    Stub.realMoves = true
end

local function Fill()
    for bag = 0, 2 do
        for slot = 1, Stub.bags[bag].size do Stub.bags[bag][slot] = nil end
    end
    Stub.put(0, 1, 9010, 20)     -- cloth
    Stub.put(0, 2, 9002, 1)      -- junk, 300
    Stub.put(0, 3, 9011, 1)      -- hearthstone
    Stub.put(0, 4, 9001, 3)      -- junk, 30
    --        0, 5                  empty
    Stub.put(0, 6, 9004, 1)      -- junk, 800
    Stub.put(0, 7, 9012, 1)      -- ring
    Stub.put(0, 8, 9003, 2)      -- junk, 90
    Stub.put(1, 1, 9001, 1)      -- junk, 10
    --        1, 2                  empty
    Stub.put(1, 3, 9010, 5)      -- cloth
    Stub.put(1, 4, 9006, 4)      -- junk, 180
    Stub.put(2, 1, 9020, 10)     -- junk in the quiver, 20
    Stub.put(2, 2, 9021, 5)      -- junk in the quiver, 5
end

-- What the bags hold, slot by slot: "id x count" or "-"
local function Picture(bag)
    local out = {}
    for slot = 1, Stub.bags[bag].size do
        local content = Stub.bags[bag][slot]
        out[#out + 1] = content and (content.id .. "x" .. content.count) or "-"
    end
    return table.concat(out, " ")
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local JunkSort, Window = ns.JunkSort, ns.Window

    -- ---- The planning, by itself ----
    local function Apply(values, descending)
        local entries = {}
        for i, value in ipairs(values) do entries[i] = { value = value[1], id = value[2] or value[1] } end
        local swaps = JunkSort.Plan(entries, descending)
        for _, swap in ipairs(swaps) do
            entries[swap[1]], entries[swap[2]] = entries[swap[2]], entries[swap[1]]
        end
        local out = {}
        for i, entry in ipairs(entries) do out[i] = entry.value end
        return table.concat(out, " "), #swaps
    end
    local order, count = Apply({ { 300 }, { 30 }, { 800 }, { 90 }, { 10 }, { 180 } })
    check(order == "10 30 90 180 300 800", "the plan puts stacks cheapest first: " .. order)
    check(count <= 5, "in no more swaps than stacks less one: " .. count)
    order = Apply({ { 300 }, { 30 }, { 800 }, { 90 }, { 10 }, { 180 } }, true)
    check(order == "800 300 180 90 30 10", "and most valuable first when asked: " .. order)
    order, count = Apply({ { 10 }, { 30 }, { 90 } })
    check(count == 0, "stacks already in order are left alone: " .. count)
    order, count = Apply({ { 50, 1 }, { 50, 1 }, { 20, 2 }, { 50, 1 } })
    check(order == "20 50 50 50" and count == 1, "like stacks don't change places with each other: " .. order .. " in " .. count)
    order, count = Apply({})
    check(count == 0, "nothing to plan for no junk")
    -- (many orders, against a plain sort)
    local seed = 7
    local function Random(n)
        seed = (seed * 1103515245 + 12345) % 2147483648
        return seed % n + 1
    end
    local wrong = 0
    for _ = 1, 200 do
        local values, plain = {}, {}
        for i = 1, Random(12) do
            local value = Random(6) * 10
            values[i], plain[i] = { value, Random(2) }, value
        end
        local down = Random(2) == 1
        table.sort(plain, function(a, b) if down then return a > b end return a < b end)
        local got, swaps = Apply(values, down)
        if got ~= table.concat(plain, " ") or swaps >= math.max(1, #values) then wrong = wrong + 1 end
    end
    check(wrong == 0, "200 random lots of junk all come out in order: " .. wrong .. " wrong")

    -- ---- The button ----
    Fill()
    Stub.fire("BAG_UPDATE_DELAYED")
    Window.Show()
    Stub.advance(0)
    local button = Window.junkSortButton
    check(button ~= nil and button:IsShown(), "the bags' window has a junk sort button")
    check(ns.BankWindow.junkSortButton == nil and ns.GuildWindow.junkSortButton == nil,
        "the bank's and the guild bank's windows have none")
    check(button.tooltip:find("This click: cheapest first", 1, true) ~= nil, "its tooltip says the first click is cheapest first")
    -- (0.10.11) its picture: the sort's bars, and small in the corner the junk mark's own coin,
    -- the one on the Junk button and on junk items
    check(tostring(button.glyph.texture):find("SortJunk", 1, true) ~= nil, "its picture is the sort's bars: " .. tostring(button.glyph.texture))
    check(button.coin ~= nil and button.coin.texture == Window.ModeButton("junk").glyph.texture and button.coin.texture ~= nil,
        "with the junk mark's coin on it: " .. tostring(button.coin and button.coin.texture))
    check(button.coin.width < button.glyph.width, "the coin smaller than the bars: " .. tostring(button.coin.width) .. " in " .. tostring(button.glyph.width))
    check(button.glyph.texture ~= Window.ModeButton("junk").glyph.texture, "so it doesn't look like the Junk button")

    -- First click: cheapest first
    Stub.chat = {}
    button.scripts.OnClick(button)
    check(JunkSort.Running(), "a click starts the sort")
    Stub.advance(10)
    check(not JunkSort.Running(), "and it ends")
    check(Picture(0) == "9010x20 9001x1 9011x1 9001x3 - 9003x2 9012x1 9006x4",
        "bag 0 after the first click: " .. Picture(0))
    check(Picture(1) == "9002x1 - 9010x5 9004x1 - -", "bag 1 after the first click: " .. Picture(1))
    check(Picture(2) == "9021x5 9020x10 - -", "the quiver's junk is sorted within the quiver: " .. Picture(2))
    check(Stub.calls.SortBags == nil, "the game's Clean Up Bags is not called")
    check(GetCursorInfo() == nil, "nothing is left in hand")
    check(button.tooltip:find("This click: most valuable first", 1, true) ~= nil, "the tooltip now names the other direction")
    local said = table.concat(Stub.chat, "|")
    check(said:find("Junk sorted, cheapest first", 1, true) ~= nil, "it says so when done: " .. said)

    -- Second click: most valuable first
    button.scripts.OnClick(button)
    Stub.advance(10)
    check(Picture(0) == "9010x20 9004x1 9011x1 9002x1 - 9006x4 9012x1 9003x2",
        "bag 0 after the second click: " .. Picture(0))
    check(Picture(1) == "9001x3 - 9010x5 9001x1 - -", "bag 1 after the second click: " .. Picture(1))
    check(Picture(2) == "9020x10 9021x5 - -", "the quiver the other way round: " .. Picture(2))
    check(JunkSort.Next() == "up", "the third click is cheapest first again")

    -- Already in order: nothing is picked up
    Stub.calls.Pickup = nil
    JunkSort.Run(true)
    Stub.advance(10)
    check(Stub.calls.Pickup == nil, "junk already in order is not touched")

    -- ---- What is left alone ----
    -- A pinned junk item stays where it is, and so does junk in a hidden bag
    Fill()
    local pinKey
    for _, slot in ipairs(ns.Bags.Read()) do
        if slot.item and slot.item.id == 9004 then pinKey = slot.item.key end
    end
    ns.Data.Pin(pinKey, 3)
    ns.Data.SetBagHidden(1, true)
    JunkSort.Run(false)
    Stub.advance(10)
    check(Picture(0) == "9010x20 9001x3 9011x1 9003x2 - 9004x1 9012x1 9002x1",
        "a pinned junk item keeps its slot, the rest is sorted round it: " .. Picture(0))
    check(Picture(1) == "9001x1 - 9010x5 9006x4 - -", "a hidden bag's junk is left alone: " .. Picture(1))
    ns.Data.Unpin(pinKey)
    ns.Data.SetBagHidden(1, false)

    -- An item the player marked as junk takes part; a grey they kept does not
    Fill()
    local cloth, fang
    for _, slot in ipairs(ns.Bags.Read()) do
        if slot.item and slot.item.id == 9010 then cloth = slot.item end
        if slot.item and slot.item.id == 9001 then fang = slot.item end
    end
    ns.Data.ToggleJunk(cloth.key, cloth.quality, cloth.noValue) -- cloth is junk now: 20 x 13 = 260, 5 x 13 = 65
    ns.Data.ToggleJunk(fang.key, fang.quality, fang.noValue)    -- the fangs are kept
    JunkSort.Run(false)
    Stub.advance(10)
    check(Picture(0) == "9010x5 9003x2 9011x1 9001x3 - 9006x4 9012x1 9010x20",
        "marked junk is sorted with the rest, a kept grey is not: " .. Picture(0))
    check(Picture(1) == "9001x1 - 9002x1 9004x1 - -", "bag 1 with marked junk: " .. Picture(1))
    ns.Data.ToggleJunk(cloth.key, cloth.quality, cloth.noValue)
    ns.Data.ToggleJunk(fang.key, fang.quality, fang.noValue)

    -- ---- Stacks of one item: the game pours one into the other; the sort still ends ----
    for slot = 1, 8 do Stub.bags[0][slot] = nil end
    for slot = 1, 6 do Stub.bags[1][slot] = nil end
    for slot = 1, 4 do Stub.bags[2][slot] = nil end
    Stub.put(0, 1, 9005, 15)
    Stub.put(0, 2, 9005, 12)
    Stub.put(0, 3, 9001, 1) -- 10
    JunkSort.Run(false)
    Stub.advance(20)
    check(not JunkSort.Running(), "part stacks of one item: the sort ends")
    local bones = 0
    for slot = 1, 8 do
        local content = Stub.bags[0][slot]
        if content and content.id == 9005 then bones = bones + content.count end
    end
    check(bones == 27, "and none of them is lost: " .. bones .. " of 27")
    local worth, ordered = -1, true
    for slot = 1, 8 do
        local content = Stub.bags[0][slot]
        if content then
            local value = content.count * (Stub.items[content.id].sell or 0)
            if value < worth then ordered = false end
            worth = value
        end
    end
    check(ordered, "and what is left is in order: " .. Picture(0))

    -- ---- Giving up ----
    -- Something in the player's hand: nothing is picked up
    Fill()
    Stub.cursorKind = "money"
    Stub.calls.Pickup = nil
    Stub.chat = {}
    JunkSort.Run(false)
    Stub.advance(5)
    check(Stub.calls.Pickup == nil and not JunkSort.Running(), "with something in hand nothing is moved")
    check(table.concat(Stub.chat, "|"):find("holding something", 1, true) ~= nil, "and it says why")
    Stub.cursorKind = nil

    -- The game moves nothing: it stops, and leaves nothing in hand
    Fill()
    Stub.refuseMoves = true
    Stub.chat = {}
    JunkSort.Run(false)
    Stub.advance(30)
    check(not JunkSort.Running(), "a game that moves nothing: the sort gives up")
    check(GetCursorInfo() == nil, "with nothing left in hand")
    check(table.concat(Stub.chat, "|"):find("stopped sorting junk", 1, true) ~= nil, "and says so")
    Stub.refuseMoves = nil

    -- No junk at all
    for slot = 1, 8 do Stub.bags[0][slot] = nil end
    for slot = 1, 6 do Stub.bags[1][slot] = nil end
    for slot = 1, 4 do Stub.bags[2][slot] = nil end
    Stub.put(0, 1, 9010, 20)
    Stub.chat = {}
    JunkSort.Run(false)
    Stub.advance(1)
    check(table.concat(Stub.chat, "|"):find("no junk", 1, true) ~= nil, "no junk: it says so")

    -- /kb sortjunk does the same as the button
    Fill()
    SlashCmdList.KEEPBAG("sortjunk")
    Stub.advance(10)
    check(Picture(1) == "9002x1 - 9010x5 9004x1 - -" or Picture(1) == "9001x3 - 9010x5 9001x1 - -", "/kb sortjunk sorts: " .. Picture(1))
end

return T
