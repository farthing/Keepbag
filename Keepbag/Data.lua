-- Keepbag: the saved data, and the marks on items.
--
--   KeepbagDB      (the whole account) every character's settings, each under the character's
--                  name (KeepbagDB.characters, 0.13.2: the owner, "each and every setting
--                  should be character specific"), and every character's marks: protected and
--                  junk (KeepbagDB.marks, 0.13.3: "i want protected et al to be character
--                  specific as well"). A mark is for a kind of item (Util.ItemKey): every
--                  copy of it this character holds. They are in the account's file, not the
--                  character's, so that one character's can be read from another (as the
--                  banks' copies are).
--   KeepbagCharDB  (each character) the window's order and the pins: every character's bags
--                  are their own.
--
-- Until 0.13.0 the settings were one table for the account (KeepbagDB.settings), so what one
-- character changed, every character got: a gold window closed on one and left open on
-- another came back on the first. That table is still there, as what a character starts
-- from: see Data.Load.
local _, ns = ...

local Data = {}
ns.Data = Data

local DEFAULTS = {
    columns = 10,         -- cells across
    scale = 1,
    goldScale = 1,        -- the gold-per-hour window's own size
    optionsScale = 1,     -- the options window's own size (0.12.4: sized with the right mouse button)
    bankColumns = 14,     -- the bank window's cells across and rows shown (0.9.0)
    bankRows = 8,
    bankBagBar = true,    -- the bank window's bag bar
    bankScale = 1,        -- the bank window's own scale, icon size and padding (0.9.3)
    bankIconSize = 37,
    bankIconPadding = 4,
    bankTakeOver = true,
    guildColumns = 14,    -- the guild bank window (0.10.0): 14 x 7 shows a whole tab (98 slots)
    guildRows = 7,
    guildBagBar = true,   -- its tab bar
    guildScale = 1,
    guildIconSize = 37,
    guildIconPadding = 4,
    guildTakeOver = true, -- Keepbag's guild bank window in place of the game's  -- Keepbag's bank window in place of the game's at a banker
    iconSize = 37,        -- a cell's size (Options > Appearance > Size; the game's own is 37)
    iconPadding = 4,      -- the gap between cells
    takeOver = true,      -- the bag key and the bag buttons open Keepbag in place of the game's bags
    buyBack = true,       -- buy a protected item back at once when it gets sold anyway
    sellJunk = false,     -- sell the junk when a vendor opens (0.10.12, Sell.lua)
    sellLimit = true,     -- 12 stacks a sale, as many as the Buyback tab holds (0.10.13)
    junkUnusable = false, -- soulbound gear this character can't use is junk (0.10.13, JunkRules.lua)
    junkOutgrown = false, -- soulbound gear far under what is worn in its slot is junk (0.10.14)
    rows = 12,            -- rows shown before the grid scrolls
    search = true,        -- the search box at the top right
    itemBorders = "game", -- item borders: "game" (the game's thin one), "thick", "glow" (thick and a glow)
    borderSize = 2,       -- how thick a thick border is, in pixels (2 to 4)
    bagBar = true,        -- the row of bags above the title
    hideGameBagBar = true, -- the game's own bag bar (bottom right) is hidden
    minimapButton = true,
    minimapAngle = 200,   -- where on the minimap's edge: degrees, 0 at the right, counted towards the top
    -- Gold per hour (Gold.lua, Prices.lua: Keepnet's names)
    goldWindow = false,   -- the small gold-per-hour window is shown
    sections = false,     -- quest items, gear, food and drink, professions in sections of their own
    handedItems = false,  -- items handed over count too, and opening what wasn't looted (quest rewards: their own line, 0.12.0)
    priceSource = "auto", -- the auction addon prices come from: "auto", a Prices.SOURCES key, or "vendor"
    auctionCut = false,   -- take the auction house's 5 % off auction prices
    -- The look (UI\Look.lua): Keepnet's settings, under Keepnet's names and with its defaults
    theme = "keepnet",    -- the look (see W.THEMES)
    schemes = nil,        -- the colours chosen for each family of looks: { keepnet = "slate", ... }
    accentMode = "theme", -- the accent colour: "theme" (the colours' own), "class" or "custom"
    accentColor = nil,    -- { r, g, b } for "custom"
    font = "overpass",    -- the font of Keepbag's own looks: "overpass", "game", or "shared:" and
                          -- the name another addon shares one under (see W.FONTS, W.FontChoices)
    windowOpacity = 0.94, -- how solid the windows' background is, 0.2 to 1
    glassWindow = 0.65,   -- the Glass look: how dense the windows' tint is
    borders = true,       -- thin borders round panels and buttons
}

-- Until 0.3.0 "borders" was the item border style (a word). It is "itemBorders" now, and
-- "borders" is Keepnet's setting of the same name (thin borders round the frames, true or
-- false), so the two addons share their settings' names.
local function Migrate(settings)
    if type(settings.borders) == "string" then
        if settings.itemBorders == nil then settings.itemBorders = settings.borders end
        settings.borders = nil
    end
    -- 0.5.0: the window shows bag order, so "sort on every change" is gone
    settings.autoSort = nil
    -- 0.11.3: the marks are the corners; the choice of the old pictures (0.11.1, 0.11.2) is gone
    settings.marks = nil
end

local function Fill(target, defaults)
    for key, value in pairs(defaults) do
        if target[key] == nil then target[key] = value end
    end
end

-- What a character's marks are made of (KeepbagDB.marks[character][kind])
local MARKS = { "protected", "junk", "notJunk", "guildPins" }

-- A copy with nothing shared (a setting can be a table: the colours chosen, the accent)
local function Copy(value)
    if type(value) ~= "table" then return value end
    local copy = {}
    for key, inner in pairs(value) do copy[key] = Copy(inner) end
    return copy
end

-- Called on PLAYER_LOGIN, when the game has loaded both saved tables
function Data.Load()
    -- (nothing saved yet: new to Keepbag, so the welcome window comes up, UI\Welcome.lua)
    KeepbagDB = type(KeepbagDB) == "table" and KeepbagDB or { welcome = "due" }
    local known = type(KeepbagCharDB) == "table" -- (this character has run Keepbag before)
    KeepbagCharDB = known and KeepbagCharDB or {}
    local db, char = KeepbagDB, KeepbagCharDB
    -- db.settings: what a character without settings of its own starts from. Until 0.13.0 the
    -- account's one set; since 0.13.2 a copy of the settings of the character played last
    -- (Data.Leave), so a new character looks like the one before it.
    db.settings = type(db.settings) == "table" and db.settings or {}
    Migrate(db.settings)
    Fill(db.settings, DEFAULTS)
    -- This character's own settings (0.13.2), under its name. The first time, a copy of
    -- db.settings: for a character from before the update that is what it had, so nothing
    -- changes until a setting is changed, and then only here.
    db.characters = type(db.characters) == "table" and db.characters or {}
    local me = ns.Bags and ns.Bags.Me and ns.Bags.Me()
    local own = me and db.characters[me]
    if type(own) ~= "table" then
        own = Copy(db.settings)
        -- The gold window is a window more than a setting: a character new to Keepbag starts
        -- without it, whatever the last one had. (0.13.1 kept it in KeepbagCharDB.)
        if type(char.goldWindow) == "boolean" then
            own.goldWindow = char.goldWindow
        elseif not known then
            own.goldWindow = false
        end
        if me then db.characters[me] = own end
    end
    char.goldWindow = nil
    Migrate(own)
    Fill(own, DEFAULTS)
    -- This character's own marks (0.13.3), under its name: protected, junk (marked as junk by
    -- the player), notJunk (grey, but kept by the player), and its pins in guild bank tabs.
    -- Until 0.13.2 they were the account's (db.protected, db.junk, db.notJunk, db.guildPins):
    -- those stay as they were at the update, never written again, and a character that ran
    -- Keepbag before starts with a copy of them, so nothing it marked is lost. A character new
    -- to Keepbag starts with no marks.
    db.marks = type(db.marks) == "table" and db.marks or {}
    local marks = me and db.marks[me]
    if type(marks) ~= "table" then
        marks = {}
        if known then
            for _, kind in ipairs(MARKS) do marks[kind] = Copy(db[kind]) end
        end
        if me then db.marks[me] = marks end
    end
    for _, kind in ipairs(MARKS) do
        if type(marks[kind]) ~= "table" then marks[kind] = {} end
    end
    ns.marks = marks
    char.order = nil -- up to 0.4.x the window's own order; since 0.5.0 it shows bag order
    char.pins = type(char.pins) == "table" and char.pins or {}
    char.hiddenBags = type(char.hiddenBags) == "table" and char.hiddenBags or {} -- bag -> true
    ns.db, ns.char, ns.settings = db, char, own
end

-- Called on PLAYER_LOGOUT (logging off, /reload): the next character without settings of its
-- own starts from this one's
function Data.Leave()
    if ns.db and type(ns.settings) == "table" then ns.db.settings = Copy(ns.settings) end
end

-- ---------------------------------------------------------------------------------------------
-- Protected
-- ---------------------------------------------------------------------------------------------
-- A protected item is never sold through Keepbag, gets bought back at once when it is sold some
-- other way (the game's own bags, another addon), and is never junk.
function Data.IsProtected(itemKey)
    return itemKey ~= nil and ns.marks.protected[itemKey] == true
end

function Data.SetProtected(itemKey, on)
    if not itemKey then return end
    if on then
        ns.marks.protected[itemKey] = true
        ns.marks.junk[itemKey] = nil
    else
        ns.marks.protected[itemKey] = nil
    end
    ns.Fire("MARKS")
end

-- ---------------------------------------------------------------------------------------------
-- Junk
-- ---------------------------------------------------------------------------------------------
-- Junk is every grey item (quality 0), plus what the player marks as junk, less the greys the
-- player keeps, less anything protected.
-- What the game itself counts as junk, with no marks of the player's: a grey (poor) item that
-- sells for something. The game's own bags put their coin on exactly these
-- (ContainerFrameItemButtonMixin:UpdateJunkItem: quality Poor and not hasNoValue), and its
-- "Sell junk" sells exactly these. A grey that can't be sold isn't junk.
function Data.GameJunk(quality, noValue)
    return quality == 0 and not noValue
end

-- auto: a rule of Keepbag's own makes the item junk (JunkRules.lua, 0.10.13); like a grey, the
-- player can keep it.
function Data.IsJunk(itemKey, quality, noValue, auto)
    if not itemKey or Data.IsProtected(itemKey) then return false end
    if ns.marks.junk[itemKey] then return true end
    if ns.marks.notJunk[itemKey] then return false end
    return Data.GameJunk(quality, noValue) or (auto and true or false)
end

-- Turns an item's junk mark round. Returns false (and changes nothing) for a protected item.
function Data.ToggleJunk(itemKey, quality, noValue, auto)
    if not itemKey then return false end
    if Data.IsProtected(itemKey) then return false end
    local default = Data.GameJunk(quality, noValue) or (auto and true or false)
    if Data.IsJunk(itemKey, quality, noValue, auto) then
        ns.marks.junk[itemKey] = nil
        if default then ns.marks.notJunk[itemKey] = true end
    else
        ns.marks.notJunk[itemKey] = nil
        if not default then ns.marks.junk[itemKey] = true end
    end
    ns.Fire("MARKS")
    return true
end

-- ---------------------------------------------------------------------------------------------
-- Pins and the order (this character's)
-- ---------------------------------------------------------------------------------------------
-- scope: nil for the bags' pins, "bank" for the bank window's (0.9.0: its cells are its own),
-- "guild:<guild>:<tab>" for a guild bank tab's (0.10.0: the account's, as the guild bank is;
-- 0.13.3: this character's, as every mark)
function Data.Pins(scope)
    -- (another character's bank on show: pins are each character's own, so it has none)
    if scope == "none" then return {} end
    if type(scope) == "string" and scope:match("^guild:") then
        local guild = ns.marks.guildPins
        guild[scope] = type(guild[scope]) == "table" and guild[scope] or {}
        return guild[scope]
    end
    if scope == "bank" then
        ns.char.bankPins = type(ns.char.bankPins) == "table" and ns.char.bankPins or {}
        return ns.char.bankPins
    end
    return ns.char.pins
end

-- The item key pinned to a cell, or nil
function Data.PinAt(cell, scope)
    for itemKey, at in pairs(Data.Pins(scope)) do
        if at == cell then return itemKey end
    end
end

-- Pins an item to a cell. A cell holds one pin: one already there is taken off.
function Data.Pin(itemKey, cell, scope)
    if not itemKey or not cell then return end
    local pins = Data.Pins(scope)
    for other, at in pairs(pins) do
        if at == cell and other ~= itemKey then pins[other] = nil end
    end
    pins[itemKey] = cell
    ns.Fire("MARKS")
end

function Data.Unpin(itemKey, scope)
    local pins = Data.Pins(scope)
    if not itemKey or pins[itemKey] == nil then return end
    pins[itemKey] = nil
    ns.Fire("MARKS")
end

-- ---------------------------------------------------------------------------------------------
-- Bags hidden from the window (this character's): clicked off on the bag bar
-- ---------------------------------------------------------------------------------------------
function Data.BagHidden(bag)
    return ns.char.hiddenBags[bag] == true
end

function Data.SetBagHidden(bag, hidden)
    ns.char.hiddenBags[bag] = hidden and true or nil
    ns.Fire("MARKS")
end
