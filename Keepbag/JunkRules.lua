-- Keepbag: what counts as junk by a rule of Keepbag's own, beyond the game's idea of junk
-- (a grey item that sells) and the player's marks (0.10.13).
--
-- One rule so far, off unless switched on (Options > General > Junk):
--
--   "Gear I can't use is junk": a soulbound weapon or piece of armour this character can't use
--   as it stands: the wrong kind of armour, a weapon it has no skill for, or another class's.
--   Soulbound, so it can't be sold on or sent to another character: the vendor is all it is
--   good for.
--
-- How "can't use" is told: the game writes what a character can't use in red on the item's
-- tooltip: the type at the right of the slot line ("Plate", "Sword") and the "Classes: ..."
-- line. Those two are read, and nothing else: a red "Requires Level 40" is an item for later,
-- not junk. The rule follows the game, so a kind of armour or a weapon skill learned later
-- takes the mark off by itself.
--
-- The rule only ever adds: an item the player keeps (Junk button) or protects is never junk,
-- and a quest item or one with no vendor price is left alone (Data.IsJunk).
--
-- Where the idea comes from (CREDITS.md): Scrap, Vendor, AutoVendor, Peddler and ArkInventory
-- all have a rule of this kind. No code of theirs was read into this file.
local _, ns = ...

local Rules = {}
ns.JunkRules = Rules

local WEAPON, ARMOR = 2, 4 -- item classes

-- link -> true / false: whether the item can't be used, as last read
local cache = {}

local function Red(color)
    if type(color) ~= "table" then return false end
    local r, g, b = color.r, color.g, color.b
    return type(r) == "number" and r > 0.9 and (g or 0) < 0.3 and (b or 0) < 0.3
end

-- "Classes: %s" as this client writes it, up to the names
local classesPrefix
local function ClassesLine(text)
    if type(text) ~= "string" then return false end
    if not classesPrefix then
        local format = type(ITEM_CLASSES_ALLOWED) == "string" and ITEM_CLASSES_ALLOWED or "Classes: %s"
        classesPrefix = format:match("^(.-)%%") or format
    end
    return classesPrefix ~= "" and text:sub(1, #classesPrefix) == classesPrefix
end

-- The tooltip's lines as { left, leftColor, right, rightColor }, or nil when the game has none
-- for the slot yet
local scanner
local function Lines(bag, slot)
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        local ok, data = pcall(C_TooltipInfo.GetBagItem, bag, slot)
        if not ok or type(data) ~= "table" or type(data.lines) ~= "table" or #data.lines == 0 then return nil end
        local lines = {}
        for index, line in ipairs(data.lines) do
            -- (older clients keep a line's fields folded away until asked)
            if line.leftText == nil and TooltipUtil and TooltipUtil.SurfaceArgs then pcall(TooltipUtil.SurfaceArgs, line) end
            lines[index] = { left = line.leftText, leftColor = line.leftColor, right = line.rightText, rightColor = line.rightColor }
        end
        return lines
    end
    -- A client without tooltip data: a tooltip of Keepbag's own, never shown, is read
    if not scanner then
        local ok, frame = pcall(CreateFrame, "GameTooltip", "KeepbagScanTooltip", nil, "GameTooltipTemplate")
        scanner = ok and frame or false
    end
    if not scanner or not scanner.SetBagItem then return nil end
    scanner:SetOwner(WorldFrame or UIParent, "ANCHOR_NONE")
    scanner:ClearLines()
    scanner:SetBagItem(bag, slot)
    local count = scanner.NumLines and scanner:NumLines() or 0
    if count == 0 then return nil end
    local lines = {}
    for index = 1, count do
        local left, right = _G["KeepbagScanTooltipTextLeft" .. index], _G["KeepbagScanTooltipTextRight" .. index]
        local line = {}
        if left and left.GetText then
            line.left = left:GetText()
            local r, g, b = left:GetTextColor()
            line.leftColor = { r = r, g = g, b = b }
        end
        if right and right.GetText and (not right.IsShown or right:IsShown()) then
            line.right = right:GetText()
            local r, g, b = right:GetTextColor()
            line.rightColor = { r = r, g = g, b = b }
        end
        lines[index] = line
    end
    return lines
end

-- Whether the gear in a slot can't be used by this character; nil when the game can't say yet
function Rules.Unusable(bag, slot, item)
    local key = item.link or item.id
    if cache[key] ~= nil then return cache[key] end
    local lines = Lines(bag, slot)
    if not lines then return nil end
    local unusable = false
    for _, line in ipairs(lines) do
        if (line.right and line.right ~= "" and Red(line.rightColor)) or (ClassesLine(line.left) and Red(line.leftColor)) then
            unusable = true
            break
        end
    end
    cache[key] = unusable
    return unusable
end

-- Whether a rule makes the item in a slot junk (before the player's own marks: Data.IsJunk)
function Rules.Auto(bag, slot, item)
    if not (ns.settings and ns.settings.junkUnusable) then return false end
    if not item or not item.bound or item.quest or item.noValue then return false end
    if item.class ~= WEAPON and item.class ~= ARMOR then return false end
    if not item.equipLoc or item.equipLoc == "" then return false end
    return Rules.Unusable(bag, slot, item) == true
end

-- What a character can use changes with its level and what it has learned: read again then
local watcher = CreateFrame("Frame")
watcher:SetScript("OnEvent", function()
    if not next(cache) then return end
    cache = {}
    ns.Fire("MARKS")
end)
ns.On("INIT", function()
    for _, event in ipairs({ "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED" }) do
        pcall(watcher.RegisterEvent, watcher, event)
    end
end)
