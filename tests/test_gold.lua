-- Gold per hour from loot (0.6.0): what counts (coins, items, opened things), what doesn't
-- (fishing, anything opened that was fished up, things taken apart, quest rewards), the clock
-- (AFK pauses it), the values (vendor and auction side by side), the money's tooltip, the
-- small window, and the choice of auction addon.
local T = {}

local CLAM, LOCKBOX, PEARL, CLOTH, SWORD, RING, MEAT, ORE = 7973, 2002, 2003, 2004, 2005, 2006, 2007, 3858

function T.before()
    -- (no "<Right Click to Open>": on this client a clam didn't pass that check, 0.6.3)
    -- and it is a trade good here: the loot log showed 0.6.3 skipping it as "taken apart", 0.6.5)
    Stub.item(CLAM, { name = "Big-mouth Clam", sell = 0, class = 7, subclass = 8 })
    Stub.item(ORE, { name = "Mithril Ore", sell = 250, class = 7, subclass = 7 })
    Stub.item(LOCKBOX, { name = "Battered Lockbox", openable = true, sell = 0 })
    Stub.item(PEARL, { name = "Small Lustrous Pearl", quality = 2, sell = 100 })
    Stub.item(CLOTH, { name = "Wool Cloth", quality = 1, sell = 33, class = 7 })
    Stub.item(SWORD, { name = "Soulbound Sword", quality = 3, sell = 5000, bind = 1, class = 2 })
    Stub.item(RING, { name = "Green Ring", quality = 2, sell = 800, class = 4 })
    Stub.item(MEAT, { name = "Odd Meat", quality = 1, sell = 0 })
    Stub.bags[0] = { size = 16 }
    Stub.money = 0
    -- Auctionator's published calls, as a stand-in: cloth sells for 1g, the sword "would" for 50g
    Auctionator = { API = { v1 = {
        GetAuctionPriceByItemLink = function(caller, link)
            local id = tonumber(link:match("item:(%d+)"))
            return ({ [CLOTH] = 10000, [SWORD] = 500000, [PEARL] = 2500, [CLAM] = 20000 })[id]
        end,
        GetAuctionPriceByItemID = function() return nil end,
    } } }
end

