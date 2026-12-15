-- Every window's size by the mouse (0.12.4): the right button held on the window's own
-- background and dragged. The bags, the bank and the guild bank write the same setting as their
-- slider in Options; the options window and the gold window have a size of their own.
local T = {}

local function RightDrag(frame, look, dx, dy)
    Stub.cursor = { 500, 500 }
    frame:GetScript("OnMouseDown")(frame, "RightButton")
    Stub.cursor = { 500 + dx, 500 + dy }
    look.ScaleFollow()
    frame:GetScript("OnMouseUp")(frame, "RightButton")
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what)
        local same = a == b or (type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.0001)
        check(same, what .. ": " .. tostring(a) .. " ~= " .. tostring(b))
    end
    local Look = ns.Look
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)

    -- ------------------------------------------------------------------------- the bags
    ns.Window.Show()
    local bags = KeepbagWindow
    eq(bags:GetScale(), 1, "the bags open at their own size")
    Stub.cursor = { 500, 500 }
    bags:GetScript("OnMouseDown")(bags, "LeftButton")
    check(not Look.Scaling(), "the left button does not size")
    bags:GetScript("OnMouseUp")(bags, "LeftButton")

    bags.left, bags.top = 500, 600
    local fired = 0
    ns.On("SETTINGS", function() fired = fired + 1 end)
    RightDrag(bags, Look, 60, -20)
    eq(ns.settings.scale, 1.2, "80 of travel adds 0.20 to the bags' size setting")
    eq(bags:GetScale(), 1.2, "and the window takes it")
    eq(fired, 1, "the other screens are told once, when the button is let go")
    local point = bags.points[#bags.points]
    eq(point[1], "TOPLEFT", "the window is held by its top left corner")
    check(math.abs(point[4] - 500 / 1.2) < 0.001, "which stays where it was on the screen")

    RightDrag(bags, Look, 5000, 0)
    eq(ns.settings.scale, 1.6, "never past the largest the slider allows")
    RightDrag(bags, Look, -5000, 0)
    eq(ns.settings.scale, 0.6, "nor under the smallest")

    Stub.lockdown = true
    bags:GetScript("OnMouseDown")(bags, "RightButton")
    check(not Look.Scaling(), "no sizing in combat")
    Stub.lockdown = false

    -- ------------------------------------------------------------ the bank, the guild bank
    ns.BankWindow.Show()
    RightDrag(KeepbagBankWindow, Look, 40, 0)
    eq(ns.settings.bankScale, 1.1, "the bank window's own size setting")
    eq(KeepbagBankWindow:GetScale(), 1.1, "taken by the bank window")
    eq(ns.settings.scale, 0.6, "and the bags keep theirs")
    ns.GuildWindow.Show()
    RightDrag(KeepbagGuildWindow, Look, -40, 0)
    eq(ns.settings.guildScale, 0.9, "the guild bank window's own size setting")
    eq(KeepbagGuildWindow:GetScale(), 0.9, "taken by the guild bank window")

    -- ------------------------------------------------------------------------- options
    ns.Options.Show()
    eq(KeepbagOptions:GetScale(), 1, "the options open at their own size")
    RightDrag(KeepbagOptions, Look, 0, -100)
    eq(ns.settings.optionsScale, 1.25, "down: bigger, kept in a setting of its own")
    eq(KeepbagOptions:GetScale(), 1.25, "and the options window takes it")

    -- --------------------------------------------------------------------- the gold window
    ns.settings.goldWindow = true
    ns.GoldWindow.Apply()
    RightDrag(ns.GoldWindow.Frame(), Look, 120, 0)
    eq(ns.settings.goldScale, 1.3, "the gold window writes the setting its slider has")
    eq(ns.GoldWindow.Frame():GetScale(), 1.3, "and takes it")

    -- Kept over a reload
    ns = Stub.reload()
    ns.Window.Show()
    eq(KeepbagWindow:GetScale(), 0.6, "the bags' size is there again after a reload")
    ns.Options.Show()
    eq(KeepbagOptions:GetScale(), 1.25, "and the options window's")
end

return T
