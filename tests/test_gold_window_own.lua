-- 0.13.1: whether the gold window shows is each character's own (KeepbagCharDB.goldWindow).
-- Until 0.13.0 it was one setting for the account (KeepbagDB.settings.goldWindow), so the
-- character that logged off last decided for all of them: closed on one, left open on another,
-- open again on the first (the owner: "the gold tracking window is open everytime when i log
-- in. even though i close it everytime before logging off").
--  * A character that ran Keepbag before takes over what the account had, once.
--  * A character new to Keepbag starts without the window.
--  * After that nothing one character does changes another's.
local T = {}

function T.before()
    -- Another character left the window open; this one has run Keepbag before
    KeepbagDB = { settings = { goldWindow = true } }
    KeepbagCharDB = { pins = {} }
end

-- The options window's tick box, by its label
local function Tick(label)
    for _, frame in ipairs(Stub.frames) do
        if frame.label and frame.label.GetText and frame.label:GetText() == label and frame.SetChecked then
            return frame
        end
    end
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)

    -- ------------------------------------------------- a known character: as the account had it
    eq(ns.char.goldWindow, true, "a character from before starts with what the account had")
    check(ns.GoldWindow.Frame() and ns.GoldWindow.Frame():IsShown(), "so its window shows, as before the update")

    -- Closed here: this character's own, the account's old setting is left alone
    SlashCmdList.KEEPBAG("gold")
    eq(ns.char.goldWindow, false, "/kb gold closes it for this character")
    eq(KeepbagCharDB.goldWindow, false, "which is saved with the character")
    eq(KeepbagDB.settings.goldWindow, true, "and writes nothing into the account's settings")
    check(not ns.GoldWindow.Frame():IsShown(), "the window is gone")

    -- Logged in again: still closed, whatever the account's old setting says
    ns = Stub.reload()
    eq(ns.char.goldWindow, false, "closed before logging off: closed at the next login")
    check(ns.GoldWindow.Frame() == nil or not ns.GoldWindow.Frame():IsShown(), "no window after the login")

    -- ------------------------------------------------- another character opens its own
    local first = KeepbagCharDB
    KeepbagCharDB = { pins = {}, goldWindow = true } -- (one that keeps it open)
    ns = Stub.reload()
    check(ns.GoldWindow.Frame() and ns.GoldWindow.Frame():IsShown(), "another character's window shows")
    local second = KeepbagCharDB

    -- ... and the first one, logged in after it, still has none (this was the fault)
    KeepbagCharDB = first
    ns = Stub.reload()
    eq(ns.char.goldWindow, false, "the first character is not opened by the other")
    check(ns.GoldWindow.Frame() == nil or not ns.GoldWindow.Frame():IsShown(), "no window on the first character")
    eq(second.goldWindow, true, "and the other keeps its own")

    -- ------------------------------------------------- a character new to Keepbag
    KeepbagCharDB = nil
    ns = Stub.reload()
    eq(ns.char.goldWindow, false, "a new character starts without the window, whatever the account had")
    check(ns.GoldWindow.Frame() == nil or not ns.GoldWindow.Frame():IsShown(), "no window on a new character")

    -- ------------------------------------------------- the tick box in the options
    ns.Options.Show()
    local tick = Tick("Show the gold-per-hour window")
    check(tick ~= nil, "(the tick box is there)")
    check(not tick:GetChecked(), "the tick box shows this character's: off")
    tick:SetChecked(true)
    tick.scripts.OnClick(tick)
    eq(ns.char.goldWindow, true, "ticking it turns the window on for this character")
    check(ns.GoldWindow.Frame():IsShown(), "and the window shows")
    eq(first.goldWindow, false, "the first character's is untouched")
    -- The x on the window takes the tick off again
    local frame = ns.GoldWindow.Frame()
    local closed
    for _, child in ipairs(frame.children or {}) do
        local label = child.label and child.label.GetText and child.label:GetText() or (child.GetText and child:GetText())
        if label == "x" and child.scripts and child.scripts.OnClick then
            child.scripts.OnClick(child, "LeftButton")
            closed = true
            break
        end
    end
    check(closed, "(the window has an x)")
    eq(ns.char.goldWindow, false, "the x closes it for this character")
    check(not tick:GetChecked(), "and the tick box follows")
    ns.Options.Hide()
end

return T
