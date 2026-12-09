-- 0.10.7: the game's shade over items the open bank or guild bank won't take is asked for
-- afresh whenever a slot is drawn, and once more when a visit ends. (Seen in the game on
-- 2026-12-09: dark slots, empty ones among them, scattered through the bags after a visit,
-- until the bags were closed and opened.)
local T = {}

function T.before()
    Stub.item(8101, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(8102, { name = "Hearthstone", quality = 1, class = 15 })
    Stub.bags[0] = { size = 4 }
    Stub.bags[1] = { size = 4 }
    Stub.put(0, 1, 8101)
    Stub.put(0, 2, 8102)
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window = ns.Window
    local function Asked()
        local slots, least = 0, nil
        for _, count in pairs(Stub.contextChecks or {}) do
            slots = slots + 1
            if not least or count < least then least = count end
        end
        return slots, least or 0
    end

    -- Opening the window draws every slot, and every slot asks
    Stub.contextChecks = nil
    Window.Show()
    Stub.advance(0)
    local slots = Asked()
    check(slots == 8, "every slot asks the game for its shade when the bags open: " .. slots .. " of 8")

    -- An item moves to another slot: both slots ask again (the one left, and the one it went to)
    Stub.contextChecks = nil
    Stub.bags[0][2] = nil
    Stub.put(1, 3, 8102)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(0)
    check((Stub.contextChecks or {})["0:2"] ~= nil, "the slot an item left asks again")
    check((Stub.contextChecks or {})["1:3"] ~= nil, "the slot it went to asks again")

    -- A guild bank visit ends, the bags still open: drawn again, with nothing changed in them
    Stub.contextChecks = nil
    ns.Fire("GUILD", "closed")
    Stub.advance(0)
    slots = Asked()
    check(slots == 8, "the end of a guild bank visit has every slot ask again: " .. slots .. " of 8")

    -- The same for the bank
    Stub.contextChecks = nil
    ns.Fire("BANK", "closed")
    Stub.advance(0)
    slots = Asked()
    check(slots == 8, "the end of a bank visit has every slot ask again: " .. slots .. " of 8")

    -- Any other news of a bank (its slots changed) is not a reason to draw the bags
    Stub.contextChecks = nil
    ns.Fire("GUILD")
    Stub.advance(0)
    slots = Asked()
    check(slots == 0, "other guild bank news leaves the bags alone: " .. slots)
end

return T
