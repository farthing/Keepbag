-- 0.10.3: faults of the looks, the options and the gold window found by the review of
-- 2026-12-08.
--   Cancel in the colour picker puts back the accent chosen before
--   "Later" on the reload question: asked once, and the look on screen goes on being painted
--   a drop-down's list closes with its window
--   the gold window's figures are worked out once per frame, not once per loot line
--   its - button and its collapsed window in the looks with a title bar of their own
--   a faint line follows the colours chosen afterwards
local T = {}

function T.before()
    Stub.item(2004, { name = "Wool Cloth", quality = 1, sell = 33, class = 7 })
    Stub.bags[0] = { size = 16 }
    Stub.put(0, 1, 2004)
    Stub.money = 0
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local function Close(a, b) return type(a) == "number" and math.abs(a - b) < 0.011 end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local W, Window, settings = ns.Look, ns.Window, ns.settings
    Window.Show()
    local frame = Window.Frame()
    ns.Options.Show("appearance")
    local controls = ns.Options.controls

    -- ------------------------------------------------------------------ the colour picker's Cancel
    eq(settings.accentMode, "theme", "(the look's own accent)")
    local accent = { W.COLORS.accent[1], W.COLORS.accent[2], W.COLORS.accent[3] }
    controls.swatch:Click("LeftButton")
    ColorPickerFrame.picked = { 1, 0, 0 }
    ColorPickerFrame.info.swatchFunc()
    eq(settings.accentMode, "custom", "(a colour dragged to is shown at once)")
    ColorPickerFrame.info.cancelFunc()
    eq(settings.accentMode, "theme", "Cancel puts back the look's own accent")
    eq(settings.accentColor, nil, "with no colour of my own left behind")
    check(Close(W.COLORS.accent[1], accent[1]) and Close(W.COLORS.accent[2], accent[2]), "and it is the one on screen")
    controls.accent.onSelect("class")
    controls.swatch:Click("LeftButton")
    ColorPickerFrame.info.cancelFunc()
    eq(settings.accentMode, "class", "from the class colour, Cancel goes back to the class colour")
    controls.accent.onSelect("theme")

    -- ------------------------------------------------------------------ "Later" on the reload question
    Stub.popup, Stub.reloads = nil, 0
    controls.theme.onSelect("win95")
    eq(Stub.popup, "KEEPBAG_RELOAD_FOR_THEME", "a look drawn another way asks to reload")
    eq(Stub.reloads, 1, "(once)")
    eq(W.look, "flat", "(the look on screen stays until then)")
    Stub.popup = nil
    controls.opacity:SetValue(50)
    eq(Stub.popup, nil, "another control does not ask again")
    check(Close(frame.backdropColor[4], 0.5), "and does what it says, on the look that is on screen")
    controls.borders:Click("LeftButton")
    eq(Stub.popup, nil, "nor the next one")
    eq(frame.borderColor[4], 0, "which works too")
    controls.borders:Click("LeftButton")
    controls.opacity:SetValue(94)
    controls.theme.onSelect("forever")
    eq(Stub.popup, "KEEPBAG_RELOAD_FOR_THEME", "choosing yet another look asks again")
    Stub.popup = nil
    controls.theme.onSelect("keepnet")
    eq(Stub.popup, nil, "going back to the look on screen asks nothing")
    controls.theme.onSelect("win95")
    eq(Stub.popup, "KEEPBAG_RELOAD_FOR_THEME", "and the other look, chosen again, asks again")
    controls.theme.onSelect("keepnet")
    eq(Stub.reloads, 3, "(three questions in all)")

    -- ------------------------------------------------------------------ a drop-down's list
    controls.font:Click("LeftButton")
    local list
    for _, candidate in ipairs(Stub.frames) do
        if candidate.catcher and candidate.rows then list = candidate end
    end
    check(list ~= nil and list.catcher:IsShown(), "(the font list is open)")
    controls.font:Hide() -- (as when its window closes)
    check(not list.catcher:IsShown(), "the list closes with its drop-down")
    controls.font:Show()
    controls.scheme:Click("LeftButton")
    controls.font:Hide()
    check(list.catcher:IsShown(), "another drop-down's list is left alone")
    controls.font:Show()
    controls.scheme:Click("LeftButton")
    ns.Options.Hide()

    -- ------------------------------------------------------------------ the gold window
    settings.goldWindow = true
    ns.Fire("SETTINGS")
    Stub.advance(0)
    local GW = ns.GoldWindow
    check(GW.Frame() and GW.Frame():IsShown(), "(the gold window is showing)")
    local valued = 0
    local summary = ns.Gold.Summary
    ns.Gold.Summary = function(...)
        valued = valued + 1
        return summary(...)
    end
    Stub.lootWindow = { source = "Creature-0-0-0-0-1-0" }
    Stub.fire("LOOT_READY")
    Stub.fire("LOOT_OPENED", true, false)
    for _ = 1, 12 do Stub.lootLine(2004, 1) end
    Stub.moneyLine(250)
    Stub.lootWindow = nil
    Stub.fire("LOOT_CLOSED")
    eq(valued, 0, "thirteen loot lines: nothing valued while they come")
    Stub.advance(0)
    eq(valued, 1, "valued once, on the next frame")
    eq(GW.Lines().coins:GetText(), Window.MoneyText(250), "and the window shows it")
    valued = 0
    ns.Fire("SETTINGS")
    eq(valued, 1, "a change of settings values once, not twice")
    ns.Gold.Summary = summary
    local point = GW.Frame().collapse.points[1]
    check(point[1] == "RIGHT", "Keepbag's own looks: the - beside the x")

    -- ------------------------------------------------------------------ a new size leaves a window where it is
    -- (the stand-in's windows are at 500, 600 in their own scale)
    settings.scale = 1.25
    ns.Fire("SETTINGS")
    local place = ns.char.position
    check(place and Close(place[3], 400) and Close(place[4], 480),
        "the bag window, a quarter larger: its corner's numbers a quarter smaller, the same spot on screen")
    point = frame.points[#frame.points]
    check(point[1] == "TOPLEFT" and Close(point[4], 400) and Close(point[5], 480), "and it is placed there")
    settings.scale = 1
    ns.Fire("SETTINGS")
    check(Close(ns.char.position[3], 625), "(and back: the stand-in still says 500, now in the larger scale)")
    ns.char.goldPosition = { "BOTTOMLEFT", "BOTTOMLEFT", 300, 600 }
    settings.goldScale = 1.5
    ns.Fire("SETTINGS")
    check(Close(ns.char.goldPosition[3], 200) and Close(ns.char.goldPosition[4], 400),
        "the gold window, half as large again: the same spot on screen")
    point = GW.Frame().points[#GW.Frame().points]
    check(Close(point[4], 200) and Close(point[5], 400), "and it is placed there")
    settings.goldScale = 1
    ns.Fire("SETTINGS")
    check(Close(ns.char.goldPosition[3], 300), "and back")
    -- A place saved before 0.12.1 is the top left corner: kept on screen, as the window's foot
    settings.goldWindow = false
    ns.Fire("SETTINGS")
    ns.char.goldCollapsed = nil
    ns.char.goldPosition = { "TOPLEFT", "BOTTOMLEFT", 300, 600 }
    settings.goldWindow = true
    ns.Fire("SETTINGS")
    local height = GW.Frame():GetHeight()
    check(ns.char.goldPosition[1] == "BOTTOMLEFT" and Close(ns.char.goldPosition[4], 600 - height),
        "an old top left place becomes the window's foot, its height lower")
    point = GW.Frame().points[#GW.Frame().points]
    check(point[1] == "BOTTOMLEFT" and Close(point[4], 300) and Close(point[5], 600 - height),
        "and it is placed there: the window where it was")

    -- ------------------------------------------------------------------ Windows 95: a title bar of its own
    settings.theme = "win95"
    settings.goldWindow = true
    ns = Stub.reload()
    Stub.advance(2)
    W, GW, settings = ns.Look, ns.GoldWindow, ns.settings
    eq(W.look, "retro", "(Windows 95)")
    point = GW.Frame().collapse.points[1]
    check(point[1] == "TOPRIGHT" and point[2] == -8 and point[3] == -8 - W.ChromeTop(GW.Frame()),
        "the - sits under the caption, not on it")
    -- A faint line follows colours chosen afterwards
    local rule = GW.Frame().rule
    local before = rule.color[1]
    local other
    for _, scheme in ipairs(W.Theme("win95").schemes) do
        W.SetScheme(W.Theme("win95"), scheme.key)
        W.ApplyTheme()
        if ns.Retro.Shade() ~= before then other = scheme.key break end
    end
    if other then
        eq(rule.color[1], ns.Retro.Shade(), "a faint line takes the shade of the colours chosen now (" .. other .. ")")
    else
        check(true, "(every Windows 95 scheme has the same shade: nothing to follow)")
    end
    settings.schemes = nil

    -- ------------------------------------------------------------------ Forever: the game's windows
    settings.theme = "forever"
    ns = Stub.reload()
    Stub.advance(2)
    W, GW = ns.Look, ns.GoldWindow
    eq(W.look, "native", "(Forever)")
    check(GW.Frame().nativeFrame, "(the gold window is the game's window)")
    point = GW.Frame().collapse.points[1]
    check(point[1] == "TOPRIGHT" and point[3] == -30, "its - under the game's title bar")
    check(GW.Mini() and not GW.Mini().frame.nativeFrame,
        "collapsed, it is a plain panel: the game's window frame has no room in two lines")
    ns.settings.theme = "keepnet"
end

return T
