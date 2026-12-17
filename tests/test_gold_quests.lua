-- Quests on a line of their own in the gold tracking (0.12.0): the coins a quest handed in
-- pays, and its reward items at their prices. The rewards are read from the quest window, the
-- choice from the hand-in; the chat lines for them ("You receive item") count nothing more,
-- whichever side of the hand-in they come on. When the window or the choice wasn't seen, the
-- lines are what is counted. A hand-in the game refuses counts nothing.
local T = {}

local PEARL, CLOTH, SWORD, RING = 2003, 2004, 2005, 2006

function T.before()
    Stub.item(PEARL, { name = "Small Lustrous Pearl", quality = 2, sell = 100 })
    Stub.item(CLOTH, { name = "Wool Cloth", quality = 1, sell = 33, class = 7 })
    Stub.item(SWORD, { name = "Soulbound Sword", quality = 3, sell = 5000, bind = 1, class = 2 })
    Stub.item(RING, { name = "Green Ring", quality = 2, sell = 800, class = 4 })
    Stub.bags[0] = { size = 16 }
    Stub.money = 0
    -- cloth sells for 1g, a pearl for 25s; the sword "would" for 50g (soulbound: vendor's price)
    Auctionator = { API = { v1 = {
        GetAuctionPriceByItemLink = function(caller, link)
            local id = tonumber(link:match("item:(%d+)"))
            return ({ [CLOTH] = 10000, [SWORD] = 500000, [PEARL] = 2500 })[id]
        end,
        GetAuctionPriceByItemID = function() return nil end,
    } } }
end

local function Tip()
    local tip = { lines = {} }
    function tip:AddLine(text) self.lines[#self.lines + 1] = tostring(text) end
    function tip:AddDoubleLine(left, right) self.lines[#self.lines + 1] = tostring(left) .. " = " .. tostring(right) end
    function tip:Has(pattern)
        for _, line in ipairs(self.lines) do if line:find(pattern) then return line end end
    end
    return tip
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.advance(0)
    local Gold = ns.Gold
    Gold.Reset()
    local log = ns.char.questLog
    check(type(log) == "table", "the quest log is there")

    -- Coins alone
    Stub.quest({ id = 1, money = 1500 })
    local s = Gold.Summary()
    eq(s.quest.vendor, 1500, "a quest's coins are on the quest line")
    eq(s.quest.auction, 1500, "at both prices")
    eq(s.loot.vendor, 0, "and not on the loot line")
    eq(s.coins, 1500, "they are coins")
    eq(s.vendor, 1500, "and in the total")
    eq(log[#log].money, 1500, "the log has the coins")
    -- (a chat line for them, should the game send one as money: not a loot wording, no coins)
    Stub.fire("CHAT_MSG_MONEY", "Received 15 Silver.")
    eq(Gold.Summary().coins, 1500, "a chat line for a quest's coins counts nothing more")
    check(log[#log].quest == 1 and log[#log].window == true and log[#log].items == 0, "and the quest, with its window seen")

    -- Everyone's reward and one chosen of two; the chat lines come after. Handed items are
    -- switched on, so a line counted twice would show on the loot line.
    ns.settings.handedItems = true
    Stub.quest({ id = 2, money = 500, rewards = { { CLOTH, 2 } }, choices = { { SWORD, 1 }, { RING, 1 } }, choice = 2 })
    s = Gold.Summary()
    eq(s.quest.vendor, 1500 + 500 + 66 + 800, "the reward and the ring chosen, at the vendor's price")
    eq(s.quest.auction, 1500 + 500 + 20000 + 800, "and at the auction price (the ring has none: the vendor's)")
    eq(s.loot.vendor, 0, "their chat lines count nothing more")
    eq(s.vendor, s.loot.vendor + s.gather.vendor + s.quest.vendor, "the total is all three")
    check(log[#log].items == 2 and log[#log].lines == 2 and log[#log].asked == true and log[#log].choices == 2,
        "the log: two items, two lines matched, the choice seen")

    -- The chat line before the game says the quest is handed in
    local before = s.quest.vendor
    Stub.quest({ id = 3, rewards = { { PEARL, 1 } }, linesFirst = true })
    s = Gold.Summary()
    eq(s.quest.vendor, before + 100, "a line that comes first is still the quest's")
    eq(s.loot.vendor, 0, "and no loot")

    -- A hand-in the game refuses (no room): nothing counts
    Stub.quest({ id = 4, money = 999, rewards = { { PEARL, 1 } }, refused = true })
    s = Gold.Summary()
    eq(s.quest.vendor, before + 100, "a quest not handed in counts nothing")
    eq(#log, 3, "and is not in the log")
    -- ... and its window is forgotten a moment after it closed: a pearl handed over later is
    -- an item handed over like any other
    Stub.advance(6)
    Stub.handedLine(PEARL, 1)
    s = Gold.Summary()
    eq(s.loot.vendor, 100, "handed over later, with the switch on: loot")
    eq(s.quest.vendor, before + 100, "not a quest's")
    ns.settings.handedItems = false

    -- The choice not seen (nothing called GetQuestReward where Keepbag could see it): of the
    -- choices the one whose line comes counts, once
    before = s.quest.vendor
    Stub.quest({ id = 5, choices = { { SWORD, 1 }, { RING, 1 } }, choice = 1, noAsk = true })
    s = Gold.Summary()
    eq(s.quest.vendor, before + 5000, "the choice by its chat line")
    check(log[#log].asked == nil and log[#log].items == 1 and log[#log].lines == 1, "the log says the choice wasn't seen")
    Stub.quest({ id = 6, choices = { { SWORD, 1 }, { RING, 1 } }, choice = 2, noAsk = true, linesFirst = true })
    s = Gold.Summary()
    eq(s.quest.vendor, before + 5000 + 800, "and when that line came first")
    -- One to choose from is no choice
    Stub.quest({ id = 7, choices = { { CLOTH, 3 } }, noAsk = true, noLines = true })
    s = Gold.Summary()
    eq(s.quest.vendor, before + 5800 + 99, "a single choice is the reward")

    -- No window seen at all: what is handed over in the next moment is the quest's, with the
    -- switch off too; later it is not
    before = s.quest.vendor
    Stub.advance(6)
    Stub.fire("QUEST_TURNED_IN", 8, 100, 200)
    Stub.handedLine(CLOTH, 1)
    s = Gold.Summary()
    eq(s.quest.vendor, before + 200 + 33, "without a window: the coins, and the line that follows")
    check(log[#log].window == nil and log[#log].items == 1, "the log says there was no window")
    Stub.advance(6)
    Stub.handedLine(CLOTH, 1)
    eq(Gold.Summary().quest.vendor, before + 233, "a line long after is no reward")
    eq(Gold.Summary().loot.vendor, 100, "nor loot, with the switch off")
    -- ... and never something bought
    Stub.fire("QUEST_TURNED_IN", 9, 100, 0)
    Stub.openMerchant()
    Stub.handedLine(CLOTH, 1)
    Stub.closeMerchant()
    eq(Gold.Summary().quest.vendor, before + 233, "at a vendor: bought")

    -- The window of another quest than the one handed in is not used
    Stub.advance(6)
    Stub.questOffer = { id = 20, rewards = { { RING, 1 } } }
    Stub.fire("QUEST_COMPLETE")
    Stub.questOffer = nil
    Stub.fire("QUEST_TURNED_IN", 21, 100, 0)
    eq(Gold.Summary().quest.vendor, before + 233, "another quest's window gives nothing")
    Stub.fire("QUEST_FINISHED")

    -- A reward the game gives no link for yet counts by its number
    Stub.advance(6)
    Stub.questNoLinks = true
    Stub.quest({ id = 10, rewards = { { RING, 1 } }, noLines = true })
    Stub.questNoLinks = nil
    eq(Gold.Summary().quest.vendor, before + 233 + 800, "a reward without a link")

    -- A quest handed in while a loot window is open: its coins are not that window's, so the
    -- window is owed nothing (a money line of that amount would have been taken as its own)
    Stub.advance(6)
    Stub.lootWindow = { source = "Creature-0-0-0-0-1-0", sent = true }
    Stub.fire("LOOT_READY")
    Stub.fire("LOOT_OPENED", true, false)
    Stub.quest({ id = 11, money = 700 })
    Stub.lootWindow = nil
    Stub.fire("LOOT_CLOSED")
    Stub.advance(2)
    local loot = ns.char.goldLog[#ns.char.goldLog]
    eq(loot and loot.paid, 0, "the loot window was paid nothing itself")
    s = Gold.Summary()
    eq(s.quest.vendor, before + 233 + 800 + 700, "the coins are the quest's")
    eq(s.loot.vendor, 100, "the loot line is as it was")

    -- Never more than 20 in the log
    for index = 1, 25 do Stub.fire("QUEST_TURNED_IN", 100 + index, 0, 1) end
    eq(#ns.char.questLog, 20, "the log keeps the last 20")
    eq(ns.char.questLog[20].quest, 125, "newest last")

    -- Per hour, the tooltip and the window
    Stub.advance(600)
    s = Gold.Summary()
    check(s.quest.vendorPerHour and s.quest.vendorPerHour > 0, "quests per hour")
    eq(s.vendorPerHour, Gold.PerHour(s.vendor, s.seconds), "the total per hour has them")
    local tip = Tip()
    Gold.FillTooltip(tip)
    check(tip:Has("^Gold this session"), "the tooltip's heading")
    check(tip:Has("^Quests %(coins included%) = ") and tip:Has("^Quests = "), "the tooltip has both quest lines")
    check(tip:Has("^Quests: the coins and the reward items"), "and says what they are")
    ns.settings.goldWindow = true
    ns.Fire("SETTINGS")
    Stub.advance(0)
    local L = ns.GoldWindow.Lines()
    eq(L.quest.name:GetText(), "Quests", "the window has a quest row")
    eq(L.quest.vendor:GetText(), ns.Window.MoneyText(s.quest.vendorPerHour), "with the vendor figure per hour")
    eq(L.quest.auction:GetText(), ns.Window.MoneyText(s.quest.auctionPerHour), "and the auction one")
    check(L.quest.y < L.gather.y and L.total.y < L.quest.y, "between gathering and the total")
    local point = L.quest.vendor.points[#L.quest.vendor.points]
    eq(point[2], L.total.vendor.points[#L.total.vendor.points][2], "its vendor column in line with the others")
    ns.settings.goldWindow = false
    ns.Fire("SETTINGS")

    -- A new session starts the quests again too
    Gold.Reset()
    s = Gold.Summary()
    eq(s.quest.vendor, 0, "a new session: no quests")
    eq(s.coins, 0, "no coins")
end

return T
