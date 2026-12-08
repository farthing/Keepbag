-- 0.10.3: gold tracking faults found by the review of 2026-12-08.
--   a looted container opened with no room in the bags still counts when it is opened again
--   (and a fished one still doesn't)
--   a money line that can't be read is kept, not dropped without a trace
--   LOOT_OPENED's own word that the loot is from an item is used
--   an item the game won't name, seen leaving the bags, is marked opened and learned
--   only the player's own casts are listened for
local T = {}

local CLAM, LOCKBOX, PEARL, SACK, CLOTH = 7973, 2002, 2003, 2010, 2004

function T.before()
    Stub.item(CLAM, { name = "Big-mouth Clam", sell = 0, class = 7, subclass = 8 })
    Stub.item(LOCKBOX, { name = "Battered Lockbox", openable = true, sell = 0 })
    Stub.item(PEARL, { name = "Small Lustrous Pearl", quality = 2, sell = 100 })
    Stub.item(SACK, { name = "Odd Sack", quality = 1, sell = 40 }) -- (nothing calls it openable)
    Stub.item(CLOTH, { name = "Wool Cloth", quality = 1, sell = 33, class = 7 })
    Stub.bags[0] = { size = 16 }
    Stub.money = 0
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.advance(0)
    local Gold = ns.Gold
    Gold.Reset()
    local function Row(id)
        for _, row in ipairs(Gold.Summary().rows) do
            if row.link and row.link:find("item:" .. id .. ":") then return row end
        end
    end

    -- A looted lockbox, opened with no room in the bags: the loot window comes, nothing can be
    -- taken, the lockbox stays. Opened again later, what comes out counts.
    Stub.loot({ source = "Creature-0-0-0-0-97-0", items = { { LOCKBOX, 1 } } })
    Stub.put(0, 1, LOCKBOX)
    Stub.advance(3)
    eq(ns.char.looted[LOCKBOX], 1, "(the looted lockbox is noted)")
    eq(Gold.Summary().toOpen, 1, "(and waits to be opened)")
    Stub.loot({ source = "Item-0-0-" .. LOCKBOX }) -- (no room: nothing taken, it stays)
    Stub.advance(3)
    eq(ns.char.looted[LOCKBOX], 1, "opened without being used up: its note is given back")
    eq(Gold.Summary().toOpen, 1, "and it still waits to be opened")
    Stub.loot({ source = "Item-0-0-" .. LOCKBOX, opens = LOCKBOX, money = 700, items = { { PEARL, 2 } } })
    Stub.advance(3)
    eq(Gold.Summary().coins, 700, "opened again with room: its coins count")
    eq(Row(PEARL) and Row(PEARL).count, 2, "and its items")
    eq(ns.char.looted[LOCKBOX], nil, "the note is used up now")
    eq(Gold.Summary().toOpen, 0, "nothing left to open")

    -- A fished clam, the same way: the second opening is still a fished one
    Stub.loot({ fishing = true, source = "GameObject-0-0-0-0-35591-0", items = { { CLAM, 1 } } })
    Stub.put(0, 2, CLAM)
    Stub.advance(3)
    eq(ns.char.fished[CLAM], 1, "(the fished clam is noted)")
    Stub.loot({ source = "Item-0-0-" .. CLAM })
    Stub.advance(3)
    eq(ns.char.fished[CLAM], 1, "a fished one not used up keeps its note")
    ns.settings.handedItems = true -- (so that an unnoted opening would count)
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM, items = { { PEARL, 5 } } })
    Stub.advance(3)
    eq(Row(PEARL).count, 2, "and its contents still don't count when it is opened again")
    ns.settings.handedItems = false

    -- A money line Keepbag can't read: no coins, but kept for looking into
    local log = ns.char.goldLog
    Stub.lootWindow = { source = "Creature-0-0-0-0-96-0" }
    Stub.fire("LOOT_READY")
    Stub.fire("LOOT_OPENED", true, false)
    Stub.fire("CHAT_MSG_MONEY", "You loot 3 Shinies")
    Stub.lootWindow = nil
    Stub.fire("LOOT_CLOSED")
    Stub.advance(3)
    eq(Gold.Summary().coins, 700, "(an unreadable money line counts nothing)")
    eq(#ns.char.goldUnread, 1, "but it is kept")
    eq(ns.char.goldUnread[1].text, "You loot 3 Shinies", "word for word")
    eq(log[#log].unread, 1, "and counted on its window in the loot log")
    for index = 1, 15 do Stub.fire("CHAT_MSG_MONEY", "You loot shiny " .. index) end
    eq(#ns.char.goldUnread, 10, "never more than the last ten")

    -- The game says "from an item" only with LOOT_OPENED, and never which: not a corpse
    Stub.loot({ fromItem = true, money = 500 })
    Stub.advance(3)
    eq(Gold.Summary().coins, 700, "an item that was not looted, the game naming none: not counted as a corpse")
    eq(log[#log].kind, "skip", "(settled as an item handed over)")
    Stub.loot({ money = 500 }) -- (the game says nothing at all: a corpse or a chest)
    Stub.advance(3)
    eq(Gold.Summary().coins, 1200, "with nothing said, it counts as before")

    -- A looted container nothing calls openable, the game saying "an item" without naming it:
    -- the one seen leaving the bags was the one opened
    Stub.loot({ source = "Creature-0-0-0-0-95-0", items = { { SACK, 1 } } })
    Stub.put(0, 3, SACK)
    Stub.advance(3)
    check(Row(SACK) ~= nil, "(the sack counts at its own price while unopened)")
    Stub.loot({ source = "Item-unknown", opens = SACK, items = { { CLOTH, 4 } } })
    Stub.advance(3)
    eq(Row(CLOTH) and Row(CLOTH).count, 4, "what came out of it counts")
    check(Row(SACK) == nil, "and the sack itself no longer does")
    eq(Gold.Summary().toOpen, 0, "nor does it wait to be opened")
    check(ns.db.openables[SACK] == true, "it is known as something to open from now on")

    -- Only the player's own casts
    local found
    for _, frame in ipairs(Stub.frames) do
        local units = frame.unitEvents and frame.unitEvents.UNIT_SPELLCAST_SUCCEEDED
        if units then found = table.concat(units, ",") end
    end
    eq(found, "player", "spell casts are listened for from the player only")
    Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 2575)
    Stub.loot({ source = "GameObject-0-0-0-0-1731-0", items = { { CLOTH, 1 } } })
    Stub.advance(3)
    eq(log[#log].gather, "mining", "and the player's mining still makes the loot gathering")
end

return T
