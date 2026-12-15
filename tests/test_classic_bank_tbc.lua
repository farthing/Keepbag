-- 0.13.0: the Classic clients' bank where the game's Purchase button can't be made from its
-- template (should a client not have it so): the slot is still bought, by the game's question
-- put from Keepbag's own click. On the numbers of The Burning Crusade Classic: seven bank bag
-- slots, 28 slots of the bank's own.
local T = {}

function T.before()
    Stub.noPurchaseTemplate = true
    Stub.classic("tbc")
    Stub.bags[0] = { size = 16 }
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local Bags, Bank = ns.Bags, ns.BankWindow
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    eq(table.concat(Bags.List("bank"), " "), "-1 5 6 7 8 9 10 11", "seven bank bag slots")

    Stub.openBank()
    Stub.advance(1)
    local count = 0
    for _, slot in ipairs(Bags.Read("bank")) do
        if slot.bag == -1 then count = count + 1 end
    end
    eq(count, 28, "28 slots of the bank's own")
    eq(Bags.BankSlotCost(), 3000, "the next slot's price, from the game")

    local sale = Bank.BagButton(7)
    check(sale and sale.forSale, "the third bank bag slot is for sale")
    check(not sale.buy, "no button of the game's could be made for it")
    BankFrame.nextSlotCost = nil
    Stub.popup, Stub.calls.PurchaseSlot = nil, nil
    sale:GetScript("OnClick")(sale, "LeftButton")
    eq(Stub.popup, "CONFIRM_BUY_BANK_SLOT", "the click puts the game's question itself")
    eq(BankFrame.nextSlotCost, 3000, "with the price the question shows, where the game's frame had none")
    eq(Stub.calls.PurchaseSlot, 1, "and Yes buys the slot")
    Stub.advance(1)
    eq(Bags.BankBought(), 4, "one more slot bought")

    -- The question is closed with the visit
    Stub.popupsHidden = {}
    Stub.closeBank()
    Stub.advance(1)
    local closed = false
    for _, which in ipairs(Stub.popupsHidden) do
        if which == "CONFIRM_BUY_BANK_SLOT" then closed = true end
    end
    check(closed, "walking away closes the question")
end

return T
