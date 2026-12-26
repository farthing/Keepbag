-- 0.15.0: the welcome window. By itself once for somebody new to Keepbag, until it is closed;
-- never for an account that had Keepbag before; /kb welcome any time. (GitHub issue 1: the
-- game's bag buttons being hidden was taken for a fault.)
local T = {}

function T.run(ns)
    local check = Stub.check
    -- New: nothing saved
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    check(not ns.Welcome.IsShown(), "not in the first moment")
    Stub.advance(5)
    check(ns.Welcome.IsShown(), "it comes up by itself for somebody new")
    local window = ns.Welcome.Frame()
    local said = {}
    for _, row in ipairs(window.rows) do
        said[#said + 1] = row.text:GetText()
        if row.beside and row.beside.GetText then said[#said + 1] = row.beside:GetText() or "" end
    end
    said = table.concat(said, "\n")
    check(said:find("Press B to open it", 1, true), "it names the bag key: " .. said:sub(1, 80))
    check(said:find("/kb options", 1, true) and said:find("/kb bank", 1, true), "and the commands")
    check(window:GetHeight() > 200, "as tall as what is in it: " .. tostring(window:GetHeight()))

    -- Its button brings the game's bag buttons back, and hides them again
    check(BagsBar:GetParent() ~= UIParent, "the game's bag buttons are hidden")
    check(window.barButton:GetText():find("^Show"), "the button offers them")
    window.barButton:Click("LeftButton")
    check(BagsBar:GetParent() == UIParent and ns.settings.hideGameBagBar == false, "one click and they are back")
    check(window.barButton:GetText():find("^Hide"), "and it offers the other way")
    window.barButton:Click("LeftButton")
    check(BagsBar:GetParent() ~= UIParent, "hidden again")

    -- Not closed: there again at the next login. Closed: never by itself again.
    ns = Stub.reload()
    Stub.advance(5)
    check(ns.Welcome.IsShown(), "not closed yet: again after the next login")
    ns.Welcome.Frame().done:Click("LeftButton")
    check(not ns.Welcome.IsShown() and KeepbagDB.welcome == "seen", "Got it closes it")
    ns = Stub.reload()
    Stub.advance(5)
    check(not ns.Welcome.IsShown(), "and that was it")
    SlashCmdList.KEEPBAG("welcome")
    check(ns.Welcome.IsShown(), "/kb welcome shows it any time")
    ns.Welcome.Hide()

    -- Somebody who had Keepbag before 0.15.0
    KeepbagDB.welcome = nil
    ns = Stub.reload()
    Stub.advance(5)
    check(not ns.Welcome.IsShown(), "nobody who had Keepbag before sees it by itself")
end

return T
