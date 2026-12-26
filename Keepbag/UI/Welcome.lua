-- Keepbag: the welcome window. What Keepbag does and its commands in a few lines, and a button
-- that brings the game's own bag buttons back.
--
-- Why (0.15.0): Keepbag hides the game's bag buttons at the bottom right (hideGameBagBar), and
-- somebody new to it took that for a fault (GitHub issue 1, "Disappeared bag icons"). A line in
-- chat is easily missed, so it is a window: it comes up by itself once, the first time Keepbag
-- runs on an account, and again at the next login until it has been closed. Whoever had
-- Keepbag before never sees it by itself. /kb welcome shows it any time.
--
--   KeepbagDB.welcome   "due" until the window has been closed, then "seen"; nil for accounts
--                       from before 0.15.0
local _, ns = ...
local W = ns.Look

local Welcome = {}
ns.Welcome = Welcome

local NAME = "KeepbagWelcome"
local WIDTH, SIDE = 460, 18
local DELAY = 4 -- seconds after login: the screen has settled
local window, barButton, keyLine
local size = 1

local POINTS = {
    { "KEY" },
    { "Your bank and guild bank open anywhere, as you last saw them. Your other characters' banks too." },
    { "Protect items so they can't be sold by accident, pin them to a spot of their own, and mark junk." },
    { "See the gold you make per hour: hover over the money at the bottom of the bags." },
    { "Hold the right mouse button on a window's edge and drag to make it bigger or smaller." },
}

local COMMANDS = {
    { "/kb", "opens and closes your bags" },
    { "/kb options", "the settings: looks, sizes, junk and more" },
    { "/kb bank", "your bank, from anywhere" },
    { "/kb guild", "your guild bank, from anywhere" },
    { "/kb gold", "the gold per hour window" },
    { "/kb sort", "tidies your bags" },
    { "/kb welcome", "shows this window again" },
}

-- The first line names the key the player's bags are on
local function KeyText()
    local key = GetBindingKey("OPENALLBAGS") or GetBindingKey("TOGGLEBACKPACK")
    if key and GetBindingText then key = GetBindingText(key) or key end
    return "All your bags are in one window. "
        .. (key and ("Press " .. key .. " to open it.") or "Your bag key opens it, or type /kb.")
end

local function Height(text)
    local height = text.GetStringHeight and text:GetStringHeight()
    return height and height > 0 and height or 12
end

local function Sync()
    if not window then return end
    keyLine:SetText(KeyText())
    if barButton then
        barButton:SetText(ns.settings.hideGameBagBar and "Show the game's bag buttons" or "Hide the game's bag buttons")
    end
end

-- Places everything from the top down, by how tall each text came out, and sizes the window
local function Arrange()
    local y = window.top
    for _, row in ipairs(window.rows) do
        y = y - (row.before or 0)
        row.text:ClearAllPoints()
        row.text:SetPoint("TOPLEFT", row.x, y)
        if row.beside then
            row.beside:ClearAllPoints()
            row.beside:SetPoint("TOPLEFT", row.besideX, y - (row.besideDown or 0))
        end
        y = y - Height(row.text) - (row.after or 0)
    end
    window:SetHeight(-y + 14 + 24 + 14 + W.ChromeBottom(window))
end

local function Create()
    window = W.Panel(NAME, UIParent, WIDTH, 400, "window")
    window:SetPoint("CENTER", 0, 80)
    window:SetFrameStrata(W.WINDOW_STRATA)
    W.Toplevel(window)
    W.Movable(window)
    W.Scalable(window, {
        get = function() return size end,
        set = function(new)
            size = new
            W.ScaleInPlace(window, new)
        end,
    })
    window:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, NAME) end
    W.TitleBar(window, "Welcome to Keepbag", function() window:Hide() end, nil, true)

    window.top = window.nativeFrame and -38 or -44
    window.rows = {}
    local function Row(row) window.rows[#window.rows + 1] = row end
    local function Text(font, words, width)
        local text = W.Text(window, font, words)
        text:SetWidth(width)
        text:SetJustifyH("LEFT")
        return text
    end

    for _, point in ipairs(POINTS) do
        local dot = window:CreateTexture(nil, "ARTWORK")
        dot:SetSize(5, 5)
        W.Accent(dot)
        local text = Text("GameFontHighlightSmall", point[1], WIDTH - 2 * SIDE - 14)
        if point[1] == "KEY" then
            keyLine = text
            text:SetText(KeyText())
        end
        Row({ text = text, x = SIDE + 14, beside = dot, besideX = SIDE, besideDown = 4, after = 7 })
    end

    Row({ text = Text("GameFontNormal", "Quick commands", WIDTH - 2 * SIDE), x = SIDE, before = 8, after = 6 })
    for _, command in ipairs(COMMANDS) do
        local name = Text("GameFontNormalSmall", command[1], 90)
        local what = Text("GameFontHighlightSmall", command[2], WIDTH - 2 * SIDE - 100)
        Row({ text = what, x = SIDE + 100, beside = name, besideX = SIDE, after = 4 })
    end

    -- (a client without that bar, or one where it is left alone: nothing to say)
    local foot = 14 + W.ChromeBottom(window)
    if BagsBar and BagsBar.SetParent then
        Row({ text = Text("GameFontNormal", "Where are the game's bag buttons?", WIDTH - 2 * SIDE), x = SIDE, before = 10, after = 6 })
        Row({ text = Text("GameFontHighlightSmall",
            "Keepbag hides the ones at the bottom right of the screen, because it has a bag bar of its own above your bags. "
            .. "The button below brings them back. You can change it any time in /kb options.", WIDTH - 2 * SIDE), x = SIDE })
        barButton = W.Button(window, "", 200, 24, function()
            ns.settings.hideGameBagBar = not ns.settings.hideGameBagBar
            ns.Fire("SETTINGS")
        end)
        barButton:SetPoint("BOTTOMLEFT", SIDE, foot)
    end
    local done = W.Button(window, "Got it", 90, 24, function() window:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -SIDE, foot)
    window.done, window.barButton = done, barButton

    window:SetScript("OnShow", function()
        Sync()
        Arrange()
        -- (a font can take a moment to be measured rightly the first time)
        C_Timer.After(0, function() if window:IsShown() then Arrange() end end)
    end)
    window:SetScript("OnHide", function(self)
        -- (the whole interface being hidden, Alt+Z or a film, runs this too: not closed then)
        if not self:IsShown() then ns.db.welcome = "seen" end
    end)
end

function Welcome.Show()
    if not window then Create() end
    window:Show()
    W.ToFront(window)
end

function Welcome.Hide() if window then window:Hide() end end
function Welcome.IsShown() return window ~= nil and window:IsShown() end
function Welcome.Frame() return window end

-- By itself, when it is due and there is no fight going on
local ready = false
local function Due()
    if ready and ns.db and ns.db.welcome == "due" and not InCombatLockdown() then Welcome.Show() end
end

ns.On("INIT", function()
    C_Timer.After(DELAY, function()
        ready = true
        Due()
    end)
end)
ns.On("COMBAT_OVER", Due)
ns.On("SETTINGS", Sync)
