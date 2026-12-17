-- Keepbag: the small gold-per-hour window (Options > General > "Show the gold-per-hour window",
-- or /kb gold). Shows even with the bags closed; drag it anywhere (the place is kept per
-- character, and since 0.13.1 so is whether it shows: ns.char.goldWindow). Hovering over it gives the whole tracking, as the money on the bag window does.
--
--   Gold per hour                     x
--        ------------------------
--   Time                       1:05:09
--   Coins                       12g 3s
--   Per hour          Vendor   Auction
--   Loot              40g 2s    95g 7s
--   Gathering          8g 1s    21g 4s
--   Quests             6g 0s     6g 5s
--   Total             54g 3s   122g 6s
--             [New Session] v0.9.1
-- (Loot / Gathering / Total since 0.7.0: gathering is veins mined, herbs picked, corpses
-- skinned; loot is everything else, coins included. Quests since 0.12.0: the coins and the
-- reward items of quests handed in.)
--
-- Collapsed (0.8.2, the owner: "allow the tracking window to be collapse to two lines that only
-- shows the timer and the total"): the - by the x swaps it for a small window in the same place
-- (its bottom left corner since 0.12.1, so the whole window opens upward; the top left before),
-- the + on that one swaps back; kept per character (goldCollapsed).
--
--   1:05:09                    [+]
--   Total  48g 3s  /  116g 1s
--
-- Its size: Options > Appearance > Size > "Gold window" (goldScale), apart from the bags'.
local _, ns = ...
local W = ns.Look

local GoldWindow = {}
ns.GoldWindow = GoldWindow

local WIDTH, HEIGHT = 280, 188 -- the width it is made at; Fit sizes it to what it shows
local MIN_WIDTH = 190 -- room for the title and the x
local GAP = 14        -- between a label and its value, and between the two columns
local COLUMN = 92 -- where the vendor column starts out, until Fit places it
local frame, lines, ticker
local mini -- the collapsed window: { frame, time, total }
local placedScale -- the size the saved place is in
local MINI_PAD = 8

local function Close()
    ns.char.goldWindow = false
    ns.Fire("SETTINGS") -- (the options window shows it too: it listens)
end

-- Both windows keep one place: their BOTTOM left corner (saved in the window's own scale).
-- 0.12.1, the owner: "if possible I would like it to expand upward, instead of downward": the
-- whole window grows up from the small one's foot, and collapses down onto it. (Until 0.12.0
-- it was the top left corner, so expanding grew downward.)
local function Saved(self)
    local left, bottom = self:GetLeft(), self:GetBottom()
    if left and bottom then ns.char.goldPosition = { "BOTTOMLEFT", "BOTTOMLEFT", left, bottom } end
end

local function Place(window)
    local position = ns.char.goldPosition
    -- A place saved before 0.12.1 is a top left corner: the same spot, as the foot of this window
    if type(position) == "table" and position[1] == "TOPLEFT" and tonumber(position[4]) then
        position[1], position[4] = "BOTTOMLEFT", position[4] - (window:GetHeight() or 0)
    end
    window:ClearAllPoints()
    if type(position) == "table" and position[1] then
        window:SetPoint(position[1], UIParent, position[2], position[3], position[4])
    else
        window:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
    end
end

local function Scale()
    return math.max(0.6, math.min(1.6, tonumber(ns.settings and ns.settings.goldScale) or 1))
end

local function Collapsed() return ns.char and ns.char.goldCollapsed and true or false end

-- Its size by the mouse (0.12.4): the right button held on the window, whole or collapsed, and
-- dragged. The same setting as the slider in Options (goldScale).
local SIZING = {
    get = Scale,
    set = function(size, done)
        ns.settings.goldScale = size
        if done then ns.Fire("SETTINGS") else ns.GoldWindow.Apply() end
    end,
}

local function Line(label, y)
    local name = W.Text(frame, "GameFontHighlightSmall", label)
    name:SetPoint("TOPLEFT", 10, y)
    local value = W.Text(frame, "GameFontHighlightSmall", "")
    value:SetPoint("TOPRIGHT", -10, y)
    value:SetJustifyH("RIGHT")
    value.label = name
    return value
end

local function Width(text) return math.ceil(text:GetStringWidth() or 0) end

local function ShowTooltip(owner)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    ns.Gold.FillTooltip(GameTooltip, true) -- (the window has its own New Session button)
    GameTooltip:Show()
end

local function Create()
    frame = W.Panel("KeepbagGold", UIParent, WIDTH, HEIGHT, "window")
    frame:SetFrameStrata(W.WINDOW_STRATA)
    W.Toplevel(frame)
    W.Movable(frame, Saved)
    W.Scalable(frame, SIZING)
    local _, spot = W.TitleBar(frame, "Gold per hour", Close, nil, true)
    -- Collapse to two lines (left of the x)
    local collapse = W.Button(frame, "-", 22, 20, function() GoldWindow.SetCollapsed(true) end)
    local chrome = W.ChromeTop and W.ChromeTop(frame) or 0
    if chrome > 0 then
        -- A look with a title bar of its own (Forever, Windows 95) has its x there: the - goes
        -- under the bar, at the window's right edge (0.10.3: it sat on the bar, over the x)
        collapse:SetPoint("TOPRIGHT", -8, -8 - chrome)
    elseif spot then
        collapse:SetPoint("RIGHT", spot, "LEFT", -4, 0)
    else
        collapse:SetPoint("TOPRIGHT", -34, -8)
    end
    collapse.tooltip = "Collapse to the time and the total"
    frame.collapse = collapse -- (for the tests)
    frame:SetHeight(HEIGHT + chrome)
    Place(frame) -- (once its height is known: an old top left place becomes its foot)
    local top = -42 - chrome
    -- A line between the title and the values, three quarters of the window wide, centred, in
    -- the look's faint shade (the owner, 0.6.2)
    local rule = frame:CreateTexture(nil, "ARTWORK")
    rule:SetSize(math.floor(WIDTH * 0.75 + 0.5), 1)
    rule:SetPoint("TOP", frame, "TOP", 0, top + 7)
    W.Faint(rule, 0.3)
    frame.rule = rule -- (for the tests)
    -- A row with a value in each column: vendor, auction
    local function Row(label, y, font)
        local name = W.Text(frame, font or "GameFontHighlightSmall", label)
        name:SetPoint("TOPLEFT", 10, y)
        local vendor = W.Text(frame, font or "GameFontHighlightSmall", "")
        vendor:SetPoint("TOPRIGHT", -10 - COLUMN, y)
        vendor:SetJustifyH("RIGHT")
        local auction = W.Text(frame, font or "GameFontHighlightSmall", "")
        auction:SetPoint("TOPRIGHT", -10, y)
        auction:SetJustifyH("RIGHT")
        return { name = name, vendor = vendor, auction = auction, y = y }
    end
    local heading = Row("Per hour", top - 36, "GameFontNormalSmall")
    frame.heading = heading
    heading.vendor:SetText("Vendor")
    heading.auction:SetText("Auction")
    lines = {
        time = Line("Time", top),
        coins = Line("Coins", top - 16),
        loot = Row("Loot", top - 52),
        gather = Row("Gathering", top - 68),
        quest = Row("Quests", top - 84),
        total = Row("Total", top - 100),
    }
    local reset = W.Button(frame, "New Session", 96, 20, function() ns.Gold.Reset() end)
    reset:SetPoint("BOTTOM", frame, "BOTTOM", 0, 8)
    frame.newSession = reset -- (for the tests)
    -- The version, at the foot beside New Session (the owner, 0.9.1), not by the title
    local version = W.Text(frame, "GameFontDisableSmall", "v" .. ns.VERSION)
    version:SetPoint("LEFT", reset, "RIGHT", 6, 0)
    frame.version = version -- (for the tests)
    frame:SetScript("OnEnter", function(self) ShowTooltip(self) end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame:Hide()
end

-- The collapsed window: the time, and the total per hour at vendor / auction price
local function CreateMini()
    -- (in the Forever look a "window" is the game's framed window, with a title bar and an x
    -- of its own: two lines have no room for those, so there it is a plain panel, 0.10.3)
    local window = W.Panel(nil, UIParent, 160, 2 * MINI_PAD + 30, W.native and "panel" or "window")
    window:SetFrameStrata(W.WINDOW_STRATA)
    W.Toplevel(window)
    W.Movable(window, Saved)
    W.Scalable(window, SIZING)
    local time = W.Text(window, "GameFontHighlightSmall", "")
    time:SetPoint("TOPLEFT", MINI_PAD, -MINI_PAD)
    local expand = W.Button(window, "+", 18, 16, function() GoldWindow.SetCollapsed(false) end)
    expand:SetPoint("TOPRIGHT", -MINI_PAD + 2, -MINI_PAD + 3)
    expand.tooltip = "Show all the figures"
    local label = W.Text(window, "GameFontNormalSmall", "Total")
    label:SetPoint("TOPLEFT", MINI_PAD, -MINI_PAD - 16)
    local total = W.Text(window, "GameFontHighlightSmall", "")
    total:SetPoint("TOPRIGHT", -MINI_PAD, -MINI_PAD - 16)
    total:SetJustifyH("RIGHT")
    window:SetScript("OnEnter", function(self) ShowTooltip(self) end)
    window:SetScript("OnLeave", function() GameTooltip:Hide() end)
    window:Hide()
    mini = { frame = window, time = time, total = total, label = label, expand = expand }
end

-- As wide as its two lines (the + beside the time)
local function FitMini()
    local first = Width(mini.time) + 8 + 18
    local second = Width(mini.label) + 14 + Width(mini.total)
    mini.frame:SetSize(math.max(first, second) + 2 * MINI_PAD, 2 * MINI_PAD + 30)
end

-- As wide as what it shows, no wider (0.7.2, the owner: "window is going a little too wide,
-- the space between the side label and the values is a little too big"): the widest label,
-- the widest value of each column, GAP between them, never narrower than MIN_WIDTH
local function Fit()
    local rows = { frame.heading, lines.loot, lines.gather, lines.quest, lines.total }
    local label, vendor, auction = 0, 0, 0
    for _, row in ipairs(rows) do
        label = math.max(label, Width(row.name))
        vendor = math.max(vendor, Width(row.vendor))
        auction = math.max(auction, Width(row.auction))
    end
    local width = 10 + label + GAP + vendor + GAP + auction + 10
    for _, value in ipairs({ lines.time, lines.coins }) do
        width = math.max(width, 10 + Width(value.label) + GAP + Width(value) + 10)
    end
    width = math.max(MIN_WIDTH, width)
    frame:SetWidth(width)
    for _, row in ipairs(rows) do
        row.vendor:ClearAllPoints()
        row.vendor:SetPoint("TOPRIGHT", -10 - auction - GAP, row.y)
    end
    frame.rule:SetWidth(math.floor(width * 0.75 + 0.5))
end

local function ShowTime(seconds)
    local text = ns.Gold.Duration(seconds) .. (ns.Gold.Paused() and " (AFK)" or "")
    if lines then lines.time:SetText(text) end
    if mini then mini.time:SetText(text) end
    return text
end

-- The window in use: the collapsed one or the whole one
local function Shown()
    if Collapsed() then return mini and mini.frame end
    return frame
end

-- The clock alone, every second: one line of text, nothing valued (0.7.4, the owner: "make the
-- clock only tick every second"; a whole Update values every item, so it stays at 5 s)
local RATES_EVERY = 5
local ticks = 0
local timeLength -- how long the clock's text was when the window was last fitted
local function Tick()
    local window = Shown()
    if not window or not window:IsShown() then return end
    ticks = ticks + 1
    if ticks >= RATES_EVERY then
        GoldWindow.Update()
    else
        local text = ShowTime(ns.Gold.Seconds())
        -- (59 becoming 1:00 can widen it; a second that only changes a digit doesn't)
        if #text ~= timeLength then
            timeLength = #text
            if Collapsed() then FitMini() else Fit() end
        end
    end
end

function GoldWindow.Update()
    local window = Shown()
    if not window or not window:IsShown() then return end
    ticks = 0
    local s = ns.Gold.Summary()
    local Money = ns.Window.MoneyText
    timeLength = #ShowTime(ns.Gold.Seconds())
    if Collapsed() then
        mini.total:SetText((s.vendorPerHour and Money(s.vendorPerHour) or "-") .. "  |cff808080/|r  "
            .. (s.auctionPerHour and Money(s.auctionPerHour) or "-"))
        FitMini()
        return
    end
    lines.coins:SetText(Money(s.coins))
    local function Show(row, vendor, auction)
        row.vendor:SetText(vendor and Money(vendor) or "-")
        row.auction:SetText(auction and Money(auction) or "-")
    end
    Show(lines.loot, s.loot.vendorPerHour, s.loot.auctionPerHour)
    Show(lines.gather, s.gather.vendorPerHour, s.gather.auctionPerHour)
    Show(lines.quest, s.quest.vendorPerHour, s.quest.auctionPerHour)
    Show(lines.total, s.vendorPerHour, s.auctionPerHour)
    Fit()
end

-- Shown or hidden as the setting says
function GoldWindow.Apply()
    if not ns.settings or not ns.char then return end
    if ns.char.goldWindow then
        if not frame then Create() end
        if not mini then CreateMini() end
        local collapsed = Collapsed()
        local scale = Scale()
        for _, window in ipairs({ frame, mini.frame }) do window:SetScale(scale) end
        local window = collapsed and mini.frame or frame
        local other = collapsed and frame or mini.frame
        -- A new size leaves the bottom left corner where it is on screen (0.10.3: the place is
        -- kept in the window's own scale, so a new size moved the window as well)
        local position = ns.char.goldPosition
        local resized = placedScale and placedScale ~= scale
        if resized and type(position) == "table" and tonumber(position[3]) and tonumber(position[4]) then
            position[3], position[4] = position[3] * placedScale / scale, position[4] * placedScale / scale
        end
        placedScale = scale
        if resized or not window:IsShown() then Place(window) end
        other:Hide()
        window:Show()
        GoldWindow.Update()
        -- the clock every second; the figures every RATES_EVERY seconds (and on each loot)
        ticker = ticker or C_Timer.NewTicker(1, Tick)
    else
        if frame then frame:Hide() end
        if mini then mini.frame:Hide() end
        if ticker then ticker:Cancel(); ticker = nil end
    end
end

-- Collapsed to two lines, or whole; the window that shows takes the other's place
function GoldWindow.SetCollapsed(collapsed)
    local from = Shown()
    if from and from:IsShown() then Saved(from) end
    ns.char.goldCollapsed = collapsed and true or nil
    GoldWindow.Apply()
end

function GoldWindow.Toggle()
    ns.char.goldWindow = not ns.char.goldWindow
    ns.Fire("SETTINGS")
end

-- (for the tests)
function GoldWindow.Frame() return frame end
function GoldWindow.Lines() return lines end
function GoldWindow.Mini() return mini end

ns.On("INIT", GoldWindow.Apply)
ns.On("SETTINGS", GoldWindow.Apply) -- (which draws the figures too)
-- Loot comes a line at a time, each one a GOLD: valued once, on the next frame (0.10.3: every
-- line of a corpse valued every item of the session again)
local soon = false
ns.On("GOLD", function()
    if soon then return end
    soon = true
    C_Timer.After(0, function()
        soon = false
        GoldWindow.Update()
    end)
end)
