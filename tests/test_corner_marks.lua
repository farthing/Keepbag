-- 0.11.1: the corner marks. The marks on items are an L in a corner of the cell with a wedge
-- in its angle, in the mark's own corner and colour (junk top left, protected top right,
-- pinned bottom left), each from a picture of its own, drawn for the top left and turned
-- over for the other corners. /kb marks brings the pictures of 0.7.5 back, and the corners
-- again, on the marks already made.
local T = {}

function T.before()
    Stub.item(4001, { name = "Broken Fang", quality = 0, sell = 10 })
    Stub.item(4002, { name = "Sword of Testing", quality = 3, class = 2, sell = 500 })
    Stub.bags[0] = { size = 4 }
    Stub.put(0, 1, 4001, 3)
    Stub.put(0, 2, 4002)
end

local function Said(text)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    local MEDIA = "Interface\\AddOns\\Keepbag\\Media\\"
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window, W = ns.Window, ns.Look
    eq(ns.settings.marks, "corners", "the corners are the marks unless chosen otherwise")
    ns.Data.SetProtected(ns.Util.ItemKey(Stub.bags[0][2].link), true)
    Window.Show()
    Stub.advance(1)

    local junk, sword = Window.Cover("0:1"), Window.Cover("0:2")
    check(junk.junk:IsShown() and not junk.protected:IsShown(), "the grey wears the junk mark only")
    check(sword.protected:IsShown() and not sword.junk:IsShown(), "the sword the protected mark only")
    eq(junk.junk.texture, MEDIA .. "CornerJunk", "junk: its corner picture")
    eq(sword.protected.texture, MEDIA .. "CornerProtect", "protected: its corner picture")
    eq(sword.pin.texture, MEDIA .. "CornerPin", "pinned: its corner picture")
    eq(junk.junk.points[1][1], "TOPLEFT", "junk sits in the top left corner")
    eq(sword.protected.points[1][1], "TOPRIGHT", "protected in the top right")
    eq(sword.pin.points[1][1], "BOTTOMLEFT", "pinned in the bottom left")
    eq(junk.junk.points[1][2], 0, "right in the corner")
    eq(junk.junk.width, 16, "sixteen of the cell's thirty-seven")
    eq(table.concat(junk.junk.texCoord, ","), "0,1,0,1", "top left: as drawn")
    eq(table.concat(sword.protected.texCoord, ","), "1,0,0,1", "top right: turned over sideways")
    eq(table.concat(sword.pin.texCoord, ","), "0,1,1,0", "bottom left: turned upside down")
    eq(junk.junk.vertex[2], 0.57, "junk in orange")
    eq(sword.protected.vertex[2], W.MARKS.protected[2], "protected in green")
    eq(sword.pin.vertex[1], W.MARKS.pinned[1], "pinned in the look's accent")
    -- The buttons that put the marks on show the marks (0.11.2)
    local pinButton, protectButton, junkButton = Window.ModeButton("pin"), Window.ModeButton("protect"), Window.ModeButton("junk")
    eq(junkButton.glyph.texture, MEDIA .. "CornerJunk", "the Junk button shows the junk corner")
    eq(junkButton.glyph.vertex[2], 0.57, "in orange")
    eq(protectButton.glyph.texture, MEDIA .. "CornerProtect", "the Protect button the protected corner")
    eq(table.concat(protectButton.glyph.texCoord, ","), "1,0,0,1", "turned as on an item")
    eq(pinButton.glyph.texture, MEDIA .. "CornerPin", "the Pin button the pinned corner")
    eq(pinButton.glyph.vertex[1], W.MARKS.pinned[1], "in the accent")
    eq(junkButton.glyph.width, 16, "at the size the button's picture always had")
    local sortCoin = Window.junkSortButton.coin
    eq(sortCoin.texture, MEDIA .. "CornerJunk", "the junk sort's small picture is the junk corner")
    eq(sortCoin.width, 11, "small, in the corner of the bars")

    -- /kb marks: the pictures, on the marks already made
    Stub.chat = {}
    SlashCmdList.KEEPBAG("marks")
    Stub.advance(1)
    eq(ns.settings.marks, "pictures", "/kb marks chooses the pictures")
    check(Said("pictures"), "and says so")
    eq(junk.junk.texture, "Interface\\Icons\\inv_misc_coin_01", "junk: the coin again")
    eq(sword.protected.atlas, "ui-achievement-shield-1", "protected: the game's shield again")
    eq(junk.junk.points[1][1] .. junk.junk.points[1][2] .. junk.junk.width, "TOPLEFT115", "in its old place and size")
    eq(junk.junk.vertex[1], 1, "and no longer orange")
    eq(junkButton.glyph.texture, "Interface\\Icons\\inv_misc_coin_01", "the Junk button: the coin again")
    eq(pinButton.glyph.atlas, "Legionfall_Padlock", "the Pin button: the padlock again")
    eq(table.concat(protectButton.glyph.texCoord, ","), "0,1,0,1", "no longer turned")
    eq(sortCoin.texture, "Interface\\Icons\\inv_misc_coin_01", "the junk sort's: the coin again")
    check(junk.junk:IsShown() and sword.protected:IsShown(), "still shown on the same items")

    -- and back
    SlashCmdList.KEEPBAG("marks")
    Stub.advance(1)
    eq(ns.settings.marks, "corners", "/kb marks again: the corners")
    eq(junk.junk.texture, MEDIA .. "CornerJunk", "junk: its corner picture again")
    eq(junk.junk.vertex[2], 0.57, "in orange")
    eq(junkButton.glyph.texture, MEDIA .. "CornerJunk", "and the buttons theirs")
    eq(sortCoin.vertex[2], 0.57, "the junk sort's in orange again")

    -- A look with another accent recolours the pinned corner
    Window.Repaint()
    eq(sword.pin.vertex[1], W.COLORS.accent[1], "the pinned corner follows the look's accent")
end

return T
