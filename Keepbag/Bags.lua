-- Keepbag: what is in the bags. Reads every slot of the backpack and the bags worn, and tells the
-- other files when that changed (BAGS). Creates no frames that show.
local _, ns = ...
local Util = ns.Util

local Bags = {}
ns.Bags = Bags

-- The keyring's bag number (Forever has a keyring, shown when C_ActionBar.ShouldShowKeyring())
Bags.KEYRING = (Enum and Enum.BagIndex and Enum.BagIndex.Keyring) or KEYRING_CONTAINER or -2

local function HasKeyring()
    if C_ActionBar and C_ActionBar.ShouldShowKeyring then
        local ok, shown = pcall(C_ActionBar.ShouldShowKeyring)
        return ok and shown and true or false
    end
    -- The Classic clients that have a keyring (0.13.0): it shows once the character holds a key,
    -- as the game's own key ring button does (HasKey; Mists of Pandaria Classic has neither)
    if HasKey then
        local ok, has = pcall(HasKey)
        return ok and has and true or false
    end
    return false
end

-- ---------------------------------------------------------------------------------------------
-- The bank (0.9.0; remade for Forever's real bank in 0.9.2). Forever's bank is the modern one
-- (Gethe/wow-ui-source branch forever: Camelot\BankFrame.lua on Mainline's BankPanel; not the
-- Vanilla bank 0.9.0 was written for, whose container -1 is the KEYRING here). Its slots are
-- "bank tabs", containers CharacterBankTab_1 (6) on: tab 1 is the bank's own slots, each further
-- tab is a bank bag slot (C_Bank.ShouldUsePlayerBagsInBank), whose bag item sits in container
-- Characterbanktab (-2) at that tab's number. C_Bank says how many tabs there can be and how
-- many are bought; the next one is bought with the game's CONFIRM_BUY_BANK_TAB question.
-- Each visit is copied to KeepbagCharDB.bank, so the bank window can show it anywhere,
-- read-only ("as last seen").
-- ---------------------------------------------------------------------------------------------
local BagIndex = Enum and Enum.BagIndex or {}
Bags.BANK_TYPE = (Enum and Enum.BankType and Enum.BankType.Character) or 0
Bags.BANK = BagIndex.CharacterBankTab_1 or 6 -- tab 1: the bank's own slots
Bags.BANK_BAGS = BagIndex.Characterbanktab or -2 -- the bank's bags themselves, slot n for tab n

-- The Classic clients (0.13.0: Classic Era, The Burning Crusade Classic, Wrath, Mists) have the
-- bank the game had before bank tabs (their Blizzard_UIPanels_Game Vanilla\BankFrame.lua and
-- TBC\BankFrame.lua): the bank's own slots are container Bank (-1), and each bank bag slot is a
-- container of its own after the bags worn (NUM_BAG_SLOTS + 1 on, as that file counts them),
-- whose bag item sits in an inventory slot of the character. GetNumBankSlots says how many bag
-- slots are bought, and the next is bought with the question CONFIRM_BUY_BANK_SLOT. Keepbag
-- keeps its own words for it: "tab" 1 is the bank's own slots, tab n + 1 is bank bag slot n.
-- Written against those clients' interface source; not run in any of them.
Bags.OLD_BANK = BagIndex.CharacterBankTab_1 == nil and GetNumBankSlots ~= nil
if Bags.OLD_BANK then
    Bags.BANK = BagIndex.Bank or BANK_CONTAINER or -1
    Bags.BANK_BAGS = nil
end
local function CarriedLast() return NUM_BAG_SLOTS or 4 end
local function OldBagSlots() return NUM_BANKBAGSLOTS or 6 end

local atBank = false
function Bags.AtBank() return atBank end

local function BankCall(name, ...)
    local fn = C_Bank and C_Bank[name]
    if not fn then return nil end
    local ok, value = pcall(fn, ...)
    if ok then return value end
end

-- ---------------------------------------------------------------------------------------------
-- The bank's copies (0.10.12). Every character's last visit is kept for the whole account:
-- KeepbagDB.banks["Name - Realm"] = { seen, name, realm, max, bought, money, bags, items }, so
-- one character can look into another's bank, as that character last saw it, read-only (the
-- owner: "can we add to the bank button the option to view other characters' bank as well?").
-- Up to 0.10.11 the copy was the character's own (KeepbagCharDB.bank), which no other
-- character can read: it moves over the first time that character logs in.
-- ---------------------------------------------------------------------------------------------
local viewing -- another character's key while their bank is the one shown; nil for one's own

-- This character, "Name - Realm"; nil while the game doesn't know the name yet
function Bags.Me()
    local name = UnitName and UnitName("player")
    if type(name) ~= "string" or name == "" or name == UNKNOWNOBJECT then return nil end
    return name .. " - " .. (GetRealmName and GetRealmName() or "")
end

local function Banks()
    if not ns.db then return {} end
    ns.db.banks = type(ns.db.banks) == "table" and ns.db.banks or {}
    return ns.db.banks
end

local function NameOf(key)
    local name, realm = tostring(key):match("^(.-) %- (.*)$")
    return name or tostring(key), realm or ""
end

-- This character's copy (the old one moved over on the way)
local function OwnCopy()
    if not ns.char then return nil end
    local me = Bags.Me()
    if not me then return ns.char.bank end
    local banks = Banks()
    local old = ns.char.bank
    if type(old) == "table" then
        if type(banks[me]) ~= "table" or (banks[me].seen or 0) <= (old.seen or 0) then banks[me] = old end
        ns.char.bank = nil
    end
    local copy = banks[me]
    if type(copy) ~= "table" then return nil end
    if not copy.name then copy.name, copy.realm = NameOf(me) end
    return copy
end

