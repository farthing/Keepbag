-- 0.10.3: the faults found by the review of 2026-12-08, each kept from coming back.
--   the money text and a guild leader's "no limit" (the game's error log, 0.10.0)
--   bag events worked off once, a moment later, and only for the windows they concern
--   an item in a section of its own type can be picked for pinning
--   a change in combat with the window closed is laid out when combat ends
--   the guild bank's copies survive a tab list that comes late; the first viewable tab is shown
--   the reagent bag's key, the game's questions closed and its frame handed back after a visit
--   a slow answer is not a full bank
-- (without the Quest Junk part: it reads the bags too, and this counts Keepbag's own reads)
local T = { parts = { "Keepbag_JunkSeller" } }

function T.before()
    Stub.item(8001, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(8002, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.item(8003, { name = "Hearthstone", quality = 1, class = 15 })
    Stub.item(8004, { name = "Runecloth", quality = 1, class = 7 })
    Stub.bags[0] = { size = 8 }
    Stub.bags[1] = { size = 4 }
    Stub.put(0, 1, 8001)
    Stub.put(0, 2, 8002)
    Stub.put(0, 3, 8003)
    Stub.put(1, 1, 8004, 20)
    Stub.put(1, 2, 8004, 20)
    Stub.bags[6] = { size = 8 }
    Stub.bindings.TOGGLEREAGENTBAG1 = { "SHIFT-R" }
    Stub.guildName = "Keepers"
    Stub.guildMoney = 4567800
    Stub.guildTabs = {
        { name = "Officers", icon = 134400, viewable = false, items = {} },
        { name = "Mats", icon = 134401, items = { [1] = { id = 8001, count = 20 } } },
        { name = "Spare", icon = 134402, items = { [2] = { id = 8004, count = 5 } } },
    }
    StaticPopupDialogs.GUILDBANK_DEPOSIT = { OnAccept = function() end }
    StaticPopupDialogs.GUILDBANK_WITHDRAW = { OnAccept = function() end }
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window, Bank, Guild = ns.Window, ns.BankWindow, ns.GuildWindow

    -- ------------------------------------------------------------------ the money text
    local huge = 2 ^ 64
    local text = Window.MoneyText(huge)
    check(type(text) == "string" and text:find("^1844674407370955|T") ~= nil and not text:find("e%+"),
        "a number past 2^31 gold is written out, not an error: " .. tostring(text):sub(1, 24))
    local limit = GetGuildBankWithdrawMoney
    GetGuildBankWithdrawMoney = function() return huge end
    eq(Window.WithdrawNote(), "", "away from the guild bank, no limit and no known money: nothing said")
    GetGuildBankWithdrawMoney = function() return -1 end
    eq(Window.WithdrawNote(), "", "the game's other way of saying no limit")
    GetGuildBankWithdrawMoney = function() return 10000 end
    eq(Window.WithdrawNote(), " (" .. Window.MoneyText(10000) .. " left today)", "a real limit is shown")

    -- ------------------------------------------------------------------ bag events
    eq(Stub.overrides["SHIFT-R"] ~= nil, true, "the reagent bag's key (TOGGLEREAGENTBAG1) opens Keepbag")
    local reads, placed = 0, 0
    local get = C_Container.GetContainerItemInfo
    C_Container.GetContainerItemInfo = function(...)
        reads = reads + 1
        return get(...)
    end
    local button = Window.ButtonOf("0:1")
    local set = button.SetPoint
    button.SetPoint = function(...)
        placed = placed + 1
        return set(...)
    end
    check(not Window.IsShown(), "(the bags are closed)")
    for _ = 1, 200 do Stub.fire("GET_ITEM_INFO_RECEIVED", 19019, true) end
    Stub.advance(1)
    eq(reads, 0, "details of an item that isn't Keepbag's (another addon asked): nothing is read")
    eq(placed, 0, "and nothing is laid out")
    for _ = 1, 50 do Stub.fire("BAG_UPDATE_COOLDOWN") end
    Stub.advance(1)
    eq(reads + placed, 0, "a cooldown changes no layout")
    for _ = 1, 30 do Stub.fire("BAG_UPDATE_DELAYED") end
    eq(reads, 0, "a change of the bags is not worked off at once")
    Stub.advance(1)
    eq(placed, 1, "thirty changes in a row: laid out once, a moment later")
    check(reads > 0 and reads <= 2 * 12, "the bags read for the bags' window only, once to make the buttons and once to place: " .. reads)

    -- An item read before the game had its details: when they come, that is a change
    Stub.put(0, 5, 8099)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    check(ns.Bags.Awaited(8099), "an item without its details is waited for")
    Window.Show()
    Stub.advance(0)
    eq(Window.Cells()[5].slot.item.name, nil, "(no name yet)")
    Stub.item(8099, { name = "Late Arrival", quality = 2, class = 15 })
    Stub.fire("GET_ITEM_INFO_RECEIVED", 8099, true)
    Stub.advance(0)
    eq(Window.Cells()[5].slot.item.name, "Late Arrival", "its details arriving redraw the open window")
    check(not ns.Bags.Awaited(8099), "and it is waited for no longer")
    -- The cooldowns alone, on the open window
    local cooled = 0
    function button:UpdateCooldown() cooled = cooled + 1 end
    reads = 0
    Stub.fire("BAG_UPDATE_COOLDOWN")
    Stub.advance(0)
    eq(cooled, 1, "a cooldown event draws the cooldowns of an open window")
    eq(reads, 0, "without reading the bags")
    button.UpdateCooldown = nil
    Stub.bags[0][5] = nil
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    C_Container.GetContainerItemInfo = get
    button.SetPoint = set

    -- ------------------------------------------------------------------ pinning with sections
    local said = {}
    local print0 = ns.Print
    ns.Print = function(line) said[#said + 1] = line end
    ns.settings.columns = 6
    ns.settings.sections = true
    ns.Fire("SETTINGS")
    Stub.advance(1)
    Window.SetMode("pin")
    local cover = Window.Cover("0:2")
    cover:GetScript("OnClick")(cover, "LeftButton")
    local _, picked = Window.Mode()
    eq(picked, "8002", "the sword, shown under Gear, can be picked for pinning")
    eq(#said, 0, "with nothing said about special bags")
    -- ... and pinned to a cell of the main part
    local main = Window.Cover("0:3") -- the hearthstone stays in the main part
    main:GetScript("OnClick")(main, "LeftButton")
    eq(ns.Data.Pins()["8002"], 1, "pinned to the cell clicked in the main part")
    -- A cell of a section is not a place for a pin
    cover = Window.Cover("0:1") -- linen cloth, under Professions
    cover:GetScript("OnClick")(cover, "LeftButton")
    local target = Window.Cover("1:1") -- runecloth, under Professions too
    target:GetScript("OnClick")(target, "LeftButton")
    check(#said == 1 and said[1]:find("main part") ~= nil, "a pin can't go into a section: " .. tostring(said[1]))
    eq(ns.Data.Pins()["8001"], nil, "and nothing was pinned there")
    Window.SetMode(nil)
    ns.Data.Unpin("8002")
    ns.settings.sections = false
    ns.Fire("SETTINGS")
    Stub.advance(1)
    ns.Print = print0

    -- ------------------------------------------------------------------ a change in combat, window closed
    Window.Hide()
    Stub.advance(1)
    check(Window.Cover("1:1"):IsShown(), "(bag 1's slots are laid out)")
    Stub.lockdown = true
    ns.Data.SetBagHidden(1, true)
    Stub.advance(1)
    check(Window.Cover("1:1"):IsShown(), "in combat nothing is moved")
    Stub.lockdown = false
    Stub.fire("PLAYER_REGEN_ENABLED")
    check(not Window.Cover("1:1"):IsShown(), "what changed in combat is laid out when combat ends, the window still closed")
    ns.Data.SetBagHidden(1, false)
    Stub.advance(1)

    -- ------------------------------------------------------------------ the bank: a visit ends
    Stub.openBank()
    Stub.advance(1)
    check(BankFrame:GetParent() ~= UIParent, "(the game's bank frame out of sight during the visit)")
    Stub.popupsHidden = {}
    Stub.closeBank()
    Stub.advance(1)
    eq(BankFrame:GetParent(), UIParent, "after the visit the game's frame is back under the game's parent")
    check(not BankFrame:IsShown(), "hidden, as the game left it")
    check(table.concat(Stub.popupsHidden, " "):find("CONFIRM_BUY_BANK_TAB", 1, true) ~= nil, "the game's bank questions are closed")
    -- The next visit starts as the first did: shown by the game under its own parent
    local shownUnder
    BankFrame:SetScript("OnShow", function(self) shownUnder = self:GetParent() end)
    Stub.openBank()
    Stub.advance(1)
    eq(shownUnder, UIParent, "the second visit's OnShow runs from the game's Show, not from Keepbag moving the frame")
    check(Bank.IsShown() and BankFrame:GetParent() ~= UIParent, "and Keepbag's bank stands in again")

    -- A slow answer is not a full bank: the stack still there after a step goes a moment later
    local use = C_Container.UseContainerItem
    C_Container.UseContainerItem = function(bag, slot, unit, bankType)
        if bankType == nil then return use(bag, slot, unit, bankType) end
        C_Timer.After(0.35, function() use(bag, slot, unit, bankType) end)
    end
    local chat = #Stub.chat
    Stub.alt = true
    Window.ButtonOf("1:1"):Click("RightButton")
    Stub.alt = false
    Stub.advance(3)
    C_Container.UseContainerItem = use
    local inBank = 0
    for slot = 1, 8 do
        if Stub.bags[6][slot] and Stub.bags[6][slot].id == 8004 then inBank = inBank + 1 end
    end
    eq(inBank, 2, "both stacks reach the bank though each answer took a third of a second")
    eq(#Stub.chat, chat, "and nothing is said about a full bank")
    check(not ns.Bags.Moving(), "the move is over")
    Stub.closeBank()
    Stub.advance(1)

    -- ------------------------------------------------------------------ the guild bank
    -- Tab 1 can't be viewed: the first tab that can be is shown, as the game's own does
    Stub.guildTab = 1
    Stub.popupsHidden = {}
    Stub.openGuild()
    Stub.advance(1)
    eq(ns.Bags.GuildTab(), 2, "the first tab this character may view is the one shown")
    Stub.sendGuildTab(2)
    Stub.advance(1)
    ns.Bags.SetGuildTab(3)
    Stub.sendGuildTab(3)
    Stub.advance(1)
    -- A guild leader's limit is "none": the tooltip caps it at what the bank holds
    GetGuildBankWithdrawMoney = function() return huge end
    eq(Window.WithdrawNote(), " (" .. Window.MoneyText(4567800) .. " left today)", "no limit: what the bank holds, as the game shows it")
    local lines = {}
    local add = GameTooltip.AddLine
    GameTooltip.AddLine = function(_, line) lines[#lines + 1] = line end
    Guild.moneyClick:GetScript("OnEnter")(Guild.moneyClick)
    GameTooltip.AddLine = add
    check(table.concat(lines, "|"):find("Right%-click to withdraw %(") ~= nil, "the money's tooltip shows it without an error")
    GetGuildBankWithdrawMoney = limit
    Stub.closeGuild()
    Stub.advance(1)
    check(table.concat(Stub.popupsHidden, " "):find("GUILDBANK_DEPOSIT", 1, true) ~= nil, "the guild bank's questions are closed when the visit ends")
    eq(GuildBankFrame:GetParent(), UIParent, "and the game's guild bank frame handed back")
    local copy = ns.db.guildBanks["Keepers - Testrealm"]
    check(copy.tabs[2].items ~= nil and copy.tabs[3].items ~= nil, "(two tabs seen and copied)")

    -- The next visit: the game has no tab list yet when the vault opens; it comes a moment later
    local tabs = Stub.guildTabs
    Stub.guildTabs = {}
    Stub.guildTab = 2
    Stub.openGuild()
    Stub.advance(0)
    eq(copy.count, 3, "no tabs for a moment: the count seen before is kept")
    Stub.guildTabs = tabs
    Stub.fire("GUILDBANK_UPDATE_TABS")
    Stub.sendGuildTab(2)
    Stub.advance(1)
    Stub.closeGuild()
    Stub.advance(1)
    copy = ns.db.guildBanks["Keepers - Testrealm"]
    check(copy.tabs[3] ~= nil and copy.tabs[3].items ~= nil and copy.tabs[3].items[2] ~= nil,
        "the copy of a tab not looked at this visit is still there")
    eq(copy.tabs[2].items[1].id, 8001, "and the tab looked at is copied afresh")
end

return T
