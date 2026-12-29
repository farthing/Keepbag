-- What random use (tests\fuzz.lua) found, each written out once as a plain test:
--   gear seen before the game had its details was junk, or not, by a tooltip that said nothing yet
--   a protected thing sold as the full Buyback list pushed off one just like it stayed sold
--   a quest leftover was judged without what Questie failed to tell
--   the junk seller's look before each sale left out what is never sold, and its message counted
--   stacks the player had moved; the timer of a sale before drove the next one too
--   a guild bank tab's copy was emptied by the answer for the tab before it
--   the hitch test saved functions; saved data of the wrong shape stopped the windows
local T = {}

local ME = "Tester - Testrealm"
local QUESTS = {
    [100] = { name = "The Done Deed", objectives = { nil, nil, { { 7001 } } } },
    [101] = { name = "Every Day", objectives = { nil, nil, { { 7002 } } }, questFlags = 4096 },
    [102] = { name = "Not Yet", objectives = { nil, nil, { { 7001 } } } },
}
local fails = {} -- "field:quest" that stops with an error when Questie is asked

function T.before()
    Stub.item(7001, { name = "Spent Token", quality = 1, class = 12 })
    Stub.item(7002, { name = "Daily Scrap", quality = 1, class = 12 })
    Stub.item(8001, { name = "Worn Helm", quality = 2, class = 4, equipLoc = "INVTYPE_HEAD", level = 100, sell = 9 })
    Stub.item(8010, { name = "Broken Fang", quality = 0, sell = 10 })
    Stub.item(8011, { name = "Cracked Shell", quality = 0, sell = 20 })
    Stub.item(8020, { name = "Fine Ring", quality = 2, sell = 50, class = 4 })
    for id = 8021, 8040 do Stub.item(id, { name = "Thing " .. id, quality = 1, sell = 1 }) end
    Stub.bags[0] = { size = 16 }
    Stub.quests = { [100] = { title = "The Done Deed", done = true }, [101] = { title = "Every Day", done = true },
        [102] = { title = "Not Yet", done = true } }
    local lib = { Quest = {}, Item = {}, Enum = {} }
    for _, field in ipairs({ "objectives", "requiredSourceItems", "sourceItemId", "startedBy", "specialFlags",
        "questFlags", "requiredRaces", "requiredClasses", "exclusiveTo", "name" }) do
        lib.Quest[field] = function(id)
            if fails[field .. ":" .. id] then error("no " .. field) end
            return QUESTS[id] and QUESTS[id][field]
        end
    end
    function lib.Quest.GetAllIds() return { 100, 101, 102 } end
    function lib.Item.relatedQuests() end
    function lib.Item.startQuest() end
    function GetLibQuestieDB() return lib end
end

local function Bags()
    Stub.fire("BAG_UPDATE", 0)
    Stub.fire("BAG_UPDATE_DELAYED")
end

local function Empty()
    for slot = 1, 16 do Stub.bags[0][slot] = nil end
end

