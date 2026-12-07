-- 0.3.0: Keepnet's looks in Keepbag (UI\Look.lua, Round.lua, Retro.lua, Native.lua): Windows 95,
-- Keepnet rounded, Glass, Forever and the flat Keepnet look; a scheme change recolours the bag
-- window at once, a look drawn another way asks for a reload, and the options' Appearance page
-- changes the settings. The look checks follow Keepnet's tests\test_looks.lua.
local T = {}

function T.before()
    -- Saved by 0.2.x: the look is new, and "borders" was still the item border style
    KeepbagDB = { settings = { theme = "win95", borders = "thick" } }
    Stub.item(3001, { name = "Peacebloom", quality = 1, class = 7 })
    Stub.item(3002, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.bags[0] = { size = 8 }
    Stub.bags[3] = { size = 4, family = 1 } -- a quiver
    Stub.put(0, 1, 3001, 5)
    Stub.put(0, 2, 3002)
end

local function check(ok, message) Stub.check(ok, message) end
local function eq(actual, expected, message)
    Stub.check(actual == expected, (message or "eq") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual))
end

local function Close(a, b)
    return a ~= nil and b ~= nil and math.abs(a - b) < 0.01
end

local function Is(color, r, g, b)
    return color ~= nil and Close(color[1], r / 255) and Close(color[2], g / 255) and Close(color[3], b / 255)
end

-- The first visible frame that passes the test
local function Find(test)
    for _, frame in ipairs(Stub.frames) do
        if test(frame) and frame:IsVisible() then return frame end
    end
end

-- The first visible frame, text or texture under root that passes the test
local function FindIn(root, test)
    if test(root) and root:IsVisible() then return root end
    for _, child in ipairs(root.children or {}) do
        local found = FindIn(child, test)
        if found then return found end
    end
end

-- The toggle on the bag window that is on (Pin, after Window.SetMode("pin"))
local function PinToggle()
    return Find(function(frame) return frame.on == true and frame.label and (frame.line or frame.latch) end)
end

-- Picks a value from a drop-down: the game's own menu (Forever), or Keepbag's list
local function Pick(dropdown, value)
    if dropdown.menu then
        for _, entry in ipairs(Stub.menu(dropdown)) do
            if entry.value == value then return entry.pick() end
        end
        return
    end
    dropdown:Click("LeftButton")
    local row = Find(function(frame) return frame.option and frame.option.value == value end)
    check(row ~= nil, "the list offers " .. tostring(value))
    if row then row:Click("LeftButton") end
end

-- Everything on screen can be pointed at, pressed and let go, without an error
local function Poke()
    local snapshot = {}
    for i, frame in ipairs(Stub.frames) do snapshot[i] = frame end
    for _, frame in ipairs(snapshot) do
        for _, script in ipairs({ "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp" }) do
            local fn = frame.scripts and frame.scripts[script]
            if fn and frame:IsVisible() then
                local ok, err = pcall(fn, frame, "LeftButton")
                if not ok then check(false, script .. ": " .. tostring(err)) end
            end
        end
    end
end

local function NoErrors(where)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find("error", 1, true) or tostring(line):find("ERROR", 1, true) then
            check(false, where .. ": " .. tostring(line))
        end
    end
    Stub.chat = {}
end

-- Opens both windows and the Appearance page, and pokes everything
local function OpenAll(ns)
    ns.Window.Show()
    ns.Options.Show("appearance")
    Poke()
    ns.Options.Show("general")
    Poke()
    ns.Options.Hide()
end

