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

    -- 0.10.4: the loot log says what the game paid beside what Keepbag read
    local function Corpse(lines, paid)
        Stub.lootWindow = { source = "Creature-0-0-0-0-97-0" }
        Stub.fire("LOOT_READY")
        Stub.fire("LOOT_OPENED", true, false)
        for _, line in ipairs(lines) do Stub.fire(line[1], line[2]) end
        Stub.money = Stub.money + paid
        Stub.lootWindow = nil
        Stub.fire("LOOT_CLOSED")
    end
    Stub.money = 5000
    Corpse({ { "CHAT_MSG_MONEY", "You loot 2 Silver, 50 Copper" } }, 250)
    Stub.advance(3)
    eq(log[#log].coins, 250, "the coins read are on the window")
    eq(log[#log].paid, 250, "and so is what the money carried went up by")
    Corpse({}, 300)
    Stub.advance(3)
    eq(log[#log].coins, nil, "a window whose coins never came as a line reads none")
    eq(log[#log].paid, 300, "but shows what was paid")
    eq(log[#log].lines, 0, "(with no line at all)")

    -- Two corpses one straight after the other: the first one's money ends where the second starts
    Corpse({ { "CHAT_MSG_MONEY", "You loot 1 Silver" } }, 100)
    Corpse({ { "CHAT_MSG_MONEY", "You loot 4 Silver" } }, 400)
    Stub.advance(3)
    eq(log[#log - 1].paid, 100, "a window let go for the next one keeps its own money")
    eq(log[#log].paid, 400, "and the next one starts from there")

    -- A loot line in a wording Keepbag doesn't know
    Corpse({ { "CHAT_MSG_LOOT", "You find a thing: Odd Sack." } }, 0)
    Stub.advance(3)
    eq(log[#log].other, 1, "a loot line that can't be read is counted on its window")
    eq(log[#log].paid, 0, "(nothing paid)")
    eq(#ns.char.lootUnread, 1, "and kept")
    eq(ns.char.lootUnread[1].text, "You find a thing: Odd Sack.", "word for word")
    Stub.fire("CHAT_MSG_LOOT", "Someone receives loot: a thing.")
    eq(#ns.char.lootUnread, 1, "with no loot window open, nothing is kept")

    -- Lines the game keeps secret
    local was = issecretvalue
    issecretvalue = function(value) return value == "SECRET" end
    local coins = Gold.Summary().coins
    Corpse({ { "CHAT_MSG_MONEY", "SECRET" }, { "CHAT_MSG_LOOT", "SECRET" } }, 700)
    Stub.advance(3)
    issecretvalue = was
    eq(log[#log].hidden, 2, "secret lines are counted on their window")
    eq(log[#log].paid, 700, "(and the money shows what they held)")
    eq(ns.char.goldHidden, 2, "and for the character")
    eq(Gold.Summary().coins, coins, "nothing is counted from them")
    eq(#ns.char.goldUnread, 10, "nor kept as unreadable")

    -- Coins that come with no loot window (long after the last one)
    Stub.advance(10)
    Stub.fire("CHAT_MSG_MONEY", "You loot 9 Copper")
    eq(ns.char.goldLoose, 9, "coins read with no window are added up apart")
    eq(Gold.Summary().coins, coins + 9, "and count as they always did")

    -- 0.10.5: a money line that comes after its window closed is still that window's line
    Stub.advance(20) -- (nothing owed from the windows above any more)
    coins = Gold.Summary().coins
    local loose = ns.char.goldLoose
    Corpse({}, 250)
    Stub.advance(3)
    eq(log[#log].coins, nil, "(a corpse paid for, its line not here yet)")
    Stub.fire("CHAT_MSG_MONEY", "You loot 2 Silver, 50 Copper")
    eq(Gold.Summary().coins, coins + 250, "the late line counts")
    eq(log[#log].coins, 250, "it is put on its window in the loot log")
    eq(log[#log].late, 1, "marked as late")
    eq(ns.char.goldLoose, loose, "and is not added to the coins without a window")
    eq(log[#log].wait, 3, "the loot log says how long after its window closed it came")
    Stub.advance(6)
    Stub.fire("CHAT_MSG_MONEY", "You loot 2 Silver, 50 Copper")
    eq(ns.char.goldLoose, loose + 250, "a second line of the same amount, later, is nobody's: counted with no window")
    eq(Gold.Summary().coins, coins + 500, "(as before)")
    local looseLog = ns.char.goldLooseLog
    eq(looseLog[#looseLog].copper, 250, "such a line is kept")
    eq(looseLog[#looseLog].since, 9, "with how long ago the newest window closed")

    -- A fished clam opened, its coins coming late: they still don't count
    Stub.loot({ fishing = true, source = "GameObject-0-0-0-0-35591-0", items = { { CLAM, 1 } } })
    Stub.put(0, 5, CLAM)
    Stub.advance(3)
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM })
    Stub.money = Stub.money + 300
    Stub.advance(3)
    eq(log[#log].kind, "skip", "(a fished clam opened)")
    eq(log[#log].paid, 300, "(that paid coins)")
    coins = Gold.Summary().coins
    Stub.fire("CHAT_MSG_MONEY", "You loot 3 Silver")
    eq(Gold.Summary().coins, coins, "coins out of a fished clam don't count when their line comes late")
    eq(log[#log].coins, 300, "(they are on its window)")

    -- A corpse's line that turns up while the next window is open, a fishing one
    Corpse({}, 120)
    Stub.lootWindow = { fishing = true, source = "GameObject-0-0-0-0-35591-0" }
    Stub.fire("LOOT_READY")
    Stub.fire("LOOT_OPENED", true, false)
    Stub.fire("CHAT_MSG_MONEY", "You loot 1 Silver, 20 Copper")
    Stub.lootWindow = nil
    Stub.fire("LOOT_CLOSED")
    Stub.advance(3)
    eq(Gold.Summary().coins, coins + 120, "a corpse's line that comes while fishing loot is open still counts")
    eq(log[#log].kind, "fishing", "(the fishing window)")
    eq(log[#log].coins, nil, "has no coins")
    eq(log[#log - 1].coins, 120, "the corpse's window has them")

    -- 0.10.6: the line comes when its window is owed nothing yet (the money carried has not
    -- gone up, or the window is not settled): the newest window, closed a moment ago, takes it
    Stub.advance(20)
    coins = Gold.Summary().coins
    loose = ns.char.goldLoose
    Corpse({}, 0)
    Stub.advance(2)
    eq(log[#log].paid, 0, "(a corpse the money carried has not gone up for)")
    Stub.fire("CHAT_MSG_MONEY", "You loot 1 Silver, 11 Copper")
    eq(Gold.Summary().coins, coins + 111, "its late line counts")
    eq(log[#log].coins, 111, "on its window")
    eq(log[#log].wait, 2, "(two seconds after it closed)")
    eq(ns.char.goldLoose, loose, "and not as coins without a window")

    -- The same for a fished clam opened: not counted
    Stub.loot({ fishing = true, source = "GameObject-0-0-0-0-35591-0", items = { { CLAM, 1 } } })
    Stub.put(0, 6, CLAM)
    Stub.advance(10)
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM })
    Stub.advance(2)
    eq(log[#log].kind, "skip", "(a fished clam opened)")
    coins = Gold.Summary().coins
    Stub.fire("CHAT_MSG_MONEY", "You loot 2 Silver, 22 Copper")
    eq(Gold.Summary().coins, coins, "a fished clam's coins don't count when the line comes before the money shows")
    eq(log[#log].coins, 222, "(they are on its window)")
    eq(ns.char.goldLoose, loose, "(and not without a window)")

    -- A window paid for several corpses at once: each late line is its own, none is owed twice
    Stub.advance(20)
    coins = Gold.Summary().coins
    Corpse({}, 500)
    Stub.advance(2)
    Stub.fire("CHAT_MSG_MONEY", "You loot 2 Silver")
    Stub.fire("CHAT_MSG_MONEY", "You loot 3 Silver")
    eq(log[#log].coins, 500, "two late lines of one window are both put on it")
    eq(log[#log].late, 2, "(two of them)")
    eq(Gold.Summary().coins, coins + 500, "and count")
    Stub.advance(6)
    loose = ns.char.goldLoose
    Stub.fire("CHAT_MSG_MONEY", "You loot 5 Silver")
    eq(ns.char.goldLoose, loose + 500, "after that the window is owed nothing more")

    -- Far too late: as before
    Corpse({}, 77)
    Stub.advance(15)
    loose = ns.char.goldLoose
    Stub.fire("CHAT_MSG_MONEY", "You loot 77 Copper")
    eq(ns.char.goldLoose, loose + 77, "a line more than ten seconds late is counted with no window")
end

return T
