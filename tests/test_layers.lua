-- 0.10.21: every Keepbag window is one piece among other windows. The owner, with the bags
-- dragged over another addon's panel: "the layer the window and slots and buttons are drawn
-- aren't all the same, it clashes with other windows ... both bags and bank". Each window is
-- "toplevel" as the game's own bags are, and is lifted whole when it is opened.
local T = {}

function T.before()
    Stub.item(1001, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.bags[0] = { size = 8 }
    Stub.put(0, 2, 1001)
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.advance(0)

    -- The bags
    local Window = ns.Window
    Window.Show()
    Stub.advance(0)
    local bags = Window.Frame()
    check(bags:IsToplevel(), "the bag window is lifted as one by a click")
    -- 0.10.22: in the layer of the game's own bags and panels, so a click decides who is in front
    eq(bags:GetFrameStrata(), "MEDIUM", "the bags are in the game's own layer for windows")
    eq(bags.raised, 1, "and is brought to the front, whole, when opened")
    Window.Show()
    eq(bags.raised, 1, "showing it again while open lifts nothing")
    Window.Hide()
    Window.Show()
    eq(bags.raised, 2, "opened again: in front again")

    -- Its slots and buttons hang from the window: none has a strata of its own to leave it by
    local button = Window.ButtonOf("0:2")
    check(button ~= nil, "a slot's button")
    local parent, steps = button, 0
    while parent and parent ~= bags and steps < 10 do
        parent, steps = parent:GetParent(), steps + 1
    end
    check(parent == bags, "a slot's button is inside the window")

    -- Opened in combat: the levels of a window holding the game's item buttons are left alone
    Window.Hide()
    Stub.lockdown = true
    Window.Show()
    eq(bags.raised, 2, "not lifted from code in combat")
    check(Window.IsShown(), "but it opens")
    Window.Hide()
    Stub.lockdown = false

    -- The bank and the guild bank are made the same way
    ns.BankWindow.Show()
    Stub.advance(0)
    local bank = ns.BankWindow.Frame()
    check(bank:IsToplevel(), "the bank window too")
    eq(bank:GetFrameStrata(), "MEDIUM", "the bank in the same layer")
    eq(bank.raised, 1, "in front when opened")
    ns.BankWindow.Hide()
    ns.GuildWindow.Show()
    Stub.advance(0)
    local guild = ns.GuildWindow.Frame()
    check(guild:IsToplevel(), "and the guild bank window")
    eq(guild:GetFrameStrata(), "MEDIUM", "the guild bank in the same layer")
    eq(guild.raised, 1, "in front when opened")
    ns.GuildWindow.Hide()

    -- The options and the gold window
    ns.Options.Show()
    local options = _G.KeepbagOptions
    check(options and options:IsToplevel(), "the options window")
    eq(options and options:GetFrameStrata(), "MEDIUM", "the options in the same layer")
    eq(options and options.raised, 1, "in front when opened")
    ns.Options.Toggle()
    ns.settings.goldWindow = true
    ns.GoldWindow.Apply()
    local gold = ns.GoldWindow.Frame() or ns.GoldWindow.Mini()
    check(gold and gold:IsToplevel(), "the gold window")
    eq(gold and gold:GetFrameStrata(), "MEDIUM", "the gold window in the same layer")
end

return T