function T.run(ns)
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local W, R, settings = ns.Look, ns.Retro, ns.settings

    -- The item border style moved to its own name; "borders" is the look's again
    eq(settings.itemBorders, "thick", "a saved item border style is kept under its new name")
    eq(settings.borders, true, "and the thin frame borders are on, Keepnet's default")
    eq(settings.font, "overpass", "Keepnet's default font")
    eq(settings.accentMode, "theme", "and accent")

    -- ------------------------------------------------------------------- Windows 95
    eq(W.look, "retro", "a look saved from last time is the one built")
    eq(W.retro, true, "the retro pieces are in use")
    eq(Stub.popup, nil, "with no reload asked for")
    eq(#W.Theme("win95").schemes, 19, "it comes in nineteen colour schemes")
    eq(W.Scheme(W.Theme("win95")).name, "Windows Standard", "the first of them from the start")
    check(Is(W.COLORS.background, 192, 192, 192), "a grey face")
    check(Is(W.COLORS.accent, 0, 0, 128), "the selection's navy as the accent")
    eq(R.Ink("|cffffffffx|r"), "|cff000000x|r", "white text becomes the text colour")
    eq(R.Ink("|cff1eff00x|r"), "|cff008000x|r", "green becomes dark green")

    local Window = ns.Window
    Window.Show()
    local frame = Window.Frame()
    local art = frame.keepbagSkin.retro
    check(art ~= nil, "the bag window is drawn by the look")
    eq(art.kind, "window", "as a window")
    check(Is(art.fill.color, 192, 192, 192), "grey")
    check(Is(art.outer.top.color, 223, 223, 223) and Is(art.outer.bottom.color, 0, 0, 0), "light above, dark below")
    check(frame.keepbagTitle and tostring(frame.keepbagTitle:GetText()):find("Keepbag", 1, true), "titled in its title bar")
    check(Is(frame.keepbagTitle.textColor, 255, 255, 255), "in light letters")
    check(frame.keepbagClose ~= nil, "with a close box")
    eq(W.ChromeTop(frame), 22, "everything under the title bar moves down")
    local cell = Window.BackOf(1).keepbagSkin.retro
    eq(cell.kind, "slot", "a cell is an item slot")
    check(Is(cell.fill.color, 192, 192, 192), "set into the face")
    eq(Window.BagButton(0).keepbagSkin.retro.kind, "slot", "and so is a bag on the bag bar")
    check(Window.BagButton(3).keepbagSkin.retro.marked ~= nil
        and Close(Window.BagButton(3).keepbagSkin.retro.marked[1], W.KINDS.quiver[1]), "the quiver edged in its colour")
    -- A mode button stays in while it is on
    Window.SetMode("pin")
    local pin = PinToggle()
    check(pin and pin.latch and pin.keepbagSkin.retro.latched, "Pin stays pressed in while on")
    Window.SetMode(nil)
    check(pin and not pin.keepbagSkin.retro.latched, "and comes out")

    -- Another colour scheme: at once, the bag window follows
    W.SetScheme(W.Theme("win95"), "rose")
    Stub.reloads = 0
    W.ApplyTheme()
    eq(Stub.reloads, 0, "other colours need no reload")
    check(Is(art.fill.color, 207, 175, 183), "the bag window in the new face colour")
    check(Is(cell.fill.color, 207, 175, 183), "its cells too")
    check(Window.BagButton(3).keepbagSkin.retro.marked ~= nil, "the quiver keeps its colour")
    -- The player's own accent is the title bar and the selection
    settings.accentMode, settings.accentColor = "custom", { 1, 1, 0 }
    W.ApplyTheme()
    check(Is(R.COLORS.title, 255, 255, 0), "an accent of the player's own colours the title bar")
    settings.accentMode, settings.accentColor = "theme", nil
    W.SetScheme(W.Theme("win95"), "standard")
    W.ApplyTheme()
    OpenAll(ns)
    NoErrors("Windows 95")

    -- ------------------------------------------------------------- Keepnet rounded
    settings.theme = "rounded"
    Stub.popup = nil
    W.ApplyTheme()
    eq(Stub.popup, "KEEPBAG_RELOAD_FOR_THEME", "a look drawn another way asks to reload")
    eq(Stub.reloads, 1, "and the answer reloads")
    eq(W.look, "retro", "nothing changes until then")
    ns = Stub.reload()
    W, Window, settings = ns.Look, ns.Window, ns.settings
    eq(W.look, "round", "after the reload the rounded look is built")
    eq(W.retro, false, "the retro pieces are not in use")
    Window.Show()
    frame = Window.Frame()
    local round = frame.keepbagSkin.round
    check(round ~= nil, "the bag window has round corners")
    eq(#round.corners, 4, "four of them")
    check(tostring(round.corners[1].texture):find("RoundFill8", 1, true), "big ones for a window")
    check(Close(round.corners[1].vertex[1], 0.06) and Close(round.corners[1].vertex[4], 0.94), "Keepnet's colour, 94 % solid")
    check(tostring(Window.BackOf(1).keepbagSkin.round.corners[1].texture):find("RoundFill4", 1, true), "small ones for a cell")
    eq(W.ChromeTop(frame), 0, "no title bar of the look's own")
    eq(W.Theme("rounded").schemes, W.Theme("keepnet").schemes, "it shares Keepnet's colours")
    W.SetScheme(W.Theme("rounded"), "forest")
    Stub.reloads = 0
    W.ApplyTheme()
    eq(Stub.reloads, 0, "other colours need no reload")
    check(Close(round.bands[1].color[2], 0.08), "the bag window in the new colours")
    check(Close(Window.BackOf(1).keepbagSkin.round.bands[1].color[2], 0.23), "and its cells")
    settings.borders = false
    W.ApplyTheme()
    eq(round.ringLines[1].color[4], 0, "borders switched off: the round border goes")
    settings.borders = true
    W.ApplyTheme()
    OpenAll(ns)
    NoErrors("Keepnet rounded")

    -- ------------------------------------------------------------------------- Glass
    settings.windowOpacity = 0.8
    settings.theme = "glass"
    W.ApplyTheme()
    ns = Stub.reload()
    W, Window, settings = ns.Look, ns.Window, ns.settings
    eq(W.look, "glass", "after the reload the Glass look is built")
    eq(W.Scheme(W.Theme("glass")).name, "Smoked", "smoked from the start")
    Window.Show()
    frame = Window.Frame()
    local glass = frame.keepbagSkin.round
    check(glass and glass.glass, "the bag window is a pane of glass")
    check(Close(glass.bands[1].color[1], 0.085) and Close(glass.bands[1].color[4], 0.65), "tinted, 65 % to begin with")
    check(Close(glass.lineTop.color[4], 0.55) and Close(glass.lineBottom.color[4], 0.12), "a rim of light")
    eq(#glass.shadow, 8, "a soft shadow round it")
    check(tostring(glass.shadow[1].texture):find("GlassShadow8", 1, true), "from its own picture")
    local glassCell = Window.BackOf(1).keepbagSkin.round
    eq(glassCell.wash, nil, "a cell has no wash of light: it is set into the pane")
    check(Close(glassCell.bands[1].color[4], 0.09), "a light patch of glass")
    eq(settings.windowOpacity, 0.8, "the other looks' setting is untouched")
    settings.glassWindow = 0.4
    W.ApplyTheme()
    check(Close(glass.bands[1].color[4], 0.4), "the tint follows its own setting")
    W.SetScheme(W.Theme("glass"), "matrix")
    W.ApplyTheme()
    check(Close(KeepbagGameFontHighlightSmall.textColor[2], 1) and KeepbagGameFontHighlightSmall.textColor[1] == 0,
        "Matrix: the writing is green")
    W.SetScheme(W.Theme("glass"), "water")
    W.ApplyTheme()
    eq(KeepbagGameFontHighlightSmall.textColor[1], 1, "other colours: white again")
    OpenAll(ns)
    NoErrors("Glass")

    -- ------------------------------------------------------------------------ Forever
    settings.theme = "forever"
    W.ApplyTheme()
    ns = Stub.reload()
    W, Window, settings = ns.Look, ns.Window, ns.settings
    eq(W.look, "native", "the game's own look")
    Window.Show()
    frame = Window.Frame()
    check(frame.nativeFrame, "the bag window is the game's framed window")
    check(tostring(frame.TitleText.text):find("Keepbag", 1, true), "titled in the game's title bar")
    eq(W.ChromeTop(frame), 22, "under which everything moves down")
    check(Close(frame.Bg.alpha, 0.8), "its background as solid as the setting (0.8 since the rounded look)")
    frame.CloseButton:Click("LeftButton")
    check(not Window.IsShown(), "the game's close button closes it")
    Window.Show()
    ns.Options.Show("appearance")
    check(KeepbagOptionsTab1 and KeepbagOptionsTab1.selectedTab == false and KeepbagOptionsTab2.selectedTab == true,
        "the options' pages are the game's tabs")
    local controls = ns.Options.controls
    check(controls.theme.menu ~= nil, "the look is chosen from the game's drop-down")
    Pick(controls.theme, "keepnet")
    eq(settings.theme, "keepnet", "a look picked there is saved")
    eq(Stub.popup, "KEEPBAG_RELOAD_FOR_THEME", "and asks to reload")
    OpenAll(ns)
    NoErrors("Forever")

    -- --------------------------------------------------------- Keepnet's flat look
    ns = Stub.reload()
    W, Window, settings = ns.Look, ns.Window, ns.settings
    eq(W.look, "flat", "back to the flat look")
    Window.Show()
    frame = Window.Frame()
    check(frame.backdrop ~= nil, "a backdrop again")
    check(Close(frame.backdropColor[1], 0.05) and Close(frame.backdropColor[4], 0.8),
        "in the colours chosen for the rounded look, as solid as set")

    -- The options' Appearance page
    ns.Options.Show("appearance")
    eq(ns.Options.Current(), "appearance", "the Appearance page is showing")
    controls = ns.Options.controls
    Pick(controls.scheme, "slate")
    eq(settings.schemes.keepnet, "slate", "Colours: Slate saved")
    check(Close(frame.backdropColor[1], 0.10), "the bag window in Slate at once")
    check(Close(Window.BackOf(1).backdropColor[1], 0.23), "and its cells")
    check(Is(W.COLORS.accent, 255, 209, 0), "Slate's gold accent")
    Window.SetMode("pin")
    local hint = FindIn(frame, function(f) return f.keepbagRaw and tostring(f.keepbagRaw):find("^Click an item, then") end)
    check(hint and Close(hint.textColor[1], 1) and Close(hint.textColor[2], 0.82), "the hint under the grid in the accent")
    pin = PinToggle()
    check(pin and Close(pin.label.textColor[2], 0.82), "the Pin button's text too")
    check(Close(Window.BagButton(3).borderColor[1], W.KINDS.quiver[1]), "the quiver keeps its colour on the bag bar")
    Pick(controls.accent, "class")
    eq(settings.accentMode, "class", "Accent: the class colour")
    check(Close(W.COLORS.accent[1], 0.25) and Close(W.COLORS.accent[3], 0.92), "the class's colour in use")
    check(Close(hint.textColor[1], 0.25), "the hint follows")
    check(Close(pin.label.textColor[1], 0.25), "and the Pin button")
    ColorPickerFrame.picked = { 1, 0, 0 }
    controls.swatch:Click("LeftButton")
    ColorPickerFrame.info.swatchFunc()
    eq(settings.accentMode, "custom", "the swatch picks an accent of my own")
    check(Close(W.COLORS.accent[1], 1) and Close(W.COLORS.accent[2], 0), "red")
    Window.SetMode(nil)
    controls.opacity:SetValue(50)
    eq(settings.windowOpacity, 0.5, "Windows: how solid")
    check(Close(frame.backdropColor[4], 0.5), "the bag window follows")
    controls.borders:Click("LeftButton")
    eq(settings.borders, false, "thin borders off")
    check(frame.borderColor[4] == 0, "the bag window's border goes")
    controls.borders:Click("LeftButton")
    eq(settings.borders, true, "and on again")
    Pick(controls.font, "game")
    eq(settings.font, "game", "Font: the game's own")
    check(tostring(KeepbagGameFontHighlightSmall.file):find("FRIZQT", 1, true), "the texts use it")
    Pick(controls.font, "overpass")
    check(tostring(KeepbagGameFontHighlightSmall.file):find("Overpass", 1, true), "Overpass again")
    controls.size:SetValue(1.2)
    check(Close(frame:GetScale(), 1.2), "Size: the bag window's size")
    controls.reset:Click("LeftButton")
    check(settings.theme == "keepnet" and settings.schemes == nil and settings.accentMode == "theme"
        and settings.windowOpacity == 0.94 and settings.scale == 1, "back to the defaults")
    check(Close(frame.backdropColor[1], 0.06) and Close(frame.backdropColor[4], 0.94), "and shown")
    Stub.popup = nil
    Pick(controls.theme, "win95")
    eq(settings.theme, "win95", "Look: Windows 95 saved")
    eq(Stub.popup, "KEEPBAG_RELOAD_FOR_THEME", "a look drawn another way asks to reload")
    eq(W.look, "flat", "and nothing changes until then")
    settings.theme = "keepnet"
    OpenAll(ns)
    NoErrors("Keepnet")

    -- The EllesmereUI look is gone (0.3.1): it isn't offered, and a saved choice of it becomes
    -- Forever, which it was built on
    for _, entry in ipairs(W.THEMES) do
        check(entry.key ~= "ellesmereui", "no EllesmereUI look on offer")
    end
    check(ns.Adopt == nil, "and nothing left to paint with it")
    settings.theme = "ellesmereui"
    W.ApplyTheme()
    eq(settings.theme, "forever", "a saved EllesmereUI choice becomes Forever")
end

return T