-- How many lines said this since the last call
local from = 0
local function Said(text)
    local count = 0
    for index = from + 1, #Stub.chat do
        if tostring(Stub.chat[index]):find(text, 1, true) then count = count + 1 end
    end
    from = #Stub.chat
    return count
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.realMoves = true
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(6)
    local J = Stub.parts.Keepbag_QuestJunk.Judge

    -- ---- Gear the game had no details of yet ----
    -- An old hat with a "Use:", first read before its details came: its tooltip then had no
    -- "Use:" line, and that was remembered, so it was outgrown junk (and sold) ever after
    Stub.worn.HeadSlot = 8001
    ns.settings.junkUnusable, ns.settings.junkOutgrown = true, true
    local tooltip = C_TooltipInfo.GetBagItem
    function C_TooltipInfo.GetBagItem(bag, slot)
        local content = Stub.bags[bag][slot]
        if content and not Stub.items[content.id] then return { lines = { { leftText = "Retrieving item information" } } } end
        return tooltip(bag, slot)
    end
    local instant = C_Item.GetItemInfoInstant
    function C_Item.GetItemInfoInstant(id)
        if id == 8002 or id == 8003 then return id, nil, nil, "INVTYPE_HEAD", 1, 4, 1 end
        return instant(id)
    end
    Empty()
    for slot, id in ipairs({ 8002, 8003 }) do
        Stub.put(0, slot, id, 1)
        Stub.bags[0][slot].bound = true
    end
    Stub.bags[0][1].use = true
    Stub.bags[0][2].unusable = "type"
    Bags()
    Stub.advance(1)
    Stub.item(8002, { name = "Wishing Hat", quality = 2, class = 4, equipLoc = "INVTYPE_HEAD", level = 10, sell = 5 })
    Stub.item(8003, { name = "Plate Hat", quality = 2, class = 4, equipLoc = "INVTYPE_HEAD", level = 100, sell = 5 })
    Stub.fire("GET_ITEM_INFO_RECEIVED", 8002, true)
    Stub.fire("GET_ITEM_INFO_RECEIVED", 8003, true)
    Stub.advance(1)
    local slots = ns.Bags.Read()
    eq(slots[1].item.junk, false, "a hat with a use is not outgrown junk, though it was seen before its details came")
    eq(slots[2].item.junk, true, "a hat I can't use is junk once the game has its details")
    ns.settings.junkUnusable, ns.settings.junkOutgrown = false, false
    C_TooltipInfo.GetBagItem, C_Item.GetItemInfoInstant = tooltip, instant

    -- ---- The full Buyback list ----
    Empty()
    Bags()
    Stub.advance(1)
    Stub.money = 100000
    Stub.openMerchant()
    Stub.put(0, 1, 8020, 1)
    C_Container.UseContainerItem(0, 1) -- a ring sold on purpose: the oldest entry
    for id = 8021, 8031 do
        Stub.put(0, 1, id, 1)
        C_Container.UseContainerItem(0, 1)
    end
    Stub.advance(1)
    eq(#Stub.buyback, 12, "the Buyback tab is full")
    ns.Data.SetProtected("8020", true)
    -- another ring like it, protected now, goes: the first one falls off the list as it comes on
    table.remove(Stub.buyback, 1)
    Stub.put(0, 1, 8020, 1)
    C_Container.UseContainerItem(0, 1)
    Stub.advance(1)
    eq(#Stub.buyback, 11, "the protected ring is bought back from a full list")
    ns.Data.SetProtected("8020", false)
    Stub.closeMerchant()
    Stub.buyback = {}

    -- ---- What Questie fails to tell ----
    local function State(slot)
        J.Scan()
        local stack = J.bySlot["0:" .. slot]
        return stack and stack.verdict.state or "none"
    end
    Empty()
    Stub.put(0, 1, 7001, 1)
    Stub.put(0, 2, 7002, 1)
    eq(State(1), "leftover", "an item whose quests are done")
    eq(State(2), "none", "an item of a daily quest is kept")
    fails["questFlags:101"] = true
    eq(State(2), "check", "whether its quest is a daily can't be read: only to check")
    fails = {}
    QUESTS[102].objectives = { nil, nil, { { 7001 } } }
    Stub.quests[102].done = nil
    eq(State(1), "none", "another quest wants it still")
    fails["objectives:102"] = true
    ns = Stub.reload()
    Stub.advance(6)
    J = Stub.parts.Keepbag_QuestJunk.Judge
    eq(State(1), "check", "what a quest not done yet wants can't be read: nothing is a leftover for sure")
    fails = {}

    -- ---- The junk seller ----
    local Sell = Stub.parts.Keepbag_JunkSeller.Sell
    Empty()
    Stub.put(0, 1, 8010, 1)
    Stub.put(0, 2, 8011, 1)
    Bags()
    Stub.advance(1)
    -- (a vendor that answers slowly: what is offered stays in its slot, locked, for a while)
    local sell = C_Container.UseContainerItem
    local offered = {}
    function C_Container.UseContainerItem(bag, slot) offered[slot] = (offered[slot] or 0) + 1 end
    Stub.openMerchant()
    Stub.bags[0][2].locked = true
    Said("")
    Sell.Run()
    eq(offered[1], 1, "the first stack is offered")
    Stub.bags[0][2].locked, Stub.bags[0][2].inSet = nil, true
    Stub.advance(0.35)
    eq(offered[2], nil, "a stack that has come into an equipment set meanwhile is not")
    -- the player takes that stack away; the vendor takes the first
    Stub.bags[0][2], Stub.bags[0][1] = nil, nil
    Stub.advance(5)
    eq(Sell.Running(), false, "the sale is over")
    eq(Said("Sold 1 junk stack for"), 1, "only what was offered counts as sold")
    Stub.closeMerchant()

    -- The vendor closed and opened again at once
    offered = {}
    Stub.put(0, 1, 8010, 1)
    Bags()
    Stub.advance(1)
    Stub.openMerchant()
    Sell.Run()
    Stub.advance(0.1)
    Stub.closeMerchant()
    Stub.openMerchant()
    Sell.Run()
    offered[1] = 0
    Stub.advance(0.65)
    eq(offered[1], 2, "the next sale goes at its own pace")
    Stub.closeMerchant()
    C_Container.UseContainerItem = sell

    -- ---- A guild bank tab's copy ----
    Stub.guildName = "Keepers"
    Stub.guildTabs = {
        { name = "Mats", icon = 1, viewable = true, items = { [1] = { id = 8010, count = 2 } } },
        { name = "Potions", icon = 1, viewable = true, items = { [5] = { id = 8011, count = 3 } } },
    }
    local function Tab(tab) return ns.db.guildBanks["Keepers - Testrealm"].tabs[tab].items end
    Stub.openGuild()
    Stub.sendGuildTab(1)
    ns.Bags.SetGuildTab(2)
    Stub.sendGuildTab(2)
    Stub.closeGuild()
    Stub.advance(1)
    Stub.guildTab = 1
    Stub.openGuild()
    ns.Bags.SetGuildTab(2)
    Stub.sendGuildTab(1) -- the answer for the tab before, with tab 2 shown and still empty
    Stub.closeGuild()
    Stub.advance(3)
    check(Tab(2)[5] ~= nil, "the copy of a tab not sent yet is left alone")
    -- and a tab that is truly empty now is copied as empty
    Stub.guildTabs[2].items = {}
    Stub.openGuild()
    ns.Bags.SetGuildTab(2)
    Stub.sendGuildTab(2)
    Stub.advance(2)
    check(next(Tab(2)) == nil, "a tab emptied since is copied as empty, a moment later")
    Stub.closeGuild()

    -- ---- The hitch test's result ----
    SlashCmdList.KEEPBAG("hitch test")
    Stub.advance(30)
    check(ns.db.hitchTest ~= nil and ns.db.hitchTest.plan == nil, "the hitch test saves no functions")

    -- ---- A vendor price that is no price ----
    Auctionator = { API = { v1 = { GetVendorPriceByItemID = function() return "none" end } } }
    local ok, price = pcall(ns.Prices.Unit, { id = 1, quality = 0 }, ns.settings)
    check(ok and price == nil, "an answer of Auctionator's that is no number is no price")
    Auctionator = nil

    -- ---- Saved data of the wrong shape ----
    KeepbagDB.characters[ME].columns, KeepbagDB.characters[ME].windowOpacity = "many", true
    KeepbagDB.characters[ME].rows = 9
    KeepbagDB.banks = { ["Bob - Testrealm"] = { name = 5, bags = 3, items = { ["6:1"] = 1 } },
        ["Al - Testrealm"] = { seen = 1766000000, max = 6, bags = { [6] = { size = 2 } }, items = { ["6:1"] = { id = 8010, count = 1 } } } }
    KeepbagDB.guildBanks["Keepers - Testrealm"] = 7
    KeepbagDB.marks[ME].protected["8020"] = 1
    KeepbagCharDB.pins = { ["8010"] = 1e9, ["8011"] = 3 }
    KeepbagCharDB.position = { "SIDEWAYS", "TOPLEFT", 1, 1 }
    KeepbagCharDB.guildTab = {}
    KeepbagCharDB.gold = { active = "long", money = 5, items = { ["8010"] = { id = 8010 }, ["8011"] = { id = 8011, count = 2 } } }
    Said("")
    ns = Stub.reload()
    ns.Window.Show()
    ns.BankWindow.Show()
    ns.Bags.ViewBank("Bob - Testrealm")
    Stub.advance(1)
    ns.GuildWindow.Show()
    ns.GoldWindow.Toggle()
    Stub.advance(2)
    eq(Said("error"), 0, "nothing stops with an error")
    check(ns.Window.IsShown() and #ns.Window.Cells() >= 16 and #ns.Window.Cells() < 200, "the window shows the bags, " .. #ns.Window.Cells() .. " cells")
    eq(ns.settings.columns, 10, "a setting of the wrong kind is the default again")
    eq(ns.settings.rows, 9, "the others stay")
    eq(ns.char.pins["8010"], nil, "a pin at an impossible cell is gone")
    eq(ns.char.pins["8011"], 3, "a good one stays")
    eq(ns.db.banks["Al - Testrealm"].items["6:1"].count, 1, "a good copy of a bank stays")
    eq(ns.db.banks["Al - Testrealm"].seen, 1766000000, "and when it was made")
    eq(ns.char.gold.items["8011"].count, 2, "what is right of the gold session stays")
    eq(ns.Data.IsProtected("8020"), true, "a protection is never lost to a value of the wrong kind")
end

return T
