-- 0.8.1: Options > Appearance > Size: "Icon size" and "Icon padding" (the cells), beside the
-- window scale. Every cell frame is made 37 wide (the game's item button) and scaled, so its
-- place is given in its own units; the window fits the new size.
local T = {}

function T.before()
    Stub.item(5001, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.bags[0] = { size = 8 }
    Stub.put(0, 2, 5001)
end

local function Point(frame)
    local point = frame.points[#frame.points]
    return point[4], point[5]
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window = ns.Window
    ns.settings.columns = 10 -- (wide enough to be over the narrowest window)
    Window.Show()
    Stub.advance(1)
    eq(ns.settings.iconSize, 37, "icon size: the game's own by default")
    eq(ns.settings.iconPadding, 4, "padding 4 by default")
    local cover = Window.Cover("0:2")
    eq(cover:GetScale(), 1, "cells unscaled at 37")
    eq((Point(cover)), 41, "the second cell one step (37 + 4) across")
    local wide = KeepbagWindow:GetWidth()

    ns.settings.iconSize, ns.settings.iconPadding = 30, 2
    ns.Fire("SETTINGS")
    Stub.advance(1)
    eq(cover:GetScale(), 30 / 37, "the cell scaled to 30")
    local x = Point(cover)
    check(math.abs(x * cover:GetScale() - 32) < 0.001, "one step (30 + 2) across, in the window's units")
    eq(Window.ButtonOf("0:2"):GetScale(), 30 / 37, "the game's item button scaled the same")
    check(KeepbagWindow:GetWidth() < wide, "the window narrower round smaller cells")
    eq(cover:GetWidth(), 37, "still made at the game's size")

    -- Out of range: kept within 24 to 56 px and 0 to 12 px
    ns.settings.iconSize, ns.settings.iconPadding = 200, -5
    ns.Fire("SETTINGS")
    Stub.advance(1)
    eq(cover:GetScale(), 56 / 37, "at most 56 px")
    check(math.abs(Point(cover) * cover:GetScale() - 56) < 0.001, "no padding below 0")

    -- 0.9.3: the bank window has its own scale, icon size and padding (Options > Banks)
    eq(ns.settings.bankIconSize, 37, "the bank's icon size: the game's own by default")
    eq(ns.settings.bankScale, 1, "the bank's scale 100% by default")
    Stub.bags[6] = { size = 8 }
    Stub.put(6, 2, 5001)
    Stub.openBank()
    Stub.advance(1)
    local bankCover = ns.BankWindow.Cover("6:2")
    eq(bankCover:GetScale(), 1, "the bank's cells keep their own size when the bags' change")
    ns.settings.bankIconSize, ns.settings.bankIconPadding, ns.settings.bankScale = 44, 8, 1.2
    ns.Fire("SETTINGS")
    Stub.advance(1)
    eq(bankCover:GetScale(), 44 / 37, "the bank's cells at its own icon size")
    check(math.abs(Point(bankCover) * bankCover:GetScale() - 52) < 0.001, "one step (44 + 8) across in the bank")
    eq(cover:GetScale(), 56 / 37, "the bags' cells untouched")
    eq(KeepbagBankWindow:GetScale(), 1.2, "the bank window at its own scale")
    eq(KeepbagWindow:GetScale(), 1, "the bag window at its own")
    Stub.closeBank()
end

return T
