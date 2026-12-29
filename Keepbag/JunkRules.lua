-- Keepbag: what counts as junk by a rule of Keepbag's own, beyond the game's idea of junk
-- (a grey item that sells) and the player's marks (0.10.13).
--
-- Two rules, each off unless switched on (Options > General > Junk). Both are about soulbound
-- weapons and armour only: soulbound, so they can't be sold on or sent to another character,
-- and the vendor is all they are good for.
--
--   "Gear I can't use is junk" (junkUnusable, 0.10.13): gear this character can't use as it
--   stands: the wrong kind of armour, a weapon it has no skill for, or another class's.
--   How "can't use" is told: the game writes what a character can't use in red on the item's
--   tooltip: the type at the right of the slot line ("Plate", "Sword") and the "Classes: ..."
--   line. Those two are read, and nothing else: a red "Requires Level 40" is an item for
--   later, not junk. The rule follows the game, so a kind of armour or a weapon skill learned
--   later takes the mark off by itself.
--
--   "Gear I have outgrown is junk" (junkOutgrown, 0.10.14; the owner: "the coin icon might be
--   usefull on soulbound gear that is too low for you as well"): gear whose item level is
--   under OUTGROWN (three quarters) of what is worn in the same slot. Where two slots take
--   it (rings, one-hand weapons) the lower of the two worn counts, and both ring slots have
--   to be filled. Left alone, because a low item level is no sign they are outgrown: trinkets,
--   tabards, shirts, fishing poles, and anything with a "Use:" effect. A slot with nothing
--   worn in it has nothing to compare with, so nothing is junk for it.
--
-- The rules only ever add: an item the player keeps (Junk button) or protects is never junk,
-- and a quest item or one with no vendor price is left alone (Data.IsJunk). The seller never
-- sells an item in an equipment set (Sell.lua), whatever these rules say.
--
-- Where the ideas come from (CREDITS.md): Scrap, Vendor, AutoVendor, Peddler, Dejunk and
-- ArkInventory have rules of these kinds. No code of theirs was read into this file.
local _, ns = ...

local Rules = {}
ns.JunkRules = Rules

local WEAPON, ARMOR = 2, 4 -- item classes
local FISHING_POLE = 20    -- a weapon's subclass
local OUTGROWN = 0.75      -- under this share of the worn item's level, gear is outgrown
Rules.OUTGROWN = OUTGROWN

-- link -> { unusable = true/false, use = true/false }: what the item's tooltip said last
local cache = {}
-- inventory slot -> the worn item's level, or false for an empty slot; nil = not looked at
local worn = {}

local function Red(color)
    if type(color) ~= "table" then return false end
    local r, g, b = color.r, color.g, color.b
    return type(r) == "number" and r > 0.9 and (g or 0) < 0.3 and (b or 0) < 0.3
end

-- Whether a tooltip line starts as one of the game's own lines does: format is the game's
-- text for it ("Classes: %s", "Use:"), fallback what it is in English
local prefixes = {}
local function Starts(text, global, fallback)
    if type(text) ~= "string" then return false end
    local prefix = prefixes[global]
    if not prefix then
        local format = type(_G[global]) == "string" and _G[global] or fallback
        prefix = format:match("^(.-)%%") or format
        prefixes[global] = prefix
    end
    return prefix ~= "" and text:sub(1, #prefix) == prefix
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

-- What the tooltip of the gear in a slot says: { unusable, use }; nil when the game can't say yet
local function Scan(bag, slot, item)
    local key = item.link or item.id
    if cache[key] then return cache[key] end
    -- (until the game has the item's details, its tooltip says only that it is getting them:
    -- kept, that would stand for "no Use:" and "usable" from then on)
    if not item.name then return nil end
    local lines = Lines(bag, slot)
    if not lines then return nil end
    local seen = { unusable = false, use = false }
    for _, line in ipairs(lines) do
        if (line.right and line.right ~= "" and Red(line.rightColor))
            or (Starts(line.left, "ITEM_CLASSES_ALLOWED", "Classes: %s") and Red(line.leftColor)) then
            seen.unusable = true
        end
        if Starts(line.left, "ITEM_SPELL_TRIGGER_ONUSE", "Use:") then seen.use = true end
    end
    cache[key] = seen
    return seen
end

-- Whether the gear in a slot can't be used by this character; nil when the game can't say yet
function Rules.Unusable(bag, slot, item)
    local seen = Scan(bag, slot, item)
    if not seen then return nil end
    return seen.unusable
end

-- ---------------------------------------------------------------------------------------------
-- Outgrown
-- ---------------------------------------------------------------------------------------------
-- An item's level, as the game counts it for this very item
local function Level(link, fallback)
    if link and C_Item and C_Item.GetDetailedItemLevelInfo then
        local ok, level = pcall(C_Item.GetDetailedItemLevelInfo, link)
        if ok and type(level) == "number" and level > 0 then return level end
    end
    if link and C_Item and C_Item.GetItemInfo then
        local level = select(4, C_Item.GetItemInfo(link))
        if type(level) == "number" and level > 0 then return level end
    end
    return fallback
end

-- Which worn slots an item of a kind goes in; all: every one of them has to be filled
local RANGED = { "RangedSlot", "MainHandSlot" } -- (a client without a ranged slot: the main hand)
local SLOTS = {
    INVTYPE_HEAD = { "HeadSlot" }, INVTYPE_NECK = { "NeckSlot" }, INVTYPE_SHOULDER = { "ShoulderSlot" },
    INVTYPE_CHEST = { "ChestSlot" }, INVTYPE_ROBE = { "ChestSlot" }, INVTYPE_WAIST = { "WaistSlot" },
    INVTYPE_LEGS = { "LegsSlot" }, INVTYPE_FEET = { "FeetSlot" }, INVTYPE_WRIST = { "WristSlot" },
    INVTYPE_HAND = { "HandsSlot" }, INVTYPE_CLOAK = { "BackSlot" },
    INVTYPE_FINGER = { "Finger0Slot", "Finger1Slot", all = true },
    INVTYPE_WEAPON = { "MainHandSlot", "SecondaryHandSlot" }, INVTYPE_2HWEAPON = { "MainHandSlot" },
    INVTYPE_WEAPONMAINHAND = { "MainHandSlot" }, INVTYPE_WEAPONOFFHAND = { "SecondaryHandSlot" },
    INVTYPE_SHIELD = { "SecondaryHandSlot" }, INVTYPE_HOLDABLE = { "SecondaryHandSlot" },
    INVTYPE_RANGED = RANGED, INVTYPE_RANGEDRIGHT = RANGED, INVTYPE_THROWN = RANGED,
}

-- The level of what is worn in a slot (by its name), false when it is empty or not a slot here
local function Worn(name)
    if worn[name] ~= nil then return worn[name] end
    local level = false
    if GetInventorySlotInfo and GetInventoryItemLink then
        local ok, id = pcall(GetInventorySlotInfo, name)
        if ok and id then
            local link = GetInventoryItemLink("player", id)
            if link then
                level = Level(link, nil)
                -- (the game doesn't have the worn item's details yet: asked again next time)
                if not level then return nil end
            end
        else
            level = "none" -- no such slot on this client
        end
    end
    worn[name] = level
    return level
end

-- Whether the gear in a slot is outgrown: far under what is worn in its place
function Rules.Outgrown(bag, slot, item)
    local slots = SLOTS[item.equipLoc or ""]
    if not slots then return false end -- (trinkets, tabards, shirts, bags and the like)
    if item.class == WEAPON and item.subclass == FISHING_POLE then return false end
    local level = Level(item.link, item.level)
    if not level then return false end
    local lowest
    if slots == RANGED then
        -- (the ranged slot where the client has one, else the main hand)
        local ranged = Worn("RangedSlot")
        if ranged == nil then return false end
        if ranged == "none" then ranged = Worn("MainHandSlot") end
        if type(ranged) == "number" then lowest = ranged end
    else
        for _, name in ipairs(slots) do
            local there = Worn(name)
            if there == nil then return false end
            if type(there) == "number" then
                lowest = lowest and math.min(lowest, there) or there
            elseif slots.all then
                return false -- (an empty ring slot: the ring could go there)
            end
        end
    end
    if not lowest or level >= lowest * OUTGROWN then return false end
    -- (last, as it reads the tooltip: an item with a "Use:" is kept for what it does)
    local seen = Scan(bag, slot, item)
    return seen ~= nil and not seen.use
end

-- Whether a rule makes the item in a slot junk (before the player's own marks: Data.IsJunk)
function Rules.Auto(bag, slot, item)
    local settings = ns.settings
    if not settings or not (settings.junkUnusable or settings.junkOutgrown) then return false end
    if not item or not item.bound or item.quest or item.noValue then return false end
    if item.class ~= WEAPON and item.class ~= ARMOR then return false end
    if not item.equipLoc or item.equipLoc == "" then return false end
    if settings.junkUnusable and Rules.Unusable(bag, slot, item) == true then return true end
    if settings.junkOutgrown and Rules.Outgrown(bag, slot, item) then return true end
    return false
end

-- What a character can use changes with its level and what it has learned, and what it has
-- outgrown with what it wears: read again then
local watcher = CreateFrame("Frame")
watcher:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_EQUIPMENT_CHANGED" then
        if not next(worn) then return end
        worn = {}
    else
        if not next(cache) then return end
        cache = {}
    end
    ns.Fire("MARKS")
end)
ns.On("INIT", function()
    for _, event in ipairs({ "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "LEARNED_SPELL_IN_TAB", "SPELLS_CHANGED",
        "PLAYER_EQUIPMENT_CHANGED" }) do
        pcall(watcher.RegisterEvent, watcher, event)
    end
end)
