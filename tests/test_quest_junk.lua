-- 0.11.0: the Quest Junk part (Keepbag_QuestJunk). An addon of its own beside Keepbag: it marks
-- the quest items no quest wants any more and deletes them, one stack per click on its button.
-- Here against a stand-in for Questie's database and the game's quest log:
--   what is a leftover, what is only "to check", what is kept, what is never looked at
--   the mark on the items and the button in the bag window
--   one stack a click, looked at again just before it goes; nothing in combat, nothing with
--   the cursor full, nothing when the game refuses
--   Keepbag's shield keeps an item; the delete is written down
--   without Questie's database nothing is ever deleted
local T = {}

-- The quests: 100 done; 101 in the log (wants 7002); 102 not done; 103 done but can be done
-- again; 104 done; 105 for another race (not done); 106 done, shuts out 107; 107 not done
local QUESTS = {
    [100] = { name = "The Done Deed", objectives = { nil, nil, { { 7001 }, { 7007 } } } },
    [101] = { name = "Still Going", objectives = { nil, nil, { { 7002 } } } },
    [102] = { name = "Not Yet", objectives = { nil, nil, { { 7003 } } } },
    [103] = { name = "Again and Again", objectives = { nil, nil, { { 7004 } } }, specialFlags = 1 },
    [104] = { name = "Old Errand", requiredSourceItems = { 7005, 7006 }, sourceItemId = 7010, startedBy = { nil, nil, { 7011 } } },
    [105] = { name = "For the Horde", objectives = { nil, nil, { { 7010 } } }, requiredRaces = 2 },
    [106] = { name = "The Left Path", objectives = { nil, nil, { { 7012 } } } },
    [107] = { name = "The Right Path", objectives = { nil, nil, { { 7012 } } }, exclusiveTo = { 106 } },
    [108] = { name = "Only Theirs", objectives = { nil, nil, { { 7013 } } }, requiredClasses = 1 },
}

