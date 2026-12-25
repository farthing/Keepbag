-- 0.10.0: the guild bank window. At the guild vault Keepbag's guild bank shows in place of the
-- game's (whose frame stays "shown" out of sight), one tab at a time as the game shows it; its
-- bag bar is the tab bar. The server sends a tab's items only when asked; each tab that arrives
-- is copied (the account's, per guild), so the window shows it anywhere as last seen.
local T = {}

function T.before()
    Stub.item(7001, { name = "Runecloth", quality = 1, class = 7 })
    Stub.item(7002, { name = "Arcanite Bar", quality = 2, class = 7 })
    Stub.item(7003, { name = "Major Healing Potion", quality = 1, class = 0, subclass = 1 })
    Stub.bags[0] = { size = 4 }
    Stub.put(0, 1, 7003)
    Stub.guildName = "Keepers"
    Stub.guildMoney = 4567800
    Stub.guildTabs = {
        { name = "Mats", icon = 134400, withdraw = 5, remaining = 3,
            items = { [1] = { id = 7001, count = 20 }, [4] = { id = 7002, count = 2 } } },
        { name = "Potions", icon = 134401, deposit = false, withdraw = 0,
            items = { [2] = { id = 7003, count = 5 } } },
        { name = "Officers", icon = 134402, viewable = false, items = {} },
    }
    -- (taken as protected, like the bank's: refused when an addon put the question)
    StaticPopupDialogs.CONFIRM_BUY_GUILDBANK_TAB = { OnAccept = function()
        if Stub.popupByGame then
            Stub.calls.BuyGuildTab = true
        else
            Stub.calls.BuyGuildRefused = (Stub.calls.BuyGuildRefused or 0) + 1
        end
    end }
    StaticPopupDialogs.GUILDBANK_DEPOSIT = { OnAccept = function() Stub.calls.GuildDeposit = true end }
    StaticPopupDialogs.GUILDBANK_WITHDRAW = { OnAccept = function() Stub.calls.GuildWithdraw = true end }
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Guild, Bags = ns.GuildWindow, ns.Window
    check(Guild ~= nil and Guild ~= ns.BankWindow, "a guild bank window of its own")
    eq(ns.settings.guildTakeOver, true, "Keepbag's guild bank at the vault, by default")
    eq(ns.Bags.GuildKey(), "Keepers - Testrealm", "the guild, by name and realm")

    -- Before any visit: the window says so
    SlashCmdList.KEEPBAG("guild")
    Stub.advance(1)
    check(Guild.IsShown(), "/kb guild opens it")
    local _, _, status = Guild.FooterTexts()
    eq(status, "Visit your guild bank to see it here", "nothing seen yet")
    Guild.Hide()
    Stub.advance(1)

    -- At the vault: Keepbag's guild bank, the game's out of sight; the bags open with it
    Stub.openGuild()
    Stub.advance(1)
    check(Guild.IsShown(), "the guild bank window opens at the vault")
    check(Bags.IsShown(), "and the bags with it")
    check(GuildBankFrame:IsShown() and GuildBankFrame:GetParent() ~= UIParent, "the game's frame shown, out of sight")
    check(GuildBankFrame:GetScript("OnHide") == nil, "its OnHide (which ends the visit) taken off")
    check(Stub.queried and Stub.queried[1] == 1, "the tab shown is asked for")
    eq(#Guild.Cells(), 98, "a whole tab: 98 cells")
    check(Guild.Cells()[1].slot.item == nil, "its items not there before the game sends them")
    check(ns.db.guildBanks["Keepers - Testrealm"].tabs[1].items == nil, "nothing copied before they come")
    Stub.sendGuildTab(1)
    Stub.advance(1)
    local cells = Guild.Cells()
    eq(cells[1].slot.item and cells[1].slot.item.count, 20, "the runecloth in slot 1")
    eq(cells[4].slot.item and cells[4].slot.item.id, 7002, "the arcanite in slot 4")
    eq(cells[1].slot.key, "guild:1", "the slots by number")
    local free, money, status2 = Guild.FooterTexts()
    eq(free, "96/98 free", "the tab's free count")
    eq(money, ns.Window.MoneyText(4567800), "the guild's money")
    eq(status2, "Mats: at the guild bank", "the tab, at the guild bank")
    local copy = ns.db.guildBanks["Keepers - Testrealm"]
    eq(copy.tabs[1].items[4].id, 7002, "the tab copied when it came")
    eq(copy.money, 4567800, "and the money")
    eq(copy.count, 3, "and how many tabs")

    -- Clicks as the game's own: right to the bags, left to pick up
    local button = Guild.ButtonOf("guild:1")
    check(button and button.plain and not button.copy, "a guild bank slot's own button")
    button:Click("RightButton")
    eq(Stub.guildMoves and Stub.guildMoves[1], "store 1:1", "a right click moves it to the bags")
    button:Click("LeftButton")
    eq(Stub.guildMoves[2], "pickup 1:1", "a left click picks it up")
    Stub.cursorKind, Stub.cursorAmount = "money", 500
    button:Click("LeftButton")
    check(Stub.cursorKind == nil, "money on the cursor goes in (and the cursor is cleared)")

    -- The tab bar: tabs in order, the one shown underlined, one this character can't view greyed
    local first, second, third = Guild.TabButton(1), Guild.TabButton(2), Guild.TabButton(3)
    check(first and second and third, "a button per tab")
    check(first.line:IsShown() and not second.line:IsShown(), "the tab shown underlined")
    eq(first.icon.texture, 134400, "the tab's own picture")
    check(third.icon.desaturated, "a tab this character can't view greyed")
    check(Guild.TabButton(4) == nil, "no tab to buy for a member")
    third:Click("LeftButton")
    eq(Stub.guildTab, 1, "a tab that can't be viewed isn't shown")
    second:Click("LeftButton")
    Stub.advance(1)
    eq(Stub.guildTab, 2, "a click shows another tab")
    eq(Stub.queried[#Stub.queried], 2, "and asks the game for it")
    Stub.sendGuildTab(2)
    Stub.advance(1)
    eq(Guild.Cells()[2].slot.item and Guild.Cells()[2].slot.item.id, 7003, "the potions tab shown")
    local _, _, status3 = Guild.FooterTexts()
    eq(status3, "Potions: at the guild bank", "its name below")

    -- Pins: per tab
    ns.Data.Pin("7003", 10, "guild:Keepers - Testrealm:2")
    Stub.advance(1)
    eq(Guild.Cells()[10].slot.key, "guild:2", "the pinned potions in their cell")
    check(next(ns.Data.Pins("guild:Keepers - Testrealm:1")) == nil, "the other tab's pins untouched")
    check(ns.Data.Pins()["7003"] == nil, "and the bags'")

    -- No sort: the game has none for the guild bank
    check(Guild.Sort ~= nil, "Sort is there")
    Guild.Sort()

    -- The money: click to deposit, right-click to withdraw, the game's own questions
    Guild.moneyClick:Click("LeftButton")
    eq(Stub.popup, "GUILDBANK_DEPOSIT", "a click to deposit")
    Guild.moneyClick:Click("RightButton")
    eq(Stub.popup, "GUILDBANK_WITHDRAW", "a right click to withdraw")

    -- 0.10.18: the same as two buttons left of the money, at the guild bank: up to deposit, down
    -- to withdraw, each with its word as the tooltip
    local deposit, withdraw = Guild.depositButton, Guild.withdrawButton
    check(deposit and deposit:IsShown(), "a Deposit arrow at the guild bank")
    check(withdraw and withdraw:IsShown(), "and a Withdraw arrow")
    eq(deposit.tooltip, "Deposit", "its tooltip says Deposit")
    eq(withdraw.tooltip, "Withdraw", "its tooltip says Withdraw")
    check(tostring(deposit.glyph.texture):find("MoneyArrow", 1, true) ~= nil, "the arrow picture: " .. tostring(deposit.glyph.texture))
    local dc, wc = deposit.glyph.texCoord or { 0, 1, 0, 1 }, withdraw.glyph.texCoord
    check(dc[3] < dc[4], "Deposit's arrow points up, as drawn")
    check(wc and wc[3] > wc[4], "Withdraw's is upside down: pointing down")
    -- 0.10.20: the arrows are white, as drawn (the owner chose that over gold and red)
    check(deposit.glyph.vertex == nil and withdraw.glyph.vertex == nil, "neither arrow is coloured")
    Stub.popup = nil
    deposit:Click("LeftButton")
    eq(Stub.popup, "GUILDBANK_DEPOSIT", "Deposit asks the game's question")
    eq(Stub.popupsHidden[#Stub.popupsHidden], "GUILDBANK_WITHDRAW", "and takes the other question away")
    withdraw:Click("LeftButton")
    eq(Stub.popup, "GUILDBANK_WITHDRAW", "Withdraw asks the game's question")
    eq(Stub.popupsHidden[#Stub.popupsHidden], "GUILDBANK_DEPOSIT", "and takes the other question away")
    eq(withdraw.alpha, 1, "Withdraw is not dimmed when money can be taken")
    -- A rank that may take no money: dimmed, the click asks nothing, the tooltip says why
    local can, limit = CanWithdrawGuildBankMoney, GetGuildBankWithdrawMoney
    CanWithdrawGuildBankMoney = function() return false end
    ns.Fire("GUILD")
    Stub.advance(1)
    check(withdraw:IsShown(), "Withdraw stays in its place for a rank that can't take money")
    eq(withdraw.alpha, 0.45, "dimmed")
    check(withdraw.tooltip:find("rank", 1, true) ~= nil, "the tooltip says why: " .. withdraw.tooltip)
    Stub.popup = nil
    withdraw:Click("LeftButton")
    eq(Stub.popup, nil, "and a click asks nothing")
    Guild.moneyClick:Click("RightButton")
    eq(Stub.popup, nil, "nor a right click on the money")
    -- Today's allowance used up
    CanWithdrawGuildBankMoney = can
    GetGuildBankWithdrawMoney = function() return 0 end
    ns.Fire("GUILD")
    Stub.advance(1)
    eq(withdraw.alpha, 0.45, "dimmed with nothing left today")
    check(withdraw.tooltip:find("today", 1, true) ~= nil, "the tooltip says so: " .. withdraw.tooltip)
    withdraw:Click("LeftButton")
    eq(Stub.popup, nil, "a click asks nothing")
    GetGuildBankWithdrawMoney = limit
    ns.Fire("GUILD")
    Stub.advance(1)
    eq(withdraw.alpha, 1, "bright again with an allowance")

    -- Alt + right-click (0.10.1): every stack in the tab to the bags, and back
    Guild.TabButton(1):Click("LeftButton")
    Stub.advance(1)
    local mats = Stub.guildTabs[1].items
    mats[7], mats[9] = { id = 7001, count = 20 }, { id = 7001, count = 15 }
    Stub.fire("GUILDBANKBAGSLOTS_CHANGED")
    Stub.advance(1)
    local function InTab(id)
        local n = 0
        for _, c in pairs(mats) do if c.id == id then n = n + 1 end end
        return n
    end
    local function InBags(id)
        local n = 0
        for slot = 1, Stub.bags[0].size do
            local c = Stub.bags[0][slot]
            if c and c.id == id then n = n + 1 end
        end
        return n
    end
    local before = InBags(7001)
    check(InTab(7001) == 2, "two stacks of runecloth in the tab")
    Stub.alt = true
    Guild.ButtonOf("guild:7"):Click("RightButton")
    Stub.alt = false
    check(InTab(7001) == 1, "one stack at a time (the guild bank is slow)")
    Stub.advance(2)
    check(InTab(7001) == 0 and InBags(7001) == before + 2, "Alt + right-click: both stacks out to the bags")
    local bagKey
    for slot = 1, Stub.bags[0].size do
        local c = Stub.bags[0][slot]
        if not bagKey and c and c.id == 7001 then bagKey = "0:" .. slot end
    end
    Stub.alt = true
    Bags.ButtonOf(bagKey):Click("RightButton")
    Stub.alt = false
    Stub.advance(3)
    check(InBags(7001) == 0 and InTab(7001) == before + 2, "and from the bags all into the tab shown")
    check(not ns.Bags.Moving(), "done")
    Guild.TabButton(2):Click("LeftButton")
    Stub.advance(1)

    -- 0.14.0: a right click on a tab opens the game's picker for its name and icon
    local picker = GuildBankPopupFrame
    local function Says(button)
        local lines, add = {}, GameTooltip.AddLine
        GameTooltip.AddLine = function(_, text) lines[#lines + 1] = tostring(text) end
        button:GetScript("OnEnter")(button)
        GameTooltip.AddLine = add
        button:GetScript("OnLeave")(button)
        return table.concat(lines, " "):find("Right-click to change its name and icon", 1, true) ~= nil
    end
    check(not Says(Guild.TabButton(1)), "no word of it for a rank that may not")
    Guild.TabButton(1):Click("RightButton")
    check(not picker:IsShown() and Stub.guildTab == 2, "and its right click does nothing")
    Stub.canEditTabs = true
    check(Says(Guild.TabButton(1)), "the tooltip tells a rank that may")
    Guild.TabButton(1):Click("RightButton")
    Stub.advance(1)
    eq(Stub.guildTab, 1, "a right click shows the tab")
    check(picker:IsVisible() and picker:GetParent() == UIParent, "and the game's picker, in sight")
    eq(picker.name, "Mats", "filled with that tab's name")
    eq(picker.mode, 2, "editing")
    picker.name, picker.icon = "Cloth", 135000
    picker:OkayButton_OnClick()
    Stub.advance(1)
    eq(Guild.TabButton(1).icon.texture, 135000, "the new icon on the tab bar")
    local _, _, renamed = Guild.FooterTexts()
    eq(renamed, "Cloth: at the guild bank", "the new name below")
    eq(ns.db.guildBanks["Keepers - Testrealm"].tabs[1].icon, 135000, "and in the copy")
    check(picker:GetParent() == GuildBankFrame and not picker:IsShown(), "the picker back in the game's frame")
    Guild.TabButton(1):Click("RightButton")
    check(picker:IsVisible(), "(open again)")
    Guild.TabButton(2):Click("LeftButton")
    Stub.advance(1)
    check(not picker:IsShown() and picker:GetParent() == GuildBankFrame, "another tab shown closes it")
    eq(Stub.guildTabs[2].name, "Potions", "and nothing was written to that tab")
    Guild.TabButton(1):Click("RightButton")
    Guild.TabButton(2):Click("RightButton")
    Stub.advance(1)
    check(picker:IsVisible() and picker.name == "Potions", "a right click on another tab moves it there")
    Guild.TabButton(3):Click("RightButton")
    eq(Stub.guildTab, 2, "a tab that can't be viewed: nothing")
    picker:Hide()

    -- The guild leader can buy the next tab
    Stub.guildLeader = true
    ns.Fire("GUILD")
    Stub.advance(1)
    local buy = Guild.TabButton(4)
    check(buy and buy.forSale, "the next tab for sale to the guild leader")
    -- (0.12.3) the click goes to the game's own Purchase button, borrowed from its frame and
    -- lying unseen over the slot: the question then comes from the game's code, not Keepbag's
    local page = GuildBankFrame.BuyInfo
    local game = page.PurchaseButton
    check(game:GetParent() == buy and game:GetAlpha() == 0 and game:IsVisible(), "the game's Purchase button lies unseen over the slot")
    game.disabled = true
    ns.Fire("GUILD")
    Stub.advance(1)
    check(not game.disabled, "kept enabled there (the game greys it only on its own page)")
    game:Click("LeftButton")
    eq(Stub.popup, "CONFIRM_BUY_GUILDBANK_TAB", "the game's question to buy it")
    check(Stub.popupByGame and Stub.calls.BuyGuildTab, "asked by the game's code, and so bought")
    eq(Stub.calls.BuyGuildRefused, nil, "nothing refused")
    local said = {}
    function GameTooltip:AddLine(text) said[#said + 1] = tostring(text) end
    game:GetScript("OnEnter")(game)
    GameTooltip.AddLine = nil
    check(table.concat(said, " "):find("Buy a new guild bank tab", 1, true) ~= nil, "the slot's own tooltip under the mouse")
    -- No tab for sale any more: the button is back in the game's frame as it was
    Stub.guildLeader = false
    ns.Fire("GUILD")
    Stub.advance(1)
    check(game:GetParent() == page and game:GetAlpha() == 1, "the game's button handed back when the slot goes")
    eq(game:GetNumPoints(), 1, "at its one place")
    local point, relative, _, x = game:GetPoint(1)
    check(point == "LEFT" and relative == page and x == 12, "where it was")
    eq(table.concat({ game:GetSize() }, "x"), "124x21", "at its own size")
    -- ... and when the window closes with the slot still there
    Stub.guildLeader = true
    ns.Fire("GUILD")
    Stub.advance(1)
    check(game:GetParent() == Guild.TabButton(4), "(lent again)")

    Guild.TabButton(2):Click("RightButton")
    check(picker:IsVisible(), "the picker open as the window closes")
    -- Closing the window ends the visit; the bags it opened close too
    Guild.Hide()
    Stub.advance(1)
    eq(Stub.calls.CloseGuildBankFrame, 1, "the visit ended the game's way")
    check(not ns.Bags.AtGuild(), "away from the guild bank")
    check(not picker:IsShown() and picker:GetParent() == GuildBankFrame, "the picker closed with it")
    Stub.canEditTabs = false
    check(GuildBankFrame.BuyInfo.PurchaseButton:GetParent() == GuildBankFrame.BuyInfo, "the game's Purchase button handed back with the window closed")
    Stub.guildLeader = false
    check(not Bags.IsShown(), "the bags it opened are closed")
    check(Stub.calls.GuildOnHide == nil, "the game's OnHide never ran")

    -- Anywhere else: each tab as last seen
    SlashCmdList.KEEPBAG("guild")
    Stub.advance(1)
    local away = Guild.Cells()
    check(away[10] and away[10].slot.copy, "the copy's cells")
    eq(away[10].slot.item and away[10].slot.item.id, 7003, "the potions tab as last seen (the tab last shown), pinned still")
    local _, kept, seen = Guild.FooterTexts()
    eq(kept, ns.Window.MoneyText(Stub.guildMoney), "the money as last seen (with the 500 put in)")
    check(not Guild.depositButton:IsShown() and not Guild.withdrawButton:IsShown(), "no Deposit or Withdraw button on the copy")
    check(tostring(seen):find("^Potions: as last seen") ~= nil, "it says so: " .. tostring(seen))
    Guild.TabButton(1):Click("LeftButton")
    Stub.advance(1)
    eq(Guild.Cells()[4].slot.item and Guild.Cells()[4].slot.item.id, 7002, "another tab as last seen")
    local count = #Stub.guildMoves
    Guild.ButtonOf("copy:guild:4"):Click("RightButton")
    eq(#Stub.guildMoves, count, "the copy can't be clicked out")
    Guild.Hide()
    Stub.advance(1)
    eq(Stub.calls.CloseGuildBankFrame, 1, "closing the copy ends no visit")

    -- Another character of the same guild sees the same copy (the account's)
    eq(ns.db.guildBanks["Keepers - Testrealm"].tabs[2].items[2].id, 7003, "kept on the account")

    -- A lower rank at the vault doesn't shut a tab's copy (0.14.2). The tab list kept is the
    -- last visitor's: a character whose rank may not view Potions marked it so, and away it was
    -- greyed for every character, its contents still kept. Away, a tab with a copy can be shown.
    local function Holds(id)
        for _, cell in ipairs(Guild.Cells()) do
            if cell.slot and cell.slot.item and cell.slot.item.id == id then return true end
        end
        return false
    end
    Stub.guildTabs[2].viewable = false
    Stub.openGuild()
    Stub.advance(1)
    check(Guild.TabButton(2).icon.desaturated, "at the vault: greyed for a rank that can't view it")
    Guild.Hide()
    Stub.advance(1)
    check(not ns.Bags.AtGuild(), "away again")
    local potions = ns.db.guildBanks["Keepers - Testrealm"].tabs[2]
    check(potions.viewable == false and potions.items[2].id == 7003, "its copy kept through that visit")
    SlashCmdList.KEEPBAG("guild")
    Stub.advance(1)
    check(not Guild.TabButton(2).icon.desaturated, "away: a tab with a copy is not greyed")
    check(Guild.TabButton(3).icon.desaturated, "away: a tab nobody saw into stays greyed")
    Guild.TabButton(2):Click("LeftButton")
    Stub.advance(1)
    check(Holds(7003), "and a click shows it, as last seen")
    Guild.TabButton(3):Click("LeftButton")
    Stub.advance(1)
    check(Holds(7003), "a click on the greyed one changes nothing")
    Guild.Hide()
    Stub.advance(1)
    Stub.guildTabs[2].viewable = nil

    -- Switched off: the game's own guild bank
    ns.settings.guildTakeOver = false
    Stub.openGuild()
    Stub.advance(1)
    check(not Guild.IsShown(), "Keepbag's guild bank stays closed")
    check(GuildBankFrame:GetParent() == UIParent and GuildBankFrame:GetScript("OnHide") ~= nil, "the game's as it was")
    Stub.closeGuild()
end

return T
