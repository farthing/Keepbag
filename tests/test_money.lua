-- The money on the window's bottom line (0.4.2): built by Keepbag with the coin pictures, and
-- kept up when money changes without the bags changing.
local T = {}

function T.before()
    Stub.bags[0] = { size = 4 }
    Stub.money = 123456 -- 12g 34s 56c
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.advance(0)
    local Window = ns.Window

    local text = Window.MoneyText(123456)
    check(text:find("^12|T[^|]*GoldIcon") ~= nil, "gold first: " .. text)
    check(text:find(" 34|T[^|]*SilverIcon") ~= nil, "then silver")
    check(text:find(" 56|T[^|]*CopperIcon") ~= nil, "then copper")
    check(not Window.MoneyText(50000):find("Silver") and not Window.MoneyText(50000):find("Copper"),
        "coins at 0 are left out")
    check(Window.MoneyText(0):find("^0|T[^|]*CopperIcon") ~= nil, "no money at all: 0 copper")
    check(Window.MoneyText(nil) == Window.MoneyText(0), "nothing known: 0")

    ToggleAllBags()
    Stub.advance(0)
    check(Window.IsShown(), "the window is open")
    local free, money = Window.FooterTexts()
    check(free == "4/4 free", "the free count: " .. tostring(free))
    check(money == Window.MoneyText(123456), "the money beside it: " .. tostring(money))

    -- Loot some coin: no bag changes, the line follows
    Stub.money = 223456
    Stub.fire("PLAYER_MONEY")
    local _, after = Window.FooterTexts()
    check(after:find("^22|T") ~= nil, "money changes are shown at once: " .. tostring(after))
end

return T