function T.before()
    Stub.item(7001, { name = "Spent Token", quality = 1, class = 12 })          -- quest 100 done: leftover
    Stub.item(7002, { name = "Wanted Feather", quality = 1, class = 12 })       -- quest in the log: keep
    Stub.item(7003, { name = "Sealed Letter", quality = 1, class = 12 })        -- quest not done: keep
    Stub.item(7004, { name = "Daily Scrap", quality = 1, class = 12 })          -- can be done again: keep
    Stub.item(7005, { name = "Odd Whistle", quality = 1, class = 12, use = true }) -- done, but usable: check
    Stub.item(7006, { name = "Fine Relic", quality = 3, class = 12 })           -- done, but rare: check
    Stub.item(7007, { name = "Linen Cloth", quality = 1, class = 7 })           -- a trade good: never looked at
    Stub.item(7008, { name = "Strange Rock", quality = 1, class = 12 })         -- no quest known: check
    Stub.item(7009, { name = "Spent Token Two", quality = 1, class = 12 })      -- (unused number)
    Stub.item(7010, { name = "Borrowed Key", quality = 1, class = 12 })         -- 104 done, 105 not this race: leftover
    Stub.item(7011, { name = "Torn Note", quality = 1, class = 12 })            -- started 104, done: leftover
    Stub.item(7012, { name = "Path Marker", quality = 1, class = 12 })          -- 106 done, 107 shut out: leftover
    Stub.item(7013, { name = "Their Badge", quality = 1, class = 12 })          -- only another class's quest: check
    Stub.item(3745, { name = "Rune of Opening", quality = 1, class = 12 })      -- known to have a use: keep
    Stub.bags[0] = { size = 12 }
    Stub.bags[1] = { size = 4 }
    Stub.quests = {
        [100] = { title = "The Done Deed", done = true },
        [101] = { title = "Still Going", on = true, items = { 7002 } },
        [102] = { title = "Not Yet" },
        [103] = { title = "Again and Again", done = true },
        [104] = { title = "Old Errand", done = true },
        [105] = { title = "For the Horde" },
        [106] = { title = "The Left Path", done = true },
        [107] = { title = "The Right Path" },
        [108] = { title = "Only Theirs" },
    }
    -- Questie's database, as its consumers get it: one function per field
    local lib = { Quest = {}, Item = {}, Enum = { raceMaskById = { [1] = 1, [2] = 2 } } }
    for _, field in ipairs({ "objectives", "requiredSourceItems", "sourceItemId", "startedBy", "specialFlags",
        "questFlags", "requiredRaces", "requiredClasses", "exclusiveTo", "name" }) do
        lib.Quest[field] = function(id)
            local quest = QUESTS[id]
            return quest and quest[field]
        end
    end
    function lib.Quest.GetAllIds()
        local ids = {}
        for id in pairs(QUESTS) do ids[#ids + 1] = id end
        table.sort(ids)
        return ids
    end
    function lib.Item.relatedQuests(id) return id == 3745 and { 100 } or nil end
    function lib.Item.startQuest() return nil end
    Stub.questieAsked = {}
    function GetLibQuestieDB(contract, name)
        table.insert(Stub.questieAsked, tostring(contract) .. ":" .. tostring(name))
        if Stub.noQuestie then return nil, "contract too old" end
        return lib
    end
end

local function Said(text)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end

local function Fill()
    for bag = 0, 1 do
        for slot = 1, Stub.bags[bag].size do Stub.bags[bag][slot] = nil end
    end
    Stub.put(0, 1, 7001, 4)
    Stub.put(0, 2, 7002, 1)
    Stub.put(0, 3, 7003, 1)
    Stub.put(0, 4, 7004, 2)
    Stub.put(0, 5, 7005, 1)
    Stub.put(0, 6, 7006, 1)
    Stub.put(0, 7, 7007, 20)
    Stub.put(0, 8, 7008, 1)
    Stub.put(0, 9, 7010, 1)
    Stub.put(0, 10, 7011, 1)
    Stub.put(0, 11, 3745, 1)
    Stub.put(1, 1, 7012, 1)
    Stub.put(1, 2, 7013, 1)
    Stub.put(1, 3, 7001, 1)
    Stub.fire("BAG_UPDATE", 0)
    Stub.fire("BAG_UPDATE", 1)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local part = Stub.parts.Keepbag_QuestJunk
    check(part ~= nil and KeepbagAPI ~= nil, "the part is loaded, on Keepbag's own interface")
    local J, Q = part.Judge, part.Quests
    Stub.realMoves = true
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    eq(Q.state, "none", "nothing is read of Questie's quests while the game is still loading")
    Stub.advance(6)
    eq(Q.state, "ready", "a few seconds in, the list of every quest's items is made")
    eq(Stub.questieAsked[1], "6:Keepbag_QuestJunk", "Questie's database is asked for properly, by contract and name")
    eq(type(KeepbagQuestJunkDB) == "table" and type(KeepbagQuestJunkDB.log), "table", "its saved data is there")

    Fill()
    local function State(bag, slot)
        local stack = J.bySlot[bag .. ":" .. slot]
        return stack and stack.verdict.state or "none"
    end
    eq(State(0, 1), "leftover", "an item of a quest that is done")
    eq(State(0, 2), "none", "an item a quest in the log wants is kept")
    eq(State(0, 3), "none", "an item of a quest not done yet is kept")
    eq(State(0, 4), "none", "an item of a quest that can be done again is kept")
    eq(State(0, 5), "check", "a leftover that can be used is only to check")
    eq(State(0, 6), "check", "a rare leftover is only to check")
    eq(State(0, 7), "none", "cloth a done quest wanted is never looked at")
    eq(State(0, 8), "check", "a quest item Questie knows no quest for is only to check")
    eq(State(0, 9), "leftover", "done, and its other quest is another race's")
    eq(State(0, 10), "leftover", "the item that started a quest now done")
    eq(State(0, 11), "none", "an item known to have a use outside its quests is kept")
    eq(State(1, 1), "leftover", "done, and its other quest is shut out by that one")
    eq(State(1, 2), "check", "only another class's quest: not sure enough")
    local leftover, toCheck = J.Count()
    eq(leftover, 5, "five leftover stacks")
    eq(toCheck, 4, "four to check")
    check(J.bySlot["0:1"].verdict.reason:find("The Done Deed", 1, true), "the reason names the quest: " .. J.bySlot["0:1"].verdict.reason)

    -- The mark and the button, in the bag window
    ns.Window.Show()
    Stub.advance(1)
    local function Mark(key)
        local cover = ns.Window.Cover(key)
        return cover and cover.extra and cover.extra.questjunk
    end
    check(Mark("0:1") and Mark("0:1"):IsShown(), "a leftover wears the mark")
    -- (0.11.1: Keepbag's corner marks, top left)
    eq(Mark("0:1").texture, "Interface\\AddOns\\Keepbag\\Media\\CornerQuest", "the quest corner")
    eq(Mark("0:1").points[1][1], "TOPLEFT", "in the top left corner")
    eq(Mark("0:1").vertex[2], 0.88, "in yellow")
    check(Mark("0:5") and Mark("0:5"):IsShown(), "one to check wears a mark too")
    eq(Mark("0:5").texture, "Interface\\AddOns\\Keepbag\\Media\\CornerCheck", "the dotted corner")
    -- (with the pictures chosen, /kb marks: the part's own picture, top centre)
    SlashCmdList.KEEPBAG("marks")
    Stub.advance(1)
    eq(Mark("0:1").texture, "Interface\\AddOns\\Keepbag_QuestJunk\\Media\\Leftover", "the part's own picture")
    eq(ns.Window.pluginButtons.questjunk.glyph.texture, "Interface\\AddOns\\Keepbag_QuestJunk\\Media\\Leftover", "on its button too")
    eq(ns.Window.pluginButtons.questjunk.glyph.vertex[2], 1, "white, as drawn")
    eq(Mark("0:1").points[1][1], "TOP", "top centre")
    eq(Mark("0:1").vertex[2], 0.82, "in the quest colour")
    check(Mark("0:5"):IsShown() and Mark("0:5").vertex[1] == 0.72, "one to check wears it in grey")
    SlashCmdList.KEEPBAG("marks")
    Stub.advance(1)
    eq(Mark("0:1").texture, "Interface\\AddOns\\Keepbag\\Media\\CornerQuest", "and the corner again")
    check(not (Mark("0:2") and Mark("0:2"):IsShown()), "an item still wanted wears none")
    check(not (Mark("0:7") and Mark("0:7"):IsShown()), "nor does cloth")
    local button = ns.Window.pluginButtons.questjunk
    check(button ~= nil and button:IsShown(), "the button is in the bag window")
    eq(button.glyph.texture, "Interface\\AddOns\\Keepbag\\Media\\CornerQuest", "showing the quest corner (0.11.2)")
    eq(button.glyph.vertex[2], 0.88, "in yellow")
    eq(button:GetAlpha(), 1, "lit: there are leftovers")
    local tip = { lines = {} }
    function tip:AddLine(text) table.insert(self.lines, text) end
    ns.Plugins.buttons[1].tooltip(tip)
    local text = table.concat(tip.lines, " | ")
    check(text:find("5 stacks", 1, true), "its tooltip counts them: " .. text)
    check(text:find("Spent Token", 1, true) and text:find("x4", 1, true), "and names the stack the next click deletes")
    check(text:find("4 more to check", 1, true), "and those to check")

    -- One stack a click
    Stub.chat = {}
    button.scripts.OnClick(button, "LeftButton")
    eq(#Stub.deleted, 1, "a click deletes one stack")
    eq(Stub.deleted[1], "0:1:7001:4", "the first leftover")
    check(Said("Deleted") and Said("4 more"), "and says so, and how many are left")
    eq(#KeepbagQuestJunkDB.log, 1, "the delete is written down")
    eq(KeepbagQuestJunkDB.log[1].id, 7001, "with the item")
    Stub.advance(1)
    check(not (Mark("0:1") and Mark("0:1"):IsShown()), "the mark is gone with the stack")

    -- Not in combat, not with the cursor full, not when the game refuses
    Stub.lockdown = true
    button.scripts.OnClick(button, "LeftButton")
    eq(#Stub.deleted, 1, "nothing is deleted in combat")
    Stub.lockdown = false
    Stub.cursorKind = "money"
    button.scripts.OnClick(button, "LeftButton")
    eq(#Stub.deleted, 1, "nothing with something on the cursor")
    Stub.cursorKind = nil
    Stub.refuseDelete = true
    Stub.chat = {}
    button.scripts.OnClick(button, "LeftButton")
    eq(#Stub.deleted, 1, "a delete the game refuses removes nothing")
    check(Said("refused"), "and says so")
    check(Stub.cursorItem == nil and Stub.bags[0][9] ~= nil and not Stub.bags[0][9].locked, "the stack is back in its slot")
    Stub.refuseDelete = nil
    Stub.advance(1)

    -- Keepbag's shield keeps an item
    ns.Data.SetProtected(ns.Util.ItemKey(Stub.bags[0][9].link), true)
    ns.Fire("MARKS")
    Stub.advance(1)
    eq(State(0, 9), "none", "a protected item is kept")
    button.scripts.OnClick(button, "LeftButton")
    eq(Stub.deleted[2], "0:10:7011:1", "the click passes it by and takes the next")
    Stub.advance(1)

    -- A stack that changed since it was looked at is looked at again
    Stub.quests[106].done = false -- (the quest of the path marker is open again)
    button.scripts.OnClick(button, "LeftButton")
    eq(Stub.deleted[3], "1:3:7001:1", "an item whose quest is no longer done is not deleted: the next one goes")
    Stub.advance(1)
    eq(State(1, 1), "none", "and it has lost its mark")
    Stub.chat = {}
    button.scripts.OnClick(button, "LeftButton")
    eq(#Stub.deleted, 3, "with no leftovers left a click deletes nothing")
    check(Said("no quest leftovers"), "and says so")
    eq(button:GetAlpha(), 0.45, "the button is dim")

    -- A right click lists them
    Stub.chat = {}
    button.scripts.OnClick(button, "RightButton")
    check(Said("Check: ") and Said("Odd Whistle"), "a right click lists what is marked, with the reason")
    eq(#Stub.deleted, 3, "and deletes nothing")

    -- The quest log changing is followed
    Stub.quests[102].done = true
    Stub.fire("QUEST_TURNED_IN", 102)
    Stub.advance(1)
    eq(State(0, 3), "leftover", "handing a quest in makes its item a leftover")
    Stub.questLogBroken = true
    Stub.fire("QUEST_LOG_UPDATE")
    Stub.advance(1)
    eq(State(0, 3), "check", "a quest log that can't be read: nothing is a leftover")
    Stub.questLogBroken = nil

    -- Without Questie's database
    Stub.noQuestie = true
    ns = Stub.reload()
    Stub.advance(6)
    part = Stub.parts.Keepbag_QuestJunk
    eq(part.Quests.state, "failed", "Questie's database not answering is noticed")
    ns.Window.Show()
    Stub.advance(1)
    eq(part.Judge.Count(), 0, "then nothing is a leftover")
    button = ns.Window.pluginButtons.questjunk
    local before = #Stub.deleted
    Stub.chat = {}
    button.scripts.OnClick(button, "LeftButton")
    eq(#Stub.deleted, before, "and a click deletes nothing")
    check(Said("aren't working"), "and says why")
    Stub.noQuestie = nil
end

return T
