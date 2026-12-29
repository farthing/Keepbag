-- Keepbag: gold per hour from loot (0.6.0), and from quests handed in (0.12.0). The owner: "track gold income per hour. everything
-- looted, based on actual vendor value, auctioneer value, anything opened that was looted and
-- was not fished up". Shown in the tooltip of the money on the bag window's bottom line, and in
-- a small window of its own when the options turn it on (UI\GoldWindow.lua).
--
-- What counts:
--   * Coins looted: the game's "You loot ..." and "Your share of the loot is ..." lines.
--   * Items looted: the game's "You receive loot: ..." lines (so fast loot, rolls won and
--     master loot all count). Quest rewards, things made, bought or sent by mail are other
--     lines ("You receive item", "You create") and don't count.
--   * Fishing never counts (Keepnet counts it): a loot window the game calls fishing loot
--     (IsFishingLoot) is left out, coins and items.
--   * Things opened (a clam, a lockbox, a trunk): what comes out counts if the thing was looted
--     (KeepbagCharDB.looted, noted like the fished ones, 0.7.1), never if it was fished up.
--     Things bought or sent, and items handed over ("You receive item": quest rewards), count
--     only with Options > "Count items handed to you" (never at a vendor: bought). Keepbag notes every openable item that fishing brings (KeepbagCharDB.fished,
--     by item ID, kept between sessions: a clam may be opened days later); opening one of
--     those is left out. The things to open count nothing themselves, opened or not (0.6.1):
--     only what comes out of them counts, so opening one never lowers the figure.
--   * Taking an item apart (disenchanting, prospecting, milling) also shows as loot from an
--     item; only items the game calls openable ("<Right Click to Open>") count, so those don't.
--   * Quests handed in (0.12.0), on a line of their own: the coins the game pays and the items
--     it gives, the items at their prices as loot is. See "Quests" below.
--
-- Time: the session starts at login, carries on through /reload, and its clock stops while the
-- character is AFK. Right-click the money (or the window's New Session button) to start again.
--
-- Values: each item at the vendor's price, and at the auction price (Prices.Unit: the auction
-- addon's price; the vendor's for grey or soulbound items or when there is none). Both totals
-- include the coins. An item with no price at all is counted apart, never as 0.
--
-- How a loot window's source is found (an item's GUID starts with "Item-"; the game may only
-- say on a later sending of the window; when it won't say which item, the bags are watched for
-- the one that leaves) is Keepnet's Fishing.lua, which learned it from Mastercraft, AllTheThings,
-- Everloot and Open Sesame (ideas only). Reading the game's loot lines is written from scratch.
-- See CREDITS.md.
local _, ns = ...

local Gold = {}
ns.Gold = Gold

local LATE_SECONDS = 1     -- loot lines can come just after the loot window closes
local IDENTIFY_SECONDS = 2 -- when the game didn't say which item was opened: how long to watch the bags
local MIN_SECONDS = 60     -- less time than this and there is no rate yet

-- ---------------------------------------------------------------------------------------------
-- Reading the game's loot lines
-- ---------------------------------------------------------------------------------------------
-- A Lua pattern from one of the game's lines ("You receive loot: %s." -> captures)
function Gold.Pattern(text)
    local p = text:gsub("%%%d?%$?([sd])", "\001%1")
    p = p:gsub("[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    p = p:gsub("\001s", "(.+)"):gsub("\001d", "(%%d+)")
    return "^" .. p .. "$"
end

local patterns
local function Patterns()
    if patterns then return patterns end
    patterns = {
        -- the one with a count first: the plain one would take "[item]x3" as the item
        lootMany = Gold.Pattern(LOOT_ITEM_SELF_MULTIPLE or "You receive loot: %sx%d."),
        loot = Gold.Pattern(LOOT_ITEM_SELF or "You receive loot: %s."),
        handedMany = Gold.Pattern(LOOT_ITEM_PUSHED_SELF_MULTIPLE or "You receive item: %sx%d."),
        handed = Gold.Pattern(LOOT_ITEM_PUSHED_SELF or "You receive item: %s."),
        money = Gold.Pattern(YOU_LOOT_MONEY or "You loot %s"),
        share = Gold.Pattern(LOOT_MONEY_SPLIT or "Your share of the loot is %s."),
        coins = {
            { (GOLD_AMOUNT or "%d Gold"):gsub("%%d", "(%%d+)"), 10000 },
            { (SILVER_AMOUNT or "%d Silver"):gsub("%%d", "(%%d+)"), 100 },
            { (COPPER_AMOUNT or "%d Copper"):gsub("%%d", "(%%d+)"), 1 },
        },
    }
    return patterns
end

-- The item and count of a "You receive loot" line, or nil
function Gold.ReadLoot(text)
    if type(text) ~= "string" then return nil end
    local p = Patterns()
    local link, count = text:match(p.lootMany)
    if link and link:find("|Hitem:") then return link, tonumber(count) or 1 end
    link = text:match(p.loot)
    if link and link:find("|Hitem:") then return link, 1 end
end

-- The item and count of a "You receive item" line (an item handed over: a quest reward, and
-- also anything bought), or nil
function Gold.ReadHanded(text)
    if type(text) ~= "string" then return nil end
    local p = Patterns()
    local link, count = text:match(p.handedMany)
    if link and link:find("|Hitem:") then return link, tonumber(count) or 1 end
    link = text:match(p.handed)
    if link and link:find("|Hitem:") then return link, 1 end
end

-- The copper of a "You loot ..." / "Your share ..." line, or nil
function Gold.ReadMoney(text)
    if type(text) ~= "string" then return nil end
    local p = Patterns()
    local coins = text:match(p.money) or text:match(p.share)
    if not coins then return nil end
    local copper = 0
    for _, coin in ipairs(p.coins) do
        local amount = coins:match(coin[1])
        if amount then copper = copper + tonumber(amount) * coin[2] end
    end
    return copper > 0 and copper or nil
end

-- ---------------------------------------------------------------------------------------------
-- The session (KeepbagCharDB.gold)
-- ---------------------------------------------------------------------------------------------
local function Now() return GetTime and GetTime() or 0 end

-- A value the game keeps hidden from addons ("secret"), which must not be compared or stored
local function Hidden(value)
    return issecretvalue and issecretvalue(value) or false
end

local function Session()
    return ns.char and ns.char.gold
end

-- The money carried now, or nil when the game won't say. (0.10.4: a loot window notes it when
-- it opens and when it is settled, so the loot log can say what the game paid beside what
-- Keepbag read: see Settle.)
local function Wallet()
    local money = GetMoney and GetMoney()
    if Hidden(money) or type(money) ~= "number" then return nil end
    return money
