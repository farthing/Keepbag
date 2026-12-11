-- 0.10.13: the seller's safety nets and the first junk rule.
--  * Never sold, junk coin or not: quest items, refundable items, items in an equipment set.
--  * 12 stacks a sale (the Buyback tab's length) unless switched off; cheapest first.
--  * A slot is looked at again before it is sold.
--  * "Gear I can't use is junk" (off unless switched on): soulbound gear whose type or
--    Classes line the game writes in red. A red level line is not "can't use". The player
--    can keep such an item, and a protected one is never junk.
local T = {}

function T.before()
    Stub.item(9201, { name = "Broken Fang", quality = 0, sell = 10 })
    Stub.item(9202, { name = "Odd Relic", quality = 0, sell = 50, class = 12 })      -- a grey quest item
    Stub.item(9203, { name = "Returned Cloak", quality = 0, sell = 70 })             -- refundable
    Stub.item(9204, { name = "Set Gloves", quality = 2, sell = 400, class = 4, equipLoc = "INVTYPE_HAND" })
    Stub.item(9205, { name = "Plate Chest", quality = 3, sell = 2000, class = 4, equipLoc = "INVTYPE_CHEST" })
    Stub.item(9206, { name = "Other Class Staff", quality = 3, sell = 3000, class = 2, equipLoc = "INVTYPE_2HWEAPON" })
    Stub.item(9207, { name = "Later Helm", quality = 3, sell = 1500, class = 4, equipLoc = "INVTYPE_HEAD" })
    Stub.item(9208, { name = "Unbound Plate", quality = 2, sell = 900, class = 4, equipLoc = "INVTYPE_CHEST" })
    Stub.item(9209, { name = "Usable Robe", quality = 2, sell = 800, class = 4, equipLoc = "INVTYPE_ROBE" })
    Stub.item(9210, { name = "Linen Cloth", quality = 1, sell = 13, class = 7 })
    for id = 9221, 9236 do
        Stub.item(id, { name = "Scrap " .. id, quality = 0, sell = id - 9220 }) -- worth 1 to 16
    end
    Stub.bags[0] = { size = 16 }
    Stub.bags[1] = { size = 16 }
end

local function Clear()
    for bag = 0, 1 do
        for slot = 1, Stub.bags[bag].size do Stub.bags[bag][slot] = nil end
    end
end

local function Changed()
    Stub.fire("BAG_UPDATE", 0)
    Stub.fire("BAG_UPDATE", 1)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
end

local function Said(text)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Sell, Window = Stub.parts.Keepbag_JunkSeller.Sell, ns.Window
    eq(ns.settings.sellLimit, true, "12 at a time unless switched off")
    eq(ns.settings.junkUnusable, false, "the gear rule is off unless switched on")
    local function Item(bag, slot)
        for _, entry in ipairs(ns.Bags.Read()) do
            if entry.bag == bag and entry.slot == slot then return entry.item end
        end
    end

    -- ------------------------------------------------------------- never sold
    Clear()
    Stub.put(0, 1, 9201, 2)                              -- junk, 20
    Stub.put(0, 2, 9202, 1)                              -- grey quest item
    Stub.bags[0][2].quest = true
    Stub.put(0, 3, 9203, 1)                              -- grey, still refundable
    Stub.bags[0][3].refund = 3600
    Stub.put(0, 4, 9204, 1)                              -- marked junk, in an equipment set
    Stub.bags[0][4].inSet = true
    Changed()
    ns.Data.ToggleJunk(ns.Util.ItemKey(Stub.bags[0][4].link), 2, nil)
    Stub.advance(1)
    check(Item(0, 4).junk, "(the set gloves are marked as junk)")
    local list, total, kept = Sell.List()
    eq(#list, 1, "one stack to sell")
    eq(total, 20, "the fangs")
    eq(kept, 3, "three held back")
    Stub.sold = {}
    Stub.chat = {}
    Stub.openMerchant()
    Stub.advance(1)
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(3)
    eq(#Stub.sold, 1, "only the fangs are sold")
    check(Stub.bags[0][2] and Stub.bags[0][3] and Stub.bags[0][4], "the quest item, the refundable one and the set piece stay")
    check(Said("3 junk stacks were kept"), "and it says they were kept, and why")
    Stub.chat = {}
    SlashCmdList.KEEPBAG("selljunk")
    check(Said("Nothing to sell: 3 junk stacks are kept"), "with only those left it says so")
    Stub.closeMerchant()
    Stub.advance(1)
    ns.Data.ToggleJunk(ns.Util.ItemKey(Stub.bags[0][4].link), 2, nil)

    -- ------------------------------------------------------------- 12 at a time, cheapest first
    Clear()
    for index = 1, 16 do
        -- (scattered: the dearest in the first slots)
        Stub.put(index <= 8 and 0 or 1, index <= 8 and index or index - 8, 9237 - index, 1)
    end
    Changed()
    list = Sell.List()
    eq(#list, 16, "sixteen junk stacks")
    eq(list[1].value, 1, "the cheapest first")
    eq(list[16].value, 16, "the dearest last")
    Stub.sold = {}
    Stub.chat = {}
    Stub.openMerchant()
    Stub.advance(1)
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(3)
    eq(#Stub.sold, 12, "one sale takes 12")
    local dearest = 0
    for _, content in ipairs(Stub.sold) do dearest = math.max(dearest, content.id - 9220) end
    eq(dearest, 12, "the twelve cheapest")
    check(Said("Sold 12 junk stacks for"), "chat says what went")
    check(Said("4 more junk stacks are left"), "and what is left, and why")
    Stub.chat = {}
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(3)
    eq(#Stub.sold, 16, "the next sale takes the rest")
    check(not Said("more junk"), "with nothing left over")
    Stub.closeMerchant()
    Stub.advance(1)

    -- The limit off: everything at once, still cheapest first
    ns.settings.sellLimit = false
    Clear()
    for index = 1, 16 do Stub.put(index <= 8 and 0 or 1, index <= 8 and index or index - 8, 9237 - index, 1) end
    Changed()
    Stub.sold = {}
    Stub.openMerchant()
    Stub.advance(1)
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(3)
    eq(#Stub.sold, 16, "the limit off: all sixteen")
    eq(Stub.sold[1].id, 9221, "the cheapest sold first")
    eq(Stub.sold[16].id, 9236, "the dearest last, so it stays on the Buyback tab")
    Stub.closeMerchant()
    Stub.advance(1)
    ns.settings.sellLimit = true

    -- ------------------------------------------------------------- the slot is looked at again
    Clear()
    Stub.put(0, 1, 9201, 2)
    Stub.put(0, 2, 9221, 1)
    Changed()
    -- (the fangs are busy at first, and something else is in their slot by the next look)
    Stub.bags[0][1].locked = true
    Stub.sold = {}
    Stub.openMerchant()
    Stub.advance(1)
    SlashCmdList.KEEPBAG("selljunk")
    check(Sell.Running(), "(the sale waits for the busy stack)")
    eq(#Stub.sold, 1, "(the free stack went)")
    Stub.put(0, 1, 9210, 5)
    Stub.advance(3)
    check(Stub.bags[0][1] and Stub.bags[0][1].id == 9210, "what moved into a slot of the sale is not sold")
    eq(#Stub.sold, 1, "nothing more was sold")
    check(not Sell.Running(), "and the sale is over")
    Stub.closeMerchant()
    Stub.advance(1)

    -- ------------------------------------------------------------- gear I can't use
    Clear()
    Stub.put(0, 1, 9205, 1)   -- soulbound plate, the type in red
    Stub.bags[0][1].bound, Stub.bags[0][1].unusable = true, "type"
    Stub.put(0, 2, 9206, 1)   -- soulbound, another class's
    Stub.bags[0][2].bound, Stub.bags[0][2].unusable = true, "class"
    Stub.put(0, 3, 9207, 1)   -- soulbound, only the level in red
    Stub.bags[0][3].bound, Stub.bags[0][3].levelTooLow = true, true
    Stub.put(0, 4, 9208, 1)   -- not soulbound, the type in red
    Stub.bags[0][4].unusable = "type"
    Stub.put(0, 5, 9209, 1)   -- soulbound and usable
    Stub.bags[0][5].bound = true
    Stub.put(0, 6, 9210, 5)   -- not gear
    Stub.bags[0][6].bound, Stub.bags[0][6].unusable = true, "type"
    Changed()
    check(not Item(0, 1).junk and not Item(0, 2).junk, "the rule off: gear is not junk")
    eq(Stub.calls.TooltipReads, nil, "and no tooltip is read")

    ns.settings.junkUnusable = true
    ns.Fire("SETTINGS")
    Stub.advance(1)
    check(Item(0, 1).junk, "soulbound armour of a kind the character can't wear is junk")
    check(Item(0, 2).junk, "so is another class's")
    check(not Item(0, 3).junk, "gear for a later level is not")
    check(not Item(0, 4).junk, "gear that can still be traded is not")
    check(not Item(0, 5).junk, "gear the character can use is not")
    check(not Item(0, 6).junk, "only weapons and armour")
    local reads = Stub.calls.TooltipReads
    Changed()
    eq(Stub.calls.TooltipReads, reads, "an item is read once, not at every look at the bags")

    -- The Junk button keeps one; protection beats the rule
    Window.Show()
    Stub.advance(1)
    Window.SetMode("junk")
    Window.Cover("0:1"):Click("LeftButton")
    Stub.advance(1)
    check(not Item(0, 1).junk, "a click with the Junk button keeps it")
    Window.Cover("0:1"):Click("LeftButton")
    Stub.advance(1)
    check(Item(0, 1).junk, "and the next makes it junk again")
    Window.SetMode("junk")
    ns.Data.SetProtected(ns.Util.ItemKey(Stub.bags[0][2].link), true)
    Stub.advance(1)
    check(not Item(0, 2).junk, "a protected item is never junk")
    ns.Data.SetProtected(ns.Util.ItemKey(Stub.bags[0][2].link), false)
    Stub.advance(1)

    -- It sells with the rest
    Stub.sold = {}
    Stub.openMerchant()
    Stub.advance(1)
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(3)
    eq(#Stub.sold, 2, "the two pieces that can't be used are sold")
    check(Stub.bags[0][3] and Stub.bags[0][4] and Stub.bags[0][5] and Stub.bags[0][6], "and nothing else")
    Stub.closeMerchant()
    Stub.advance(1)

    -- Learning the skill takes the mark off
    Clear()
    Stub.put(0, 1, 9205, 1)
    Stub.bags[0][1].bound, Stub.bags[0][1].unusable = true, "type"
    Changed()
    check(Item(0, 1).junk, "(junk while it can't be worn)")
    Stub.bags[0][1].unusable = nil
    Stub.fire("SKILL_LINES_CHANGED")
    Stub.advance(1)
    check(not Item(0, 1).junk, "a skill learned: the game is asked again, and it is junk no more")
    ns.settings.junkUnusable = false

    -- ------------------------------------------------------------- gear I have outgrown
    Stub.item(9301, { name = "Worn Chest", quality = 2, level = 40, class = 4, equipLoc = "INVTYPE_CHEST" })
    Stub.item(9302, { name = "Old Chest", quality = 2, level = 20, sell = 300, class = 4, equipLoc = "INVTYPE_CHEST" })
    Stub.item(9303, { name = "Spare Chest", quality = 2, level = 36, sell = 600, class = 4, equipLoc = "INVTYPE_ROBE" })
    Stub.item(9304, { name = "Old Trinket", quality = 2, level = 10, sell = 100, class = 4, equipLoc = "INVTYPE_TRINKET" })
    Stub.item(9305, { name = "Old Tabard", quality = 1, level = 1, sell = 100, class = 4, equipLoc = "INVTYPE_TABARD" })
    Stub.item(9306, { name = "Fishing Pole", quality = 1, level = 5, sell = 50, class = 2, subclass = 20, equipLoc = "INVTYPE_2HWEAPON" })
    Stub.item(9307, { name = "Old Gloves", quality = 2, level = 12, sell = 80, class = 4, equipLoc = "INVTYPE_HAND" })
    Stub.item(9308, { name = "Old Use Helm", quality = 2, level = 15, sell = 90, class = 4, equipLoc = "INVTYPE_HEAD" })
    Stub.item(9309, { name = "Worn Helm", quality = 2, level = 40, class = 4, equipLoc = "INVTYPE_HEAD" })
    Stub.item(9310, { name = "Worn Ring", quality = 2, level = 40, class = 4, equipLoc = "INVTYPE_FINGER" })
    Stub.item(9311, { name = "Weak Ring", quality = 2, level = 22, class = 4, equipLoc = "INVTYPE_FINGER" })
    Stub.item(9312, { name = "Old Ring", quality = 2, level = 15, sell = 70, class = 4, equipLoc = "INVTYPE_FINGER" })
    Stub.item(9313, { name = "Middling Ring", quality = 2, level = 20, sell = 75, class = 4, equipLoc = "INVTYPE_FINGER" })
    Stub.item(9314, { name = "Worn Sword", quality = 2, level = 40, class = 2, equipLoc = "INVTYPE_2HWEAPON" })
    Stub.item(9315, { name = "Old Bow", quality = 2, level = 12, sell = 60, class = 2, equipLoc = "INVTYPE_RANGED" })
    Stub.item(9316, { name = "Old Unbound Chest", quality = 2, level = 10, sell = 40, class = 4, equipLoc = "INVTYPE_CHEST" })
    Stub.worn = { ChestSlot = 9301, HeadSlot = 9309, Finger0Slot = 9310, MainHandSlot = 9314 }
    Clear()
    local function Bound(slot, id, use)
        Stub.put(0, slot, id, 1)
        Stub.bags[0][slot].bound = true
        Stub.bags[0][slot].use = use
    end
    Bound(1, 9302)        -- level 20 against 40 worn
    Bound(2, 9303)        -- level 36 against 40 worn
    Bound(3, 9304)        -- a trinket
    Bound(4, 9305)        -- a tabard
    Bound(5, 9306)        -- a fishing pole
    Bound(6, 9307)        -- gloves, nothing worn there
    Bound(7, 9308, true)  -- far below, but with a Use effect
    Bound(8, 9312)        -- a ring, one ring slot empty
    Bound(9, 9315)        -- a bow, nothing in the ranged slot
    Stub.put(0, 10, 9316, 1) -- far below, not soulbound
    Changed()
    check(not Item(0, 1).junk, "the rule off: outgrown gear is not junk")
    ns.settings.junkOutgrown = true
    ns.Fire("SETTINGS")
    Stub.advance(1)
    eq(ns.JunkRules.OUTGROWN, 0.75, "(outgrown: under three quarters of the worn item's level)")
    check(Item(0, 1).junk, "soulbound gear far under what is worn in its slot is junk")
    check(not Item(0, 2).junk, "gear near what is worn is not")
    check(not Item(0, 3).junk, "a trinket never")
    check(not Item(0, 4).junk, "a tabard never")
    check(not Item(0, 5).junk, "a fishing pole never")
    check(not Item(0, 6).junk, "nothing worn in the slot: nothing to compare with")
    check(not Item(0, 7).junk, "an item with a Use effect is kept")
    check(not Item(0, 8).junk, "a ring while a ring slot is empty is not")
    check(not Item(0, 9).junk, "a bow with nothing in the ranged slot is not")
    check(not Item(0, 10).junk, "gear that can still be traded is not")
    local wornReads = Stub.calls.WornReads
    Changed()
    eq(Stub.calls.WornReads, wornReads, "what is worn is read once, not at every look at the bags")

    -- Two ring slots: the lower of the two worn counts
    Stub.worn.Finger1Slot = 9311 -- level 22
    Bound(11, 9313)              -- level 20: under 40 x 0.75, not under 22 x 0.75
    Stub.fire("PLAYER_EQUIPMENT_CHANGED", 12)
    Changed()
    check(Item(0, 8).junk, "both ring slots filled: a ring far under the lower of the two is junk")
    check(not Item(0, 11).junk, "one that is near the lower of the two is not")

    -- A client without a ranged slot: the main hand counts
    Stub.noRangedSlot = true
    Stub.fire("PLAYER_EQUIPMENT_CHANGED", 16)
    Changed()
    check(Item(0, 9).junk, "no ranged slot on the client: a bow is held against the main hand")
    Stub.noRangedSlot = nil

    -- Changing what is worn asks again
    Stub.worn.ChestSlot = 9302 -- (the old chest's twin, level 20)
    Stub.fire("PLAYER_EQUIPMENT_CHANGED", 5)
    Changed()
    check(not Item(0, 1).junk, "worn gear changed: no longer far under it")
    Stub.worn.ChestSlot = 9301
    Stub.fire("PLAYER_EQUIPMENT_CHANGED", 5)
    Changed()
    check(Item(0, 1).junk, "(and back)")

    -- Kept with the Junk button, like any junk
    Window.SetMode("junk")
    Window.Cover("0:1"):Click("LeftButton")
    Stub.advance(1)
    check(not Item(0, 1).junk, "a click with the Junk button keeps an outgrown piece")
    Window.Cover("0:1"):Click("LeftButton")
    Stub.advance(1)
    Window.SetMode("junk")
    ns.settings.junkOutgrown = false
    Stub.worn = {}

    -- The options have both
    ns.Options.Show()
    Stub.advance(1)
    local found = {}
    for _, frame in ipairs(Stub.frames) do
        local text = frame.text or (frame.label and frame.label.text)
        if text then found[text] = true end
    end
    check(found["Sell 12 stacks at a time"], "the limit's tick box")
    check(found["Gear I can't use is junk"], "the rule's tick box")
    check(found["Gear I have outgrown is junk"], "and the outgrown rule's")
end

return T