-- A tooltip that keeps its lines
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

    -- Reading the game's lines
    local link, count = Gold.ReadLoot("You receive loot: |cffffffff|Hitem:2004::|h[Wool Cloth]|h|rx3.")
    check(link and link:find("item:2004") and count == 3, "a loot line with a count")
    link, count = Gold.ReadLoot("You receive loot: |cffffffff|Hitem:2004::|h[Wool Cloth]|h|r.")
    check(link and count == 1, "a loot line without one")
    check(Gold.ReadLoot("You receive item: |cffffffff|Hitem:2004::|h[Wool Cloth]|h|r.") == nil, "a quest reward is not loot")
    check(Gold.ReadLoot("Someone receives loot: |cffffffff|Hitem:2004::|h[Wool Cloth]|h|r.") == nil, "someone else's loot doesn't count")
    eq(Gold.ReadMoney("You loot 1 Gold, 2 Silver, 3 Copper"), 10203, "coins")
    eq(Gold.ReadMoney("Your share of the loot is 45 Copper."), 45, "a share of coins")

    -- A corpse: coins and items count
    Stub.loot({ source = "Creature-0-0-0-0-123-0", money = 250, items = { { CLOTH, 3 }, { RING, 1 } } })
    Stub.advance(2)
    local s = Gold.Summary()
    eq(s.coins, 250, "coins from the corpse")
    eq(s.vendor, 250 + 3 * 33 + 800, "vendor value: coins, cloth, ring")
    -- auction: cloth 1g each; the ring has no auction price: vendor's
    eq(s.auction, 250 + 3 * 10000 + 800, "auction value")

    -- A roll won (no loot window): counts
    Stub.lootLine(SWORD, 1)
    s = Gold.Summary()
    eq(s.vendor, 250 + 99 + 800 + 5000, "the sword at vendor price")
    eq(s.auction, 250 + 30000 + 800 + 5000, "soulbound: vendor price even with an auction price")

    -- Fishing: nothing counts, coins or items; a fished clam is noted
    Stub.put(0, 1, CLAM, 1)
    Stub.loot({ fishing = true, source = "GameObject-0-0-0-0-35591-0", money = 500, items = { { CLOTH, 1 }, { CLAM, 1 } } })
    Stub.advance(2)
    local before = Gold.Summary()
    eq(before.coins, 250, "fished coins don't count")
    eq(before.vendor, 250 + 99 + 800 + 5000, "fished items don't count")
    eq(ns.char.fished[CLAM], 1, "the fished clam is noted")

    -- Opening the fished clam: what comes out doesn't count
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM, items = { { PEARL, 1 }, { MEAT, 1 } } })
    Stub.advance(2)
    eq(Gold.Summary().vendor, before.vendor, "a fished clam's contents don't count")
    eq(ns.char.fished[CLAM], nil, "and it is no longer noted")

    -- A clam looted from a mob, then opened: its contents count
    Stub.loot({ source = "Creature-0-0-0-0-99-0", items = { { CLAM, 1 } } })
    Stub.put(0, 2, CLAM, 1)
    Stub.advance(2)
    -- Unopened it counts nothing, though the auction house prices it (2g, above its pearl)
    local closed = Gold.Summary()
    eq(closed.auction, before.auction, "an unopened clam counts nothing")
    eq(closed.toOpen, 1, "and is counted as still to open")
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM, items = { { PEARL, 1 } } })
    Stub.advance(2)
    s = Gold.Summary()
    eq(s.vendor, before.vendor + 100, "a looted clam's pearl counts")
    eq(s.auction, closed.auction + 2500, "opening it only adds: never lowers the figure")
    eq(s.toOpen, 0, "nothing left to open")
    local clamRow
    for _, row in ipairs(s.rows) do if row.link and row.link:find("item:" .. CLAM) then clamRow = row end end
    check(clamRow == nil, "the opened clam itself no longer shows")

    -- The game names the source only on its second sending: still sorted out
    Stub.put(0, 3, CLAM, 1)
    ns.char.fished[CLAM] = 1
    local mid = Gold.Summary().vendor
    Stub.loot({ source = "Item-0-0-" .. CLAM, sourceLater = true, opens = CLAM, items = { { PEARL, 1 } } })
    Stub.advance(3)
    eq(Gold.Summary().vendor, mid, "named late: a fished clam's pearl still doesn't count")

    -- The game won't say which item: the bags tell (a fished one left them)
    Stub.put(0, 4, CLAM, 1)
    ns.char.fished[CLAM] = 1
    Stub.loot({ source = "Item-unknown", opens = CLAM, items = { { PEARL, 1 } } }) -- (an ID the game won't give)
    Stub.advance(3)
    eq(Gold.Summary().vendor, mid, "unnamed, but a fished clam left the bags: doesn't count")
    -- ... and when a looted one left, it counts (looted from a corpse first: noted)
    Stub.loot({ source = "Creature-0-0-0-0-97-0", items = { { LOCKBOX, 1 } } })
    Stub.advance(2)
    Stub.put(0, 5, LOCKBOX, 1)
    Stub.put(0, 6, CLAM, 1)
    ns.char.fished[CLAM] = 1
    Stub.loot({ source = "Item-unknown", opens = LOCKBOX, money = 1000, items = { { PEARL, 1 } } })
    Stub.advance(3)
    s = Gold.Summary()
    eq(s.vendor, mid + 1000 + 100, "unnamed, the looted lockbox left: its coins and pearl count")
    eq(ns.char.fished[CLAM], 1, "the fished clam is still noted")

    -- What was opened is remembered as something to open, account-wide
    check(ns.db.openables[CLAM], "an opened clam is remembered")

    -- The loot log keeps each window
    local log = ns.char.goldLog
    local last = log[#log]
    check(last and last.source == "item" and last.kind == "count", "the log has the last window")

    -- Only from loot (0.7.1): a clam bought (never looted) and opened doesn't count...
    local beforeBought = Gold.Summary().vendor
    Stub.put(0, 8, CLAM, 1)
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM, items = { { PEARL, 1 } } })
    Stub.advance(2)
    eq(Gold.Summary().vendor, beforeBought, "a bought clam's pearl doesn't count")
    -- ... unless items handed over count (the switch)
    ns.settings.handedItems = true
    Stub.put(0, 8, CLAM, 1)
    Stub.loot({ source = "Item-0-0-" .. CLAM, opens = CLAM, items = { { PEARL, 1 } } })
    Stub.advance(2)
    eq(Gold.Summary().vendor, beforeBought + 100, "with handed items on it does")
    -- Handed over ("You receive item"): a quest reward counts with the switch on...
    local reward = "You receive item: |cffffffff|Hitem:" .. CLOTH .. "::|h[Wool Cloth]|h|rx2."
    Stub.fire("CHAT_MSG_LOOT", reward)
    eq(Gold.Summary().vendor, beforeBought + 100 + 66, "a quest reward counts with handed items on")
    -- ... never at a vendor (bought)
    Stub.openMerchant()
    Stub.fire("CHAT_MSG_LOOT", reward)
    Stub.closeMerchant()
    eq(Gold.Summary().vendor, beforeBought + 166, "an item bought at a vendor never counts")
    -- ... and not with the switch off
    ns.settings.handedItems = false
    Stub.fire("CHAT_MSG_LOOT", reward)
    eq(Gold.Summary().vendor, beforeBought + 166, "handed items off: a quest reward doesn't count")
    s = Gold.Summary()

    -- Taking something apart (gear, a trade good): nothing counts
    Stub.loot({ source = "Item-0-0-" .. RING, items = { { CLOTH, 2 } } })
    Stub.advance(2)
    eq(Gold.Summary().vendor, s.vendor, "disenchanting and the like don't count")
    Stub.loot({ source = "Item-0-0-" .. ORE, items = { { PEARL, 1 } } })
    Stub.advance(2)
    eq(Gold.Summary().vendor, s.vendor, "prospecting ore doesn't count")
    check(Gold.TakenApart(ORE) and not Gold.TakenApart(CLAM), "ore is taken apart, a clam (a trade good too) is not")

    -- A fished clam that was sold: never more noted than are in the bags
    ns.char.fished[LOCKBOX] = 3 -- three were fished, and since sold
    Stub.put(0, 7, LOCKBOX, 1)  -- one, looted from a mob since
    for slot = 1, 16 do if Stub.bags[0][slot] and Stub.bags[0][slot].id == LOCKBOX and slot ~= 7 then Stub.bags[0][slot] = nil end end
    local was = Gold.Summary().vendor
    Stub.loot({ source = "Item-0-0-" .. LOCKBOX, opens = LOCKBOX, money = 700 })
    Stub.advance(2)
    eq(Gold.Summary().vendor, was, "held count capped at the bags: one there, one noted, so it is the fished one")

    -- Gathering (0.7.0): a vein mined, a herb picked, a corpse skinned. Told by the player's
    -- own cast succeeding just before the loot window
    Gold.Reset()
    Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-1", 2575) -- Mining
    Stub.advance(1)
    Stub.loot({ source = "GameObject-0-0-0-0-1731-0", items = { { ORE, 2 } } })
    Stub.advance(2)
    s = Gold.Summary()
    eq(s.gather.vendor, 500, "mined ore is gathering")
    eq(s.loot.vendor, 0, "and not loot")
    -- The corpse looted (no cast): loot; then skinned: gathering
    Stub.loot({ source = "Creature-0-0-0-0-99-0", money = 300, items = { { CLOTH, 1 } } })
    Stub.advance(2)
    Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-2", 8613) -- Skinning
    Stub.loot({ source = "Creature-0-0-0-0-99-0", items = { { CLOTH, 2 } } })
    Stub.advance(2)
    s = Gold.Summary()
    eq(s.loot.vendor, 300 + 33, "the corpse's coins and cloth are loot")
    eq(s.gather.vendor, 500 + 66, "the skinning is gathering")
    eq(s.vendor, s.loot.vendor + s.gather.vendor, "the total is both")
    eq(s.gather.auction, 500 + 20000, "gathering at auction price too (ore has none: vendor's)")
    -- A cast too long before, or someone else's, makes nothing gathering
    Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "Cast-3", 2366) -- Herb Gathering
    Stub.advance(5)
    Stub.loot({ source = "GameObject-0-0-0-0-1617-0", items = { { MEAT, 1 } } })
    Stub.advance(2)
    Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "target", "Cast-4", 2575)
    Stub.loot({ source = "Creature-0-0-0-0-98-0", items = { { CLOTH, 1 } } })
    Stub.advance(2)
    s = Gold.Summary()
    eq(s.gather.vendor, 566, "a cast five seconds before, or another unit's: plain loot")
    eq(s.loot.vendor, 333 + 33, "(the cloth went to loot)")
    eq(Gold.GatherKind(10248), "mining", "every rank is known")
    local logged = ns.char.goldLog[#ns.char.goldLog - 1] -- (the herb window; the last is the corpse)
    check(logged and logged.gather == nil and logged.spell == 2366, "the log keeps the last spell")

    -- The time grows as it goes (0.7.3): no zeros for what isn't there yet
    eq(Gold.Duration(0), "0", "no time yet")
    eq(Gold.Duration(45), "45", "seconds alone")
    eq(Gold.Duration(187), "3:07", "minutes, seconds padded")
    eq(Gold.Duration(600), "10:00", "ten minutes")
    eq(Gold.Duration(3909), "1:05:09", "hours, minutes and seconds padded")
    eq(Gold.Duration(36000 + 59), "10:00:59", "ten hours")

    -- The clock: a second at a time, not while AFK
    Gold.Reset()
    Stub.advance(30)
    eq(math.floor(Gold.Summary().seconds + 0.5), 30, "half a minute")
    check(Gold.Summary().vendorPerHour == nil, "no rate before a minute")
    Stub.afk = true
    Stub.advance(600)
    eq(math.floor(Gold.Summary().seconds + 0.5), 30, "AFK: the clock stops")
    check(Gold.Paused(), "and says it is paused")
    Stub.afk = false
    Stub.advance(570)
    Stub.loot({ source = "Creature-0-0-0-0-1-0", money = 10000 })
    Stub.advance(1)
    s = Gold.Summary()
    eq(math.floor(s.seconds + 0.5), 601, "ten minutes and a second of play")
    check(s.vendorPerHour and math.abs(s.vendorPerHour - 59900) < 200, "1g in ten minutes: about 6g an hour: " .. tostring(s.vendorPerHour))

    -- The game hides whether you're AFK in a chat lockdown (a boss fight; 0.14.1): the clock runs
    local wasSecret, wasAFK = issecretvalue, UnitIsAFK
    issecretvalue = function(value) return value == "SECRET" end
    UnitIsAFK = function() return "SECRET" end
    local before = Gold.Seconds()
    Stub.advance(120)
    eq(math.floor(Gold.Seconds() - before + 0.5), 120, "AFK hidden: the clock runs on")
    eq(math.floor(Gold.Summary().seconds - before + 0.5), 120, "and the session's time with it")
    eq(Gold.Paused(), false, "and it doesn't say paused")
    issecretvalue, UnitIsAFK = wasSecret, wasAFK
    Gold.Reset()
    Stub.advance(570)
    Stub.loot({ source = "Creature-0-0-0-0-1-0", money = 10000 })
    Stub.advance(1)

    -- The money's tooltip on the bag window
    ToggleAllBags()
    Stub.advance(0)
    local tip = Tip()
    Gold.FillTooltip(tip)
    check(tip:Has("^Gold this session"), "tooltip heading")
    check(tip:Has("^Per hour = vendor") and tip:Has("^Loot = ") and tip:Has("^Gathering = ") and tip:Has("^Quests = ") and tip:Has("^Total = "),
        "per hour: loot, gathering, quests and total, vendor and auction")
    check(tip:Has("^Prices: Auctionator"), "says where prices come from")
    local hover = ns.Window.moneyHover
    check(hover and hover.scripts.OnEnter ~= nil, "the money has a hover")
    hover.scripts.OnClick(hover, "RightButton")
    eq(Gold.Summary().coins, 0, "right-clicking the money starts again")
    -- A left click on the money shows the gold window, the next one hides it (0.10.8)
    check(tip:Has("^Left%-click: show or hide the gold window"), "the tooltip says what a left click does")
    check(not ns.settings.goldWindow, "the gold window is off to begin with")
    hover.scripts.OnClick(hover, "LeftButton")
    check(ns.settings.goldWindow and ns.GoldWindow.Frame():IsShown(), "a left click on the money shows the gold window")
    eq(Gold.Summary().coins, 0, "and starts nothing again")
    hover.scripts.OnClick(hover, "LeftButton")
    check(not ns.settings.goldWindow and not ns.GoldWindow.Frame():IsShown(), "the next left click hides it")
    -- (collapsed, it is the small window that comes and goes)
    ns.char.goldCollapsed = true
    hover.scripts.OnClick(hover, "LeftButton")
    check(ns.GoldWindow.Mini().frame:IsShown() and not ns.GoldWindow.Frame():IsShown(), "collapsed: the small window shows")
    hover.scripts.OnClick(hover, "LeftButton")
    check(not ns.GoldWindow.Mini().frame:IsShown(), "and hides")
    ns.char.goldCollapsed = nil

    -- The small window: off by default, on through the setting, closed by its x
    check(ns.GoldWindow.Frame() == nil or not ns.GoldWindow.Frame():IsShown(), "no window by default")
    SlashCmdList.KEEPBAG("gold")
    check(ns.settings.goldWindow and ns.GoldWindow.Frame():IsShown(), "/kb gold shows it")
    local newSession = ns.GoldWindow.Frame().newSession
    local label = newSession.label and newSession.label:GetText() or newSession:GetText()
    check(label == "New Session", "the button reads New Session: " .. tostring(label))
    check(newSession.points[1][1] == "BOTTOM" and newSession.points[1][4] == 0, "centred at the bottom")
    -- 0.9.1: the version at the foot beside New Session, not by the title
    local version = ns.GoldWindow.Frame().version
    check(version and version:GetText() == "v" .. ns.VERSION, "the version at the foot")
    check(version.points[1][1] == "LEFT" and version.points[1][2] == newSession and version.points[1][3] == "RIGHT",
        "right of New Session")
    local titled = 0
    for _, text in ipairs(ns.GoldWindow.Frame().children) do
        if text ~= version and text.kind == "FontString" and text:GetText() == "v" .. ns.VERSION then titled = titled + 1 end
    end
    check(titled == 0, "no version by the title")
    local windowTip = Tip()
    Gold.FillTooltip(windowTip, true)
    check(not windowTip:Has("Right%-click") and not windowTip:Has("Left%-click"), "the window's tooltip has no click hints")
    Stub.loot({ source = "Creature-0-0-0-0-1-0", money = 1234 })
    Stub.advance(1)
    eq(ns.GoldWindow.Lines().coins:GetText(), ns.Window.MoneyText(1234), "the window keeps up")
    local rule = ns.GoldWindow.Frame().rule
    local gold = ns.GoldWindow.Frame()
    eq(rule:GetWidth(), math.floor(gold:GetWidth() * 0.75 + 0.5), "the line under the title: three quarters of the window")
    -- The window fits what it shows (0.7.2): the vendor column 14 px left of the widest auction value
    local L = ns.GoldWindow.Lines()
    local widest = 0
    for _, row in ipairs({ gold.heading, L.loot, L.gather, L.quest, L.total }) do
        widest = math.max(widest, math.ceil(row.auction:GetStringWidth()))
    end
    local point = L.loot.vendor.points[#L.loot.vendor.points]
    eq(point[2], -10 - widest - 14, "the vendor column sits one gap left of the auction column")
    check(gold:GetWidth() >= 190, "never narrower than the title needs")
    -- The clock ticks every second; the figures are valued only every 5 (0.7.4)
    local summaries, real = 0, Gold.Summary
    ns.GoldWindow.Update() -- (a whole update starts the five seconds again)
    Gold.Summary = function(...) summaries = summaries + 1 return real(...) end
    local shown = L.time:GetText()
    Stub.advance(1)
    check(L.time:GetText() ~= shown, "the clock moved after one second")
    Stub.advance(3)
    eq(summaries, 0, "nothing valued for the clock")
    Stub.advance(1)
    eq(summaries, 1, "the figures every five seconds")
    Gold.Summary = real

    -- Collapsed to two lines (0.8.2): the time and the total, in the same place; and back
    local GW = ns.GoldWindow
    gold.left, gold.bottom = 100, 300 -- (where the stand-in game says its foot is)
    gold.collapse:Click("LeftButton")
    local mini = GW.Mini()
    check(mini and mini.frame:IsShown() and not gold:IsShown(), "collapsed: the small window instead")
    check(ns.char.goldCollapsed == true, "kept for the character")
    eq(mini.time:GetText(), L.time:GetText(), "the time on its first line")
    check(mini.total:GetText():find("/") ~= nil, "the total per hour, vendor / auction, on its second")
    local p = mini.frame.points[#mini.frame.points]
    check(p[1] == "BOTTOMLEFT" and p[4] == 100 and p[5] == 300,
        "at the whole window's foot (0.12.1: it collapses down, not up)")
    Stub.advance(1)
    eq(mini.time:GetText(), Gold.Duration(Gold.Seconds()), "its clock ticks too")
    mini.frame.left, mini.frame.bottom = 120, 250 -- (the small one dragged somewhere else)
    mini.expand:Click("LeftButton")
    check(gold:IsShown() and not mini.frame:IsShown(), "expanded again")
    check(not ns.char.goldCollapsed, "and kept so")
    p = gold.points[#gold.points]
    check(p[1] == "BOTTOMLEFT" and p[4] == 120 and p[5] == 250,
        "the whole window stands on the small one's foot: it opens upward (0.12.1)")
    -- Its own size, apart from the bags'
    ns.settings.goldScale = 1.3
    ns.Fire("SETTINGS")
    eq(gold:GetScale(), 1.3, "the gold window's own scale")
    eq(mini.frame:GetScale(), 1.3, "the collapsed one's too")
    ns.settings.goldScale = 1
    ns.Fire("SETTINGS")
    check(ns.GoldWindow.Lines().gather.auction:GetText() ~= nil, "the window has a gathering row")
    ns.settings.goldWindow = false
    ns.Fire("SETTINGS")
    check(not ns.GoldWindow.Frame():IsShown(), "the setting off hides it")

    -- The auction addon to use
    local choices = ns.Prices.Choices()
    check(choices[1].value == "auto" and choices[1].text:find("Auctionator"), "Automatic finds Auctionator")
    local hasVendor, hasTSM = false, false
    for _, c in ipairs(choices) do
        if c.value == "vendor" then hasVendor = true end
        if c.value == "tsm-market" then hasTSM = c.text:find("not installed") ~= nil end
    end
    check(hasVendor and hasTSM, "every addon listed, the missing ones marked")
    Gold.Reset()
    Stub.lootLine(CLOTH, 1)
    eq(Gold.Summary().auction, 10000, "Auctionator's price")
    ns.settings.priceSource = "vendor"
    eq(Gold.Summary().auction, 33, "vendor prices only")
    ns.settings.priceSource = "tsm-market"
    eq(Gold.Summary().auction, 33, "a chosen addon that isn't loaded: vendor prices, never another")
    local text, ok = ns.Prices.Describe(ns.settings)
    check(not ok and text:find("isn't loaded"), "and says so")
    ns.settings.priceSource = "auto"

    -- A new login starts again; a /reload carries on
    Stub.fire("PLAYER_ENTERING_WORLD", false, true)
    eq(Gold.Summary().vendor, 33, "a reload carries on")
    Stub.fire("PLAYER_ENTERING_WORLD", true, false)
    eq(Gold.Summary().vendor, 0, "a new login starts again")
end

return T
