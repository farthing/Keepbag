-- Keepbag: Quest Junk. Decides, stack by stack, whether a quest item in the bags can go.
--
-- Verdicts:
--   "leftover"  every quest the item belongs to is done, or can never be done by this
--               character; none can be done again; and nothing says the item has another use.
--               The button in the bag window deletes it.
--   "check"     looks like a leftover, but something could not be confirmed. It gets a mark and
--               its tooltip says why; it is never deleted by this addon.
--   "keep"      still needed: a quest in your log, a quest not done yet, a quest that can be
--               done again, or an item you protected in Keepbag.
--   "ignore"    not a quest item at all (cloth, ore, gear): never looked at further.
--
-- The rules are those of Questbin, the owner's earlier addon of this kind (same author, MIT),
-- which follow what QuestJunkSweeper showed works on WoW: Forever (CREDITS.md): only real quest
-- items are considered, never trade goods that merely appear in a quest's objectives, and every
-- "don't know" from the game counts against deleting. New here: the quests of an item come from
-- a list made of every quest (Quests.lua), not only the few items Questie relates to a quest;
-- a quest for another race or class, or shut out by one already done, no longer holds an item
-- back for ever; Questie's own "can be done again" flags are read beside the game's; and
-- Keepbag's protected mark is the keep list.
local _, ns = ...
local API = KeepbagAPI
local Q = ns.Quests

local J = {}
ns.Judge = J

-- Items with a use outside their quests, found by QuestJunkSweeper's players (item numbers are
-- facts; the reasons are linked in CREDITS.md). Never deleted, whatever the quests say.
J.builtinKeep = {
    [3745] = "Rune of Opening",
    [9173] = "Goblin Transponder",
    [9327] = "Security DELTA Data Access Card",
    [9978] = "Gahz'ridian Detector",
    [12384] = "Cache of Mau'ari",
}

local QUEST_CLASS = 12   -- item class "Quest"
local RARE = 3           -- quality: rare and better are never deleted

local function ItemClass(itemID)
    local ok, id, _, _, _, _, classID = ns.Read(C_Item and C_Item.GetItemInfoInstant, itemID)
    if ok and id == itemID then return classID end
end

local function Quality(itemID)
    local quality = ns.Get(C_Item and C_Item.GetItemQualityByID, itemID)
    if type(quality) == "number" then return quality end
end

-- true, false, or nil when the game won't say
local function HasUse(itemID)
    local fn = C_Item and C_Item.GetItemSpell
    if type(fn) ~= "function" then return nil end
    local ok, spellName, spellID = ns.Read(fn, itemID)
    if not ok then return nil end
    return spellName ~= nil or spellID ~= nil
end

local function ItemName(itemID)
    local name = ns.Get(C_Item and C_Item.GetItemNameByID, itemID)
    if type(name) == "string" and name ~= "" then return name end
end

local function Verdict(state, reason, quests)
    return { state = state, reason = reason, quests = quests or {} }
end

