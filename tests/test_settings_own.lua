-- 0.13.2: every setting is each character's own (KeepbagDB.characters["Name - Realm"]), the
-- owner: "each and every setting should be character specific". Until 0.13.0 the settings were
-- one table for the account (KeepbagDB.settings), so the character that logged off last
-- decided for all of them: a gold window closed on one and left open on another was open
-- again on the first.
--  * A character from before the update starts with what the account had: nothing changes
--    until a setting is changed, and then only for that character.
--  * A character new to Keepbag starts like the character played last, without the gold window.
--  * The marks (protected, junk) stay the account's.
local T = {}

function T.before()
    -- The account as 0.13.0 left it: a look, wider bags, the gold window left open by another
    -- character; this character has run Keepbag before
    KeepbagDB = { settings = { goldWindow = true, columns = 14, schemes = { keepnet = "slate" } } }
    KeepbagCharDB = { pins = {} }
    Stub.playerName = "Goldie"
end

-- The options window's tick box, by its label
local function Tick(label)
    for _, frame in ipairs(Stub.frames) do
        if frame.label and frame.label.GetText and frame.label:GetText() == label and frame.SetChecked then
            return frame
        end
    end
end

-- Logs in as another character: the account's data stays, the character's own is given
local function Login(name, charDB)
    Stub.fire("PLAYER_LOGOUT") -- (the one played until now leaves)
    Stub.playerName = name
    KeepbagCharDB = charDB
    -- (Stub.reload sends the logout once more, still as the old character's addon: harmless,
    -- it writes the same copy again)
    return Stub.reload()
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)

    -- ------------------------------------------------- a character from before: as the account had it
    local goldie = KeepbagDB.characters and KeepbagDB.characters["Goldie - Testrealm"]
    check(type(goldie) == "table" and ns.settings == goldie, "the settings in use are this character's, under its name")
    check(ns.settings ~= KeepbagDB.settings, "not the account's table")
    eq(ns.settings.columns, 14, "it starts with what the account had")
    eq(ns.settings.goldWindow, true, "the gold window too")
    check(ns.GoldWindow.Frame() and ns.GoldWindow.Frame():IsShown(), "so its window shows, as before the update")
    check(ns.settings.schemes ~= KeepbagDB.settings.schemes and ns.settings.schemes.keepnet == "slate",
        "a setting that is a table is copied, not shared")
    eq(ns.settings.rows, 12, "and what was never saved has its default")

    -- Changed here
    SlashCmdList.KEEPBAG("gold")
    eq(ns.settings.goldWindow, false, "/kb gold closes the window for this character")
    check(not ns.GoldWindow.Frame():IsShown(), "the window is gone")
    ns.settings.columns = 8
    ns.settings.schemes.keepnet = "moss"
    ns.Data.SetProtected("item:1", true)

    -- ------------------------------------------------- another character from before: untouched by it
    ns = Login("Mainy", { pins = {} })
    -- (it has no settings of its own yet, so it starts from the character played last; that is
    -- what the account's one table would have given it)
    local mainy = KeepbagDB.characters["Mainy - Testrealm"]
    check(ns.settings == mainy and mainy ~= goldie, "a second character has a table of its own")
    ns.settings.columns = 20
    ns.settings.goldWindow = true
    ns.settings.theme = "win95"
    ns.Fire("SETTINGS")
    check(ns.GoldWindow.Frame() and ns.GoldWindow.Frame():IsShown(), "it opens its gold window")
    check(ns.Data.IsProtected("item:1"), "a mark is still the account's: protected on one, protected on all")

    -- ------------------------------------------------- back on the first: its own, not the last one's
    ns = Login("Goldie", { pins = {} })
    check(ns.settings == KeepbagDB.characters["Goldie - Testrealm"], "the first character gets its own back")
    eq(ns.settings.goldWindow, false, "closed before logging off: closed at the next login (this was the fault)")
    check(ns.GoldWindow.Frame() == nil or not ns.GoldWindow.Frame():IsShown(), "no gold window")
    eq(ns.settings.columns, 8, "its cells across are its own")
    eq(ns.settings.theme, "keepnet", "its look is its own")
    eq(ns.settings.schemes.keepnet, "moss", "its colours are its own")
    eq(KeepbagDB.characters["Mainy - Testrealm"].columns, 20, "and the other keeps its own")

    -- The tick box in the options shows and changes this character's
    ns.Options.Show()
    local tick = Tick("Show the gold-per-hour window")
    check(tick ~= nil and not tick:GetChecked(), "the tick box shows this character's: off")
    tick:SetChecked(true)
    tick.scripts.OnClick(tick)
    eq(ns.settings.goldWindow, true, "ticking it turns the window on here")
    eq(KeepbagDB.characters["Mainy - Testrealm"].goldWindow, true, "(the other had it on already)")
    tick:SetChecked(false)
    tick.scripts.OnClick(tick)
    eq(ns.settings.goldWindow, false, "and off again")
    eq(KeepbagDB.characters["Mainy - Testrealm"].goldWindow, true, "which leaves the other's alone")
    ns.Options.Hide()

    -- ------------------------------------------------- a character new to Keepbag
    ns = Login("Mainy", { pins = {} })
    ns = Login("Newbie", nil)
    eq(ns.settings.columns, 20, "a new character starts like the one played last")
    eq(ns.settings.theme, "win95", "with its look")
    eq(ns.settings.goldWindow, false, "but without the gold window")
    check(ns.GoldWindow.Frame() == nil or not ns.GoldWindow.Frame():IsShown(), "no gold window on a new character")
    ns.settings.columns = 6
    eq(KeepbagDB.characters["Mainy - Testrealm"].columns, 20, "and what it changes is its own")

    -- ------------------------------------------------- 0.13.1's own gold window setting is taken over
    ns = Login("Oldie", { pins = {}, goldWindow = true })
    eq(ns.settings.goldWindow, true, "what 0.13.1 kept for the character moves into its settings")
    eq(KeepbagCharDB.goldWindow, nil, "and leaves the character's file")
end

return T
