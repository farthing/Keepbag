-- The bank window (0.9.0; Forever's modern bank since 0.9.2). At a banker Keepbag's bank window
-- shows in place of the game's (whose frame stays "shown" out of sight, so the visit goes on);
-- closing it ends the visit. Bank tabs are containers 6 on (tab 1 the bank's own slots, then
-- the bank bag slots, whose bags sit in container -2). A right click moves items between the
-- bags and the bank (Keepbag says which bank, Bagnon's way). Each visit is copied, and the
-- window shows the copy anywhere else, read-only.
local T = {}

function T.before()
    Stub.item(6001, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(6002, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.item(6003, { name = "Hearthstone", quality = 1, class = 15 })
    Stub.item(6004, { name = "Big Bank Bag", quality = 1, class = 1 })
    Stub.bags[0] = { size = 4 }
    Stub.put(0, 1, 6003)
    Stub.put(0, 2, 6001, 3)
    Stub.bags[-1] = { size = 4 }      -- the keyring (Forever: -1), never the bank
    Stub.bags[6] = { size = 8 }       -- tab 1: the bank's own slots
    Stub.put(6, 1, 6001, 20)
    Stub.put(6, 3, 6002)
    Stub.bags[7] = { size = 4 }       -- tab 2: a bank bag slot, with a bag in it
    Stub.put(7, 2, 6001, 5)
    Stub.bags[-2] = { size = 6 }      -- the bank's bags themselves, slot n for tab n
    Stub.put(-2, 2, 6004)
    Stub.bankTabs = 2
    Stub.bankMax = 6
    Stub.bankMoney = 123456
    StaticPopupDialogs.CONFIRM_BUY_BANK_TAB = {
        -- (C_Bank.PurchaseBankTab is protected: refused when an addon put the question)
        OnAccept = function(_, data)
            if Stub.popupByGame then
                Stub.calls.BuyTab = data and data.bankType
            else
                Stub.calls.BuyRefused = (Stub.calls.BuyRefused or 0) + 1
            end
        end,
    }
end

local function Keys(cells)
    local out = {}
    for _, cell in ipairs(cells) do
        out[#out + 1] = cell and cell.slot and cell.slot.key or "x"
    end
    return table.concat(out, " ")
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Bank, Bags = ns.BankWindow, ns.Window
    check(Bank ~= nil and Bank ~= Bags, "a bank window of its own")
    check(not Bank.IsShown(), "closed at login")
    check(ns.Bags.BankCopy() == nil, "no copy before the first visit")
    eq(ns.settings.bankTakeOver, true, "Keepbag's bank at a banker, by default")
    check(not ns.Bags.IsBank(-1), "the keyring is not the bank")

    -- The bags follow moved items (0.9.0 lost its bag events to an event Forever doesn't have)
    Bags.Show()
    Stub.advance(1)
    Stub.bags[0][3], Stub.bags[0][1] = Stub.bags[0][1], nil
    Stub.fire("BAG_UPDATE", 0)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    local cells = Bags.Cells()
    eq(cells[3] and cells[3].slot.item and cells[3].slot.item.id, 6003, "a moved item shows in its new slot at once")
    check(cells[1] and cells[1].slot.item == nil, "and its old slot empty")
    Stub.bags[0][1], Stub.bags[0][3] = Stub.bags[0][3], nil
    Stub.fire("BAG_UPDATE_DELAYED")
    Bags.Hide()

    -- At a banker: Keepbag's bank shows, the game's is out of sight but still "shown"
    Stub.openBank()
    Stub.advance(1)
    check(Bank.IsShown(), "the bank window opens at a banker")
    check(Bags.IsShown(), "and the bags with it, as the game's bank does")
    check(BankFrame:IsShown() and BankFrame:GetParent() ~= UIParent, "the game's bank frame shown, out of sight")
    check(BankFrame:GetScript("OnHide") == nil, "its OnHide (which ends the visit) taken off")
    check(ns.Bags.AtBank(), "at the bank")
    eq(Keys(Bank.Cells()), "6:1 6:2 6:3 6:4 6:5 6:6 6:7 6:8 7:1 7:2 7:3 7:4",
        "the bank's own slots, then the bank bags, in tab order")
    local button = Bank.ButtonOf("6:1")
    check(button ~= nil and not button.copy, "the bank's slots are the game's item buttons")
    check(Bags.Cells()[1].slot.key == "0:1", "the bags' window keeps the bags")
    local free, money, status = Bank.FooterTexts()
    eq(free, "9/12 free", "the bank's free count")
    eq(status, "At the bank", "it says it is the bank itself")
    eq(money, ns.Window.MoneyText(123456), "the money kept in the bank")
    check(ns.Bags.BankCopy() and ns.Bags.BankCopy().items["6:3"].id == 6002, "the visit is copied")
    eq(ns.Bags.BankCopy().money, 123456, "with the money")

    -- Right click: into the bank, and back out
    Bags.ButtonOf("0:2"):Click("RightButton")
    Stub.advance(1)
    check(Stub.bags[0][2] == nil and Stub.bags[6][2] and Stub.bags[6][2].id == 6001, "a right click puts it in the bank")
    eq(Bank.Cells()[2].slot.item and Bank.Cells()[2].slot.item.count, 3, "and the bank window shows it")
    Bank.ButtonOf("6:2"):Click("RightButton")
    Stub.advance(1)
    check(Stub.bags[6][2] == nil and Stub.bags[0][2] and Stub.bags[0][2].id == 6001, "a right click in the bank takes it out")
    -- Where the game's own click names a bank, it moves the item: Keepbag never sends it twice
    local before = Stub.calls.BankMoves
    function BankFrame:GetActiveBankType() return 0 end
    Bags.ButtonOf("0:2"):Click("RightButton")
    BankFrame.GetActiveBankType = nil
    eq(Stub.calls.BankMoves, before, "the game's click left to do it")

    -- The bank's bag bar: its own slots, the bank bags, the slots for sale
    local own = Bank.BagButton(6)
    check(own ~= nil and own.bankTab == nil, "the bank's own slots on its bag bar")
    local bag = Bank.BagButton(7)
    check(bag and not bag.forSale and bag.bankTab == 2, "a bought bank bag slot")
    eq(bag and bag.icon.texture, 100 + 6004, "showing the bag in it")
    check(Bank.BagButton(-1) == nil, "no keyring on the bank's bar")
    local sale = Bank.BagButton(8)
    check(sale and sale.forSale, "the third bank tab is for sale")
    -- The purchase is protected (0.12.2): the click goes to the game's own button, lying over
    -- the slot, and never to Keepbag's code (which the game refused: "tried to call the
    -- protected function 'PurchaseBankTab()'")
    local buy = sale.buy
    check(buy and buy:IsShown() and buy:GetParent() == sale, "the game's purchase button lies over the slot for sale")
    eq(buy and buy:GetAttribute("overrideBankType"), 0, "told which bank: the character's")
    check(not own.buy and not bag.buy, "none over a slot already bought")
    buy:Click("LeftButton")
    eq(Stub.popup, "CONFIRM_BUY_BANK_TAB", "a click asks the game's question to buy it")
    check(Stub.popupByGame, "asked by the game's code, not Keepbag's")
    eq(Stub.calls.BuyTab, 0, "for the character's bank")
    eq(Stub.calls.BuyRefused, nil, "nothing refused")
    local said = {}
    function GameTooltip:AddLine(text) said[#said + 1] = tostring(text) end
    buy:GetScript("OnEnter")(buy)
    GameTooltip.AddLine = nil
    check(table.concat(said, " "):find("not bought yet", 1, true) ~= nil, "the slot's own tooltip under the mouse")
    -- Keepbag's own click, left for a client without the game's button, is what the game refuses
    sale:Click("LeftButton")
    eq(Stub.calls.BuyRefused, 1, "(the question put by Keepbag is refused, as in the game)")
    Stub.cursorItem = 6004
    bag:Click("LeftButton")
    Stub.cursorItem = nil
    check(Stub.calls.Pickup and Stub.calls.Pickup[1] == "-2:2", "a bag dropped on a bank bag slot goes into it")

    -- Sorting is the game's bank sort
    Bank.Sort()
    eq(Stub.calls.SortBank, 1, "Clean Up Bank")
    eq(Stub.sortedBankType, 0, "the character's bank")

    -- Pins of its own
    ns.Data.Pin("6001", 5, "bank")
    eq(ns.Data.Pins("bank")["6001"], 5, "a bank pin")
    check(ns.Data.Pins()["6001"] == nil, "not one of the bags' pins")
    Stub.advance(1)
    eq(Bank.Cells()[5].slot.key, "6:1", "the pinned cloth in its cell")

    -- Closing the window ends the visit; the bags the bank opened close too
    Bank.Hide()
    Stub.advance(1)
    eq(Stub.calls.CloseBankFrame, 1, "the visit ended the game's way")
    check(not ns.Bags.AtBank(), "away from the bank")
    check(not Bags.IsShown(), "the bags the bank opened are closed")
    check(Stub.calls.BankOnHide == nil, "the game's OnHide never ran")

    -- Anywhere else: the copy, read-only
    Stub.bags[6][1] = nil -- (the game can't say what's there away from the bank)
    SlashCmdList.KEEPBAG("bank")
    Stub.advance(1)
    check(Bank.IsShown(), "/kb bank opens the copy")
    local copy = Bank.Cells()
    check(copy[5] and copy[5].slot.copy, "the cells are the copy's")
    eq(copy[5] and copy[5].slot.key, "copy:6:1", "kept apart from the live slots")
    eq(copy[5] and copy[5].slot.item and copy[5].slot.item.count, 20, "the cloth as last seen, pinned still")
    local shown = Bank.ButtonOf("copy:6:1")
    check(shown and shown.copy and shown:IsShown(), "drawn by a plain cell")
    -- 0.15.1: Shift + click links it in chat (the game's own function decides by the keys held)
    local linked
    local Handle = HandleModifiedItemClick
    HandleModifiedItemClick = function(link) linked = link return true end
    shown:Click("LeftButton")
    check(type(linked) == "string" and linked == shown.slot.item.link, "a click hands the item's link to the game: " .. tostring(linked))
    HandleModifiedItemClick = Handle
    check(not Bank.ButtonOf("6:1"):IsShown(), "the live button put away")
    local _, kept, seen = Bank.FooterTexts()
    check(tostring(seen):find("^As last seen") ~= nil, "it says when it was seen: " .. tostring(seen))
    eq(kept, ns.Window.MoneyText(123456), "the money as last seen")
    eq(Bank.BagButton(7) and Bank.BagButton(7).icon.texture, 100 + 6004, "the bank bag as last seen")
    check(Bank.BagButton(8) and Bank.BagButton(8).forSale, "the slot for sale as last seen")
    check(Bank.BagButton(8).buy and not Bank.BagButton(8).buy:IsShown(), "nothing to buy with away from the bank")
    Bank.Sort()
    eq(Stub.calls.SortBank, 1, "no sorting away from the bank")
    Bank.Hide()
    eq(Stub.calls.CloseBankFrame, 1, "closing the copy ends no visit")

    -- Bags already open stay open when the bank opens, and after the visit (the owner: "if i open
    -- the bank while having bags open, the bags window gets closed": the game's OpenBackpack
    -- toggles the backpack on the way, and that toggle used to outrank the open)
    Bags.Show()
    Stub.advance(1)
    Stub.openBank()
    Stub.advance(1)
    check(Bags.IsShown(), "bags that were open stay open when the bank opens")
    check(Bank.IsShown(), "and the bank opens beside them")
    Stub.closeBank()
    Stub.advance(1)
    check(Bags.IsShown(), "and stay open after the visit")
    Bags.Hide()
    Stub.advance(1)

    -- Alt + right-click (0.10.1): every stack of the item, one after another
    Stub.item(5501, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.bags[1] = Stub.bags[1] or { size = 4 } -- (a bag with room)
    local linen = {}
    for bag = 0, 5 do
        for slot = 1, Stub.bags[bag] and Stub.bags[bag].size or 0 do
            if not Stub.bags[bag][slot] and #linen < 3 then
                Stub.put(bag, slot, 5501, 20)
                linen[#linen + 1] = { bag, slot }
            end
        end
    end
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.openBank()
    Stub.advance(1)
    local function Count(id, from, to)
        local n = 0
        for bag = from, to do
            for slot = 1, Stub.bags[bag] and Stub.bags[bag].size or 0 do
                local c = Stub.bags[bag][slot]
                if c and c.id == id then n = n + 1 end
            end
        end
        return n
    end
    check(Count(5501, 0, 5) == 3, "three stacks of linen in the bags: " .. Count(5501, 0, 5) .. " " .. #linen)
    local moves = Stub.calls.BankMoves or 0
    Stub.alt = true
    Bags.ButtonOf(linen[2][1] .. ":" .. linen[2][2]):Click("RightButton")
    Stub.alt = false
    check(ns.Bags.Moving(), "a move under way")
    check((Stub.calls.BankMoves or 0) == moves + 1, "one stack at a time")
    Stub.advance(1)
    check(Count(5501, 0, 5) == 0 and Count(5501, 6, 20) == 3, "Alt + right-click: all three stacks into the bank")
    check(not ns.Bags.Moving(), "and done")
    local first
    for bag = 6, 20 do
        for slot = 1, Stub.bags[bag] and Stub.bags[bag].size or 0 do
            local c = Stub.bags[bag][slot]
            if not first and c and c.id == 5501 then first = bag .. ":" .. slot end
        end
    end
    Stub.advance(1)
    Stub.alt = true
    Bank.ButtonOf(first):Click("RightButton")
    Stub.alt = false
    Stub.advance(2)
    check(Count(5501, 6, 20) == 0 and Count(5501, 0, 5) == 3, "and from the bank all back into the bags")
    -- No room: the rest stays where it was, and Keepbag says so
    local savedMax = Stub.bankMax
    local filler = {}
    for bag = 6, 5 + Stub.bankMax do
        for slot = 1, Stub.bags[bag] and Stub.bags[bag].size or 0 do
            if not Stub.bags[bag][slot] then Stub.put(bag, slot, 9999) filler[#filler + 1] = { bag, slot } end
        end
    end
    -- (one free bank slot left)
    Stub.bags[filler[1][1]][filler[1][2]] = nil
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    local said = #Stub.chat
    local key
    for bag = 0, 5 do
        for slot = 1, Stub.bags[bag] and Stub.bags[bag].size or 0 do
            local c = Stub.bags[bag][slot]
            if not key and c and c.id == 5501 then key = bag .. ":" .. slot end
        end
    end
    Stub.alt = true
    Bags.ButtonOf(key):Click("RightButton")
    Stub.alt = false
    Stub.advance(2)
    check(Count(5501, 6, 20) == 1 and Count(5501, 0, 5) == 2, "a full bank takes one stack, the rest stays")
    check(not ns.Bags.Moving(), "and the move stops")
    check(#Stub.chat > said and tostring(Stub.chat[#Stub.chat]):find("The bank is full: 2 stacks left") ~= nil,
        "and says so: " .. tostring(Stub.chat[#Stub.chat]))
    for _, place in ipairs(filler) do Stub.bags[place[1]][place[2]] = nil end
    Stub.bankMax = savedMax
    Stub.closeBank()
    Stub.advance(1)
    -- Away from the bank Alt + right-click moves nothing
    Bags.Show()
    Stub.advance(1)
    Stub.alt = true
    Bags.ButtonOf(key):Click("RightButton")
    Stub.alt = false
    check(not ns.Bags.Moving(), "away from a bank Alt + right-click moves nothing")
    Bags.Hide()
    Stub.advance(1)

    -- Switched off: the game's own bank at the next visit, and its own clicks
    ns.settings.bankTakeOver = false
    Stub.openBank()
    Stub.advance(1)
    check(not Bank.IsShown(), "Keepbag's bank stays closed")
    check(BankFrame:GetParent() == UIParent and BankFrame:GetScript("OnHide") ~= nil, "the game's bank as it was")
    local moves = Stub.calls.BankMoves
    Bags.Show()
    Stub.advance(1)
    Bags.ButtonOf("0:1"):Click("RightButton")
    eq(Stub.calls.BankMoves, moves, "Keepbag leaves the right click to the game's bank")
    Stub.closeBank()
end

return T
