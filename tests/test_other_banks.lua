-- 0.10.12: other characters' banks, the bags' buttons in two rows, and the Forever look's
-- bottom line.
--  * The bank's copy is the account's (KeepbagDB.banks["Name - Realm"]); a copy kept by 0.10.11
--    (KeepbagCharDB.bank) moves over at login. The list beside the bags' Bank button picks
--    whose bank the bank window shows: another character's is its copy, read-only, with no
--    pins. A visit to a banker shows one's own again.
--  * The bags' window has a second row of buttons: Bank, whose bank, Guild bank.
--  * In the Forever look the bottom line stands clear of the game window's bottom edge.
local T = {}

local function Link(id, name)
    return "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. name .. "]|h|r"
end

function T.before()
    Stub.item(7001, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(7002, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.item(7003, { name = "Hearthstone", quality = 1, class = 15 })
    Stub.item(7004, { name = "Silk Cloth", quality = 1, class = 7 })
    Stub.bags[0] = { size = 4 }
    Stub.put(0, 1, 7003)
    Stub.bags[6] = { size = 8 }
    Stub.put(6, 1, 7001, 20)
    Stub.bankTabs = 1
    Stub.bankMax = 6
    Stub.bankMoney = 500
    -- As 0.10.11 left it: this character's copy in its own saved data
    KeepbagCharDB = {
        bank = {
            seen = 1000, max = 6, bought = 1, money = 42,
            bags = { [6] = { size = 8, kind = "normal" } },
            items = { ["6:2"] = { link = Link(7002, "Sword of Testing"), id = 7002, count = 1 } },
        },
    }
    -- Another character's, already the account's
    KeepbagDB = {
        banks = {
            ["Altina - Testrealm"] = {
                seen = 2000, name = "Altina", realm = "Testrealm", max = 6, bought = 1, money = 777,
                bags = { [6] = { size = 8, kind = "normal" } },
                items = { ["6:3"] = { link = Link(7004, "Silk Cloth"), id = 7004, count = 12 } },
            },
            ["Zed - Otherrealm"] = {
                seen = 3000, name = "Zed", realm = "Otherrealm", max = 6, bought = 1,
                bags = { [6] = { size = 8, kind = "normal" } }, items = {},
            },
        },
    }
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Bags, Bank, Window = ns.Bags, ns.BankWindow, ns.Window
    local me = "Tester - Testrealm"

    -- The old copy is the account's now
    eq(Bags.Me(), me, "this character's key")
    check(ns.char.bank == nil, "the character's own copy has moved")
    check(ns.db.banks[me] and ns.db.banks[me].items["6:2"].id == 7002, "to the account's copies")
    eq(ns.db.banks[me].name, "Tester", "with the character's name")
    check(Bags.BankCopy() == ns.db.banks[me], "and it is the copy shown")

    -- Who can be shown: this character first, then the others by name
    local list = Bags.BankCharacters()
    eq(#list, 3, "three characters")
    check(list[1].key == me and list[1].me, "this character first")
    eq(list[2].name, "Altina", "then the others by name")
    eq(list[3].name, "Zed", "to the last")

    -- The bags' window: two rows of buttons
    Window.Show()
    Stub.advance(1)
    local bankButton, who, guildButton = Window.bankButton, Window.whoseBank, Window.guildButton
    check(bankButton and who and guildButton, "Bank, whose bank and Guild bank are there")
    local junkSort = Window.junkSortButton
    local point = bankButton.points[1]
    check(point[1] == "TOPLEFT" and point[3] == -62, "the Bank button starts the second row")
    check(who.points[1][2] == bankButton, "whose bank beside it")
    check(guildButton.points[1][2] == who, "then the guild bank")
    check(junkSort and junkSort.points[1][2] ~= bankButton, "(the first row is the bags' own buttons)")
    check(Bank.bankButton == nil and Bank.whoseBank == nil, "the bank window has neither")
    eq(who.label:GetText(), "Tester", "the list says whose bank is shown: one's own")
    local options = who:GetScript("OnClick") and (function()
        who:Click("LeftButton")
        return true
    end)()
    check(options, "(the list opens)")
    who:Click("LeftButton") -- (and closes)

    -- One's own copy, then another character's
    Bank.Show()
    Stub.advance(1)
    local _, money, status = Bank.FooterTexts()
    check(status and status:find("As last seen", 1, true), "one's own bank as last seen")
    eq(money, ns.Window.MoneyText(42), "with its money")
    eq(Bank.Cells()[2].slot.item and Bank.Cells()[2].slot.item.id, 7002, "the sword in it")
    Bank.Hide()

    who.onSelect("Altina - Testrealm")
    Stub.advance(1)
    check(Bank.IsShown(), "picking a character opens the bank window")
    eq(Bags.Viewing(), "Altina - Testrealm", "on that character's bank")
    _, money, status = Bank.FooterTexts()
    check(status and status:find("Altina's bank, as last seen", 1, true), "it says whose it is: " .. tostring(status))
    eq(money, ns.Window.MoneyText(777), "that character's bank money")
    local cells = Bank.Cells()
    check(cells[2].slot.item == nil, "not this character's sword")
    eq(cells[3].slot.item and cells[3].slot.item.id, 7004, "the other character's cloth")
    eq(cells[3].slot.item and cells[3].slot.item.count, 12, "as many as were seen")
    check(cells[3].slot.copy, "a copy, so read-only")
    eq(who.label:GetText(), "Altina", "the list follows")

    -- No pins and no sorting in somebody else's bank
    ns.Data.Pin("7004", 6, "bank")
    Stub.advance(1)
    eq(Bank.Cells()[3].slot.item and Bank.Cells()[3].slot.item.id, 7004, "this character's bank pins don't move another's items")
    ns.Data.Unpin("7004", "bank")
    Stub.chat = {}
    Bank.SetMode("pin")
    check(Bank.Mode() ~= "pin", "no pinning in another character's bank")
    Bank.Sort()
    check(Stub.calls.SortBank == nil, "and no sorting")
    eq(#Stub.chat, 2, "each says why")

    -- A character on another realm says so
    who.onSelect("Zed - Otherrealm")
    Stub.advance(1)
    eq(who.label:GetText(), "Zed - Otherrealm", "another realm is named")

    -- A visit to a banker: the bank itself, one's own, and the copy is the account's
    Stub.openBank()
    Stub.advance(2)
    check(Bags.Viewing() == nil, "at a banker it is one's own bank again")
    _, _, status = Bank.FooterTexts()
    eq(status, "At the bank", "the bank itself")
    eq(Bank.Cells()[1].slot.item and Bank.Cells()[1].slot.item.id, 7001, "its real items")
    check(ns.db.banks[me].items["6:1"] and ns.db.banks[me].items["6:1"].id == 7001, "the visit is copied for the account")
    check(ns.db.banks[me].items["6:2"] == nil, "in place of the old copy")
    eq(ns.db.banks["Altina - Testrealm"].items["6:3"].id, 7004, "the other character's copy untouched")
    -- Looking at another's bank while standing at a banker never spoils one's own copy
    Bags.ViewBank("Altina - Testrealm")
    Stub.advance(1)
    check(Bank.Cells()[3].slot.copy, "(another's bank shown at a banker)")
    Stub.put(6, 4, 7001, 3)
    Stub.fire("BAG_UPDATE", 6)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    check(ns.db.banks[me].items["6:4"] and ns.db.banks[me].items["6:4"].count == 3, "one's own copy still follows the bank")
    check(ns.db.banks[me].items["6:3"] == nil, "and takes nothing from the copy shown")
    Bags.ViewBank(nil)
    Stub.advance(1)
    Stub.closeBank()
    Stub.advance(1)

    -- Forgetting a character that is gone; never oneself
    check(Bags.ForgetBank(me) == false, "one's own copy can't be forgotten")
    Bags.ViewBank("Zed - Otherrealm")
    check(Bags.ForgetBank("Zed - Otherrealm"), "a character that is gone is forgotten")
    check(Bags.Viewing() == nil and ns.db.banks["Zed - Otherrealm"] == nil, "and no longer shown")
    eq(#Bags.BankCharacters(), 2, "two left")
    SlashCmdList.KEEPBAG("forgetbank Altina")
    eq(#Bags.BankCharacters(), 1, "/kb forgetbank takes one off by name")

    -- The second row makes the bags' window one row taller than the bank's header
    local bagsTop = Window.Frame():GetHeight()
    check(bagsTop and bagsTop > 0, "(the bags' window has a height)")

    -- Forever: the bottom line clear of the game window's bottom edge
    local footerY = Window.Footer().points[1][3]
    eq(footerY, 13, "Keepbag's own look: the bottom line where it was")
    ns.settings.theme = "forever"
    ns = Stub.reload()
    Stub.advance(2)
    Window = ns.Window
    Window.Show()
    Stub.advance(1)
    check(Window.Frame().nativeFrame, "(Forever: the game's window)")
    eq(ns.Look.ChromeBottom(Window.Frame()), 8, "the game's window has an edge at the bottom")
    eq(Window.Footer().points[1][3], 13 + 8, "the bottom line is above it")
    ns.settings.theme = "keepnet"
end

return T
