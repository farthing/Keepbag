-- Keepbag: Quest Junk. What is known about quests: which quests an item belongs to (from
-- Questie's database), which quests you are on (the quest log), and whether a quest is done,
-- can be done again, or can never be done by this character.
--
-- Everything read from the game or from Questie goes through Read(), so a missing or failing
-- function gives "don't know" (nil) and not an error. "Don't know" never lets an item be
-- deleted (Judge.lua).
--
-- Where the quests of an item come from. Questie's database (the QuestieDB addon) tells, for
-- each QUEST, the items it wants; for an item it only has "relatedQuests", which few items
-- carry. So the list item -> quests is made here by going through every quest once, as
-- Questie's own Journey does for its item pages (see CREDITS.md). That is some thousands of
-- quests: it is done a few milliseconds a frame, starting a moment after login, and until it
-- is done no quest item is judged at all.
local ADDON, ns = ...

local Q = {}
ns.Quests = Q

function ns.Read(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end

-- The first value of a safe call, or nil
function ns.Get(fn, ...)
    local ok, value = ns.Read(fn, ...)
    if ok then return value end
end

local function List(value)
    return type(value) == "table" and value or {}
end

-- What Questie says about a quest, and whether the question failed (an error inside its
-- database). Nothing there is an answer (nil); a failure is a "don't know".
local function Ask(fn, id)
    if type(fn) ~= "function" then return nil, false end
    local ok, value = pcall(fn, id)
    if ok then return value, false end
    return nil, true
end

-- ---------------------------------------------------------------------------------------------
-- Questie's database
-- ---------------------------------------------------------------------------------------------
-- QuestieDB hands its tables out by a numbered agreement ("contract") and says so when it no
-- longer honours the number asked for. 6 is the one this was written against (QuestieDB
-- 1.1.13); nothing used here is newer than that.
local CONTRACT = 6
local lib

-- Questie's database, or nil and why not
function Q.Lib()
    if lib then return lib end
    if type(GetLibQuestieDB) ~= "function" then
        return nil, "Questie's database (the QuestieDB addon) isn't loaded"
    end
    local ok, got, message = pcall(GetLibQuestieDB, CONTRACT, ADDON)
    if ok and type(got) == "table" and type(got.Quest) == "table" and type(got.Item) == "table" then
        lib = got
        return lib
    end
    return nil, "Questie's database didn't answer (" .. tostring(ok and message or got) .. ")"
end

-- "none" (not started), "building", "ready", or "failed" (Q.error says why)
Q.state = "none"
Q.error = nil
local index      -- [item id] = { quest id, ... } once built
local building   -- { ids = quest ids, at = how far, index = the list being made, seen = {}, unread = {} }
local unread = {} -- the quests whose items Questie couldn't tell: any item may be one of theirs

local function Add(work, itemID, questID)
    if type(itemID) ~= "number" or itemID <= 0 then return end
    local seen = work.seen[itemID]
    if not seen then
        seen = {}
        work.seen[itemID] = seen
        work.index[itemID] = {}
    end
    if not seen[questID] then
        seen[questID] = true
        table.insert(work.index[itemID], questID)
    end
end

-- Every item one quest has to do with: its item objectives, the item a spell objective is cast
-- with, the items it needs otherwise, the item it hands out, and an item that starts it
local function OneQuest(work, db, questID)
    local failed = false
    local function Tell(fn)
        local value, bad = Ask(fn, questID)
        failed = failed or bad
        return value
    end
    local objectives = Tell(db.Quest.objectives)
    if type(objectives) == "table" then
        for _, item in ipairs(List(objectives[3])) do
            if type(item) == "table" then Add(work, item[1], questID) end
        end
        for _, spell in ipairs(List(objectives[6])) do
            if type(spell) == "table" then Add(work, spell[3], questID) end
        end
    end
    for _, itemID in ipairs(List(Tell(db.Quest.requiredSourceItems))) do
        Add(work, itemID, questID)
    end
    Add(work, Tell(db.Quest.sourceItemId), questID)
    local startedBy = Tell(db.Quest.startedBy)
    if type(startedBy) == "table" then
        for _, itemID in ipairs(List(startedBy[3])) do Add(work, itemID, questID) end
    end
    if failed then table.insert(work.unread, questID) end
end

-- Starts the list. Returns false when it can't be made (Q.state is "failed" then).
function Q.Begin()
    if Q.state ~= "none" then return Q.state ~= "failed" end
    local db, why = Q.Lib()
    if not db then
        Q.state, Q.error = "failed", why
        return false
    end
    local ids = ns.Get(db.Quest.GetAllIds)
    if type(ids) ~= "table" then
        Q.state, Q.error = "failed", "Questie's database gave no list of quests"
        return false
    end
    building = { ids = ids, at = 0, index = {}, seen = {}, unread = {} }
    Q.state = "building"
    return true
end

-- Goes on with the list until enough() says stop (asked after every quest) or it is done.
-- Returns true once it is done.
function Q.Step(enough)
    if Q.state ~= "building" then return Q.state == "ready" end
    local db = Q.Lib()
    local work = building
    while true do
        work.at = work.at + 1
        local questID = work.ids[work.at]
        if questID == nil then
            index, unread, building = work.index, work.unread, nil
            Q.state = "ready"
            return true
        end
        if type(questID) == "number" then OneQuest(work, db, questID) end
        if enough and enough() then return false end
    end
end

-- How far the list is, 0 to 1
function Q.Progress()
    if Q.state == "ready" then return 1 end
    if not building or #building.ids == 0 then return 0 end
    return building.at / #building.ids
end

-- The quests an item belongs to, sorted, or nil while that isn't known
function Q.Of(itemID)
    if Q.state ~= "ready" or not index then return nil end
    local db = Q.Lib()
    if not db then return nil end
    local quests, seen = {}, {}
    local function add(id)
        if type(id) == "number" and id > 0 and not seen[id] then
            seen[id] = true
            quests[#quests + 1] = id
        end
    end
    for _, id in ipairs(index[itemID] or {}) do add(id) end
    local related, relatedFailed = Ask(db.Item.relatedQuests, itemID)
    local starts, startsFailed = Ask(db.Item.startQuest, itemID)
    if relatedFailed or startsFailed then return nil end
    for _, id in ipairs(List(related)) do add(id) end
    add(starts)
    table.sort(quests)
    return quests
end

-- ---------------------------------------------------------------------------------------------
-- The quest log: which quests you are on, and which items their objectives name
-- ---------------------------------------------------------------------------------------------
Q.active, Q.activeItems, Q.objectiveTexts, Q.logReliable = {}, {}, {}, false

-- Returns whether everything read cleanly; when it didn't, nothing is judged junk.
function Q.ScanLog()
    local active, items, texts = {}, {}, {}
    Q.active, Q.activeItems, Q.objectiveTexts = active, items, texts
    local log = C_QuestLog
    local ok, count = ns.Read(log and log.GetNumQuestLogEntries)
    if not ok or type(count) ~= "number" or count > 1000 then
        Q.logReliable = false
        return false
    end
    local reliable = true
    for entry = 1, count do
        local info = ns.Get(log.GetInfo, entry)
        if type(info) ~= "table" then
            reliable = false
        elseif not info.isHeader then
            local questID = info.questID or ns.Get(log.GetQuestIDForLogIndex, entry)
            if type(questID) ~= "number" or questID <= 0 then
                reliable = false
            else
                active[questID] = true
                local objectives = ns.Get(log.GetQuestObjectives, questID)
                if type(objectives) ~= "table" then
                    reliable = false
                else
                    for _, objective in ipairs(objectives) do
                        if type(objective) == "table" then
                            if objective.type == "item" and type(objective.objectID) == "number" then
                                items[objective.objectID] = questID
                            end
                            if type(objective.text) == "string" and objective.text ~= "" then
                                texts[#texts + 1] = { questID = questID, text = objective.text }
                            end
                        else
                            reliable = false
                        end
                    end
                end
            end
        end
    end
    Q.logReliable = reliable
    return reliable
end

-- ---------------------------------------------------------------------------------------------
-- One quest. Each answers true, false, or nil when it can't be told.
-- ---------------------------------------------------------------------------------------------
function Q.Completed(questID)
    local done = ns.Get(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, questID)
    if done == true or done == false then return done end
end

function Q.OnQuest(questID)
    if Q.active[questID] then return true end
    local on = ns.Get(C_QuestLog and C_QuestLog.IsOnQuest, questID)
    if on == true or on == false then return on end
end

local function Has(flags, flag)
    if type(flags) ~= "number" or not bit or not bit.band then return nil end
    return bit.band(flags, flag) ~= 0
end

-- Can it be done again? The game's own answer, and Questie's: its "repeatable" special flag
-- (1), and the daily (4096) and weekly (32768) quest flags. Either saying yes is a yes.
local REPEATABLE, DAILY, WEEKLY = 1, 4096, 32768
function Q.Repeatable(questID)
    local game = ns.Get(C_QuestLog and C_QuestLog.IsRepeatableQuest, questID)
    if game == true then return true end
    local db = Q.Lib()
    local special, flags, specialFailed, flagsFailed
    if db then
        special, specialFailed = Ask(db.Quest.specialFlags, questID)
        flags, flagsFailed = Ask(db.Quest.questFlags, questID)
    end
    local theirs = Has(special, REPEATABLE)
    if theirs or Has(flags, DAILY) or Has(flags, WEEKLY) then return true end
    if specialFailed or flagsFailed then return nil end
    if game == false or theirs == false then return false end
end

-- A quest whose items Questie couldn't tell and that may still be done, or nil: it might want
-- any item there is
function Q.Unread()
    for _, questID in ipairs(unread) do
        if Q.Completed(questID) ~= true or Q.Repeatable(questID) ~= false then return questID end
    end
end

-- This character's race and class as Questie's quests name them (one bit each)
local raceMask, classMask
local function Masks()
    if raceMask ~= nil then return end
    raceMask, classMask = false, false
    local db = Q.Lib()
    local raceID = select(3, ns.Read(UnitRace, "player")) and select(4, ns.Read(UnitRace, "player"))
    if type(raceID) == "number" then
        local known = db and type(db.Enum) == "table" and type(db.Enum.raceMaskById) == "table" and db.Enum.raceMaskById[raceID]
        if type(known) == "number" then
            raceMask = known
        elseif raceID >= 1 and raceID <= 31 then
            raceMask = 2 ^ (raceID - 1)
        end
    end
    local classID = select(4, ns.Read(UnitClass, "player"))
    if type(classID) == "number" and classID >= 1 and classID <= 31 then classMask = 2 ^ (classID - 1) end
end

-- A quest this character can never do: for another race (the other faction's, mostly) or
-- another class, or shut out by a quest already done (Questie's "exclusiveTo": only one of the
-- set can be done). Only a plain yes counts; anything unreadable is "no".
function Q.NotForMe(questID)
    local db = Q.Lib()
    if not db then return false end
    Masks()
    local races = ns.Get(db.Quest.requiredRaces, questID)
    if raceMask and type(races) == "number" and races ~= 0 and Has(races, raceMask) == false then return true end
    local classes = ns.Get(db.Quest.requiredClasses, questID)
    if classMask and type(classes) == "number" and classes ~= 0 and Has(classes, classMask) == false then return true end
    for _, other in ipairs(List(ns.Get(db.Quest.exclusiveTo, questID))) do
        if type(other) == "number" and Q.Completed(other) == true then return true end
    end
    return false
end

-- A quest's name: the game's first, then Questie's, then its number
function Q.Title(questID)
    local title = ns.Get(C_QuestLog and C_QuestLog.GetTitleForQuestID, questID)
    if type(title) ~= "string" or title == "" then
        local db = Q.Lib()
        title = db and ns.Get(db.Quest.name, questID)
    end
    if type(title) ~= "string" or title == "" then title = "quest " .. tostring(questID) end
    return title
end