-- One stack. info is the game's quest information for the slot (isQuestItem, questID,
-- isActive) or nil; link is the item's link. Q.ScanLog() must have run.
function J.Judge(itemID, link, info)
    if type(itemID) ~= "number" then return Verdict("ignore", "no item") end
    if type(info) ~= "table" then info = nil end

    -- Only quest items. A quest that wants 10 Linen Cloth must never get cloth deleted.
    local isQuestItem = ItemClass(itemID) == QUEST_CLASS
        or (info and (info.isQuestItem == true or (tonumber(info.questID) or 0) > 0))
    if not isQuestItem then return Verdict("ignore", "not a quest item") end

    if API.IsProtected(API.ItemKey(link, itemID)) then return Verdict("keep", "protected in Keepbag") end
    if J.builtinKeep[itemID] then return Verdict("keep", "has a use outside its quests") end

    if info and info.isActive == true then return Verdict("keep", "needed for a quest you're on") end
    local activeQuest = Q.activeItems[itemID]
    if activeQuest then return Verdict("keep", "needed for " .. Q.Title(activeQuest), { activeQuest }) end
    -- An objective that names the item without its number
    local name = ItemName(itemID)
    if name then
        for _, objective in ipairs(Q.objectiveTexts) do
            if objective.text:find(name, 1, true) then
                return Verdict("keep", "needed for " .. Q.Title(objective.questID), { objective.questID })
            end
        end
    end

    if Q.state == "failed" then return Verdict("check", Q.error or "Questie's database can't be read") end
    local quests = Q.Of(itemID)
    if not quests then return Verdict("check", "the list of quests isn't ready yet") end
    if info and (tonumber(info.questID) or 0) > 0 then
        local found = false
        for _, id in ipairs(quests) do if id == info.questID then found = true end end
        if not found then quests[#quests + 1] = info.questID end
    end
    if #quests == 0 then return Verdict("check", "Questie knows no quest for it") end
    local lost = Q.Unread()

    local unsure, done, never = nil, 0, 0
    for _, questID in ipairs(quests) do
        local on = Q.OnQuest(questID)
        if on == true then return Verdict("keep", "needed for " .. Q.Title(questID), quests) end
        local finished = Q.Completed(questID)
        if finished ~= true and Q.NotForMe(questID) then
            -- (another race's or class's quest, or one shut out by a quest already done:
            -- this character will never need the item for it)
            never = never + 1
        else
            local again = Q.Repeatable(questID)
            if again == true then return Verdict("keep", Q.Title(questID) .. " can be done again", quests) end
            if finished == false then return Verdict("keep", "not done yet: " .. Q.Title(questID), quests) end
            if on == nil or again == nil or finished == nil then
                unsure = unsure or ("can't read the state of " .. Q.Title(questID))
            else
                done = done + 1
            end
        end
    end
    if unsure then return Verdict("check", unsure, quests) end
    if lost then return Verdict("check", "Questie can't tell what " .. Q.Title(lost) .. " needs", quests) end
    if not Q.logReliable then return Verdict("check", "couldn't read the whole quest log", quests) end
    -- (nothing done at all, only quests that aren't this character's: how did it get here?
    -- Not sure enough to delete.)
    if done == 0 then return Verdict("check", "its quests aren't ones this character can do", quests) end

    local use = HasUse(itemID)
    if use ~= false then
        return Verdict("check", use and "it can be used" or "can't tell if it has a use", quests)
    end
    local quality = Quality(itemID)
    if type(quality) ~= "number" then return Verdict("check", "quality unknown", quests) end
    if quality >= RARE then return Verdict("check", "rare or better", quests) end

    local reason
    if done == 1 and never == 0 then
        for _, questID in ipairs(quests) do reason = "done: " .. Q.Title(questID) end
    elseif never == 0 then
        reason = "all " .. done .. " quests done"
    else
        reason = done .. (done == 1 and " quest done, " or " quests done, ") .. never .. " not for this character"
    end
    return Verdict("leftover", reason, quests)
end

-- ---------------------------------------------------------------------------------------------
-- The bags. Read here with the few calls it takes (what is in a slot, and whether the game
-- calls it a quest item), not through Keepbag's own reading of the bags, which does far more
-- per slot: only a quest item is looked at any further.
-- ---------------------------------------------------------------------------------------------
local function Stack(bag, slot)
    local info = ns.Get(C_Container and C_Container.GetContainerItemInfo, bag, slot)
    if type(info) ~= "table" or type(info.itemID) ~= "number" then return nil end
    return { bag = bag, slot = slot, id = info.itemID, link = info.hyperlink, count = info.stackCount or 1,
        locked = info.isLocked and true or false }
end

local function JudgeStack(stack)
    local info = ns.Get(C_Container and C_Container.GetContainerItemQuestInfo, stack.bag, stack.slot)
    stack.verdict = J.Judge(stack.id, stack.link, info)
    return stack
end

J.list = {}        -- the quest items in the bags, as last judged: leftovers and those to check
J.bySlot = {}      -- ["bag:slot"] = its entry
J.byId = {}        -- [item number] = one of its entries (for the tooltip's line)
J.signature = ""   -- changes when what is marked changes

-- Looks at the bags again. Returns whether anything marked changed.
function J.Scan()
    Q.ScanLog()
    local list, bySlot, byId, parts = {}, {}, {}, {}
    local size = C_Container and C_Container.GetContainerNumSlots
    for _, bag in ipairs(API.Bags()) do
        if bag ~= API.KEYRING then
            for slot = 1, (ns.Get(size, bag) or 0) do
                local stack = Stack(bag, slot)
                if stack then
                    JudgeStack(stack)
                    local state = stack.verdict.state
                    if state == "leftover" or state == "check" then
                        list[#list + 1] = stack
                        bySlot[bag .. ":" .. slot] = stack
                        byId[stack.id] = byId[stack.id] or stack
                        parts[#parts + 1] = bag .. ":" .. slot .. ":" .. stack.id .. ":" .. stack.count .. ":" .. state
                    end
                end
            end
        end
    end
    local signature = table.concat(parts, " ")
    local changed = signature ~= J.signature
    J.list, J.bySlot, J.byId, J.signature = list, bySlot, byId, signature
    return changed
end

-- What was last decided about a slot holding this item, or nil
function J.At(bag, slot, itemID)
    local stack = J.bySlot[bag .. ":" .. slot]
    if stack and stack.id == itemID then return stack.verdict end
end

-- How many stacks are leftovers, and how many are to be checked by hand
function J.Count()
    local leftover, check = 0, 0
    for _, stack in ipairs(J.list) do
        if stack.verdict.state == "leftover" then leftover = leftover + 1 else check = check + 1 end
    end
    return leftover, check
end

-- The leftover the next click deletes, or nil
function J.Next()
    for _, stack in ipairs(J.list) do
        if stack.verdict.state == "leftover" and not stack.locked then return stack end
    end
end

-- ---------------------------------------------------------------------------------------------
-- Deleting. Only ever inside a click: the game allows ONE delete per click or key press (since
-- 9.1.5 on retail, and on Classic and Forever since 2025) and none at all from a slash command
-- or a macro (sources in CREDITS.md). So every click removes one stack, and the stack is
-- looked at again right before it goes: the same item, as many of it, still a leftover.
-- ---------------------------------------------------------------------------------------------
local function CursorEmpty()
    local ok, kind = ns.Read(GetCursorInfo)
    return ok and kind == nil
end

-- Can anything be deleted right now? Returns false and why not.
function J.Ready()
    if InCombatLockdown and InCombatLockdown() then return false, "you are in combat" end
    if not CursorEmpty() then return false, "something is on the cursor" end
    local ok, targeting = ns.Read(SpellIsTargeting)
    if ok and targeting then return false, "a spell is waiting for a target" end
    if type(DeleteCursorItem) ~= "function" or type(C_Container) ~= "table"
        or type(C_Container.PickupContainerItem) ~= "function" then
        return false, "this client lets no addon delete an item"
    end
    return true
end

-- Deletes one stack. Returns "deleted", "skipped" (it changed or is needed now: move on) or
-- "refused" (the game said no: stop for this click).
local function DeleteOne(seen)
    local now = Stack(seen.bag, seen.slot)
    if not now or now.id ~= seen.id or now.link ~= seen.link or now.count ~= seen.count or now.locked then
        return "skipped"
    end
    JudgeStack(now)
    if now.verdict.state ~= "leftover" then return "skipped" end
    if not J.Ready() then return "refused" end

    C_Container.PickupContainerItem(now.bag, now.slot)
    local ok, kind, cursorID = ns.Read(GetCursorInfo)
    if not ok or kind ~= "item" or cursorID ~= now.id then
        -- Not what was picked up: put whatever it is back and stop
        if not CursorEmpty() then ns.Read(ClearCursor) end
        return "refused"
    end
    ns.Read(DeleteCursorItem)
    if not CursorEmpty() then
        -- Still in hand: the delete was refused. Put it back where it was.
        ns.Read(ClearCursor)
        return "refused"
    end
    ns.Log({ time = time and time() or 0, id = now.id, link = now.link, count = now.count, reason = now.verdict.reason })
    return "deleted", now
end

-- Deletes the first leftover. Returns how many went (0 or 1). Call it only from inside a click,
-- and at once: a timer loses the click.
function J.DeleteNext()
    local ready, why = J.Ready()
    if not ready then
        API.Print("Can't delete a quest leftover now: " .. why .. ".")
        return 0
    end
    J.Scan()
    local leftovers = {}
    for _, stack in ipairs(J.list) do
        if stack.verdict.state == "leftover" then leftovers[#leftovers + 1] = stack end
    end
    for index, stack in ipairs(leftovers) do
        local result, gone = DeleteOne(stack)
        if result == "deleted" then
            local left = #leftovers - index
            API.Print("Deleted " .. (gone.link or ("item " .. gone.id)) .. (gone.count > 1 and (" x" .. gone.count) or "")
                .. " (" .. gone.verdict.reason .. "). "
                .. (left > 0 and (left .. " more: click again.") or "No leftovers remain."))
            return 1
        elseif result == "refused" then
            API.Print("The game refused the delete. Nothing was removed.")
            return 0
        end
        -- "skipped": the stack changed since it was looked at; try the next, the click isn't spent
    end
    API.Print("There are no quest leftovers to delete.")
    return 0
end