-- The copy the bank window shows when it isn't the bank itself: this character's, or the
-- copy of the character picked
function Bags.BankCopy()
    if viewing then
        local copy = Banks()[viewing]
        return type(copy) == "table" and copy or nil
    end
    return OwnCopy()
end

-- Whose bank is on show: another character's key, or nil for one's own
function Bags.Viewing() return viewing end

-- Whether the bank window shows the bank itself: at a banker, and one's own
function Bags.BankLive() return atBank and not viewing end

-- The characters whose bank can be shown: this one first, then the others by name. Each
-- { key, name, realm, me, seen }.
function Bags.BankCharacters()
    local me = Bags.Me()
    OwnCopy()
    local list = {}
    for key, copy in pairs(Banks()) do
        if key ~= me and type(copy) == "table" then
            local name, realm = NameOf(key)
            list[#list + 1] = { key = key, name = copy.name or name, realm = copy.realm or realm, seen = copy.seen }
        end
    end
    table.sort(list, function(a, b)
        if a.name ~= b.name then return a.name < b.name end
        return a.key < b.key
    end)
    if me then
        local name, realm = NameOf(me)
        local own = Banks()[me]
        table.insert(list, 1, { key = me, name = name, realm = realm, me = true, seen = type(own) == "table" and own.seen or nil })
    end
    return list
end

-- Shows another character's bank in the bank window (a key from BankCharacters), or one's own
-- again (nil, or one's own key). Lasts until the game is left or a banker is visited.
function Bags.ViewBank(key)
    local new
    if key and key ~= Bags.Me() and type(Banks()[key]) == "table" then new = key end
    if new == viewing then return end
    viewing = new
    ns.Fire("BANK", "view")
end

-- Forgets a character's copy (one that was deleted or renamed); never one's own
function Bags.ForgetBank(key)
    if not key or key == Bags.Me() or Banks()[key] == nil then return false end
    Banks()[key] = nil
    if viewing == key then
        viewing = nil
    end
    ns.Fire("BANK", "view")
    return true
end

-- How many tabs the bank can have (bought or not), as the game says or as last seen
function Bags.BankTabs()
    if Bags.OLD_BANK then
        local seen = viewing and Bags.BankCopy()
        return seen and seen.max or (1 + OldBagSlots())
    end
    local copy = Bags.BankCopy()
    local max = not viewing and BankCall("FetchMaxNumBankTabs", Bags.BANK_TYPE) or nil
    if (not max or max == 0) and copy then max = copy.max end
    if not max or max == 0 then max = 6 end
    return max
end

-- How many tabs are bought (at the bank as the game says, away as last seen)
function Bags.BankBought()
    if atBank and not viewing then
        if Bags.OLD_BANK then
            local ok, slots = pcall(GetNumBankSlots)
            if ok and type(slots) == "number" then return 1 + slots end
        end
        local bought = BankCall("FetchNumPurchasedBankTabs", Bags.BANK_TYPE)
        if bought then return bought end
    end
    local copy = Bags.BankCopy()
    return copy and copy.bought or 0
end

-- The container of a tab (1: the bank's own slots; further ones: the bank bag slots)
function Bags.BankBag(tab)
    if Bags.OLD_BANK then
        if tab == 1 then return Bags.BANK end
        return CarriedLast() + tab - 1
    end
    return Bags.BANK + tab - 1
end

-- A bank bag slot's tab number (1 for the bank's own slots), from its container
function Bags.BankTab(bag)
    if Bags.OLD_BANK then
        if bag == Bags.BANK then return 1 end
        return bag - CarriedLast() + 1
    end
    return bag - Bags.BANK + 1
end

-- The character's inventory slot a bank bag sits in (the Classic clients' bank), or nil
function Bags.BankBagInventorySlot(bag)
    if not Bags.OLD_BANK or bag == Bags.BANK then return nil end
    if not (C_Container and C_Container.ContainerIDToInventoryID) then return nil end
    local ok, slot = pcall(C_Container.ContainerIDToInventoryID, bag)
    return ok and slot or nil
end

-- A bank bag taken from its slot or put into it, with what the mouse holds (at the bank)
function Bags.BankBagPickup(bag, drop)
    if Bags.OLD_BANK then
        local slot = Bags.BankBagInventorySlot(bag)
        if not slot then return end
        if drop then
            if PutItemInBag then pcall(PutItemInBag, slot) end
        elseif PickupBagFromSlot then
            pcall(PickupBagFromSlot, slot)
        end
        return
    end
    C_Container.PickupContainerItem(Bags.BANK_BAGS, Bags.BankTab(bag))
end

-- What the next bank bag slot costs (at the bank), or nil where the game doesn't say
function Bags.BankSlotCost()
    if Bags.OLD_BANK then
        if not (GetBankSlotCost and GetNumBankSlots) then return nil end
        local ok, cost = pcall(function() return GetBankSlotCost((GetNumBankSlots())) end)
        return ok and tonumber(cost) or nil
    end
    local ok, next = pcall(function() return C_Bank.FetchNextPurchasableBankTabData(Bags.BANK_TYPE) end)
    return ok and next and tonumber(next.tabCost) or nil
end

-- The bag put in a bank bag slot (at the bank): its picture and link, or nil
function Bags.BankBagItem(bag)
    local tab = Bags.BankTab(bag)
    if tab <= 1 then return nil end
    if Bags.OLD_BANK then
        local slot = Bags.BankBagInventorySlot(bag)
        if not slot then return nil end
        local icon = GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        if icon or link then return icon, link end
        return nil
    end
    local get = C_Container and C_Container.GetContainerItemInfo
    if get then
        local ok, info = pcall(get, Bags.BANK_BAGS, tab)
        if ok and type(info) == "table" and (info.iconFileID or info.hyperlink) then
            return info.iconFileID, info.hyperlink
        end
    end
    if C_Item and C_Item.GetItemIcon and ItemLocation and ItemLocation.CreateFromBagAndSlot then
        local ok, icon = pcall(function()
            local location = ItemLocation:CreateFromBagAndSlot(Bags.BANK_BAGS, tab)
            if location.IsValid and not location:IsValid() then return nil end
            return C_Item.GetItemIcon(location)
        end)
        if ok and icon then return icon, nil end
    end
end

-- The money kept in the bank, where the game's bank takes money (its own, or else the warband
-- bank's): amount, or nil where it takes none. Away, as last seen.
function Bags.BankMoney()
    if Bags.OLD_BANK then return nil end -- (that bank takes no money)
    if not atBank or viewing then
        local copy = Bags.BankCopy()
        return copy and copy.money
    end
    local types = { Bags.BANK_TYPE, Enum and Enum.BankType and Enum.BankType.Account or 2 }
    for _, bankType in ipairs(types) do
        if BankCall("DoesBankTypeSupportMoneyTransfer", bankType) and BankCall("CanViewBank", bankType) ~= false then
            return BankCall("FetchDepositedMoney", bankType)
        end
    end
end

-- The bags Keepbag shows. where "bags" (the default): the backpack (0), the bags worn (1 to 4,
-- and the reagent bag where the client has one) and the keyring where it has one. where
-- "bank": the bank's own slots, then each bank bag slot (bought or not).
function Bags.List(where)
    local list = {}
    if where == "bank" then
        for tab = 1, Bags.BankTabs() do list[#list + 1] = Bags.BankBag(tab) end
        return list
    end
    local last = NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4
    for bag = 0, last do list[#list + 1] = bag end
    if HasKeyring() then list[#list + 1] = Bags.KEYRING end
    return list
end

-- Whether a bag is one of the bank's (its own slots or a bank bag)
function Bags.IsBank(bag)
    if type(bag) ~= "number" then return false end
    if Bags.OLD_BANK and bag ~= Bags.BANK and bag <= CarriedLast() then return false end
    local tab = Bags.BankTab(bag)
    return tab >= 1 and tab <= Bags.BankTabs()
end

-- Right-click at the bank, on an item in the bags or the bank: into the bank, or back into the
-- bags. As Bagnon does it (BagBrother core\classes\containerItem.lua, Item:PreClick; CREDITS.md):
-- with the game's bank frame out of sight its own click doesn't reach the bank, so Keepbag
-- says which bank (the character's) itself.
function Bags.UseAtBank(bag, slot)
    -- (the Classic clients' own right click moves the item whichever frame shows: never twice)
    if Bags.OLD_BANK then return false end
    if not atBank or not (C_Container and C_Container.UseContainerItem) then return false end
    C_Container.UseContainerItem(bag, slot, nil, Bags.BANK_TYPE)
    return true
end

-- ---------------------------------------------------------------------------------------------
-- Kinds of bag. Special bags take only some items: the window tints their empty cells so it
-- shows where what can go. The game tells a bag's kind by its "family" (the second value of
-- C_Container.GetContainerNumFreeSlots): 0 for a normal bag, otherwise flags of what it takes.
-- ---------------------------------------------------------------------------------------------
Bags.KINDS = {
    -- in the order the sort puts their empty cells, with their name for the screen
    { key = "normal", name = "Bag" },
    { key = "reagent", name = "Reagent bag" },
    { key = "profession", name = "Profession bag" },
    { key = "soul", name = "Soul bag" },
    { key = "quiver", name = "Quiver" },
    { key = "ammo", name = "Ammo pouch" },
    { key = "keyring", name = "Keyring" },
}
Bags.KIND_RANK = {}
for rank, kind in ipairs(Bags.KINDS) do Bags.KIND_RANK[kind.key] = rank end

function Bags.Kind(bag)
    if bag == Bags.KEYRING then return "keyring" end
    if bag == Bags.BANK then return "normal" end
    -- Away from the bank (or with another character's on show), a bank bag's kind as last seen
    if Bags.IsBank(bag) and (not atBank or viewing) then
        local copy = Bags.BankCopy()
        local seen = copy and copy.bags and copy.bags[bag]
        return seen and seen.kind or "normal"
    end
    local reagent = (Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag) or 5
    if NUM_REAGENTBAG_SLOTS and NUM_REAGENTBAG_SLOTS > 0 and bag == reagent then return "reagent" end
    if bag == 0 then return "normal" end
    local family = 0
    if C_Container and C_Container.GetContainerNumFreeSlots then
        local ok, _, kind = pcall(C_Container.GetContainerNumFreeSlots, bag)
        if ok and type(kind) == "number" then family = kind end
    end
    if family == 0 then return "normal" end
    local function Has(flag) return math.floor(family / flag) % 2 == 1 end
    if Has(1) then return "quiver" end      -- arrows
    if Has(2) then return "ammo" end        -- bullets
    if Has(4) then return "soul" end        -- soul shards
    if Has(256) then return "keyring" end   -- keys
    return "profession"                     -- herbs, enchanting, mining, gems, leather ...
end

function Bags.KindName(kind)
    for _, entry in ipairs(Bags.KINDS) do
        if entry.key == kind then return entry.name end
    end
    return "Bag"
end

-- Items read while the game didn't have their details yet (no name): { [item id] = true }.
-- GET_ITEM_INFO_RECEIVED for one of these is a change to show; for any other item it is not
-- (see "Watching the bags").
local awaited = {}

local function Info(bag, slot)
    local get = C_Container and C_Container.GetContainerItemInfo
    if not get then return nil end
    local ok, info = pcall(get, bag, slot)
    if ok and type(info) == "table" and info.itemID then return info end
end

-- Everything known about the item in a slot, for sorting and marking, or nil for an empty slot
local function Item(bag, slot)
    local info = Info(bag, slot)
    if not info then return nil end
    local id, link = info.itemID, info.hyperlink
    local item = {
        id = id,
        link = link,
        key = Util.ItemKey(link, id),
        count = info.stackCount or 1,
        quality = info.quality,
        icon = info.iconFileID,
        locked = info.isLocked,
        bound = info.isBound,
        noValue = info.hasNoValue,
    }
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, equipLoc, _, class, subclass = C_Item.GetItemInfoInstant(id)
        item.class, item.subclass, item.equipLoc = class, subclass, equipLoc
    end
    if C_Item and C_Item.GetItemInfo then
        -- (nil until the game has the item's details; it sends GET_ITEM_INFO_RECEIVED then)
        local name, _, quality, level = C_Item.GetItemInfo(link or id)
        item.name, item.level = name, level
        item.quality = item.quality or quality
        if not name then awaited[id] = true end
    end
    -- A quest item, or one that starts a quest: its border is drawn in the quest colour
    if C_Container.GetContainerItemQuestInfo then
        local ok, quest = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
        if ok and type(quest) == "table" then
            item.quest = (quest.isQuestItem or quest.questID) and true or false
        end
    end
    item.readable = info.isReadable
    -- (junk by a rule of Keepbag's own, where one is switched on: JunkRules.lua)
    item.autoJunk = ns.JunkRules and ns.JunkRules.Auto(bag, slot, item) or nil
    item.junk = ns.Data.IsJunk(item.key, item.quality, item.noValue, item.autoJunk)
    item.protected = ns.Data.IsProtected(item.key)
    return item
end

-- An item known only by its link (the bank's copy): what the game can tell without the slot
local function ItemOfLink(link, id, count, quest)
    id = id or Util.LinkID(link)
    if not id then return nil end
    local item = { id = id, link = link, key = Util.ItemKey(link, id), count = count or 1, quest = quest or nil }
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, equipLoc, icon, class, subclass = C_Item.GetItemInfoInstant(id)
        item.class, item.subclass, item.equipLoc, item.icon = class, subclass, equipLoc, icon
    end
    if C_Item and C_Item.GetItemInfo then
        local name, _, quality, level, _, _, _, _, _, icon, sell, _, _, bind = C_Item.GetItemInfo(link or id)
        item.name, item.quality, item.level = name, quality, level
        item.icon = item.icon or icon
        item.noValue = sell == 0 or nil
        if not name then awaited[id] = true end
    end
    if not item.icon and C_Item and C_Item.GetItemIconByID then item.icon = C_Item.GetItemIconByID(id) end
    item.junk = ns.Data.IsJunk(item.key, item.quality, item.noValue)
    item.protected = ns.Data.IsProtected(item.key)
    return item
end

-- The bank as last seen: the same slots as Read gives at the bank, each marked copy (and keyed
-- "copy:bag:slot", so a copy never takes a live slot's button)
local function ReadCopy()
    local slots = {}
    local copy = Bags.BankCopy()
    if not copy or not copy.bags then return slots end
    for _, bag in ipairs(Bags.List("bank")) do
        local seen = copy.bags[bag]
        local size = seen and seen.size or 0
        for slot = 1, size do
            local saved = copy.items and copy.items[bag .. ":" .. slot]
            slots[#slots + 1] = {
                key = "copy:" .. bag .. ":" .. slot, bag = bag, slot = slot, kind = seen.kind or "normal", copy = true,
                item = saved and ItemOfLink(saved.link, saved.id, saved.count, saved.quest) or nil,
            }
        end
    end
    return slots
end

-- ---------------------------------------------------------------------------------------------
-- The guild bank (0.10.0). Not containers: up to MAX_GUILDBANK_TABS (8) tabs of
-- MAX_GUILDBANK_SLOTS_PER_TAB (98) slots, read with GetGuildBankItemInfo(tab, slot) and
-- GetGuildBankItemLink, and the server sends a tab's items only when it is asked for
-- (QueryGuildBankTab), so the guild bank shows one tab at a time, as the game's and Bagnon's
-- do (Forever: Blizzard_GuildBankUI\Mainline; BagBrother frames\guild; CREDITS.md). Every
-- character in a guild sees the same bank, so its copy is the account's:
-- KeepbagDB.guildBanks["Guild - Realm"] = { seen, money, count, tabs = { [tab] = { name, icon,
-- viewable, seen, items = { [slot] = { link, id, count } } } } }. A tab's items are copied when
-- the game sends them (GUILDBANKBAGSLOTS_CHANGED), never on opening, when they aren't there yet.
-- ---------------------------------------------------------------------------------------------
Bags.GUILD = "guild"
Bags.GUILD_SLOTS = MAX_GUILDBANK_SLOTS_PER_TAB or 98
local atGuild = false
function Bags.AtGuild() return atGuild end

-- The guild this character is in, "Guild - Realm"; nil when in none. Kept for when the game
-- doesn't know it yet (just after login).
function Bags.GuildKey()
    local name = GetGuildInfo and GetGuildInfo("player")
    if name and name ~= "" then
        local key = name .. " - " .. (GetRealmName and GetRealmName() or "")
        if ns.char then ns.char.guildKey = key end
        return key
    end
    if IsInGuild and not IsInGuild() then
        if ns.char then ns.char.guildKey = nil end
        return nil
    end
    return ns.char and ns.char.guildKey
end

-- The guild bank's copy (make: start one when there is none)
function Bags.GuildCopy(make)
    local key = Bags.GuildKey()
    if not key or not ns.db then return nil end
    ns.db.guildBanks = type(ns.db.guildBanks) == "table" and ns.db.guildBanks or {}
    local copy = ns.db.guildBanks[key]
    if not copy and make then
        copy = { tabs = {} }
        ns.db.guildBanks[key] = copy
    end
    return copy
end

-- The tab shown: the game's current one at the guild bank, otherwise the one last looked at
function Bags.GuildTab()
    if atGuild and GetCurrentGuildBankTab then
        local tab = GetCurrentGuildBankTab()
        if tab and tab > 0 then return tab end
    end
    return ns.char and ns.char.guildTab or 1
end

-- Shows another tab: at the guild bank the game is asked for its items
function Bags.SetGuildTab(tab)
    if ns.char then ns.char.guildTab = tab end
    if atGuild then
        if SetCurrentGuildBankTab then SetCurrentGuildBankTab(tab) end
        if QueryGuildBankTab then QueryGuildBankTab(tab) end
    end
    ns.Fire("GUILD")
end

-- The tabs, 1 to n: { name, icon, viewable, deposit, withdraw, remaining } (as last seen away)
function Bags.GuildTabs()
    local tabs = {}
    if atGuild and GetNumGuildBankTabs and GetGuildBankTabInfo then
        for tab = 1, GetNumGuildBankTabs() or 0 do
            local name, icon, viewable, deposit, withdraw, remaining = GetGuildBankTabInfo(tab)
            tabs[tab] = { name = name, icon = icon, viewable = viewable and true or false, deposit = deposit,
                withdraw = withdraw, remaining = remaining }
        end
        return tabs
    end
    local copy = Bags.GuildCopy()
    if not copy or not copy.tabs then return tabs end
    -- The tab list kept is the last visitor's, "viewable" with it: a character whose rank may
    -- not view a tab marked it so for every character, and its copy, still kept, could be shown
    -- by none (0.14.2). Away, a tab with a copy can be shown, whoever saw into it.
    for tab = 1, copy.count or #copy.tabs do
        local seen = copy.tabs[tab] or {}
        local kept = seen.items ~= nil
        tabs[tab] = { name = seen.name, icon = seen.icon, viewable = kept or seen.viewable ~= false, seen = kept }
    end
    return tabs
end

-- The money in the guild bank (as last seen away)
function Bags.GuildMoney()
    if atGuild and GetGuildBankMoney then return GetGuildBankMoney() end
    local copy = Bags.GuildCopy()
    return copy and copy.money
end

local function GuildItem(tab, slot)
    if not GetGuildBankItemInfo then return nil end
    local texture, count, locked, _, quality = GetGuildBankItemInfo(tab, slot)
    if not texture then return nil end
    local link = GetGuildBankItemLink and GetGuildBankItemLink(tab, slot)
    local item = ItemOfLink(link, nil, count)
    if not item then return nil end
    item.icon = texture
    item.locked = locked or nil
    item.quality = quality or item.quality
    return item
end

-- The tab shown, slot by slot ({ key = "guild:slot", bag = "guild", tab, slot, guild = true });
-- away from the guild bank as last seen (copy = true, keyed "copy:guild:slot")
local function ReadGuild()
    local slots = {}
    local tab = Bags.GuildTab()
    if atGuild then
        local info = Bags.GuildTabs()[tab]
        if not info or not info.viewable then return slots end
        for slot = 1, Bags.GUILD_SLOTS do
            slots[#slots + 1] = { key = "guild:" .. slot, bag = Bags.GUILD, tab = tab, slot = slot, kind = "normal",
                guild = true, item = GuildItem(tab, slot) }
        end
        return slots
    end
    local copy = Bags.GuildCopy()
    local seen = copy and copy.tabs and copy.tabs[tab]
    if not seen or not seen.items then return slots end
    for slot = 1, Bags.GUILD_SLOTS do
        local saved = seen.items[slot]
        slots[#slots + 1] = { key = "copy:guild:" .. slot, bag = Bags.GUILD, tab = tab, slot = slot, kind = "normal",
            guild = true, copy = true, item = saved and ItemOfLink(saved.link, saved.id, saved.count) or nil }
    end
    return slots
end

-- Copies the guild bank: its tabs and money, and (withItems: the game has just sent them) the
-- items of the tab shown
-- The game's word that items have come doesn't say of which tab. Right after a change of tab it
-- can be the answer for the tab before, with the new one still empty: taken at its word, that
-- wiped the new tab's copy, for good when the visit ended before the real answer. So a tab that
-- reads empty over a copy with items in it is looked at again a second later (emptyStands), and
-- only then believed. filled: the tabs that have read with items in them this visit.
local filled = {}
function Bags.SaveGuild(withItems, emptyStands)
    if not atGuild then return end
    local copy = Bags.GuildCopy(true)
    if not copy then return end
    copy.seen = time and time() or 0
    copy.money = Bags.GuildMoney() or copy.money
    local tabs = Bags.GuildTabs()
    copy.tabs = copy.tabs or {}
    -- No tabs at all says nothing against tabs seen before (0.10.3): the game may not have the
    -- tab list yet when the vault opens (it sends GUILDBANK_UPDATE_TABS when it comes), and a
    -- tab once bought is never taken away. Taken at its word, every tab's copy was thrown out,
    -- and only the tabs looked at in that visit came back.
    if #tabs > 0 or not copy.count then copy.count = #tabs end
    for tab, info in ipairs(tabs) do
        local seen = copy.tabs[tab] or {}
        seen.name, seen.icon, seen.viewable = info.name, info.icon, info.viewable
        copy.tabs[tab] = seen
    end
    if #tabs > 0 then
        for tab in pairs(copy.tabs) do
            if type(tab) ~= "number" or tab > #tabs then copy.tabs[tab] = nil end
        end
    end
    if not withItems then return end
    local tab = Bags.GuildTab()
    local seen = copy.tabs[tab]
    if not seen or not seen.viewable or not GetGuildBankItemInfo then return end
    local items = {}
    for slot = 1, Bags.GUILD_SLOTS do
        local texture, count = GetGuildBankItemInfo(tab, slot)
        local link = texture and GetGuildBankItemLink and GetGuildBankItemLink(tab, slot)
        if link then items[slot] = { link = link, id = Util.LinkID(link), count = count or 1 } end
    end
    if next(items) then
        filled[tab] = true
    elseif not emptyStands and not filled[tab] and seen.items and next(seen.items) then
        local visit = filled
        C_Timer.After(1, function()
            if atGuild and filled == visit and Bags.GuildTab() == tab then Bags.SaveGuild(true, true) end
        end)
        return
    end
    seen.items, seen.seen = items, copy.seen
end

-- A tab this character may not view is never the one shown while another can be (0.10.3). The
-- game's own guild bank jumps to the first viewable tab (GuildBankFrameMixin:SelectAvailableTab),
-- but only while its frame is in sight, which under Keepbag it isn't: a rank that can't view
-- tab 1 had an empty window until another tab was clicked. Returns true when it changed tab.
local function ViewableTab()
    if not atGuild or not (ns.settings and ns.settings.guildTakeOver) then return false end
    local tabs = Bags.GuildTabs()
    local current = tabs[Bags.GuildTab()]
    if #tabs == 0 or (current and current.viewable) then return false end
    for tab, info in ipairs(tabs) do
        if info.viewable then
            Bags.SetGuildTab(tab)
            return true
        end
    end
    return false
end

-- The guild bank opened (its event, or the game showing its frame, whichever comes first)
function Bags.GuildOpened()
    if atGuild then return end
    atGuild = true
    filled = {}
    Bags.GuildKey()
    Bags.SaveGuild(false)
    if not ViewableTab() and QueryGuildBankTab then QueryGuildBankTab(Bags.GuildTab()) end
    ns.Fire("GUILD", "opened")
end

local guildWatcher = CreateFrame("Frame")
guildWatcher:SetScript("OnEvent", function(_, event)
    if event == "GUILDBANKFRAME_OPENED" then
        Bags.GuildOpened()
    elseif event == "GUILDBANKFRAME_CLOSED" then
        if not atGuild then return end
        Bags.SaveGuild(false)
        atGuild = false
        ns.Fire("GUILD", "closed")
    elseif event == "PLAYER_GUILD_UPDATE" then
        Bags.GuildKey()
    elseif atGuild then
        if event == "GUILDBANKBAGSLOTS_CHANGED" then
            Bags.SaveGuild(true)
        elseif event ~= "GUILDBANK_ITEM_LOCK_CHANGED" then
            Bags.SaveGuild(false)
            -- (the tab list has come, or changed: SetGuildTab tells the window itself)
            if event == "GUILDBANK_UPDATE_TABS" and ViewableTab() then return end
        end
        ns.Fire("GUILD")
    end
end)

-- Every slot, in bag order: { key = "bag:slot", bag, slot, item = Item or nil }. where: "bags"
-- (the default), "bank" (live at the bank, otherwise the copy) or "guild" (the guild bank's tab
-- shown, live or as last seen)
-- ---------------------------------------------------------------------------------------------
-- Every stack of one item at once (0.10.1). Alt + right-click on an item at the bank moves all of
-- it, bags to bank or bank to bags; at the guild bank, bags to the tab shown or the tab to the
-- bags. (Alt because the game leaves Alt + right-click on an item unused: Shift + right is its
-- socket click, Ctrl its dress-up; RinseOBags uses Alt for the same thing, CREDITS.md.)
-- One stack at a time, as the game's own moves go: the next waits until the last one is done
-- (its slot unlocked), the guild bank slower (its server refuses quick moves). A move that
-- leaves the stack where it was means there is no room (or no withdrawals left): the rest stays.
-- ---------------------------------------------------------------------------------------------
local moving -- the move under way: { id, list, next, last, still, move, holds, step, full, waits, idle }
local PATIENCE = 1 -- seconds a stack may stay as it was, unmarked, before that means "no room"

local function IdOfLink(link) return link and tonumber(link:match("item:(%d+)")) end

-- What a place holds: the item's id, how many, whether it is moving
local function BagHolds(entry)
    local info = C_Container.GetContainerItemInfo(entry.bag, entry.slot)
    if not info then return nil end
    return info.itemID, info.stackCount, info.isLocked
end

local function GuildHolds(entry)
    if not GetGuildBankItemInfo then return nil end
    local texture, count, locked = GetGuildBankItemInfo(entry.tab, entry.slot)
    if not texture then return nil end
    return IdOfLink(GetGuildBankItemLink and GetGuildBankItemLink(entry.tab, entry.slot)), count, locked
end

-- The bags carried (not the keyring): where an item from a bank goes, and comes from
local function CarriedBags()
    local list = {}
    for _, bag in ipairs(Bags.List()) do
        if bag ~= Bags.KEYRING then list[#list + 1] = bag end
    end
    return list
end

-- Every place in these bags holding the item, the one clicked first
local function BagPlaces(id, bags, first)
    local list = { first }
    for _, bag in ipairs(bags) do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            if C_Container.GetContainerItemID(bag, slot) == id and not (bag == first.bag and slot == first.slot) then
                list[#list + 1] = { bag = bag, slot = slot }
            end
        end
    end
    return list
end

-- Which bank the game's own click would name: the one its bank frame shows (when Keepbag's
-- bank is switched off), else the character's
local function ActiveBankType()
    if BankFrame and BankFrame.GetActiveBankType then
        local ok, bankType = pcall(BankFrame.GetActiveBankType, BankFrame)
        if ok and bankType ~= nil then return bankType end
    end
    return Bags.BANK_TYPE
end

local function StopMoving(message)
    local job = moving
    moving = nil
    if job and message then
        local left = 0
        for index = job.next - 1, #job.list do
            local entry = job.list[index]
            if entry and job.holds(entry) == job.id then left = left + 1 end
        end
        ns.Print(("%s: %d stack%s left where %s."):format(message, left, left == 1 and "" or "s",
            left == 1 and "it was" or "they were"))
    end
end

local function MoveStep()
    local job = moving
    if not job then return end
    if not job.still() or InCombatLockdown() then return StopMoving() end
    local last = job.last
    if last then
        local id, count, locked = job.holds(last)
        if locked and id == job.id then
            job.waits = job.waits + 1
            -- (an answer that never comes: give up rather than wait for ever)
            if job.waits > 40 then return StopMoving("Keepbag stopped moving: the game didn't answer") end
            return C_Timer.After(job.step, MoveStep)
        end
        if id == job.id and count == last.count then
            -- Still there, whole, and not marked as moving: no room (or no withdrawals left),
            -- or only the game's answer not here yet. A slow connection must not read as a
            -- full bank (0.10.3), so it is given a second in all before the rest is left.
            job.idle = (job.idle or 0) + 1
            if job.idle * job.step < PATIENCE then return C_Timer.After(job.step, MoveStep) end
            return StopMoving(job.full)
        end
        job.last, job.waits, job.idle = nil, 0, 0
    end
    while job.next <= #job.list do
        local entry = job.list[job.next]
        job.next = job.next + 1
        local id, count, locked = job.holds(entry)
        if id == job.id and not locked then
            entry.count = count
            job.last = entry
            job.move(entry)
            return C_Timer.After(job.step, MoveStep)
        end
    end
    StopMoving()
end

local function StartMoving(job)
    StopMoving()
    if #job.list == 0 then return false end
    job.next, job.waits = 1, 0
    moving = job
    MoveStep()
    return true
end

-- (for the tests) whether a move is under way
function Bags.Moving() return moving ~= nil end

-- Alt + right-click on an item in the bags or the bank (a live one)
function Bags.MoveAll(bag, slot)
    if InCombatLockdown() or not (C_Container and C_Container.UseContainerItem) then return false end
    local id = C_Container.GetContainerItemID(bag, slot)
    if not id then return false end
    local first = { bag = bag, slot = slot }
    if atBank then
        local fromBank = Bags.IsBank(bag)
        local bankType = ActiveBankType()
        return StartMoving({
            id = id, list = BagPlaces(id, fromBank and Bags.List("bank") or CarriedBags(), first),
            holds = BagHolds, step = 0.1,
            still = function() return atBank end,
            move = function(entry)
                -- (the Classic clients' call takes no bank: at a banker the item goes across)
                if Bags.OLD_BANK then return C_Container.UseContainerItem(entry.bag, entry.slot) end
                C_Container.UseContainerItem(entry.bag, entry.slot, nil, bankType)
            end,
            full = fromBank and "Your bags are full" or "The bank is full",
        })
    elseif atGuild and not Bags.IsBank(bag) then
        -- (into the tab shown: the game's own right click at the guild bank)
        return StartMoving({
            id = id, list = BagPlaces(id, CarriedBags(), first),
            holds = BagHolds, step = 0.5,
            still = function() return atGuild end,
            move = function(entry) C_Container.UseContainerItem(entry.bag, entry.slot) end,
            full = "The guild bank tab is full, or takes no deposits from you",
        })
    end
    return false
end

-- Alt + right-click on an item in the guild bank: all of it in the tab shown, to the bags
function Bags.MoveAllGuild(tab, slot)
    if InCombatLockdown() or not atGuild or not AutoStoreGuildBankItem then return false end
    local first = { tab = tab, slot = slot }
    local id = GuildHolds(first)
    if not id then return false end
    local list = { first }
    for other = 1, Bags.GUILD_SLOTS do
        local entry = { tab = tab, slot = other }
        if other ~= slot and GuildHolds(entry) == id then list[#list + 1] = entry end
    end
    return StartMoving({
        id = id, list = list, holds = GuildHolds, step = 0.5,
        still = function() return atGuild end,
        move = function(entry) AutoStoreGuildBankItem(entry.tab, entry.slot) end,
        full = "Your bags are full, or no withdrawals are left today",
    })
end

function Bags.Read(where)
    local slots = {}
    if where == "guild" then return ReadGuild() end
    if where == "bank" and (not atBank or viewing) then return ReadCopy() end
    local count = C_Container and C_Container.GetContainerNumSlots
    if not count then return slots end
    for _, bag in ipairs(Bags.List(where)) do
        local size = count(bag) or 0
        local kind = Bags.Kind(bag)
        for slot = 1, size do
            slots[#slots + 1] = { key = bag .. ":" .. slot, bag = bag, slot = slot, kind = kind, item = Item(bag, slot) }
        end
    end
    return slots
end

-- How many slots are free and how many there are, in the bags of one kind ("normal" when not
-- said): the free count that matters is that of the bags that take anything
function Bags.Space(slots, kind)
    kind = kind or "normal"
    local free, all = 0, 0
    for _, slot in ipairs(slots) do
        if (slot.kind or "normal") == kind then
            all = all + 1
            if not slot.item then free = free + 1 end
        end
    end
    return free, all
end

-- ---------------------------------------------------------------------------------------------
-- Watching the bags. A loot or a sale sends many BAG_UPDATEs in one go; the game follows them
-- with one BAG_UPDATE_DELAYED, so BAGS goes out once.
--
-- Two events say less than a change of the bags and come far more often (0.10.3):
--   BAG_UPDATE_COOLDOWN     only a cooldown started or ended: COOLDOWNS, which redraws nothing
--                           but the cooldowns
--   GET_ITEM_INFO_RECEIVED  the game has an item's details now. It comes for every item ANY
--                           addon asks about (an auction scan sends thousands): only an item
--                           Keepbag itself read without its details (awaited) is a change.
-- ---------------------------------------------------------------------------------------------
local watcher = CreateFrame("Frame")
watcher:SetScript("OnEvent", function(_, event, itemID)
    if event == "ITEM_LOCK_CHANGED" then
        ns.Fire("LOCKS")
    elseif event == "BAG_UPDATE_COOLDOWN" then
        ns.Fire("COOLDOWNS")
    elseif event == "GET_ITEM_INFO_RECEIVED" then
        if type(itemID) == "number" then
            if not awaited[itemID] then return end
            awaited[itemID] = nil
        elseif next(awaited) == nil then
            return
        else
            awaited = {}
        end
        ns.Fire("BAGS")
    else
        ns.Fire("BAGS")
    end
end)

-- (for the tests) whether an item's details are waited for
function Bags.Awaited(itemID) return awaited[itemID] == true end

-- The bank's copy, made from what is there now (at the bank only). It is this character's
-- bank that is read, whoever's is on show: `viewing` is set aside while it is made.
local function MakeCopy()
    local copy = { seen = time and time() or 0, bags = {}, items = {} }
    copy.max = Bags.BankTabs()
    copy.bought = Bags.BankBought()
    copy.money = Bags.BankMoney()
    for _, bag in ipairs(Bags.List("bank")) do
        local size = C_Container.GetContainerNumSlots(bag) or 0
        local seen = { size = size, kind = Bags.Kind(bag) }
        if bag ~= Bags.BANK then
            local icon, link = Bags.BankBagItem(bag)
            seen.icon = icon
            seen.name = link and link:match("%[(.-)%]") or (C_Container.GetBagName and C_Container.GetBagName(bag)) or nil
        end
        copy.bags[bag] = seen
        for slot = 1, size do
            local info = Info(bag, slot)
            if info then
                local item = { link = info.hyperlink, id = info.itemID, count = info.stackCount or 1 }
                if C_Container.GetContainerItemQuestInfo then
                    local ok, quest = pcall(C_Container.GetContainerItemQuestInfo, bag, slot)
                    if ok and type(quest) == "table" and (quest.isQuestItem or quest.questID) then item.quest = true end
                end
                copy.items[bag .. ":" .. slot] = item
            end
        end
    end
    return copy
end

function Bags.SaveBank()
    if not atBank or not ns.char then return end
    local shown = viewing
    viewing = nil
    local ok, copy = pcall(MakeCopy)
    viewing = shown
    if not ok or type(copy) ~= "table" then return end
    local me = Bags.Me()
    if me then
        copy.name, copy.realm = NameOf(me)
        Banks()[me] = copy
        ns.char.bank = nil
    else
        ns.char.bank = copy -- (the name not known yet: moved over later, OwnCopy)
    end
end

-- At the bank and away: BANK goes out on opening and closing, and when the bank's own slots
-- change (PLAYERBANKSLOTS_CHANGED; the bank bags send BAG_UPDATE like the others). The copy is
-- kept up while the bank is open.
-- The bank opened (the event, or the game showing its bank frame, whichever comes first: the
-- game's frame may hear the event before Keepbag does)
function Bags.BankOpened()
    if atBank then return end
    atBank = true
    viewing = nil -- (at a banker the window shows the bank itself)
    Bags.SaveBank()
    ns.Fire("BANK", "opened")
end

local bankWatcher = CreateFrame("Frame")
bankWatcher:SetScript("OnEvent", function(_, event)
    if event == "BANKFRAME_OPENED" then
        Bags.BankOpened()
    elseif event == "BANKFRAME_CLOSED" then
        if atBank then Bags.SaveBank() end
        atBank = false
        ns.Fire("BANK", "closed")
    elseif atBank then
        Bags.SaveBank()
        ns.Fire("BANK")
    end
end)

ns.On("BAGS", function()
    if atBank then Bags.SaveBank() end
end)

-- Logging in is enough to make a character's old copy the account's (so the others see it)
ns.On("WORLD", function() OwnCopy() end)

-- Registers events one by one: an event this client doesn't have is said once and skipped, never
-- stopping the rest (0.9.0's PLAYERBANKBAGSLOTS_CHANGED, unknown to Forever, left the bags' own
-- events unregistered, so the window didn't follow items moved until opened again)
-- (0.13.0: `maybe` are events only some clients have, each tried without a word)
local function Listen(frame, events, maybe)
    for _, event in ipairs(events) do
        local ok = pcall(frame.RegisterEvent, frame, event)
        if not ok then ns.Print("this client has no " .. event .. " event (left out).") end
    end
    for _, event in ipairs(maybe or {}) do
        local valid = not (C_EventUtils and C_EventUtils.IsEventValid) or C_EventUtils.IsEventValid(event)
        if valid then pcall(frame.RegisterEvent, frame, event) end
    end
end

ns.On("INIT", function()
    Listen(watcher, { "BAG_UPDATE_DELAYED", "BAG_UPDATE_COOLDOWN", "GET_ITEM_INFO_RECEIVED", "ITEM_LOCK_CHANGED",
        "BAG_CONTAINER_UPDATE" })
    -- (the bank's tabs and the warband's money are Forever's; the bag slots bought are the
    -- Classic clients')
    Listen(bankWatcher, { "BANKFRAME_OPENED", "BANKFRAME_CLOSED", "PLAYERBANKSLOTS_CHANGED", "PLAYER_MONEY" },
        Bags.OLD_BANK and { "PLAYERBANKBAGSLOTS_CHANGED" } or { "BANK_TABS_CHANGED", "ACCOUNT_MONEY" })
    Listen(guildWatcher, { "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKBAGSLOTS_CHANGED",
        "GUILDBANK_ITEM_LOCK_CHANGED", "GUILDBANK_UPDATE_TABS", "GUILDBANK_UPDATE_MONEY", "GUILDBANK_UPDATE_WITHDRAWMONEY",
        "PLAYER_GUILD_UPDATE" })
    Bags.GuildKey()
end)