end

function Gold.Reset()
    if not ns.char then return end
    ns.char.gold = { started = time and time() or 0, active = 0, money = 0, items = {} }
    ns.Fire("GOLD")
end

local function Valid()
    local char = ns.char
    if type(char.gold) ~= "table" or type(char.gold.items) ~= "table" then
        Gold.Reset()
    end
    char.gold.active = tonumber(char.gold.active) or 0
    char.gold.money = tonumber(char.gold.money) or 0
    char.fished = type(char.fished) == "table" and char.fished or {}
    char.looted = type(char.looted) == "table" and char.looted or {}
    char.goldLog = type(char.goldLog) == "table" and char.goldLog or {}
    char.goldUnread = type(char.goldUnread) == "table" and char.goldUnread or {}
    char.lootUnread = type(char.lootUnread) == "table" and char.lootUnread or {}
    char.goldLooseLog = type(char.goldLooseLog) == "table" and char.goldLooseLog or {}
    char.questLog = type(char.questLog) == "table" and char.questLog or {}
    ns.db.openables = type(ns.db.openables) == "table" and ns.db.openables or {}
end

-- gather: true when it came from gathering (a vein mined, a herb picked, a corpse skinned)
-- quest: true when it is a quest's reward (0.12.0)
local function AddItem(link, count, id, gather, quest)
    local session = Session()
    if not session then return end
    local key = ns.Util.ItemKey(link, id)
    if not key then return end
    local entry = session.items[key]
    if not entry then
        entry = { id = id or ns.Util.LinkID(link), link = link, count = 0, opened = 0 }
        session.items[key] = entry
    end
    entry.count = entry.count + (count or 1)
    if gather then entry.gathered = (entry.gathered or 0) + (count or 1) end
    if quest then entry.quest = (entry.quest or 0) + (count or 1) end
    -- Noted by item ID (kept between sessions): opening one later counts only if it was looted
    -- (0.7.1, the owner: "only from loot"). Never more than the bags hold: Held.
    local looted = ns.char.looted
    if entry.id then looted[entry.id] = (looted[entry.id] or 0) + (count or 1) end
    ns.Fire("GOLD")
end

local function AddMoney(copper, gather, quest)
    local session = Session()
    if not session or not copper or copper <= 0 then return end
    session.money = session.money + copper
    if gather then session.gatherMoney = (session.gatherMoney or 0) + copper end
    if quest then session.questMoney = (session.questMoney or 0) + copper end
    ns.Fire("GOLD")
end

