-- 0.13.0: the bank of the Classic clients (Classic Era here): the bank's own slots are
-- container -1, each bank bag slot a container after the bags worn (5 on), slots are bought
-- with the game's own question, and the game has no clean up. Written against those clients'
-- interface source; the stand-in is built from the same reading.
local T = {}

local CLOTH, ORE, KEY = 5001, 5002, 5003

function T.before()
    Stub.classic("era")
    Stub.item(CLOTH, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(ORE, { name = "Copper Ore", quality = 1, class = 7 })
    Stub.item(KEY, { name = "Old Key", quality = 1, class = 13 })
    Stub.bags[0] = { size = 16 }
    Stub.bags[1] = { size = 8 }
    Stub.put(0, 1, CLOTH, 5)
    Stub.put(-1, 3, ORE, 7)
    Stub.bags[5] = { size = 6 }   -- the first bank bag slot holds a bag
    Stub.bankBagItems[81] = 4500
    Stub.put(5, 2, CLOTH, 2)
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local Bags, Bank = ns.Bags, ns.BankWindow
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)

    -- ------------------------------------------------------------------------- the model
    check(Bags.OLD_BANK, "the slot bank is told from Forever's")
    eq(Bags.BANK, -1, "the bank's own slots are container -1")
    eq(table.concat(Bags.List("bank"), " "), "-1 5 6 7 8 9 10", "its own slots, then six bank bag slots")
    eq(table.concat(Bags.List("bags"), " "), "0 1 2 3 4", "the bags worn: no reagent bag, no keyring without a key")
    eq(Bags.BankTab(-1), 1, "the bank's own slots are 'tab' 1")
    eq(Bags.BankTab(5), 2, "the first bank bag slot is 'tab' 2")
    eq(Bags.BankBag(3), 6, "and back")
    check(Bags.IsBank(-1) and Bags.IsBank(5) and Bags.IsBank(10), "the bank's containers are known as the bank's")
    check(not Bags.IsBank(0) and not Bags.IsBank(4) and not Bags.IsBank(11) and not Bags.IsBank(-2),
        "the bags worn, the keyring and what lies past the last slot are not")
    eq(Bags.BankMoney(), nil, "this bank takes no money")

    -- The keyring shows once a key is held
    Stub.keyring = true
    eq(table.concat(Bags.List("bags"), " "), "0 1 2 3 4 -2", "a key held: the keyring, container -2")
    Stub.keyring = nil

    -- --------------------------------------------------------------------------- at a banker
    Stub.openBank()
    Stub.advance(1)
    check(Bags.AtBank(), "at the bank")
    check(KeepbagBankWindow and KeepbagBankWindow:IsShown(), "Keepbag's bank window shows")
    eq(Bags.BankBought(), 3, "two bag slots bought: 'tabs' 1 to 3")
    local seen = {}
    for _, slot in ipairs(Bags.Read("bank")) do seen[slot.key] = slot end
    check(seen["-1:3"] and seen["-1:3"].item and seen["-1:3"].item.id == ORE, "the ore in the bank's own slots is read")
    check(seen["5:2"] and seen["5:2"].item and seen["5:2"].item.id == CLOTH, "and the cloth in the bank bag")
    check(seen["-1:24"] ~= nil and seen["-1:25"] == nil, "24 slots of its own")
    local icon, link = Bags.BankBagItem(5)
    check(icon == 777 and link and link:find("Bank Bag", 1, true), "the bag in the first slot, by its inventory slot")
    eq(Bags.BankBagItem(6), nil, "the second slot is bought and empty")

    -- The copy for elsewhere
    local copy = Bags.BankCopy()
    check(copy and copy.bags[-1] and copy.bags[-1].size == 24, "the visit is copied: the bank's own slots")
    check(copy.items["-1:3"] and copy.items["-1:3"].id == ORE, "with what was in them")
    eq(copy.bought, 3, "and how much was bought")

    -- The item button of a slot of the bank's own: its tooltip as the game's bank asks for it
    local button = Bank.ButtonOf("-1:3")
    check(button ~= nil, "the bank's own slot has the game's item button")
    eq(button:GetParent():GetID(), -1, "under a holder numbered as the container")
    button:GetScript("OnEnter")(button)
    eq(Stub.tooltipAsked, "inventory 43", "its tooltip is read by the inventory slot, as the game's bank does")
    local bagged = Bank.ButtonOf("5:2")
    bagged:GetScript("OnEnter")(bagged)
    eq(Stub.tooltipAsked, "bag 5:2", "a bank bag's slot by bag and slot")

    -- A cooldown, on a button that has no method for it
    Stub.cooldowns = { ["-1:3"] = { 100, 30 } }
    Stub.fire("BAG_UPDATE_COOLDOWN")
    local cooldown
    for _, child in ipairs({ button:GetChildren() }) do
        if child:GetObjectType() == "Cooldown" then cooldown = child end
    end
    check(cooldown and cooldown.set and cooldown.set[2] == 30, "the item's cooldown is set on the button's own cooldown")

    -- Right click: the game's own click moves the item, once
    Stub.calls.BankMoves = 0
    local bagButton = ns.Window.ButtonOf("0:1")
    local pre = bagButton:GetScript("PreClick")
    if pre then pre(bagButton, "RightButton") end
    bagButton:GetScript("OnClick")(bagButton, "RightButton")
    Stub.advance(1)
    eq(Stub.calls.BankMoves, 1, "a right click on a bag item moves it once, by the game's own click")
    eq(Stub.calls.BadUse, nil, "and never with a bank named in the call")
    check(Stub.bags[0][1] == nil and Stub.bags[-1][1] and Stub.bags[-1][1].id == CLOTH, "into the bank's first free slot")

    -- No clean up in these clients: no button for it, in the bank or the bags
    check(not Bank.CanSort() and not ns.Window.CanSort(), "the game has no clean up here")

    -- ---------------------------------------------------------------- buying a bank bag slot
    Stub.popup, Stub.calls.PurchaseSlot = nil, nil
    local sale = Bank.BagButton(7)
    check(sale and sale.forSale, "the third bank bag slot is for sale")
    check(sale.buy and sale.buy:IsShown(), "the game's own Purchase button lies over it")
    sale.buy:GetScript("OnClick")(sale.buy, "LeftButton")
    eq(Stub.popup, "CONFIRM_BUY_BANK_SLOT", "its click puts the game's question")
    check(Stub.popupByGame, "from the game's own code")
    eq(Stub.calls.PurchaseSlot, 1, "and Yes buys the slot")
    Stub.advance(1)
    eq(Bags.BankBought(), 4, "one more slot bought")
    check(not Bank.BagButton(7).forSale, "the slot is no longer for sale")
    check(Bank.BagButton(8).forSale, "the next one is")

    -- A bag into a bank bag slot, and out of it
    Stub.cursorItem = { bag = 0, slot = 2 }
    local empty = Bank.BagButton(6)
    empty:GetScript("OnClick")(empty, "LeftButton")
    eq(Stub.putInBag, 82, "a bag dropped on a bank bag slot goes into its inventory slot")
    Stub.cursorItem = nil
    local worn = Bank.BagButton(5)
    worn:GetScript("OnDragStart")(worn)
    eq(Stub.pickedBag, 81, "and a bank bag is dragged off by its inventory slot")

    -- Walking away
    Stub.closeBank()
    Stub.advance(1)
    check(not Bags.AtBank(), "the visit over")
    local later = {}
    for _, slot in ipairs(Bags.Read("bank")) do later[slot.key] = slot end
    check(later["copy:-1:3"] and later["copy:-1:3"].item and later["copy:-1:3"].item.id == ORE,
        "away from the bank it shows as last seen")
end

return T
