-- Keepbag: Quest Junk. A part of Keepbag that is an addon of its own (the owner: "build it as
-- an entire sub section of the bag addon, separate and below the main keepbag addon. so it can
-- fully be disabled instead of only relying on the settings"): untick it in the game's AddOns
-- list and nothing of it runs. It reaches Keepbag only through KeepbagAPI (Keepbag\Plugins.lua).
--
-- What it does:
--   * a mark on the quest items in your bags that no quest of yours wants any more: gold for a
--     leftover, grey for one that only looks like it (Judge.lua says which is which);
--   * a line in such an item's tooltip saying why;
--   * a button in the bag window that deletes the leftovers, one stack per click (the game
--     allows no more than one, and none from a slash command); a right click lists them.
-- It needs Questie's database for which quests an item belongs to. Without it the button says
-- so and nothing is ever deleted.
--
-- When it looks: half a second after the bags or the quest log change, at most once in that
-- time, and only the quest items get more than a glance. Never when the bags open: that walk
-- is what made QuestJunkSweeper stall them.
local ADDON, ns = ...
local API = KeepbagAPI
local Q, J = ns.Quests, ns.Judge

local PICTURE = "Interface\\AddOns\\Keepbag_QuestJunk\\Media\\Leftover"
local GOLD = { 1, 0.82, 0 }       -- a leftover: the quest colour
local GREY = { 0.72, 0.72, 0.72 } -- one to check by hand
local WAIT = 0.5                  -- seconds after a change before the bags are looked at
local BUDGET = 3                  -- milliseconds a frame for making the list of quests
local LOG_MAX = 200               -- deletes remembered

-- ---------------------------------------------------------------------------------------------
-- Saved data: only what was deleted, newest last (the keep list is Keepbag's shield)
-- ---------------------------------------------------------------------------------------------
function ns.Log(entry)
    local db = KeepbagQuestJunkDB
    if type(db) ~= "table" or type(db.log) ~= "table" then return end
    table.insert(db.log, entry)
    while #db.log > LOG_MAX do table.remove(db.log, 1) end
end

-- ---------------------------------------------------------------------------------------------
-- Looking at the bags
-- ---------------------------------------------------------------------------------------------
local waiting = false
local function Look()
    waiting = false
    if not API.Ready() then return end
    if J.Scan() then API.Redraw() end
end

-- Something changed: look soon (once, however many changes come)
local function Changed()
    if waiting then return end
    waiting = true
    C_Timer.After(WAIT, Look)
end
ns.Changed = Changed

-- The list of every quest's items, a little each frame
local function Build()
    local started = debugprofilestop and debugprofilestop() or 0
    local done = Q.Step(function()
        return debugprofilestop ~= nil and debugprofilestop() - started >= BUDGET
    end)
    if done then
        Changed()
    elseif Q.state == "building" then
        C_Timer.After(0, Build)
    end
end

local function Start()
    if Q.state ~= "none" then return end
    if Q.Begin() then Build() else Changed() end
end

-- ---------------------------------------------------------------------------------------------
-- The mark, the tooltip line, the button
-- ---------------------------------------------------------------------------------------------
API.AddMark({
    key = "questjunk", point = "TOP", size = 14, y = -1,
    test = function(slot, where)
        if where ~= "bags" or not slot.item then return nil end
        local verdict = J.At(slot.bag, slot.slot, slot.item.id)
        if not verdict then return nil end
        -- (Keepbag's corner marks, 0.11.1: a wedge with a bar and a dot for a leftover, a
        -- dotted L for one to check. With the pictures chosen, /kb marks: this part's own.)
        if API.CornerMarks() then return verdict.state == "leftover" and "quest" or "check" end
        local colour = verdict.state == "leftover" and GOLD or GREY
        return PICTURE, colour[1], colour[2], colour[3]
    end,
})

local function Counts()
    local leftover, check = J.Count()
    return leftover, check
end

local function Name(stack)
    return (stack.link or ("item " .. stack.id)) .. (stack.count > 1 and (" x" .. stack.count) or "")
end

API.AddButton({
    key = "questjunk",
    texture = PICTURE,
    mark = "quest",
    state = function()
        return true, Counts() > 0
    end,
    tooltip = function(tooltip)
        tooltip:AddLine("Quest leftovers")
        if Q.state == "failed" then
            tooltip:AddLine("Not working: " .. tostring(Q.error) .. ".", 1, 0.4, 0.4, true)
            tooltip:AddLine("It needs the Questie addon's list of quests to know which quest an item belongs to.", 0.8, 0.8, 0.8, true)
            return
        end
        if Q.state ~= "ready" then
            tooltip:AddLine(("Reading Questie's quests: %d%%."):format(math.floor(Q.Progress() * 100)), 0.8, 0.8, 0.8, true)
            return
        end
        local leftover, check = Counts()
        local nextOne = J.Next()
        if leftover == 0 then
            tooltip:AddLine("No quest item in your bags is a leftover.", 0.8, 0.8, 0.8, true)
        else
            tooltip:AddLine(("%d %s of quest items from quests you have done."):format(leftover, leftover == 1 and "stack" or "stacks"), 1, 1, 1, true)
            if nextOne then
                tooltip:AddLine("Click: delete " .. Name(nextOne), 1, 0.82, 0, true)
                tooltip:AddLine("(" .. nextOne.verdict.reason .. ")", 0.8, 0.8, 0.8, true)
            end
            tooltip:AddLine("One stack a click: the game allows no more. A deleted item is gone.", 0.8, 0.8, 0.8, true)
        end
        if check > 0 then
            tooltip:AddLine(("%d more to check yourself (grey mark): never deleted here."):format(check), 0.8, 0.8, 0.8, true)
        end
        tooltip:AddLine("Right click: list them in chat. Protect an item in Keepbag to keep it.", 0.8, 0.8, 0.8, true)
    end,
    click = function(mouse)
        if mouse == "RightButton" then
            J.Scan()
            if #J.list == 0 then API.Print("No quest leftovers in your bags.") end
            for _, stack in ipairs(J.list) do
                API.Print((stack.verdict.state == "leftover" and "Leftover: " or "Check: ") .. Name(stack) .. " (" .. stack.verdict.reason .. ")")
            end
            return
        end
        if Q.state ~= "ready" then
            API.Print(Q.state == "failed" and ("Quest leftovers aren't working: " .. tostring(Q.error) .. ".")
                or "Still reading Questie's quests: try again in a moment.")
            return
        end
        J.DeleteNext()
        -- (the marks and the count follow once the game has taken the stack away)
        Changed()
    end,
})

-- The reason, in the item's tooltip: for an item of which a marked stack is in the bags
local function TooltipLine(tooltip, data)
    if not tooltip or tooltip ~= GameTooltip or type(data) ~= "table" then return end
    local stack = J.byId[data.id]
    if not stack then return end
    if stack.verdict.state == "leftover" then
        tooltip:AddLine("Quest leftover: " .. stack.verdict.reason, 1, 0.82, 0, true)
    else
        tooltip:AddLine("Maybe a quest leftover: " .. stack.verdict.reason, 0.72, 0.72, 0.72, true)
    end
end
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
    and Enum.TooltipDataType.Item then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        pcall(TooltipLine, tooltip, data)
    end)
end

-- ---------------------------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------------------------
API.On("BAGS", Changed)
API.On("MARKS", Changed) -- (a shield put on or taken off)

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("ADDON_LOADED")
watcher:RegisterEvent("PLAYER_ENTERING_WORLD")
watcher:RegisterEvent("QUEST_LOG_UPDATE")
watcher:RegisterEvent("QUEST_ACCEPTED")
watcher:RegisterEvent("QUEST_REMOVED")
watcher:RegisterEvent("QUEST_TURNED_IN")
watcher:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= ADDON then return end
        if type(KeepbagQuestJunkDB) ~= "table" then KeepbagQuestJunkDB = {} end
        if type(KeepbagQuestJunkDB.log) ~= "table" then KeepbagQuestJunkDB.log = {} end
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- (a few seconds in: the loading screen's own work is over, and Questie has its
        -- corrections in place)
        C_Timer.After(4, Start)
    else
        Changed()
    end
end)