-- ---------------------------------------------------------------------------------------------
-- Gathering (0.7.0). The owner: "a seperate line for things that came from herbing, skinning or
-- mining. only the active act of mining a vein and its loot, collecting herbs from plants,
-- skinning from a dead animal". The loot window can't tell: skinning loots the same corpse as
-- before, and a vein is a world object like a chest. The player's own cast can: Mining, Herb
-- Gathering or Skinning succeeding just before the loot window opens makes that window
-- gathering. A chest opened, herbs dropped by a mob, ore bought: plain loot.
-- The spells are known by their IDs (every rank, classic and the Burning Crusade's) and, for
-- any other rank this client has, by the names the game gives those IDs.
-- ---------------------------------------------------------------------------------------------
local GATHER_WINDOW = 3 -- seconds from the cast to the loot window
local GATHER_SPELLS = {
    mining = { 2575, 2576, 3564, 10248, 29354, 50310 },
    herbalism = { 2366, 2368, 3570, 11993, 28695, 50300 },
    skinning = { 8613, 8617, 8618, 10768, 32678, 50305 },
}
Gold.GATHER_NAMES = { mining = "Mining", herbalism = "Herbalism", skinning = "Skinning" }

local gatherByID, gatherByName
local function SpellName(spellID)
    if C_Spell and C_Spell.GetSpellName then
        local ok, name = pcall(C_Spell.GetSpellName, spellID)
        if ok and type(name) == "string" then return name end
    end
    if GetSpellInfo then
        local ok, name = pcall(GetSpellInfo, spellID)
        if ok and type(name) == "string" then return name end
    end
end

-- "mining", "herbalism", "skinning" for a gathering spell, else nil
function Gold.GatherKind(spellID)
    if Hidden(spellID) or type(spellID) ~= "number" then return nil end
    if not gatherByID then
        gatherByID, gatherByName = {}, {}
        for kind, ids in pairs(GATHER_SPELLS) do
            for _, id in ipairs(ids) do
                gatherByID[id] = kind
                local name = SpellName(id)
                if name then gatherByName[name] = kind end
            end
        end
    end
    if gatherByID[spellID] then return gatherByID[spellID] end
    local name = SpellName(spellID)
    return name and gatherByName[name] or nil
end

local lastGather -- { kind, at } of the last gathering cast that succeeded
local lastSpell  -- { id, name } of the player's last spell (for the loot log)

local function OnCast(unit, spellID)
    if unit ~= "player" or Hidden(spellID) then return end
    lastSpell = { id = spellID, name = SpellName(spellID) }
    local kind = Gold.GatherKind(spellID)
    if kind then lastGather = { kind = kind, at = Now() } end
end

-- An item looted this session was opened: it no longer counts at its own price
local function Opened(itemID)
    local session = Session()
    if not session or not itemID then return end
    for _, entry in pairs(session.items) do
        if entry.id == itemID and (entry.opened or 0) < entry.count then
            entry.opened = (entry.opened or 0) + 1
            ns.Fire("GOLD")
            return
        end
    end
end

-- ---------------------------------------------------------------------------------------------
-- Which loot window the lines belong to
-- ---------------------------------------------------------------------------------------------

local function ItemCount(itemID)
    if C_Item and C_Item.GetItemCount then
        local ok, count = pcall(C_Item.GetItemCount, itemID)
        if ok and type(count) == "number" then return count end
    end
    return 0
end

-- Whether the game calls an item openable: "<Right Click to Open>" on its tooltip
local openable = {}
function Gold.Openable(itemID)
    if not itemID then return false end
    local cached = openable[itemID]
    if cached ~= nil then return cached end
    if not (C_TooltipInfo and C_TooltipInfo.GetItemByID) then return false end
    local ok, data = pcall(C_TooltipInfo.GetItemByID, itemID)
    if not (ok and data and data.lines) then return false end -- not readable yet: ask again
    local result = false
    local wanted = ITEM_OPENABLE or "<Right Click to Open>"
    for _, line in ipairs(data.lines) do
        if not Hidden(line.leftText) and line.leftText == wanted then result = true end
    end
    openable[itemID] = result
    return result
end

local function ItemOfGUID(guid)
    if C_Item and C_Item.GetItemIDByGUID then
        local ok, id = pcall(C_Item.GetItemIDByGUID, guid)
        if ok and not Hidden(id) and type(id) == "number" and id > 0 then return id end
    end
    if C_Item and C_Item.GetItemLinkByGUID then
        local ok, link = pcall(C_Item.GetItemLinkByGUID, guid)
        if ok and not Hidden(link) and type(link) == "string" then return ns.Util.LinkID(link) end
    end
end

-- Where the loot on screen comes from: "item" and its ID (nil when the game won't say which),
-- "other" for a corpse, a herb, a chest in the world; nil when the game doesn't say
local function LootSource()
    if not (GetLootSourceInfo and GetNumLootItems) then return nil end
    for slot = 1, GetNumLootItems() or 0 do
        local ok, guid = pcall(GetLootSourceInfo, slot)
        if ok and not Hidden(guid) and type(guid) == "string" then
            if not guid:find("^Item%-") then return "other" end
            return "item", ItemOfGUID(guid)
        end
    end
end

-- How many fished, still unopened, of an item there can be: never more than are in the bags
-- How many of an item a note (ns.char.fished or ns.char.looted) can still hold: never more
-- than are in the bags
local function Held(notes, itemID)
    local held = notes[itemID] or 0
    if held > 0 then
        local have = ItemCount(itemID)
        if held > have then held = have end
        notes[itemID] = held > 0 and held or nil
    end
    return held
end

local function FishedHeld(itemID) return Held(ns.char.fished, itemID) end

local function TakeNote(notes, itemID)
    notes[itemID] = (notes[itemID] or 0) - 1
    if notes[itemID] <= 0 then notes[itemID] = nil end
end

-- Whether items handed over count (Options: "Count items handed to you"): quest rewards and
-- the like, and the contents of things opened that weren't looted (bought, mailed)
local function Handed()
    return ns.settings and ns.settings.handedItems and true or false
end

-- The loot window now (or just closed). kind:
--   "fishing"  fishing loot: nothing counts; openable items in it are noted as fished
--   "count"    counts (a corpse, a node, an item opened that wasn't fished)
--   "skip"     doesn't count (a fished item opened, something taken apart)
--   "unsure"   an item was opened and the game won't say which: what comes is held back until
--              the bags show whether a fished one left
local window
local lastWindow -- the newest window, still known after it is settled (late money lines)

-- Whether loot from an item is that item being taken apart, not opened: gear (disenchanting)
-- or a trade good (prospecting, milling). Everything else that gives loot is opened.
function Gold.TakenApart(itemID)
    if not (C_Item and C_Item.GetItemInfoInstant) then return false end
    local ok, _, _, _, equipLoc, _, classID, subclassID = pcall(C_Item.GetItemInfoInstant, itemID)
    if not ok then return false end
    if type(equipLoc) == "string" and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE"
        and equipLoc ~= "INVTYPE_NON_EQUIP" then
        return true
    end
    -- Weapons and armour without a slot given; of the trade goods only ore and stone (7,
    -- prospecting) and herbs (9, milling). (0.6.3 took every trade good: on this client a
    -- Big-mouth Clam is one, so clam openings were still skipped; the loot log showed it.)
    if classID == 2 or classID == 4 then return true end
    return classID == 7 and (subclassID == 7 or subclassID == 9)
end

-- Whether an item is one that gets opened, so it counts nothing itself (only what comes out
-- does): the game's "<Right Click to Open>", or seen opened before (KeepbagDB.openables), or
-- one of the clams. (0.6.3: the tooltip line alone was not enough on this client: clams
-- didn't pass it, and nothing out of a looted clam counted.)
local CLAMS = { [5523] = true, [5524] = true, [7973] = true, [15874] = true, [24476] = true }
function Gold.ToOpen(itemID)
    if not itemID then return false end
    if CLAMS[itemID] then return true end
    if ns.db and ns.db.openables and ns.db.openables[itemID] then return true end
    return Gold.Openable(itemID)
end

-- Whether an opened item's loot counts: not if it was fished up, not if it is being taken
-- apart; if it was looted, yes; anything else (bought, mailed, from before the notes) only
-- with "Count items handed to you"
-- Also returns the notes a note was taken from (ns.char.fished or ns.char.looted), or nil:
-- Named gives it back when the item turns out not to have been used up.
local function Decide(itemID)
    if FishedHeld(itemID) > 0 then
        TakeNote(ns.char.fished, itemID)
        return "skip", ns.char.fished
    end
    -- Something known to be opened (a clam, or opened before) is never taken apart
    if not Gold.ToOpen(itemID) and Gold.TakenApart(itemID) then return "skip" end
    local took
    if Held(ns.char.looted, itemID) > 0 then
        TakeNote(ns.char.looted, itemID)
        took = ns.char.looted
    elseif not Handed() then
        return "skip"
    end
    if ns.db then ns.db.openables[itemID] = true end
    return "count", took
end

-- The game named the item a loot window comes from. What is remembered of it (0.10.3): opened
-- with no room in the bags, a container stays where it is and is opened again later, a second
-- loot window for the same item. Its note was used up by the first, so the second read as
-- "not looted" and nothing out of it counted (a fished one: as "not fished", so it did).
-- Settle sees whether one really left the bags, and if not gives the note back.
local function Named(w, itemID)
    local had = ItemCount(itemID)
    local kind, took = Decide(itemID)
    w.kind = kind
    w.opened = { id = itemID, had = had, took = took, marked = kind == "count" }
    if kind == "count" then Opened(itemID) end
end

-- An opened item still in the bags, as many as before: it was not used up
local function GiveBack(w)
    local o = w.opened
    w.opened = nil
    if not o or o.had <= 0 or ItemCount(o.id) < o.had then return end
    if o.took then o.took[o.id] = (o.took[o.id] or 0) + 1 end
    if o.marked then
        local session = Session()
        for _, entry in pairs(session and session.items or {}) do
            if entry.id == o.id and (entry.opened or 0) > 0 then
                entry.opened = entry.opened - 1
                ns.Fire("GOLD")
                break
            end
        end
    end
end

-- fromItem: LOOT_OPENED's own word that the loot comes out of an item (nil when it doesn't say)
local function OnLootWindow(fromItem)
    local session = Session()
    if not session then return end
    if window and not window.closedAt then
        -- The same window sent again: the game may only now say where it came from
        if window.kind == "unsure" then
            local kind, itemID = LootSource()
            window.sourceKind, window.sourceItem = kind, itemID
            if kind == "other" then
                window.kind = "count"
                Gold.Release(window)
            elseif kind == "item" and itemID then
                Named(window, itemID)
                Gold.Release(window)
            elseif kind == "item" or fromItem == true then
                -- (an item, though not which: until 0.10.3 only the first sending's word was
                -- kept, so an item the game was slow to call one was settled as a corpse)
                window.fromItem = true
            end
        end
        return
    end
    -- (a window closed but not settled yet is about to be let go: its money ends here)
    if window then
        window.walletEnd = Wallet()
        Gold.Owe(window)
    end
    window = { at = Now(), held = {}, spell = lastSpell, wallet = Wallet() }
    lastWindow = window
    if lastGather and Now() - lastGather.at <= GATHER_WINDOW then window.gather = lastGather.kind end
    lastGather = nil
    if IsFishingLoot and IsFishingLoot() then
        window.kind = "fishing"
        return
    end
    local kind, itemID = LootSource()
    window.sourceKind, window.sourceItem = kind, itemID
    if kind == "other" or not GetLootSourceInfo then
        window.kind = "count"
    elseif kind == "item" and itemID then
        Named(window, itemID)
    else
        -- Not known yet (the game may say on its next sending of the window), or an item the
        -- game won't name: what comes is held back. The fished items in the bags are watched:
        -- if one leaves, that was what was opened.
        -- (since 0.7.1 the looted ones too: if one of those leaves, it counts)
        window.kind = "unsure"
        window.fromItem = kind == "item" or fromItem == true
        window.counts = {}
        for _, notes in ipairs({ ns.char.fished, ns.char.looted }) do
            for id in pairs(notes) do
                if Held(notes, id) > 0 then window.counts[id] = ItemCount(id) end
            end
        end
    end
end

-- What an unsure window held back, now that it is known
function Gold.Release(w)
    local held = w.held
    w.held = {}
    if w.kind ~= "count" then return end
    for _, entry in ipairs(held) do
        if entry.money then AddMoney(entry.money, w.gather) else AddItem(entry.link, entry.count, nil, w.gather) end
    end
end

local function Settle(w)
    if w.kind == "unsure" then
        -- Which noted item left the bags: a fished one, skip; a looted one, count. None: if
        -- the game said it was an item, one that wasn't looted (counts only with handed items
        -- on); if it never said, a corpse or chest (an opening always uses an item up): count.
        local left
        for id, before in pairs(w.counts or {}) do
            if ItemCount(id) < before then left = id break end
        end
        if left and (ns.char.fished[left] or 0) > 0 then
            TakeNote(ns.char.fished, left)
            w.kind = "skip"
        elseif left and w.fromItem and not Gold.ToOpen(left) and Gold.TakenApart(left) then
            -- (gear or ore the game called an item without naming it: taken apart, as Decide has it)
            TakeNote(ns.char.looted, left)
            w.kind = "skip"
        elseif left then
            TakeNote(ns.char.looted, left)
            w.kind = "count"
            -- What Decide does for an item the game names (0.10.3: this way round the opened
            -- one stayed "still to open", and one not known as openable kept its own price
            -- beside what came out of it)
            if w.fromItem or Gold.ToOpen(left) then
                Opened(left)
                if w.fromItem and ns.db then ns.db.openables[left] = true end
            end
        elseif w.fromItem then
            w.kind = Handed() and "count" or "skip"
        else
            w.kind = "count"
        end
        Gold.Release(w)
    end
    GiveBack(w)
    -- The last 40 loot windows, for looking into a count that seems wrong (saved with the
    -- character: read KeepbagCharDB.goldLog after a /reload)
    -- (0.10.4: `coins` is the copper read from the window's money lines and `paid` what the
    -- money carried went up by while it was open, so a window whose coins were missed shows as
    -- paid above coins; `hidden` counts lines the game kept secret, `other` loot lines in a
    -- wording Keepbag doesn't know.)
    local last = w.walletEnd or Wallet()
    local log = ns.char.goldLog
    log[#log + 1] = { at = time and time() or 0, source = w.sourceKind, item = w.sourceItem,
        fishing = w.kind == "fishing" or nil, kind = w.kind, lines = w.lines or 0, unread = w.unread,
        coins = w.coins, paid = w.wallet and last and last - w.wallet - (w.quest or 0) or nil,
        hidden = w.hidden, other = w.other, late = w.late, wait = w.wait,
        gather = w.gather, spell = w.spell and w.spell.id, spellName = w.spell and w.spell.name }
    w.entry = log[#log]
    while #log > 40 do table.remove(log, 1) end
    Gold.Owe(w)
    if window == w then window = nil end
end

-- Money lines that come late (0.10.5). On the Forever client the "You loot ..." line of a
-- corpse comes more than a second after its loot window closed: in the owner's saved loot log
-- of 2026-12-08 not one of 19 corpses had its line in time, 18 came with no window open and
-- one landed in the next corpse's window; the sums agreed to the copper, so nothing was lost,
-- but such a line counted whatever its own window was (a fished chest's coins counted, and a
-- corpse's coins would not have with a fishing window open by then).
-- So a window the game paid more for than its lines said is owed the difference, and a money
-- line of exactly that amount within OWED_SECONDS is its line, wherever it turns up.
local OWED_SECONDS = 10
local MONEY_LATE_SECONDS = 5
local owed = {} -- oldest first: { w = the window, copper = still to come, at = Now() }

function Gold.Owe(w)
    if w.owing or not w.wallet then return end
    local last = w.walletEnd or Wallet()
    -- (w.quest: what a quest handed in paid while the window was open, 0.12.0)
    local copper = last and last - w.wallet - (w.coins or 0) - (w.quest or 0) or 0
    if copper <= 0 then return end
    w.owing = true
    owed[#owed + 1] = { w = w, copper = copper, at = Now() }
end

-- A window got coins another way than by the amount it is owed: that much is no longer owed
function Gold.Settled(w, copper)
    for index, entry in ipairs(owed) do
        if entry.w == w then
            entry.copper = entry.copper - copper
            if entry.copper <= 0 then table.remove(owed, index) end
            return
        end
    end
end

-- The window a money line of this amount is owed to, or nil
local function Owed(copper)
    local now = Now()
    for index = #owed, 1, -1 do
        if now - owed[index].at > OWED_SECONDS then table.remove(owed, index) end
    end
    for index, entry in ipairs(owed) do
        if entry.copper == copper then
            table.remove(owed, index)
            return entry.w
        end
    end
end

local function OnLootClosed()
    local w = window
    if not w or w.closedAt then return end
    w.closedAt = Now()
    C_Timer.After(w.kind == "unsure" and IDENTIFY_SECONDS or LATE_SECONDS, function() Settle(w) end)
end

-- The window a loot line belongs to, or nil for loot without one (a roll won, a share)
local function Current()
    if not window then return nil end
    if window.closedAt and Now() - window.closedAt > (window.kind == "unsure" and IDENTIFY_SECONDS or LATE_SECONDS) then
        return nil
    end
    return window
end

-- A loot or money line the game keeps secret: nothing in it can be read or counted. Counted,
-- on its window and for the character (KeepbagCharDB.goldHidden), so that it shows (0.10.4:
-- until then it left no trace at all).
local function Unseen()
    local w = Current()
    if w then w.hidden = (w.hidden or 0) + 1 end
    if ns.char then ns.char.goldHidden = (ns.char.goldHidden or 0) + 1 end
end

-- ---------------------------------------------------------------------------------------------
-- Quests (0.12.0). The owner: "i want to add a separate line for tracking gold in keepbag,
-- tracking quest rewards gold value as well". A quest handed in counts on a line of its own:
-- the coins it pays, and the items it gives at their prices.
--   * The coins: QUEST_TURNED_IN carries them (quest, experience, copper). Whatever chat line
--     the game writes for them is not one of the two loot wordings ("You loot ...", "Your
--     share of the loot is ..."), so it counts nothing and nothing is counted twice.
--   * The items: read from the quest window when it shows the rewards (QUEST_COMPLETE): the
--     ones every player gets, and of the ones to choose from the one handed in for
--     (GetQuestReward is watched for the choice; the game's own window and any addon that hands
--     in for the player both call it). They count when the game says the quest is handed in,
--     so a hand-in refused (bags full) counts nothing.
--   * Their chat lines ("You receive item") come as well, before or after: for QUEST_SECONDS
--     around the hand-in a line for a reward item is that reward's line and counts nothing
--     more. When the choice or the window was not seen, the lines are what is counted: of the
--     choices the first one that comes, with no window seen anything handed over.
-- The last 20 quests handed in are kept with the character (KeepbagCharDB.questLog: the coins,
-- how many items, whether the window and the choice were seen, how many chat lines were
-- matched), for looking into a count that seems wrong. Not yet seen in the game.
-- Written from the game's own quest window (Blizzard_UIPanels_Game QuestFrame.lua and
-- QuestInfo.lua: which calls give the rewards and the choice).
-- ---------------------------------------------------------------------------------------------
local QUEST_SECONDS = 5
local offer    -- the quest window's rewards: { quest, rewards, choices, choice, asked, seen, closedAt }
local handedIn -- the newest quest handed in: { at, expect = { [item ID] = true }, choices, any, entry }

local function Number(fn)
    if not fn then return 0 end
    local ok, value = pcall(fn)
    if ok and not Hidden(value) and type(value) == "number" then return value end
    return 0
end

-- One reward of the quest window: kind "reward" (everyone's) or "choice" (one to pick)
local function RewardItem(kind, index)
    local link, id, count
    if GetQuestItemLink then
        local ok, value = pcall(GetQuestItemLink, kind, index)
        if ok and not Hidden(value) and type(value) == "string" and value:find("|Hitem:") then link = value end
    end
    if GetQuestItemInfo then
        -- (name, picture, how many, quality, usable, item ID)
        local ok, _, _, amount, _, _, itemID = pcall(GetQuestItemInfo, kind, index)
        if ok then
            if not Hidden(amount) and type(amount) == "number" and amount > 0 then count = amount end
            if not Hidden(itemID) and type(itemID) == "number" and itemID > 0 then id = itemID end
        end
    end
    id = id or ns.Util.LinkID(link)
    if not id then return nil end
    return { id = id, link = link, count = count or 1 }
end

-- The offer still in force: the window open, or closed a moment ago
local function Offer()
    if offer and offer.closedAt and Now() - offer.closedAt > QUEST_SECONDS then offer = nil end
    return offer
end

-- The quest window shows its rewards (again when an item's details arrive: QUEST_ITEM_UPDATE)
local function OnQuestOffer()
    local quest = Number(GetQuestID)
    local new = { quest = quest > 0 and quest or nil, rewards = {}, choices = {}, seen = {} }
    for index = 1, Number(GetNumQuestRewards) do
        new.rewards[#new.rewards + 1] = RewardItem("reward", index)
    end
    for index = 1, Number(GetNumQuestChoices) do
        new.choices[index] = RewardItem("choice", index) or false
    end
    local old = Offer()
    if old and not old.closedAt and old.quest == new.quest then
        new.choice, new.asked, new.seen = old.choice, old.asked, old.seen
    end
    offer = new
end

-- GetQuestReward was called: the reward chosen (0 or nothing when there is none to choose)
local function OnHandIn(choice)
    local o = Offer()
    if not o or Hidden(choice) then return end
    o.asked = true
    o.choice = type(choice) == "number" and choice > 0 and choice or nil
end

local function OnQuestClosed()
    if offer and not offer.closedAt then offer.closedAt = Now() end
end

-- The game says a quest is handed in
local function OnQuestTurnedIn(questID, money)
    if not Session() then return end
    if Hidden(questID) or type(questID) ~= "number" then questID = nil end
    local copper = not Hidden(money) and type(money) == "number" and money > 0 and money or 0
    if copper > 0 then
        AddMoney(copper, nil, true)
        -- (a loot window open just now: this money is not its own)
        if window then window.quest = (window.quest or 0) + copper end
    end
    local o = Offer()
    if o and o.quest and questID and o.quest ~= questID then o = nil end
    local done = { at = Now(), expect = {} }
    local items = 0
    local function Count(item, link, count)
        AddItem(link or item.link, count or item.count, item.id, nil, true)
        done.expect[item.id] = true
        items = items + 1
    end
    if o then
        for _, item in ipairs(o.rewards) do Count(item) end
        local chosen = o.choice and o.choices[o.choice]
        -- (one to choose from is no choice: the game's window hands in for it unasked)
        if not chosen and #o.choices == 1 then chosen = o.choices[1] end
        if chosen then
            Count(chosen)
        elseif #o.choices > 0 then
            -- Not known which: the one whose chat line came already, else the first that comes
            done.choices = {}
            for _, item in ipairs(o.choices) do
                if item then done.choices[item.id] = item end
            end
            for id, item in pairs(done.choices) do
                local seen = o.seen[id]
                if seen then
                    Count(item, seen.link, seen.count)
                    done.choices = nil
                    break
                end
            end
        end
        offer = nil
    else
        done.any = true
    end
    local log = ns.char.questLog
    done.entry = { at = time and time() or 0, quest = questID, money = copper, items = items,
        window = o and true or nil, asked = o and o.asked or nil, choices = o and #o.choices > 0 and #o.choices or nil }
    log[#log + 1] = done.entry
    while #log > 20 do table.remove(log, 1) end
    handedIn = done
end

-- Whether a "You receive item" line belongs to a quest (then it is dealt with here)
local function QuestLine(link, count)
    local id = ns.Util.LinkID(link)
    if not id then return false end
    local done = handedIn
    if done and Now() - done.at <= QUEST_SECONDS then
        local entry = done.entry
        if done.expect[id] then
            entry.lines = (entry.lines or 0) + 1 -- (counted already, from the quest window)
            return true
        elseif done.choices and done.choices[id] then
            done.choices = nil
            done.expect[id] = true
            AddItem(link, count, id, nil, true)
            entry.items, entry.lines = entry.items + 1, (entry.lines or 0) + 1
            return true
        elseif done.any and not ns.atMerchant then
            AddItem(link, count, id, nil, true)
            entry.items, entry.lines = entry.items + 1, (entry.lines or 0) + 1
            return true
        end
    end
    -- Before the game says so: a reward of the quest window's, kept until it does
    local o = Offer()
    if o then
        local known = false
        for _, list in ipairs({ o.rewards, o.choices }) do
            for _, item in ipairs(list) do
                if item and item.id == id then known = true end
            end
        end
        if known then
            local seen = o.seen[id] or { link = link, count = 0 }
            seen.count = seen.count + (count or 1)
            o.seen[id] = seen
            return true
        end
    end
    return false
end

local function OnLoot(text)
    if Hidden(text) then Unseen() return end
    local link, count = Gold.ReadLoot(text)
    if not link then
        -- Handed over: counts as loot only with the switch on, and never at a vendor (bought)
        link, count = Gold.ReadHanded(text)
        if link then
            -- (a quest's reward has a line of its own, with the switch on or off: 0.12.0)
            if QuestLine(link, count) then return end
            if Handed() and not ns.atMerchant then AddItem(link, count) end
            return
        end
        -- Neither wording, while a loot window is open: kept (the last 10, with the character:
        -- KeepbagCharDB.lootUnread) and counted on the window, as an unreadable money line is.
        -- (In a group this is also where other players' loot lines end up.)
        local w = Current()
        if w and type(text) == "string" then
            w.other = (w.other or 0) + 1
            local unread = ns.char.lootUnread
            unread[#unread + 1] = { at = time and time() or 0, text = text:sub(1, 200) }
            while #unread > 10 do table.remove(unread, 1) end
        end
        return
    end
    local w = Current()
    if w then w.lines = (w.lines or 0) + 1 end
    local kind = w and w.kind or "count"
    if kind == "fishing" then
        -- Every fished item is noted (only one that is opened later ever matters; the note
        -- never holds more than the bags do: FishedHeld)
        local id = ns.Util.LinkID(link)
        if id then ns.char.fished[id] = (ns.char.fished[id] or 0) + count end
    elseif kind == "unsure" then
        table.insert(w.held, { link = link, count = count })
    elseif kind == "count" then
        AddItem(link, count, nil, w and w.gather)
    end
end

local function OnMoney(text)
    if Hidden(text) then Unseen() return end
    local copper = Gold.ReadMoney(text)
    local w = Current()
    if not copper then
        -- A money line that can't be read counts no coins. It is kept (the last 10, with the
        -- character: KeepbagCharDB.goldUnread, and counted on its window in the loot log), so
        -- that a wording this client uses and Keepbag doesn't know can be found (0.10.3: until
        -- then it was dropped without a trace, and the saved loot log shows corpses that
        -- gave no line at all).
        if type(text) == "string" then
            if w then w.unread = (w.unread or 0) + 1 end
            local unread = ns.char.goldUnread
            unread[#unread + 1] = { at = time and time() or 0, text = text:sub(1, 200) }
            while #unread > 10 do table.remove(unread, 1) end
        end
        return
    end
    -- The line of a window that closed a moment ago: it counts as that window says. First the
    -- window owed exactly this amount; then, with no window to take the line, the newest one
    -- if it closed less than MONEY_LATE_SECONDS ago.
    -- (0.10.6: 0.10.5 had only the first rule, and in the game it caught 2 lines of 7: the
    -- other five came when their window was owed nothing yet. The loot log now says how long
    -- after its window closed a late line came, `wait`.)
    local late = Owed(copper)
    if not late and not w then
        local newest = lastWindow
        if newest and newest.closedAt and Now() - newest.closedAt <= MONEY_LATE_SECONDS then
            late = newest
            Gold.Settled(newest, copper)
        end
    end
    if late then
        late.coins = (late.coins or 0) + copper
        late.late = (late.late or 0) + 1
        late.wait = late.closedAt and math.floor((Now() - late.closedAt) * 10 + 0.5) / 10 or nil
        if late.entry then
            late.entry.coins, late.entry.late, late.entry.wait = late.coins, late.late, late.wait
        end
        if late.kind == "unsure" then
            table.insert(late.held, { money = copper }) -- (not settled yet: with what it holds back)
        elseif late.kind == "count" then
            AddMoney(copper, late.gather)
        end
        return
    end
    if w then
        w.lines = (w.lines or 0) + 1
        w.coins = (w.coins or 0) + copper
    elseif ns.char then
        -- (coins read with no loot window to put them on: KeepbagCharDB.goldLoose, so that
        -- "paid above coins" in the loot log can be told from a line that only came late; the
        -- last 10 with how long ago the newest window closed, KeepbagCharDB.goldLooseLog)
        ns.char.goldLoose = (ns.char.goldLoose or 0) + copper
        local loose = ns.char.goldLooseLog
        loose[#loose + 1] = { at = time and time() or 0, copper = copper,
            since = lastWindow and lastWindow.closedAt
                and math.floor((Now() - lastWindow.closedAt) * 10 + 0.5) / 10 or nil }
        while #loose > 10 do table.remove(loose, 1) end
    end
    local kind = w and w.kind or "count"
    if kind == "unsure" then
        table.insert(w.held, { money = copper })
    elseif kind == "count" then
        AddMoney(copper, w and w.gather)
    end
end

-- ---------------------------------------------------------------------------------------------
-- The clock: a second at a time, not while AFK
-- ---------------------------------------------------------------------------------------------
-- Whether you're AFK. In a chat lockdown (a boss fight, for one) the game hides the answer, and
-- testing a hidden value is an error: every second, in 0.14.0. Hidden counts as playing.
function Gold.Paused()
    local afk = UnitIsAFK and UnitIsAFK("player")
    if Hidden(afk) then return false end
    return afk and true or false
end

local lastTick
local function Tick()
    local session = Session()
    local now = Now()
    if session and lastTick then
        if not Gold.Paused() then
            -- (a long gap is a loading screen or a stall: counted, but never more than a minute)
            session.active = session.active + math.min(now - lastTick, 60)
        end
    end
    lastTick = now
end

-- The session's active seconds, without valuing anything (the window's clock, every second)
-- (with the time since the clock's last tick, so the shown second never depends on which
-- one-second timer runs first)
function Gold.Seconds()
    local session = Session()
    if not session then return 0 end
    local extra = 0
    if lastTick and not Gold.Paused() then
        extra = math.max(0, math.min(Now() - lastTick, 60))
    end
    return session.active + extra
end

-- ---------------------------------------------------------------------------------------------
-- What it comes to
-- ---------------------------------------------------------------------------------------------
-- Per hour, or nil when there isn't a minute yet
function Gold.PerHour(value, seconds)
    if not seconds or seconds < MIN_SECONDS then return nil end
    return math.floor(value * 3600 / seconds + 0.5)
end

local function ItemFacts(entry)
    local item = { id = entry.id, link = entry.link }
    if C_Item and C_Item.GetItemInfo then
        local name, _, quality, _, _, _, _, _, _, icon, sell, _, _, bind = C_Item.GetItemInfo(entry.link or entry.id)
        item.name, item.quality, item.icon, item.sell = name, quality, icon, sell
        item.bind = bind == 1 -- binds when picked up: can't be auctioned
    end
    return item
end

-- { seconds, coins, vendor, auction, vendorPerHour, auctionPerHour, loot, gather, quest,
--   unpriced, toOpen, rows, source }
-- vendor and auction are the totals, coins included. loot, gather and quest split them (0.7.0,
-- quest 0.12.0): each { vendor, auction, vendorPerHour, auctionPerHour }; gather is what came
-- from mining, herbalism and skinning, quest what quests handed in gave (their coins too),
-- loot everything else (coins too). rows: one per item still held (not
-- opened), with { link, name, count, vendor, auction } in copper, highest auction value first.
function Gold.Summary()
    local session = Session()
    local out = {
        seconds = 0, coins = 0, vendor = 0, auction = 0, unpriced = 0, toOpen = 0, rows = {},
        loot = { vendor = 0, auction = 0 }, gather = { vendor = 0, auction = 0 },
        quest = { vendor = 0, auction = 0 },
    }
    if not session then return out end
    local settings = ns.settings or {}
    out.seconds = session.active
    out.coins = session.money
    local gatherCoins = math.min(session.gatherMoney or 0, session.money)
    local questCoins = math.min(session.questMoney or 0, session.money - gatherCoins)
    local loot, gather, quest = out.loot, out.gather, out.quest
    local lootCoins = session.money - gatherCoins - questCoins
    loot.vendor, loot.auction = lootCoins, lootCoins
    gather.vendor, gather.auction = gatherCoins, gatherCoins
    quest.vendor, quest.auction = questCoins, questCoins
    for _, entry in pairs(session.items) do
        local left = entry.count - (entry.opened or 0)
        -- Things to open (a clam, a lockbox) count nothing themselves: what comes out does, once
        -- opened. (0.6.0 counted a looted clam at its own price and swapped that for its
        -- contents when opened.)
        if left > 0 and Gold.ToOpen(entry.id) then
            out.toOpen = out.toOpen + left
        elseif left > 0 then
            local item = ItemFacts(entry)
            local vendorUnit = item.sell and item.sell > 0 and item.sell or nil
            local auctionUnit = ns.Prices.Unit(item, settings)
            if not vendorUnit and not auctionUnit then out.unpriced = out.unpriced + 1 end
            local gathered = math.min(entry.gathered or 0, left)
            local quested = math.min(entry.quest or 0, left - gathered)
            local looted = left - gathered - quested
            local function Value(unit, count) return unit and math.floor(unit * count + 0.5) or 0 end
            loot.vendor = loot.vendor + Value(vendorUnit, looted)
            loot.auction = loot.auction + Value(auctionUnit, looted)
            gather.vendor = gather.vendor + Value(vendorUnit, gathered)
            gather.auction = gather.auction + Value(auctionUnit, gathered)
            quest.vendor = quest.vendor + Value(vendorUnit, quested)
            quest.auction = quest.auction + Value(auctionUnit, quested)
            out.rows[#out.rows + 1] = {
                link = entry.link, name = item.name, count = left,
                vendor = Value(vendorUnit, left), auction = Value(auctionUnit, left),
            }
        end
    end
    table.sort(out.rows, function(a, b)
        if a.auction ~= b.auction then return a.auction > b.auction end
        return tostring(a.name or a.link) < tostring(b.name or b.link)
    end)
    out.vendor = loot.vendor + gather.vendor + quest.vendor
    out.auction = loot.auction + gather.auction + quest.auction
    out.vendorPerHour = Gold.PerHour(out.vendor, out.seconds)
    out.auctionPerHour = Gold.PerHour(out.auction, out.seconds)
    for _, part in ipairs({ loot, gather, quest }) do
        part.vendorPerHour = Gold.PerHour(part.vendor, out.seconds)
        part.auctionPerHour = Gold.PerHour(part.auction, out.seconds)
    end
    out.source = ns.Prices.Describe(settings)
    return out
end

-- A clock that grows (0.7.3, the owner: "hh:mm:ss don't use 0s for values not there yet"):
-- "45", "3:07", "1:05:09"; only the fields after the first are padded
function Gold.Duration(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    local hours, minutes = math.floor(seconds / 3600), math.floor(seconds / 60) % 60
    seconds = seconds % 60
    if hours > 0 then return ("%d:%02d:%02d"):format(hours, minutes, seconds) end
    if minutes > 0 then return ("%d:%02d"):format(minutes, seconds) end
    return tostring(seconds)
end

local function Money(copper)
    return ns.Window and ns.Window.MoneyText and ns.Window.MoneyText(copper or 0) or tostring(copper)
end

-- The tracking, in a tooltip (the money's on the bag window, the small window's)
-- (noReset: leave out the right-click hint, for the small window, which has a button for it)
function Gold.FillTooltip(tooltip, noReset)
    local s = Gold.Summary()
    local grey = 0.6
    tooltip:AddLine("Gold this session")
    tooltip:AddDoubleLine("Time" .. (Gold.Paused() and " (paused: AFK)" or ""), Gold.Duration(s.seconds), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Coins", Money(s.coins), 1, 1, 1, 1, 1, 1)
    -- Loot, gathering, quests and their total, each at vendor / auction price (0.7.0; quests 0.12.0)
    local SLASH = "  |cff808080/|r  "
    local function Pair(vendor, auction)
        return (vendor and Money(vendor) or "-") .. SLASH .. (auction and Money(auction) or "-")
    end
    tooltip:AddLine(" ")
    tooltip:AddDoubleLine(" ", "vendor" .. SLASH .. "auction", 1, 1, 1, grey, grey, grey)
    tooltip:AddDoubleLine("Loot (coins included)", Pair(s.loot.vendor, s.loot.auction), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Gathering", Pair(s.gather.vendor, s.gather.auction), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Quests (coins included)", Pair(s.quest.vendor, s.quest.auction), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Total", Pair(s.vendor, s.auction), 1, 1, 1, 1, 1, 1)
    tooltip:AddLine(" ")
    tooltip:AddDoubleLine("Per hour", "vendor" .. SLASH .. "auction", 1, 0.82, 0, grey, grey, grey)
    tooltip:AddDoubleLine("Loot", Pair(s.loot.vendorPerHour, s.loot.auctionPerHour), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Gathering", Pair(s.gather.vendorPerHour, s.gather.auctionPerHour), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Quests", Pair(s.quest.vendorPerHour, s.quest.auctionPerHour), 1, 1, 1, 1, 1, 1)
    tooltip:AddDoubleLine("Total", Pair(s.vendorPerHour, s.auctionPerHour), 1, 0.82, 0, 1, 1, 1)
    if #s.rows > 0 then
        tooltip:AddLine(" ")
        tooltip:AddLine("Most worth (auction price)")
        for index = 1, math.min(5, #s.rows) do
            local row = s.rows[index]
            local label = (row.link or row.name or "?") .. (row.count > 1 and (" x" .. row.count) or "")
            tooltip:AddDoubleLine(label, Money(row.auction), 1, 1, 1, 1, 1, 1)
        end
    end
    if s.toOpen > 0 then
        tooltip:AddLine(("%d still to open (counted once opened)"):format(s.toOpen), grey, grey, grey)
    end
    if s.unpriced > 0 then
        tooltip:AddLine(("%d item%s without a price"):format(s.unpriced, s.unpriced == 1 and "" or "s"), grey, grey, grey)
    end
    tooltip:AddLine(" ")
    tooltip:AddLine("Prices: " .. tostring(s.source), grey, grey, grey)
    tooltip:AddLine("Gathering: veins mined, herbs picked, corpses skinned.", grey, grey, grey, true)
    tooltip:AddLine("Quests: the coins and the reward items of quests handed in.", grey, grey, grey, true)
    tooltip:AddLine("Fishing is left out, and anything opened that was fished up.", grey, grey, grey, true)
    tooltip:AddLine(Handed() and "Other items handed to you count as loot (Options)."
        or "Other items handed to you don't count (Options).", grey, grey, grey, true)
    if not noReset then
        -- (the money on the bag window: its two clicks)
        tooltip:AddLine("Left-click: show or hide the gold window", grey, grey, grey)
        tooltip:AddLine("Right-click: new session", grey, grey, grey)
    end
end

-- ---------------------------------------------------------------------------------------------
-- Events
-- ---------------------------------------------------------------------------------------------
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("LOOT_READY")
events:RegisterEvent("LOOT_OPENED")
events:RegisterEvent("LOOT_CLOSED")
events:RegisterEvent("CHAT_MSG_LOOT")
events:RegisterEvent("CHAT_MSG_MONEY")
events:RegisterEvent("QUEST_COMPLETE")
events:RegisterEvent("QUEST_ITEM_UPDATE")
events:RegisterEvent("QUEST_FINISHED")
events:RegisterEvent("QUEST_TURNED_IN")
-- (after the game's own: it only notes the choice, and changes nothing for the game)
if hooksecurefunc and GetQuestReward then hooksecurefunc("GetQuestReward", OnHandIn) end
-- (the player's own casts only: registered plainly it comes for every unit in sight, 0.10.3)
if events.RegisterUnitEvent then
    events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
else
    events:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
end
events:SetScript("OnEvent", function(_, event, a, b, c)
    if not ns.char then return end
    if event == "PLAYER_ENTERING_WORLD" then
        -- A new login starts a new session; a /reload or a loading screen carries on
        if a == true then Gold.Reset() end
    elseif event == "LOOT_READY" then
        OnLootWindow()
    elseif event == "LOOT_OPENED" then
        OnLootWindow(b == true or nil) -- (autoLoot, isFromItem)
    elseif event == "LOOT_CLOSED" then
        OnLootClosed()
    elseif event == "CHAT_MSG_LOOT" then
        OnLoot(a)
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        OnCast(a, c) -- (unit, cast GUID, spell ID)
    elseif event == "CHAT_MSG_MONEY" then
        OnMoney(a)
    elseif event == "QUEST_COMPLETE" then
        OnQuestOffer()
    elseif event == "QUEST_ITEM_UPDATE" then
        if offer and not offer.closedAt then OnQuestOffer() end
    elseif event == "QUEST_FINISHED" then
        OnQuestClosed()
    elseif event == "QUEST_TURNED_IN" then
        OnQuestTurnedIn(a, c) -- (quest, experience, copper)
    end
end)

ns.On("INIT", function()
    Valid()
    lastTick = Now()
    C_Timer.NewTicker(1, Tick)
end)

-- (for the tests)
function Gold.Window() return window end
