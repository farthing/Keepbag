-- 0.7.5: the pin and protect marks are the game's own pictures (atlases). On a client without
-- them, Keepbag's drawn pictures stand in, tinted with the marks' colours as before. (The junk
-- mark is a coin item icon, a file every client has.)
local T = {}

function T.before()
    Stub.atlases = {} -- a client that has none of the marks' pictures
    KeepbagDB = { settings = { marks = "pictures" } } -- (0.11.1: the corners are the marks unless this is chosen)
    Stub.item(3001, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.bags[0] = { size = 4 }
    Stub.put(0, 1, 3001)
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window, W = ns.Window, ns.Look
    Window.Show()
    Stub.advance(1)
    local cover = Window.Cover("0:1")
    check(cover ~= nil, "the item has its marks")
    if not cover then return end
    check(cover.pin.texture == "Interface\\AddOns\\Keepbag\\Media\\Pin", "pinned: the drawn pin")
    check(cover.protected.texture == "Interface\\AddOns\\Keepbag\\Media\\Shield", "protected: the drawn shield")
    check(cover.junk.texture == "Interface\\Icons\\inv_misc_coin_01", "junk: the coin icon (a file every client has)")
    check(cover.pin.vertex and cover.pin.vertex[1] == W.MARKS.pinned[1], "the drawn pin in the accent")
    check(cover.protected.vertex and cover.protected.vertex[2] == W.MARKS.protected[2], "the drawn shield in green")
    check(Window.ModeButton("pin").glyph.texture == "Interface\\AddOns\\Keepbag\\Media\\Pin", "the Pin button too")
end

return T
