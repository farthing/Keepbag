-- Keepbag: the options window (the Options button, /kb options, a right click on the minimap
-- button, and Keepbag's entry under the game's Options > AddOns). Three pages, each on a tab
-- (the third, Banks since 0.9.3: the bank window's own settings, beside the bags'):
--
--   General                                                 Appearance
--   Window                       Behaviour                  Look and colours        Backgrounds
--   Cells across [----] 10       [x] Open with the bag key  Look    [Keepnet   v]   Windows [----] 94%
--   Rows shown   [----] 12       [x] Buy back ...           Colours [Keepnet   v]   (note)
--   [x] Search box               [x] Hide the game's bar    Accent  [Colours'  v] # Size
--   [x] Bag bar                  [x] Minimap button         (note)                  Bag window [--] 100%
--   Item borders                 Pins                                               [x] Thin borders
--   [Game's] [Thick] [Glow]      [Take every pin off]                               Font    [Overpass v]
--   Thickness    [----] 2 px     Gold per hour                                      [Back to the defaults]
--                                [x] Show the gold-per-hour window
--                                [ ] Count items handed to you
--                                Prices from [Automatic v]
--                                In use: Auctionator
--
-- The Appearance page has the same choices as Keepnet's Appearance tab
-- (Keepnet\UI\AppearanceTab.lua, same author, MIT), under the same names: the look, its colours, the
-- accent, how solid the windows are (or how dense the Glass tint is), the thin borders, the
-- font. Its "Size" is Keepbag's own size of the bag window (the setting "scale").
-- Every change is saved and shown at once (ns.Fire("SETTINGS")); only a look that is drawn
-- another way needs the interface reloaded, and the look asks for that itself.
local _, ns = ...
local W = ns.Look

local Options = {}
ns.Options = Options

local WIDTH, HEIGHT = 600, 466
local LEFT, RIGHT = 16, 310
local window
local pages, tabs = {}, {}
local PAGES = { { key = "general", title = "General" }, { key = "appearance", title = "Appearance" },
    { key = "banks", title = "Banks" } }
local current = "general"
local controls = {} -- everything that shows a setting: synced when the window opens

-- (SETTINGS shows the settings in this window too: Options.Sync listens for it)
local function Changed()
    ns.Fire("SETTINGS")
end

-- A change of look or colours: everything is painted again, then the window shows it
local function Apply()
    W.ApplyTheme()
    Changed()
end

local function Heading(parent, text, x, y)
    local heading = W.Text(parent, "GameFontNormal", text)
    heading:SetPoint("TOPLEFT", x, y)
    return heading
end

local function Note(parent, text, x, y, width)
    local note = W.Text(parent, "GameFontDisableSmall", text)
    note:SetPoint("TOPLEFT", x, y)
    note:SetWidth(width or 270)
    note:SetJustifyH("LEFT")
    return note
end

local function Tooltip(frame, text)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- A labelled slider: label on the left, the slider, its value written after it.
-- read() gives the value to show (the setting key's when left out); apply(value) saves it.
local function Slider(parent, label, x, y, low, high, step, key, show, apply, read)
    local text = W.Text(parent, "GameFontHighlightSmall", label)
    text:SetPoint("TOPLEFT", x, y)
    local slider
    slider = W.Slider(parent, 120, low, high, step, function(value)
        slider.value:SetText(show(value))
        if apply then apply(value) else
            ns.settings[key] = value
            Changed()
        end
    end)
    slider:SetPoint("TOPLEFT", x + 100, y + 1)
    controls[#controls + 1] = function()
        local value = tonumber(read and read() or ns.settings[key]) or low
        slider:Set(value)
        slider.value:SetText(show(value))
    end
    return slider
end

-- own: the setting is this character's (ns.char), not the account's
local function Check(parent, label, x, y, key, tooltip, apply, own)
    local function Kept() return own and ns.char or ns.settings end
    local check = W.Check(parent, label, function(on)
        Kept()[key] = on
        if apply then apply() else Changed() end
    end)
    check:SetPoint("TOPLEFT", x, y)
    if tooltip then Tooltip(check, tooltip) end
    controls[#controls + 1] = function()
        -- (a setting that is on unless it was turned off: the thin borders)
        if key == "borders" then
            check:SetChecked(ns.settings[key] ~= false)
        else
            check:SetChecked(Kept()[key] and true or false)
        end
    end
    return check
end

local function Percent(value)
    return ("%d%%"):format(math.floor(value + 0.5))
end

-- ---------------------------------------------------------------------------------------------
-- General
-- ---------------------------------------------------------------------------------------------
local BORDER_STYLES = {
    { key = "game", name = "Game's", tip = "The game's own thin border in the item's quality colour." },
    { key = "thick", name = "Thick", tip = "A thick border in the quality colour: green, blue, purple, orange, and quest items in gold." },
    { key = "glow", name = "Glow", tip = "The thick border with a glow round the cell in the same colour." },
}

local function BuildGeneral(page, top)
    -- Window
    local y = top - 2
    Heading(page, "Window", LEFT, y)
    Slider(page, "Cells across", LEFT, y - 24, 6, 24, 1, "columns", tostring, function(value) ns.Window.SetColumns(value) end)
    Slider(page, "Rows shown", LEFT, y - 48, 2, 40, 1, "rows", tostring, function(value) ns.Window.SetRows(value) end)
    Check(page, "Search box", LEFT, y - 74, "search", "The box at the top right of the window: type part of a name and everything else dims.")
    Check(page, "Bag bar", LEFT, y - 96, "bagBar", "Your bags in a row above the title. Click a bag to hide its slots from the window or show them again.")
    Check(page, "Sections for item types", LEFT, y - 118, "sections",
        "Quest Items, Gear, Food and Drink and Professions each get a section of their own, with a heading, under the rest of your bags. Pinned items stay where they are pinned.")

    -- Item borders (the setting is "itemBorders": "borders" is the look's thin borders)
    Heading(page, "Item borders", LEFT, y - 152)
    local styleButtons = {}
    for index, style in ipairs(BORDER_STYLES) do
        local button = W.Toggle(page, style.name, 70, function()
            ns.settings.itemBorders = style.key
            Changed()
        end)
        button:SetPoint("TOPLEFT", LEFT + (index - 1) * 74, y - 174)
        button.tooltip = style.tip
        styleButtons[style.key] = button
    end
    controls[#controls + 1] = function()
        for key, button in pairs(styleButtons) do button:SetOn(ns.settings.itemBorders == key) end
    end
    Slider(page, "Thickness", LEFT, y - 208, 1, 4, 1, "borderSize", function(value) return value .. " px" end)

    -- Junk. The rules are Keepbag's own; selling is a part of its own since 0.11.0
    -- (Keepbag_JunkSeller), and its tick boxes are here only while it is loaded (Plugins.lua).
    Heading(page, "Junk", LEFT, y - 246)
    Check(page, "Gear I can't use is junk", LEFT, y - 268, "junkUnusable",
        "Soulbound weapons and armour this character can't use get the junk mark: the wrong kind of armour, a weapon you have no skill for, or another class's. It follows what the game shows in red on the item, so learning the skill takes the coin off. Keep one with the Junk button, or protect it.")
    Check(page, "Gear I have outgrown is junk", LEFT, y - 290, "junkOutgrown",
        "Soulbound weapons and armour far below what you wear in the same slot get the junk mark: an item level under three quarters of the worn item's. Left alone: trinkets, tabards, shirts, fishing poles, anything with a Use effect, and slots you wear nothing in. Gear kept for a purpose (resistance, a second role) can be caught: keep it with the Junk button, protect it, or put it in an equipment set, which is never sold.")
    local row = y - 312
    for _, option in ipairs(ns.Plugins.options) do
        Check(page, option.label, LEFT, row, option.setting, option.tooltip)
        row = row - 22
    end

    -- Behaviour
    Heading(page, "Behaviour", RIGHT, y)
    Check(page, "Open Keepbag with the bag key", RIGHT, y - 24, "takeOver",
        "The bag key, the bag buttons, vendors and the mailbox open Keepbag in place of the game's bags. Turned off, the game's bags come back after a /reload.")
    Check(page, "Buy back protected items that get sold", RIGHT, y - 46, "buyBack",
        "When a protected item is sold some other way (the game's bags, another addon, the vendor's Sell junk button), Keepbag buys it straight back.")
    Check(page, "Hide the game's bag bar", RIGHT, y - 68, "hideGameBagBar",
        "The backpack and bag buttons at the bottom right. Keepbag's own bag bar does their work: drop a bag on it to put it on.")
    Check(page, "Minimap button", RIGHT, y - 90, "minimapButton")

    -- Pins
    Heading(page, "Pins", RIGHT, y - 124)
    local unpin = W.Button(page, "Take every pin off", 140, 22, function()
        -- (the bags', the bank's, and this guild's guild bank tabs')
        local scopes = { false, "bank" }
        local guild = ns.Bags.GuildKey()
        if guild then
            for tab = 1, MAX_GUILDBANK_TABS or 8 do scopes[#scopes + 1] = "guild:" .. guild .. ":" .. tab end
        end
        for _, scope in ipairs(scopes) do
            for key in pairs(ns.Data.Pins(scope or nil)) do ns.Data.Unpin(key, scope or nil) end
        end
    end)
    unpin:SetPoint("TOPLEFT", RIGHT, y - 146)

    -- Loot: gold per hour (Gold.lua). The prices come from the auction addon chosen here, as in
    -- Keepnet (its Prices.Choices: Automatic, each addon it knows, vendor prices only).
    Heading(page, "Gold per hour", RIGHT, y - 182)
    Check(page, "Show the gold-per-hour window", RIGHT, y - 204, "goldWindow",
        "A small window with what you have looted and what quests have given you this session, and what it comes to per hour. The same shows when you hover over the money at the bottom of the bag window. Each character keeps this for itself.", nil, true)
    Check(page, "Count items handed to you", RIGHT, y - 226, "handedItems",
        "Off: only what you loot counts, and only what comes out of things you looted. On: also other items the game hands you, and what comes out of things you bought or were sent. Items bought at a vendor never count. Quest rewards count either way, on the Quests line.")
    local sourceLabel = W.Text(page, "GameFontHighlightSmall", "Prices from")
    sourceLabel:SetPoint("TOPLEFT", RIGHT, y - 256)
    local source = W.Dropdown(page, 190, function() return ns.Prices.Choices() end, function(value)
        ns.settings.priceSource = value
        Changed()
    end)
    source:SetPoint("TOPLEFT", RIGHT + 76, y - 252)
    -- (Automatic takes the first one installed. Items it has no price for, greys and items that
    -- bind when picked up are valued at the vendor's price: Prices.Unit.)
    local sourceNote = Note(page, "", RIGHT, y - 278, 270)
    controls[#controls + 1] = function()
        local chosen = ns.settings.priceSource or "auto"
        for _, choice in ipairs(ns.Prices.Choices()) do
            if choice.value == chosen then source:Set(choice.value, choice.text) end
        end
        local text, ok = ns.Prices.Describe(ns.settings)
        sourceNote:SetText("In use: " .. text)
        if ok then sourceNote:SetTextColor(0.6, 0.6, 0.6) else sourceNote:SetTextColor(1, 0.5, 0.3) end
    end
end

-- ---------------------------------------------------------------------------------------------
-- Appearance: Keepnet's Appearance tab, less what is about Keepnet's live panel
-- ---------------------------------------------------------------------------------------------
local ACCENT_MODES = {
    { value = "theme", text = "The colours' own" },
    { value = "class", text = "My class colour" },
    { value = "custom", text = "My own colour" },
}

local OWN = "The look's own"

local function BuildAppearance(page, top)
    local settings = ns.settings
    local y = top - 2

    -- Look and colours
    Heading(page, "Look and colours", LEFT, y)
    local themeLabel = W.Text(page, "GameFontHighlightSmall", "Look")
    themeLabel:SetPoint("TOPLEFT", LEFT, y - 26)
    local theme = W.Dropdown(page, 170, function()
        local options = {}
        for _, entry in ipairs(W.THEMES) do
            options[#options + 1] = { value = entry.key, text = entry.name }
        end
        return options
    end, function(value)
        settings.theme = value
        Apply()
    end)
    theme:SetPoint("TOPLEFT", LEFT + 90, y - 22)

    -- The colours the chosen look comes in. A look with only its own has nothing to choose.
    local schemeLabel = W.Text(page, "GameFontHighlightSmall", "Colours")
    schemeLabel:SetPoint("TOPLEFT", LEFT, y - 52)
    local scheme = W.Dropdown(page, 170, function()
        local options = {}
        for _, entry in ipairs(W.Theme(settings.theme).schemes or {}) do
            options[#options + 1] = { value = entry.key, text = entry.name }
        end
        if #options == 0 then options[1] = { value = false, text = OWN } end
        return options
    end, function(value)
        if value then W.SetScheme(W.Theme(settings.theme), value) end
        Apply()
    end)
    scheme:SetPoint("TOPLEFT", LEFT + 90, y - 48)

    local accentLabel = W.Text(page, "GameFontHighlightSmall", "Accent colour")
    accentLabel:SetPoint("TOPLEFT", LEFT, y - 78)
    local accent = W.Dropdown(page, 170, function() return ACCENT_MODES end, function(value)
        settings.accentMode = value
        if value == "custom" and not settings.accentColor then
            settings.accentColor = { W.COLORS.accent[1], W.COLORS.accent[2], W.COLORS.accent[3] }
        end
        Apply()
    end)
    accent:SetPoint("TOPLEFT", LEFT + 90, y - 74)

    -- The swatch shows the accent in use; clicking it opens the colour picker
    local swatch = CreateFrame("Button", nil, page, "BackdropTemplate")
    swatch:SetSize(20, 20)
    swatch:SetPoint("LEFT", accent, "RIGHT", 6, 0)
    W.Skin(swatch, W.COLORS.button, nil, "slot")
    swatch.color = swatch:CreateTexture(nil, "ARTWORK")
    swatch.color:SetPoint("TOPLEFT", 2, -2)
    swatch.color:SetPoint("BOTTOMRIGHT", -2, 2)
    W.Accent(swatch.color)
    swatch:SetScript("OnClick", function()
        local now = W.COLORS.accent
        -- (Cancel puts back what was chosen before: until 0.10.3 it left the accent on "your
        -- own" with the look's or the class's colour as the one picked)
        local mode, color = settings.accentMode, settings.accentColor
        W.PickColor(now[1], now[2], now[3], function(r, g, b, cancelled)
            if cancelled then
                settings.accentMode, settings.accentColor = mode, color
            else
                settings.accentMode = "custom"
                settings.accentColor = { r, g, b }
            end
            Apply()
        end)
    end)
    Tooltip(swatch, "Pick your own accent colour")
    Note(page, "Keepnet, Keepnet rounded, Glass and Windows 95 are drawn by Keepbag. Forever is the "
        .. "game's own windows. A look drawn another way reloads the interface.", LEFT, y - 104, 280)

    -- Backgrounds
    Heading(page, "Backgrounds", RIGHT, y)
    -- (the Glass look keeps its own, so that each look stays as it was set)
    local opacity = Slider(page, "Windows", RIGHT, y - 26, 20, 100, 5, nil, Percent, function(value)
        settings[W.glass and "glassWindow" or "windowOpacity"] = value / 100
        Apply()
    end, function() return W.opacity.window * 100 end)
    Note(page, "How solid the bag window and this window are. Items, text and buttons stay fully visible.",
        RIGHT, y - 48)

    -- Size, borders, font
    Heading(page, "Size", RIGHT, y - 84)
    local size = Slider(page, "Window scale", RIGHT, y - 108, 0.6, 1.6, 0.05, "scale", function(value)
        return Percent(value * 100)
    end)
    Slider(page, "Gold window", RIGHT, y - 132, 0.6, 1.6, 0.05, "goldScale", function(value)
        return Percent(value * 100)
    end)
    -- (the cells themselves, 0.8.1: the window grows or shrinks round them)
    Slider(page, "Icon size", RIGHT, y - 156, 24, 56, 1, "iconSize", function(value) return value .. " px" end)
    Slider(page, "Icon padding", RIGHT, y - 180, 0, 12, 1, "iconPadding", function(value) return value .. " px" end)
    local borders = Check(page, "Thin borders round panels and buttons", RIGHT, y - 204, "borders", nil, Apply)

    -- The font of Keepbag's own looks (its own, and every font another addon here shares)
    local fontLabel = W.Text(page, "GameFontHighlightSmall", "Font")
    fontLabel:SetPoint("TOPLEFT", RIGHT, y - 232)
    local font = W.Dropdown(page, 170, function()
        local options = {}
        for _, entry in ipairs(W.FontChoices()) do
            options[#options + 1] = { value = entry.key, text = entry.name }
        end
        return options
    end, function(value)
        settings.font = value
        Apply()
    end)
    font:SetPoint("TOPLEFT", RIGHT + 90, y - 228)

    local reset = W.Button(page, "Reset to default appearance", 170, 22, function()
        settings.theme, settings.accentMode, settings.accentColor = "keepnet", "theme", nil
        settings.schemes = nil
        settings.font = W.FONTS[1].key
        settings.windowOpacity, settings.glassWindow = 0.94, W.GLASS_TINT
        settings.borders = true
        settings.scale = 1
        settings.iconSize, settings.iconPadding = 37, 4
        settings.goldScale = 1
        Apply()
    end)
    reset:SetPoint("TOPLEFT", RIGHT, y - 260)
    -- (what it puts back, for the mouse; the button itself stays short)
    reset.tooltip = "Puts the look, colours, accent, backgrounds, borders, font, window scales, icon size and padding back as they came."

    controls[#controls + 1] = function()
        local look = W.Theme(settings.theme)
        theme:Set(look.key, look.name)
        if look.schemes then
            local colours = W.Scheme(look)
            scheme:Set(colours.key, colours.name)
        else
            scheme:Set(false, OWN)
        end
        scheme:SetAlpha(look.schemes and 1 or 0.45)
        for _, option in ipairs(ACCENT_MODES) do
            if option.value == (settings.accentMode or "theme") then accent:Set(option.value, option.text) end
        end
        -- The font is a matter of Keepbag's own looks: the others bring theirs
        local chosenFont = W.FontChoice(settings.font)
        font:Set(chosenFont.key, chosenFont.name)
        font:SetAlpha((W.native or W.retro) and 0.45 or 1)
    end
    -- (for the tests)
    Options.controls = {
        theme = theme, scheme = scheme, accent = accent, swatch = swatch, opacity = opacity, size = size,
        borders = borders, font = font, reset = reset,
    }
end

-- ---------------------------------------------------------------------------------------------
-- Banks (0.9.3): the bank window's own settings, as the bags' are on General and Appearance
-- ---------------------------------------------------------------------------------------------
local function BuildBanks(page, top)
    local y = top - 2
    local function Size(value) return Percent(value * 100) end
    local function Pixels(value) return value .. " px" end
    Heading(page, "Bank", LEFT, y)
    Check(page, "Open Keepbag's bank at a banker", LEFT, y - 24, "bankTakeOver",
        "Keepbag's bank window in place of the game's bank. Turned off, the game's bank is used again from your next visit.")
    Slider(page, "Cells across", LEFT, y - 52, 6, 24, 1, "bankColumns", tostring,
        function(value) ns.BankWindow.SetColumns(value) end)
    Slider(page, "Rows shown", LEFT, y - 76, 2, 40, 1, "bankRows", tostring, function(value) ns.BankWindow.SetRows(value) end)
    Check(page, "Bag bar", LEFT, y - 100, "bankBagBar",
        "The bank's own slots and its bank bags in a row above the title. Bank bag slots not bought yet show red: click one at a banker to buy it.")
    Slider(page, "Window scale", LEFT, y - 128, 0.6, 1.6, 0.05, "bankScale", Size)
    Slider(page, "Icon size", LEFT, y - 152, 24, 56, 1, "bankIconSize", Pixels)
    Slider(page, "Icon padding", LEFT, y - 176, 0, 12, 1, "bankIconPadding", Pixels)
    local reset = W.Button(page, "Bank size back to default", 170, 22, function()
        ns.settings.bankScale, ns.settings.bankIconSize, ns.settings.bankIconPadding = 1, 37, 4
        Changed()
    end)
    reset:SetPoint("TOPLEFT", LEFT, y - 206)
    Note(page, "The bank window: at a banker your bank itself, anywhere else (the Bank button in the bag window, or /kb bank) as you last saw it.",
        LEFT, y - 238, 270)

    -- The guild bank (0.10.0)
    Heading(page, "Guild bank", RIGHT, y)
    Check(page, "Open Keepbag's guild bank at the vault", RIGHT, y - 24, "guildTakeOver",
        "Keepbag's guild bank window in place of the game's. Turned off, the game's guild bank is used again from your next visit.")
    Slider(page, "Cells across", RIGHT, y - 52, 6, 24, 1, "guildColumns", tostring,
        function(value) ns.GuildWindow.SetColumns(value) end)
    Slider(page, "Rows shown", RIGHT, y - 76, 2, 40, 1, "guildRows", tostring, function(value) ns.GuildWindow.SetRows(value) end)
    Check(page, "Tab bar", RIGHT, y - 100, "guildBagBar",
        "The guild bank's tabs in a row above the title: click one to show it.")
    Slider(page, "Window scale", RIGHT, y - 128, 0.6, 1.6, 0.05, "guildScale", Size)
    Slider(page, "Icon size", RIGHT, y - 152, 24, 56, 1, "guildIconSize", Pixels)
    Slider(page, "Icon padding", RIGHT, y - 176, 0, 12, 1, "guildIconPadding", Pixels)
    local guildReset = W.Button(page, "Guild bank size back to default", 190, 22, function()
        ns.settings.guildScale, ns.settings.guildIconSize, ns.settings.guildIconPadding = 1, 37, 4
        Changed()
    end)
    guildReset:SetPoint("TOPLEFT", RIGHT, y - 206)
    Note(page, "One tab at a time, as the game shows it. Each tab you open at the vault is kept, so the Guild bank button in the bag window (or /kb guild) shows it anywhere, as last seen.",
        RIGHT, y - 238, 270)
end

-- ---------------------------------------------------------------------------------------------
-- The window and its tabs
-- ---------------------------------------------------------------------------------------------
local function Select(key)
    if not pages[key] then key = "general" end
    current = key
    for _, entry in ipairs(PAGES) do
        local on = entry.key == key
        pages[entry.key]:SetShown(on)
        tabs[entry.key]:SetSelected(on)
    end
end

local function Create()
    window = W.Panel("KeepbagOptions", UIParent, WIDTH, HEIGHT, "window")
    window:SetPoint("CENTER")
    window:SetFrameStrata(W.WINDOW_STRATA) -- (DIALOG until 0.10.22: always over everything)
    W.Toplevel(window)
    W.Movable(window)
    -- Its size (0.12.4): the right button held on the window and dragged; kept in optionsScale
    W.Scalable(window, {
        get = function() return tonumber(ns.settings.optionsScale) or 1 end,
        set = function(size)
            ns.settings.optionsScale = size
            W.ScaleInPlace(window, size)
        end,
    })
    window:SetScale(math.max(0.6, math.min(1.6, tonumber(ns.settings.optionsScale) or 1)))
    window:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, "KeepbagOptions") end
    W.TitleBar(window, "Keepbag options", function() window:Hide() end)

    -- Where the pages start: under the title and the tabs (as Keepnet's window). The game's
    -- tabs hang under its window, so there the pages start higher up; the Windows 95 tabs
    -- stand on the edge of a framed page.
    local top = window.nativeFrame and -34 or -62
    local retro = W.retro and ns.Retro
    if retro and not window.nativeFrame then retro.Page(window) end
    local x, previous = LEFT, nil
    for i, entry in ipairs(PAGES) do
        local page = CreateFrame("Frame", nil, window)
        page:SetAllPoints(window)
        pages[entry.key] = page
        local tab = W.Tab(window, "KeepbagOptionsTab" .. i, entry.title, function() Select(entry.key) end)
        if tab.nativeTab then
            if previous then
                tab:SetPoint("LEFT", previous, "RIGHT", 4, 0)
            else
                tab:SetPoint("TOPLEFT", window, "BOTTOMLEFT", 10, 2)
            end
        elseif tab.retroTab then
            -- Side by side, each as wide as its name
            x = tab:Place(window, previous and x or retro.PAGE_SIDE + 2)
        else
            tab:SetPoint("TOPLEFT", x, -34)
            x = x + 104
        end
        tabs[entry.key] = tab
        previous = tab
    end
    BuildGeneral(pages.general, top)
    BuildAppearance(pages.appearance, top)
    BuildBanks(pages.banks, top)

    local note = W.Text(window, "GameFontDisableSmall", "/kb opens the bags, /kb options this window.")
    note:SetPoint("BOTTOMLEFT", LEFT, 12)

    window:SetScript("OnShow", Options.Sync)
    Select(current)
end

-- Shows every setting as it is now
function Options.Sync()
    if not window or not window:IsShown() then return end
    for _, sync in ipairs(controls) do sync() end
    Select(current)
end

-- page: "general" or "appearance"; the one shown last when left out
function Options.Show(page)
    if not window then Create() end
    if page then current = page end
    window:Show()
    W.ToFront(window)
    Options.Sync()
end

function Options.Hide()
    if window then window:Hide() end
end

function Options.Toggle()
    if window and window:IsShown() then Options.Hide() else Options.Show() end
end

function Options.IsShown()
    return window ~= nil and window:IsShown()
end

-- The page showing ("general" or "appearance")
function Options.Current()
    return current
end

ns.On("SETTINGS", Options.Sync)
ns.On("THEME", Options.Sync)

-- ---------------------------------------------------------------------------------------------
-- Keepbag's entry under the game's Options > AddOns: a page with a few words and a button that
-- opens this window (the game's settings close first, so the two don't sit on top of each
-- other)
-- ---------------------------------------------------------------------------------------------
local function Register()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local page = CreateFrame("Frame")
    page:Hide()
    local title = page:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Keepbag  |cff9d9d9dv" .. ns.VERSION .. "|r")
    local text = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    text:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
    text:SetWidth(520)
    text:SetJustifyH("LEFT")
    text:SetText("All your bags in one window. Its options have a window of their own.")
    local open = W.Button(page, "Open Keepbag options", 170, 24, function()
        if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then pcall(HideUIPanel, SettingsPanel) end
        Options.Show()
    end)
    open:SetPoint("TOPLEFT", text, "BOTTOMLEFT", 0, -14)
    local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, page, "Keepbag")
    if ok and category then
        pcall(Settings.RegisterAddOnCategory, category)
        Options.category = category
    end
end

ns.On("INIT", Register)
