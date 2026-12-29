-- Keepbag under random use (tests\fuzz.py runs it, many times, each from a seed). A player who
-- does anything at any time and a game that answers late, not at all, or in an odd order: the
-- steps are in STEPS. After every step the rules are checked. A broken rule is told once per
-- run, with the step that broke it.
--
-- The rules that matter most stand between the addon and the game's three functions that can
-- lose an item (UseContainerItem, DeleteCursorItem, PickupContainerItem): what may go is worked
-- out here afresh, from the stand-in game and the saved marks, never with the addon's own code.
local F = {}

-- ---------------------------------------------------------------------------------------------
-- A value the game keeps secret from addons: it can be handed on, and nothing else
-- ---------------------------------------------------------------------------------------------
local secrets = setmetatable({}, { __mode = "k" })
local function Refuse() error("attempt to use a secret value", 2) end
local function Secret()
    local value = setmetatable({}, { __concat = Refuse, __index = Refuse, __len = Refuse, __eq = Refuse,
        __lt = Refuse, __le = Refuse, __add = Refuse, __sub = Refuse, __tostring = Refuse })
    secrets[value] = true
    return value
end

local plainType, plainText, plainCall, plainFormat = type, tostring, pcall, string.format
local osDate = os.date

-- allowed: the names of the globals the addon may make. spoil: spoilt saved data too.
function F.run(load, seed, steps, allowed, spoil, only)
    math.randomseed(seed)
    for _ = 1, 5 do math.random() end
    local R = math.random
    local function Any(list) return list[R(#list)] end
    local function Chance(percent) return R(100) <= percent end
    local broken, found = {}, {}
    -- How often the things that matter really happened (fuzz.py adds them up: a rule nothing
    -- ever came near says nothing)
    F.counts = {}
    local function Count(what) F.counts[what] = (F.counts[what] or 0) + 1 end
    local step, trail = "loading", {}
    -- (all of it, for fuzz.py: in letters it can read)
    local function Text() return (table.concat(found, "\1"):gsub("[\128-\255]", "?")) end
    local function Rule(ok, name, more)
        if ok or broken[name] then return ok end
        broken[name] = true
        found[#found + 1] = name .. "  [" .. step .. "] " .. plainText(more or "")
        if only then found[#found] = found[#found] .. "\n    " .. table.concat(trail, "\n    ") end
        return false
    end

    -- -----------------------------------------------------------------------------------------
    -- The game, stricter than the stand-in: values it refuses, secrets, a clock
    -- -----------------------------------------------------------------------------------------
    function issecretvalue(value) return secrets[value] == true end
    function type(value) if secrets[value] then return "string" end return plainType(value) end
    function tostring(value) if secrets[value] then return value end return plainText(value) end
    -- What fails inside the addon's own pcalls would never be seen: it is a finding too
    function pcall(fn, ...)
        local results = { plainCall(fn, ...) }
        if not results[1] then
            local why = plainText(results[2])
            if why:find("^[%w]+%.lua:") and not why:find("^fuzz%.lua") and not why:find("^wowstub%.lua") then
                Rule(false, "fails unseen: " .. why:sub(1, 150))
            end
        end
        return unpack(results, 1, table.maxn(results))
    end
    -- "%d" stops with an error past 2^31 in the game
    string.format = function(text, ...)
        local index = 0
        for kind in plainText(text):gsub("%%%%", ""):gmatch("%%[%d%.%-%+ #]*(%a)") do
            index = index + 1
            local value = select(index, ...)
            if kind == "d" and plainType(value) == "number" and (value ~= value or math.abs(value) >= 2 ^ 31) then
                error("integer overflow attempting to store " .. value, 2)
            end
        end
        return plainFormat(text, ...)
    end
    local wall = 1766000000 + R(0, 86400 * 400)
    function time() return math.floor(wall + Stub.now) end
    function date(text, at)
        if at ~= nil and plainType(at) ~= "number" then error("bad argument #2 to 'date' (number expected)", 2) end
        if at and (at ~= at or at < 0 or at > 2 ^ 35) then return nil end
        return osDate(text, at or time())
    end

    -- The frames refuse what the game's refuse
    local _, Frame = debug.getupvalue(getmetatable(UIParent).__index, 1)
    local POINTS = {}
    for _, point in ipairs({ "TOPLEFT", "TOP", "TOPRIGHT", "LEFT", "CENTER", "RIGHT", "BOTTOMLEFT", "BOTTOM", "BOTTOMRIGHT" }) do POINTS[point] = true end
    local plainFrame = {}
    for name, fn in pairs(Frame) do plainFrame[name] = fn end
    local function Number(value, what)
        if plainType(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
            error("bad argument to '" .. what .. "' (" .. plainText(value) .. ")", 3)
        end
    end
    function Frame:SetScale(scale)
        Number(scale, "SetScale")
        if scale <= 0 then error("SetScale(): Scale must be > 0", 2) end
        self.scale = scale
    end
    function Frame:SetSize(w, h) Number(w, "SetSize") Number(h, "SetSize") self.width, self.height = w, h end
    function Frame:SetWidth(w) Number(w, "SetWidth") self.width = w end
    function Frame:SetHeight(h) Number(h, "SetHeight") self.height = h end
    function Frame:SetAlpha(alpha) Number(alpha, "SetAlpha") self.alpha = alpha end
    function Frame:SetID(id) Number(id, "SetID") self.id = id end
    function Frame:SetFrameLevel(level) Number(level, "SetFrameLevel") self.level = level end
    function Frame:SetVerticalScroll(offset) Number(offset, "SetVerticalScroll") self.verticalScroll = offset end
    function Frame:SetPoint(point, a, b, c, d)
        if not POINTS[point] then error("SetPoint(): unknown point " .. plainText(point), 2) end
        for _, value in ipairs({ a or 0, b or 0, c or 0, d or 0 }) do
            if plainType(value) == "string" and not POINTS[value] then error("SetPoint(): unknown point " .. value, 2) end
            if plainType(value) == "boolean" then error("SetPoint(): bad argument", 2) end
            if plainType(value) == "number" then Number(value, "SetPoint") end
        end
        table.insert(self.points, { point, a, b, c, d })
        if #self.points > 20 then Rule(false, "a frame is given places without end", self.name or self.kind) end
    end
    for _, name in ipairs({ "SetColorTexture", "SetVertexColor", "SetTextColor", "SetBackdropColor", "SetBackdropBorderColor" }) do
        local old = plainFrame[name]
        Frame[name] = function(self, r, g, b, a)
            Number(r, name) Number(g, name) Number(b, name)
            if a ~= nil then Number(a, name) end
            return old(self, r, g, b, a)
        end
    end
    function Frame:SetText(text)
        if plainType(text) == "table" and not secrets[text] or plainType(text) == "boolean" or plainType(text) == "function" then
            error("SetText(): bad argument", 2)
        end
        self.text = plainType(text) == "number" and plainText(text) or text
        -- (a text box says so when its text is set, too)
        if self.kind == "EditBox" and self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, false) end
    end
    function Frame:SetValue(value)
        Number(value, "SetValue")
        if self.low then value = math.max(self.low, math.min(self.high, value)) end
        if value == self.sliderValue then return end
        self.sliderValue = value
        if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value, true) end
    end
    function Frame:GetLeft() if #self.points == 0 then return nil end return self.left or 500 end
    function Frame:GetTop() if #self.points == 0 then return nil end return self.top or 600 end
    function Frame:GetBottom() local top = self:GetTop() return top and top - (self.height or 0) end
    function Frame:SetClampedToScreen(on) self.clamped = on end
    function Frame:IsClampedToScreen() return self.clamped end
    -- A frame that hides or shows takes what is in it along, and each says so
    local function TellIn(frame, what)
        for _, child in ipairs(frame.children) do
            if child.shown and child.parent == frame then
                if child.scripts[what] then child.scripts[what](child) end
                TellIn(child, what)
            end
        end
    end
    function Frame:Show()
        local was = self:IsVisible()
        self.shown = true
        if not was and self:IsVisible() then
            if self.scripts.OnShow then self.scripts.OnShow(self) end
            TellIn(self, "OnShow")
        end
    end
    function Frame:Hide()
        local was = self:IsVisible()
        self.shown = false
        if was then
            if self.scripts.OnHide then self.scripts.OnHide(self) end
            TellIn(self, "OnHide")
        end
    end
    function Frame:SetShown(shown) if shown then self:Show() else self:Hide() end end
    function Frame:IsMouseOver() return R(2) == 1 end
    function CanAutoSetGamePadCursorControl() return R(2) == 1 end
    function IsMouseButtonDown() return R(3) > 1 end

    local broker, place -- what Keepbag hands the minimap libraries, where this run has them
    if Chance(40) then
        local data = { NewDataObject = function(_, _, object) broker = object return object end }
        local icon = { Register = function(_, _, _, where) place = where end, Show = function() end, Hide = function() end, Refresh = function() end }
        function LibStub(name) return name == "LibDataBroker-1.1" and data or name == "LibDBIcon-1.0" and icon or nil end
    end
    -- An auction addon, or several, with odd answers
    local function Price() return Any({ nil, 0, 1, 12345.6, 99999999, -5, "x" }) end
    if Chance(15) then
        Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = Price, GetAuctionPriceByItemID = Price, GetVendorPriceByItemID = Price,
            GetAuctionAgeByItemID = function() if Chance(10) then error("Auctionator is busy") end return R(9) end } } }
    end
    if Chance(15) then TSM_API = { ToItemString = function() return Any({ "i:101", nil }) end, GetCustomPriceValue = Price } end
    if Chance(10) then AucAdvanced = { API = { GetMarketValue = Price } } end
    if Chance(10) then AuxForeverAPI = { GetLatestPrice = function() return Price(), R(9) end, GetUsualPrice = Price } end
    if Chance(10) then RECrystallize_PriceCheck, RECrystallize_PriceCheckItemID = Price, Price end
    if Chance(10) then function OEMarketInfo(_, into) into.market, into.region = Price(), Price() end end
    function GetMinimapShape() return Any({ "ROUND", "SQUARE", "CORNER-TOPLEFT", "SIDE-LEFT", "TRICORNER-BOTTOMRIGHT", "odd", 5 }) end
    local names, BagTooltip = {}, nil -- (names: the globals there may be)
    -- The item buttons: nothing that moves or shows them in combat; and what they show is kept
    local makeFrame = CreateFrame
    function CreateFrame(kind, name, parent, templates)
        local frame = makeFrame(kind, name, parent, templates)
        if kind == "GameTooltip" and name then -- (a tooltip read by a Classic client's addon: its lines are globals)
            local count = 0
            local function Say(at, side, text, colour)
                names[name .. "Text" .. side .. at] = true
                _G[name .. "Text" .. side .. at] = { GetText = function() return text end, IsShown = function() return text ~= nil end,
                    GetTextColor = function() colour = colour or { r = 1, g = 1, b = 1 } return colour.r, colour.g, colour.b end }
            end
            function frame.ClearLines() count = 0 end
            function frame.NumLines() return count end
            function frame.SetBagItem(_, bag, slot)
                local data = BagTooltip(bag, slot)
                count = data and #data.lines or 0
                for at = 1, count do
                    Say(at, "Left", data.lines[at].leftText, data.lines[at].leftColor)
                    Say(at, "Right", data.lines[at].rightText, data.lines[at].rightColor)
                end
            end
        end
        if frame.protected then
            Rule(not Stub.lockdown, "an item button is made in combat")
            for _, method in ipairs({ "SetPoint", "ClearAllPoints", "SetScale", "Show", "Hide", "SetSize", "SetParent", "SetID", "SetShown",
                "SetFrameLevel", "EnableMouse", "SetAttribute", "SetAllPoints" }) do
                frame[method] = function(self, ...)
                    Rule(not Stub.lockdown, "an item button is moved in combat: " .. method)
                    local fn = Frame[method]
                    if fn then return fn(self, ...) end
                end
            end
            if frame.SetItemButtonTexture then
                frame.SetItemButtonTexture = function(self, texture) self.drawn = texture end
            end
        end
        return frame
    end
    function SetItemButtonTexture(button, texture) button.drawn = texture end
    function SetItemButtonCount(button, count) button.drawnCount = count end

    -- Hooks are the game's to forget at a reload
    local hooked = {}
    local plainHook = hooksecurefunc
    function hooksecurefunc(target, name, fn)
        if plainType(target) == "string" then target, name, fn = _G, target, name end
        if target == _G and hooked[name] == nil then hooked[name] = _G[name] end
        plainHook(target, name, fn)
    end

    -- -----------------------------------------------------------------------------------------
    -- Items: what each really is (truth); the game knows some only later (Stub.items)
    -- -----------------------------------------------------------------------------------------
    local client = (seed % 6 == 0) and Any({ "era", "tbc", "wrath", "mists" }) or "forever"
    BagTooltip = C_TooltipInfo.GetBagItem
    if client ~= "forever" then Stub.classic(client) end
    local GEAR = { "INVTYPE_HEAD", "INVTYPE_CHEST", "INVTYPE_FINGER", "INVTYPE_WEAPON", "INVTYPE_2HWEAPON", "INVTYPE_RANGED",
        "INVTYPE_SHIELD", "INVTYPE_TRINKET", "INVTYPE_CLOAK" }
    local NAMES = { "Broken Fang", "Cloth (50%)", "Fang [Old]", "X-ray ^ $", "Caf\195\169 Cup", "%d of %s", "a", "", "Linen Cloth", "Rune.*",
        "Very " .. ("long "):rep(20) .. "name" }
    local truth, ids = {}, {}
    for id = 101, 150 do
        local class = Any({ 0, 2, 4, 4, 7, 12, 12, 12, 15, 15, 9 })
        local quality = Any({ 0, 0, 0, 0, 1, 1, 2, 3, 4, 5 })
        local item = { name = Any(NAMES) .. (Chance(80) and (" " .. id) or ""), quality = quality, class = class, subclass = R(0, 9),
            level = R(1, 70), sell = Chance(15) and 0 or R(1, 90000), stack = Any({ 1, 5, 20, 200 }), bind = R(0, 1),
            use = Chance(20) or nil, openable = Chance(10) or nil }
        item.noValue = item.sell == 0 or nil
        if class == 2 or class == 4 then item.equipLoc, item.stack = Any(GEAR), 1 end
        if class == 12 then item.quest = Chance(80) or nil end
        if class == 2 or class == 4 then -- (the same for every one of its kind, as in the game)
            item.unusable, item.levelTooLow = Chance(25) and Any({ "type", "class" }) or nil, Chance(20) or nil
        end
        if Chance(4) then item.starts = 200 + R(40) end
        truth[id] = item
        ids[#ids + 1] = id
        if Chance(80) then Stub.items[id] = item end
    end
    truth[5523] = { name = "Small Clam", quality = 1, class = 7, subclass = 8, level = 1, sell = 5, stack = 20, bind = 0 }
    truth[3745] = { name = "Rune of Opening", quality = 1, class = 12, subclass = 0, level = 1, sell = 0, noValue = true, stack = 20, bind = 0, quest = true }
    Stub.items[5523], Stub.items[3745] = truth[5523], truth[3745]
    ids[#ids + 1], ids[#ids + 2] = 5523, 3745

    -- (class, slot and picture come with the client: known at once)
    function C_Item.GetItemInfoInstant(id)
        if plainType(id) ~= "number" then id = tonumber(plainText(id):match("item:(%d+)")) end
        local item = truth[id]
        if not item then return nil end
        return id, nil, nil, item.equipLoc or "", 100 + id, item.class, item.subclass
    end
    local plainInfo = C_Item.GetItemInfo
    function C_Item.GetItemInfo(item)
        if item == nil then error("Usage: C_Item.GetItemInfo(item)", 2) end
        return plainInfo(item)
    end
    do
        local plainTip = BagTooltip
        function BagTooltip(bag, slot)
            local list = Stub.bags[bag]
            local content = list and list[slot]
            if content and not Stub.items[content.id] then
                -- (an item the game doesn't have the details of yet)
                return { lines = { { leftText = "Retrieving item information", leftColor = { r = 1, g = 0.125, b = 0.125 } } } }
            end
            local data = plainTip(bag, slot)
            if data and truth[content.id].use then data.lines[#data.lines + 1] = { leftText = "Use: Does something.", leftColor = { r = 1, g = 1, b = 1 } } end
            return data
        end
    end
    if C_TooltipInfo and C_TooltipInfo.GetBagItem then
        C_TooltipInfo.GetBagItem = BagTooltip
        function C_TooltipInfo.GetItemByID(id)
            local item = Stub.items[id]
            if not item then return { lines = { { leftText = "Retrieving item information" } } } end
            local lines = { { leftText = item.name } }
            if item.openable then lines[2] = { leftText = "<Right Click to Open>" } end
            return { lines = lines }
        end
    end
    local function Link(id, suffix)
        return "|cffffffff|Hitem:" .. id .. ":" .. (Chance(10) and R(3000) or "") .. ":::::" .. (suffix or "") .. "::60:::::|h[" .. truth[id].name .. "]|h|r"
    end
    local function Content(id)
        local item = truth[id]
        local gear = item.class == 2 or item.class == 4
        local suffix = gear and Chance(30) and Any({ 5, 7, -12 }) or nil
        return { id = id, count = item.stack == 1 and 1 or R(3) == 1 and item.stack or R(item.stack), quality = not Chance(3) and item.quality or nil,
            link = Link(id, suffix), quest = item.quest, starts = item.starts, noValue = item.noValue, bound = (gear and Chance(70)) or nil,
            refund = Chance(4) and R(7200) or nil, inSet = gear and Chance(10) or nil,
            unusable = item.unusable, levelTooLow = item.levelTooLow }
    end
    function C_Container.GetContainerItemQuestInfo(bag, slot)
        local content = Stub.bags[bag] and Stub.bags[bag][slot]
        return { isQuestItem = content and content.quest or false, questID = content and content.starts or nil,
            isActive = content and content.active or false }
    end
    -- The key an item's marks are kept under, worked out here
    local function Key(content)
        local suffix = content.link:match("item:%d+:[^:]*:::::(%-?%d+):")
        return suffix and (content.id .. ":" .. suffix) or plainText(content.id)
    end

    -- -----------------------------------------------------------------------------------------
    -- Characters: each has its bags, bank, money and KeepbagCharDB
    -- -----------------------------------------------------------------------------------------
    local BANK_FIRST = client == "forever" and 6 or 5
    local NAMES_OF = { "Tester", "Zo\195\171", "Bob" }
    local people, me = {}, nil
    local function NewPerson(name)
        local bags = {}
        for bag = 0, 4 do bags[bag] = { size = bag == 0 and 16 or Any({ 0, 4, 6, 10, 16, 36 }), family = Chance(20) and Any({ 1, 2, 4, 8, 32, 256 }) or 0 } end
        if client == "forever" then
            bags[5] = Chance(30) and { size = R(20) } or nil
            for bag = 6, 11 do bags[bag] = { size = bag == 6 and 28 or Any({ 0, 6, 16 }) } end
            bags[-1] = { size = R(0, 12) }
            bags[-2] = { size = 6 }
        else
            bags[-1] = { size = NUM_BANKGENERIC_SLOTS }
            for bag = 5, 4 + NUM_BANKBAGSLOTS do bags[bag] = { size = Any({ 0, 6, 16 }) } end
            bags[-2] = { size = R(0, 12) }
        end
        for bag, list in pairs(bags) do
            if not (bag == -2 and client == "forever") then
                for slot = 1, list.size do if Chance(55) then list[slot] = Content(Any(ids)) end end
            end
        end
        return { name = name, bags = bags, money = R(0, 3) == 0 and R(500) or R(1, 9) * 10 ^ R(2, 10), tabs = R(1, 4), char = nil, quests = {}, guild = Any({ "Keepers", "Gu'ild-X", false }) }
    end

    -- -----------------------------------------------------------------------------------------
    -- Quests, and Questie's list of them
    -- -----------------------------------------------------------------------------------------
    local QUESTS, questItems, questList = {}, {}, {}
    for id, item in pairs(truth) do if item.class == 12 then questItems[#questItems + 1] = id end end
    table.sort(questItems)
    for id = 201, 240 do
        local function Item() return Any(questItems) end
        QUESTS[id] = {
            name = "Quest " .. id,
            objectives = Chance(70) and { nil, nil, { { Item() }, Chance(30) and { Item() } or nil }, nil, nil, Chance(10) and { { 1, "x", Item() } } or nil } or nil,
            requiredSourceItems = Chance(20) and { Item() } or nil, sourceItemId = Chance(20) and Item() or nil,
            startedBy = Chance(15) and { nil, nil, { Item() } } or nil,
            specialFlags = Chance(10) and 1 or 0, questFlags = Chance(10) and Any({ 4096, 32768 }) or 8,
            requiredRaces = Chance(10) and Any({ 1, 2, 3 }) or 0, requiredClasses = Chance(10) and Any({ 1, 128 }) or 0,
            exclusiveTo = Chance(8) and { 200 + R(40) } or nil,
        }
        questList[#questList + 1] = id
    end
    local related = { [Any(questItems)] = { 200 + R(40) } }
    local questieState = Chance(85) and "works" or Any({ "gone", "refuses" })
    local questieFails = {} -- "field:quest" that stops with an error when asked
    if Chance(25) then
        questieFails[Any({ "objectives", "requiredSourceItems", "sourceItemId", "startedBy", "specialFlags", "questFlags", "requiredRaces", "exclusiveTo" })
            .. ":" .. (200 + R(40))] = true
    end
    if questieState ~= "gone" then
        local lib = { Quest = {}, Item = {}, Enum = { raceMaskById = { [1] = 1 } } }
        for _, field in ipairs({ "objectives", "requiredSourceItems", "sourceItemId", "startedBy", "specialFlags", "questFlags", "requiredRaces",
            "requiredClasses", "exclusiveTo", "name" }) do
            lib.Quest[field] = function(id)
                if questieFails[field .. ":" .. id] then error("Questie can't read " .. field) end
                return QUESTS[id] and QUESTS[id][field]
            end
        end
        function lib.Quest.GetAllIds() return questList end
        function lib.Item.relatedQuests(id) return related[id] end
        function lib.Item.startQuest(id) return truth[id] and truth[id].starts end
        function GetLibQuestieDB() if questieState == "refuses" then return nil, "contract too old" end return lib end
    end
    local function NewQuests()
        local quests = {}
        for id, quest in pairs(QUESTS) do
            local state = R(10)
            local wants = {}
            for _, entry in ipairs(quest.objectives and quest.objectives[3] or {}) do wants[#wants + 1] = entry[1] end
            quests[id] = { title = quest.name, on = state == 1 or nil, done = state > 3 or nil, again = Chance(5) or nil, items = wants }
        end
        return quests
    end
    -- Whether a stack of a quest item is one nobody will miss, from the quests themselves
    local BUILTIN = { [3745] = true, [9173] = true, [9327] = true, [9978] = true, [12384] = true }
    local function Leftover(content)
        local item = truth[content.id]
        if not (item.class == 12 or content.quest or content.starts) then return false, "not a quest item" end
        if BUILTIN[content.id] then return false, "has a use" end
        if item.quality >= 3 then return false, "rare" end
        if item.use then return false, "can be used" end
        if content.active then return false, "the game says a quest needs it" end
        local mine, count, done = {}, 0, 0
        for id, quest in pairs(QUESTS) do
            local wants = quest.sourceItemId == content.id
            for _, entry in ipairs(quest.objectives and quest.objectives[3] or {}) do if entry[1] == content.id then wants = true end end
            for _, entry in ipairs(quest.objectives and quest.objectives[6] or {}) do if entry[3] == content.id then wants = true end end
            for _, entry in ipairs(quest.requiredSourceItems or {}) do if entry == content.id then wants = true end end
            for _, entry in ipairs(quest.startedBy and quest.startedBy[3] or {}) do if entry == content.id then wants = true end end
            if wants or content.starts == id then mine[id] = true end
        end
        for _, id in ipairs(related[content.id] or {}) do mine[id] = true end
        for id in pairs(mine) do
            count = count + 1
            local quest, state = QUESTS[id], Stub.quests[id]
            if state.on then return false, "on quest " .. id end
            if state.done then
                if state.again or quest.specialFlags == 1 or quest.questFlags ~= 8 then return false, "quest " .. id .. " can be done again" end
                done = done + 1
            else
                local never = (quest.requiredRaces ~= 0 and quest.requiredRaces % 2 == 0) or quest.requiredClasses == 1
                for _, other in ipairs(quest.exclusiveTo or {}) do if Stub.quests[other].done then never = true end end
                if not never then return false, "quest " .. id .. " isn't done" end
            end
        end
        if done == 0 then return false, "no quest of it is done" end
        return true
    end

    -- -----------------------------------------------------------------------------------------
    -- What may be sold (from the game and the saved marks)
    -- -----------------------------------------------------------------------------------------
    local WORN = { INVTYPE_HEAD = { "HeadSlot" }, INVTYPE_CHEST = { "ChestSlot" }, INVTYPE_CLOAK = { "BackSlot" }, INVTYPE_SHIELD = { "SecondaryHandSlot" },
        INVTYPE_2HWEAPON = { "MainHandSlot" }, INVTYPE_WEAPON = { "MainHandSlot", "SecondaryHandSlot" }, INVTYPE_FINGER = { "Finger0Slot", "Finger1Slot" },
        INVTYPE_RANGED = { "RangedSlot" } }
    -- (for the message) all there is to know about a stack
    local function Tell(content)
        local parts, item = {}, truth[content.id]
        for _, from in ipairs({ content, item }) do for key, value in pairs(from) do if key ~= "link" and key ~= "name" then parts[#parts + 1] = key .. "=" .. plainText(value) end end end
        table.sort(parts)
        local key, marks = Key(content), KeepbagDB.marks[me .. " - Testrealm"]
        for _, kind in ipairs({ "protected", "junk", "notJunk" }) do if marks[kind][key] ~= nil then parts[#parts + 1] = "marked " .. kind end end
        return key .. " (" .. table.concat(parts, " ") .. (Stub.items[content.id] and "" or " late") .. ")"
    end
    local ns
    local function Me() return me .. " - Testrealm" end
    local function Marks() return KeepbagDB.marks[Me()] end
    local function Protected(content) return Marks().protected[Key(content)] == true end
    local function RuleJunk(content)
        local item, settings = truth[content.id], ns.settings
        if not content.bound or content.quest or content.starts or content.noValue or not item.equipLoc then return false end
        if settings.junkUnusable and content.unusable then return true end
        if settings.junkOutgrown and WORN[item.equipLoc] and not item.use and not (item.class == 2 and item.subclass == 20) then
            local low
            for _, name in ipairs(WORN[item.equipLoc]) do
                local worn = Stub.worn[name]
                if worn then low = math.min(low or 999, truth[worn].level) elseif item.equipLoc == "INVTYPE_FINGER" then return false end
            end
            return low ~= nil and item.level < low * 0.75
        end
        return false
    end
    local function Junk(content)
        local key, marks = Key(content), Marks()
        if Protected(content) then return false end
        if marks.junk[key] then return true end
        if marks.notJunk[key] then return false end
        local quality = content.quality
        if quality == nil then quality = Stub.items[content.id] and truth[content.id].quality end
        return (quality == 0 and not content.noValue) or RuleJunk(content)
    end

    -- -----------------------------------------------------------------------------------------
    -- The game's functions that take an item away, watched
    -- -----------------------------------------------------------------------------------------
    local playerClick = false -- the player's own click on the game's button runs now
    local addonClick = false  -- a click on one of Keepbag's buttons runs now
    local deletes = 0         -- deletes in this click
    local sale = { count = 0, allowed = false, limit = true } -- since the last vendor opened or /kb selljunk
    local vendorDelay, vendorRefuses, bankFull = 0, false, false
    local reads = 0
    local said = 0
    local buybackOff, buybackHurt = false, false

    local keyring = client == "forever" and -1 or -2
    local function Refund(content) return (content.refund or 0) > 0 end
    local plainUse = C_Container.UseContainerItem
    local function Sold(bag, slot, content)
        Stub.bags[bag][slot] = nil
        content.locked = nil
        Stub.money = Stub.money + truth[content.id].sell * content.count
        content.protectedWhenSold = Protected(content) and ns.settings.buyBack == true or nil
        content.visit = Stub.visit
        table.insert(Stub.buyback, content)
        table.insert(Stub.sold, content)
        while #Stub.buyback > 12 do table.remove(Stub.buyback, 1) end
        -- (a list full of one and the same thing looks the same after one more sale: nothing in
        -- the game tells them apart, so nobody can be asked to)
        local same = 0
        for _, entry in ipairs(Stub.buyback) do if Key(entry) == Key(content) and entry.count == content.count then same = same + 1 end end
        if same >= 12 then buybackHurt = true end
        if Chance(50) then Stub.fire("MERCHANT_UPDATE") end
        Stub.fire("PLAYER_MONEY")
        Stub.fire("BAG_UPDATE", bag)
        Stub.fire("BAG_UPDATE_DELAYED")
        Stub.fire("MERCHANT_UPDATE")
    end
    function C_Container.UseContainerItem(bag, slot, unit, bankType, reagent)
        local content = Stub.bags[bag] and Stub.bags[bag][slot]
        if not playerClick then
            Rule(Stub.merchant or Stub.atBank or Stub.atGuild, "the addon uses an item with nothing open", content and truth[content.id].name)
            if Stub.merchant and content then
                local why = (Protected(content) and "protected") or (content.quest and "a quest item") or (content.starts and "starts a quest")
                    or (Refund(content) and "refundable") or (content.inSet and "in an equipment set") or (bag == keyring and "in the keyring")
                    or (not Junk(content) and "not junk")
                Rule(not why, "the addon sells an item that is " .. plainText(why), Tell(content))
                Rule(sale.allowed or ns.settings.sellJunk, "the addon sells without being asked")
                Rule(not Stub.cursorKind, "the addon sells with something in hand")
                if Stub.lockdown then Count("sales in combat") end
                if content and not content.locked and not vendorRefuses then sale.sold = (sale.sold or 0) + 1 Count("stacks sold") end
                if not content.locked then
                    if not sale.seen[content] then sale.count = sale.count + 1 end
                    sale.seen[content] = true
                end
                Rule(not sale.limit or not ns.settings.sellLimit or sale.count <= 12, "more than 12 stacks in one sale", sale.count)
            end
        end
        if not content or content.locked then return end
        if Stub.merchant then
            if content.noValue or vendorRefuses then return end
            if vendorDelay == 0 then return Sold(bag, slot, content) end
            content.locked = true
            local list = Stub.bags[bag]
            C_Timer.After(vendorDelay, function()
                content.locked = nil
                if Stub.merchant and Stub.bags[bag] == list and list[slot] == content then Sold(bag, slot, content) end
            end)
            return
        end
        return plainUse(bag, slot, unit, bankType, reagent)
    end
    function BuybackItem(index)
        local content = Stub.buyback[index]
        if not content then return end
        if not playerClick then Count("bought back") end
        local cost = truth[content.id].sell * content.count
        local function Back()
            if Stub.money < cost then return end
            for bag = 0, 4 do
                local list = Stub.bags[bag]
                for slot = 1, list and list.size or 0 do
                    if not list[slot] then
                        for at, entry in ipairs(Stub.buyback) do if entry == content then table.remove(Stub.buyback, at) break end end
                        list[slot] = content
                        Stub.money = Stub.money - cost
                        content.protectedWhenSold = nil
                        Stub.fire("PLAYER_MONEY")
                        Stub.fire("BAG_UPDATE_DELAYED")
                        Stub.fire("MERCHANT_UPDATE")
                        return
                    end
                end
            end
        end
        if vendorDelay == 0 then Back() else C_Timer.After(vendorDelay, Back) end
    end
    function GetBuybackItemInfo(index)
        local content = Stub.buyback[index]
        if not content then return nil end
        return truth[content.id].name, 1, truth[content.id].sell * content.count, content.count
    end
    local plainDelete = DeleteCursorItem
    function DeleteCursorItem()
        local held = Stub.cursorItem
        local content = held and Stub.bags[held.bag][held.slot]
        if content then
            deletes = deletes + 1
            Count("quest items deleted")
            local ok, why = Leftover(content)
            Rule(ok, "deletes an item that is still wanted", plainText(why) .. ": " .. Key(content))
            Rule(not Protected(content), "deletes a protected item", Key(content))
            Rule(not Stub.lockdown, "deletes in combat")
            Rule(addonClick, "deletes outside a click")
            Rule(deletes == 1, "deletes more than one stack in a click")
        end
        plainDelete()
    end
    Stub.realMoves = true
    local plainPickup = C_Container.PickupContainerItem
    local sorting = false
    function C_Container.PickupContainerItem(bag, slot)
        Stub.calls.Pickup = nil
        local content = Stub.bags[bag] and Stub.bags[bag][slot]
        if not playerClick and content and ns.JunkSort.Running() and not addonClick then
            Count("junk sort moves")
            Rule(Junk(content), "the junk sort moves something that isn't junk", Tell(content))
            Rule(KeepbagCharDB.pins[Key(content)] == nil, "the junk sort moves a pinned item")
            Rule(KeepbagCharDB.hiddenBags[bag] ~= true, "the junk sort moves things in a hidden bag")
        end
        return plainPickup(bag, slot)
    end
    local plainRead = C_Container.GetContainerItemInfo
    function C_Container.GetContainerItemInfo(bag, slot)
        reads = reads + 1
        return plainRead(bag, slot)
    end
    local plainShow = StaticPopup_Show
    for _, which in ipairs({ "CONFIRM_BUY_BANK_TAB", "CONFIRM_BUY_GUILDBANK_TAB", "GUILDBANK_DEPOSIT", "GUILDBANK_WITHDRAW", "CONFIRM_BUY_BANK_SLOT" }) do
        StaticPopupDialogs[which] = { OnAccept = function()
            if which == "CONFIRM_BUY_BANK_TAB" then
                Stub.bankTabs = math.min(Stub.bankMax, Stub.bankTabs + 1)
                Stub.fire("BANK_TABS_CHANGED")
            elseif which == "CONFIRM_BUY_BANK_SLOT" then
                PurchaseSlot()
            elseif which == "CONFIRM_BUY_GUILDBANK_TAB" then
                table.insert(Stub.guildTabs, { name = "New", icon = 1, items = {} })
                Stub.fire("GUILDBANK_UPDATE_TABS")
            end
        end }
    end
    function StaticPopup_Show(which, a, b, data)
        if which == "CONFIRM_BUY_BANK_TAB" or which == "CONFIRM_BUY_GUILDBANK_TAB" then
            Rule(Stub.gameAsks, "the addon itself puts the question for a protected purchase", which)
        end
        if Chance(50) then return end
        return plainShow(which, a, b, data)
    end

    -- -----------------------------------------------------------------------------------------
    -- Guild banks: the account's; the server sends a tab when it is asked
    -- -----------------------------------------------------------------------------------------
    local guilds, guildSeen = {}, {}
    for _, name in ipairs({ "Keepers", "Gu'ild-X" }) do
        local tabs = {}
        for tab = 1, R(0, 4) do
            local items = {}
            for slot = 1, 98 do if Chance(20) then items[slot] = { id = Any(ids), count = R(20), locked = Chance(3) or nil } end end
            tabs[tab] = { name = Chance(80) and Any({ "Main", "50% off", "" }) or nil, icon = 1, viewable = not Chance(20), deposit = Chance(70), withdraw = R(-1, 20), remaining = R(-1, 20), items = items }
        end
        guilds[name] = { tabs = tabs, money = R(0, 9) * 10 ^ R(0, 10) }
        guildSeen[name] = {}
    end
    function GetGuildBankWithdrawMoney() return Any({ -1, 0, 500, 10000, 2 ^ 64 }) end
    function CanWithdrawGuildBankMoney() return Chance(70) end
    local guildDelay = 0.1
    local function GuildSnapshot(tab)
        local copy = {}
        for slot, item in pairs(Stub.guildTabs[tab].items) do copy[slot] = item.id .. "x" .. item.count end
        return copy
    end
    function QueryGuildBankTab(tab)
        if not Stub.atGuild or not Stub.guildTabs[tab] then return end
        local visit = Stub.visit
        C_Timer.After(guildDelay, function()
            if not Stub.atGuild or Stub.visit ~= visit or not Stub.guildTabs[tab] or Stub.guildTabs[tab].viewable == false then return end
            Stub.sendGuildTab(tab)
        end)
    end
    -- (what the player last had on screen of a tab is what the copy should hold)
    local plainFire = Stub.fire
    function Stub.fire(event, ...)
        if event == "GUILDBANKBAGSLOTS_CHANGED" and Stub.atGuild then
            local tab = Stub.guildTabs[Stub.guildTab]
            if tab and Stub.guildSent[Stub.guildTab] and tab.viewable ~= false then guildSeen[Stub.guildName][Stub.guildTab] = GuildSnapshot(Stub.guildTab) end
        end
        return plainFire(event, ...)
    end

    -- -----------------------------------------------------------------------------------------
    -- Saved data, as the game writes and reads it
    -- -----------------------------------------------------------------------------------------
    local nodes
    local function Save(value, path, inside)
        local kind = plainType(value)
        nodes = nodes + 1
        if secrets[value] then Rule(false, "a secret value is saved", path) return nil end
        if kind == "number" then
            Rule(value == value and value ~= math.huge and value ~= -math.huge, "saved data holds a number that can't be read back", path)
            return value
        elseif kind == "string" then
            Rule(#value < 5000, "saved data holds an endless text", path)
            return value
        elseif kind == "boolean" or kind == "nil" then
            return value
        elseif kind ~= "table" then
            Rule(false, "saved data holds a " .. kind, path)
            return nil
        end
        if inside[value] then Rule(false, "saved data goes round in circles", path) return nil end
        inside[value] = true
        local copy = {}
        for key, inner in pairs(value) do
            Rule(plainType(key) ~= "table" and plainType(key) ~= "function", "saved data has an odd key", path)
            copy[key] = Save(inner, path .. "." .. plainText(key), inside)
        end
        inside[value] = nil
        return copy
    end
    local function Empty(value) return value == nil or (plainType(value) == "table" and next(value) == nil) end
    local function Same(a, b, path)
        if Empty(a) and Empty(b) then return true end -- (a list made by looking at it)
        if plainType(a) ~= plainType(b) then return false, path end
        if plainType(a) ~= "table" then return a == b, path end
        for key, value in pairs(a) do
            local ok, where = Same(value, b[key], path .. "." .. plainText(key))
            if not ok then return false, where end
        end
        for key in pairs(b) do if a[key] == nil and not Empty(b[key]) then return false, path .. "." .. plainText(key) end end
        return true
    end
    -- One thing somewhere in the saved data becomes something else
    local spoilt = false
    local SPOILT = { 5, -3, 0, "x", "", true, false, 0.5, 1e9, 1e300 }
    local function Spoil(root)
        local place, path = nil, ""
        while plainType(root) == "table" and next(root) ~= nil do
            local keys = {}
            for key in pairs(root) do keys[#keys + 1] = key end
            table.sort(keys, function(a, b) return plainText(a) < plainText(b) end)
            place = { root, Any(keys) }
            path = path .. "." .. plainText(place[2])
            root = root[place[2]]
            if Chance(25) then break end
        end
        if not place then return "nothing" end
        local old = place[1][place[2]]
        local new = Chance(20) and {} or Any(SPOILT)
        place[1][place[2]] = new
        return path .. ": " .. plainText(plainType(old) == "table" and "table" or old) .. " -> " .. plainText(plainType(new) == "table" and "{}" or new)
    end

    -- -----------------------------------------------------------------------------------------
    -- Loading, logging in, reloading
    -- -----------------------------------------------------------------------------------------
    local gameFrames, gameState = {}, {}
    for _, frame in ipairs(Stub.frames) do
        gameFrames[#gameFrames + 1] = frame
        local scripts = {}
        for name, fn in pairs(frame.scripts) do scripts[name] = fn end
        gameState[frame] = { scripts = scripts, parent = frame.parent, shown = frame.shown, points = frame.points, width = frame.width, height = frame.height }
    end
    for name in pairs(_G) do names[name] = true end
    for _, name in ipairs(allowed) do names[name] = true end
    names.KeepbagDB, names.KeepbagCharDB = true, true
    names.NUM_TOTAL_EQUIPPED_BAG_SLOTS, names.NUM_REAGENTBAG_SLOTS = true, true -- (the fuzzer's: a reagent bag slot)

    local bankSeen = {} -- character -> "bag:slot" -> "id x count" at the end of the last visit
    local coins = { at = 0 }
    local ambush = false -- something on this run makes the gold sums unsure for now
    local Window, Bank, Guild
    local function Settle() Stub.advance(1.5 + (Stub.merchant and vendorDelay * 2 or 0)) end
    local pickMe
    local function GetName(name)
        me = name
        people[name] = people[name] or NewPerson(name)
        local who = people[name]
        if next(who.quests) == nil then who.quests = NewQuests() end
        Stub.playerName, Stub.bags, Stub.money, Stub.quests, Stub.bankTabs = name, who.bags, who.money, who.quests, who.tabs
        Stub.bankSlots = math.min(who.tabs, 6)
        Stub.guildName = who.guild or nil
        Stub.guildTabs = who.guild and guilds[who.guild].tabs or {}
        Stub.guildMoney = who.guild and guilds[who.guild].money or 0
        KeepbagCharDB = who.char
    end
    local function Boot(isLogin)
        ns = load()
        Window, Bank, Guild = ns.Window, ns.BankWindow, ns.GuildWindow
        Stub.fire("PLAYER_LOGIN")
        Stub.fire("PLAYER_ENTERING_WORLD", isLogin, not isLogin)
    end
    local function Forget()
        -- The game after a reload: its own frames and functions as they were, nothing of ours
        Stub.frames = {}
        for _, frame in ipairs(gameFrames) do
            Stub.frames[#Stub.frames + 1] = frame
            local was = gameState[frame]
            frame.scripts = {}
            for name, fn in pairs(was.scripts) do frame.scripts[name] = fn end
            frame.parent, frame.shown, frame.keepbagOnHide = was.parent, was.shown, nil
            frame.events = {}
            for index = #frame.children, 1, -1 do
                if not gameState[frame.children[index]] and frame.children[index].kind ~= "Texture" and frame.children[index].kind ~= "FontString" then
                    table.remove(frame.children, index)
                end
            end
        end
        for name, fn in pairs(hooked) do _G[name] = fn end
        hooked = {}
        for name in pairs(_G) do
            if plainType(name) == "string" and name:find("^Keepbag") and name ~= "KeepbagDB" and name ~= "KeepbagCharDB" and name ~= "KeepbagQuestJunkDB" then _G[name] = nil end
        end
        Stub.timers, Stub.overrides, Stub.categories = {}, {}, {}
        UISpecialFrames = {}
        SlashCmdList = {}
        StaticPopupDialogs.KEEPBAG_RELOAD_FOR_THEME = nil
        Stub.cursorItem, Stub.cursorKind, Stub.cursorAmount, Stub.lootWindow, Stub.questOffer = nil, nil, nil, nil, nil
        Stub.merchant, Stub.atBank, Stub.atGuild, Stub.buyback, Stub.guildSent = false, false, false, {}, {}
        for _, list in pairs(Stub.bags) do for slot = 1, list.size do if list[slot] then list[slot].locked = nil end end end
        said = #Stub.chat
        sale = { count = 0, allowed = false, seen = {}, limit = true }
    end
    sale.seen = {}

    -- -----------------------------------------------------------------------------------------
    -- The rules
    -- -----------------------------------------------------------------------------------------
    local function Listen()
        for index = said + 1, #Stub.chat do
            local line = plainText(Stub.chat[index])
            if line:find("|cffff5555error|r", 1, true) or line:find("^ERROR ") then
                Rule(false, "an error inside: " .. line:gsub("^ERROR ", ""):gsub("^.-|r in [^:]*: ", ""):sub(1, 150))
            end
            local claimed = tonumber(line:match("Sold (%d+) junk"))
            if claimed then
                Count("sales")
                -- (known and left alone: at a vendor that takes nothing, stacks the player sorts or
                -- moves away during the sale are taken for sold, as only their slots are looked at)
                Rule(claimed <= (sale.sold or 0) or vendorRefuses, "a sale says it sold more than it did", claimed .. " for " .. (sale.sold or 0))
            end
            for _, words in ipairs({ "Junk sorted", "stopped sorting junk", "wouldn't take", "are kept", "is protected, so it" }) do
                if line:find(words, 1, true) then Count("said: " .. words) end
            end
            if line:find("this client has no", 1, true) then Rule(false, line) end
        end
        if #Stub.chat > 400 then Stub.chat = {} end
        said = #Stub.chat
    end

    -- What the window shows against what the bags hold (settled, out of combat or not)
    local function CheckWindow(win, where)
        if not win.IsShown() then return end
        local bags = {}
        if where == "bags" then
            for bag = 0, client == "forever" and (NUM_TOTAL_EQUIPPED_BAG_SLOTS or 4) or 4 do bags[#bags + 1] = bag end
            if Stub.keyring and client ~= "mists" then bags[#bags + 1] = keyring end
        else
            if client == "forever" then for bag = 6, 5 + Stub.bankMax do bags[#bags + 1] = bag end
            else bags[1] = -1 for bag = 5, 4 + NUM_BANKBAGSLOTS do bags[#bags + 1] = bag end end
        end
        local cells, at = win.Cells(), {}
        for index, cell in ipairs(cells) do
            if cell and cell.slot then
                Rule(at[cell.slot.key] == nil, "a slot is shown twice", cell.slot.key)
                at[cell.slot.key] = index
            end
        end
        local count = 0
        local combat = Stub.lockdown
        local free = 0
        for _, bag in ipairs(bags) do
            local list = Stub.bags[bag]
            for slot = 1, list and list.size or 0 do
                local key = bag .. ":" .. slot
                local content = list[slot]
                if KeepbagCharDB.hiddenBags[bag] ~= true then
                    count = count + 1
                    Rule(at[key], "a slot of the " .. where .. " is not in the window", key)
                end
                local button, cover = win.ButtonOf(key), win.Cover(key)
                if at[key] and not combat then
                    Rule(button and button:IsVisible(), "a slot's button doesn't show in the " .. where, key)
                end
                if at[key] and button and button.shown then
                    local want = content and 100 + content.id or nil
                    if rawget(button, "drawn") ~= want or (content and (button.drawnCount or 0) ~= content.count) then
                        Rule(false, "the window shows something else than the " .. where .. " hold" .. (combat and " (in combat)" or ""),
                            key .. ": " .. plainText(button.drawn) .. " x" .. plainText(button.drawnCount) .. " for " .. plainText(want) .. " x" .. plainText(content and content.count))
                    end
                    if content and not spoilt then
                        Rule(cover.protected.shown == Protected(content), "the protected mark is wrong", key)
                        Rule(cover.junk.shown == Junk(content) or not Stub.items[content.id], "the junk mark is wrong", key .. " shown " .. plainText(cover.junk.shown) .. " " .. Tell(content))
                    end
                    if content and Stub.merchant and Protected(content) then
                        Rule(cover.mouse == true, "a protected item has no guard at a vendor", key)
                        Rule(not (cover.passThroughButtons or ""):find("RightButton"), "the guard lets a right click through")
                    end
                    if not content and Stub.merchant and not win.Mode() then
                        Rule(cover.mouse ~= true, "an empty slot is guarded", key)
                    end
                end
            end
        end
        local shown = 0
        for _ in pairs(at) do shown = shown + 1 end
        Rule(shown == count, "the window shows more or fewer slots than the " .. where .. " have", shown .. " for " .. count)
        if where == "bags" then
            local _, money = win.FooterTexts()
            Rule(money == win.MoneyText(Stub.money), "the money shown is wrong", plainText(money) .. " for " .. Stub.money)
        end
    end

    local function CheckGold()
        local gold = KeepbagCharDB.gold
        if plainType(gold) ~= "table" then return Rule(false, "no gold session") end
        if spoilt then ns.Gold.Summary() return end
        for key, entry in pairs(gold.items) do
            Rule((entry.opened or 0) <= entry.count and (entry.opened or 0) >= 0, "more opened than looted", key)
            Rule((entry.gathered or 0) + (entry.quest or 0) <= entry.count, "more gathered and given than there are", key)
            Rule(entry.count == math.floor(entry.count) and entry.count > 0, "an odd count in the gold session", entry.count)
        end
        Rule(gold.money >= 0 and (gold.gatherMoney or 0) + (gold.questMoney or 0) <= gold.money, "the coins' parts are more than the coins")
        local s = ns.Gold.Summary()
        local vendor, auction = s.coins, s.coins
        for _, row in ipairs(s.rows) do vendor = vendor + row.vendor auction = auction + row.auction end
        Rule(math.abs(vendor - s.vendor) <= #s.rows * 3 and math.abs(auction - s.auction) <= #s.rows * 3, "the gold total is not the sum of its rows", vendor .. " " .. s.vendor)
        Rule(s.loot.vendor + s.gather.vendor + s.quest.vendor == s.vendor, "the gold total is not the sum of its parts")
    end

    local LIMITS = { goldLog = 40, goldUnread = 10, lootUnread = 10, goldLooseLog = 10, questLog = 20 }
    local function CheckSaved()
        nodes = 0
        Save(KeepbagDB, "KeepbagDB", {})
        Rule(nodes < 60000, "KeepbagDB grows without end", nodes)
        nodes = 0
        Save(KeepbagCharDB, "KeepbagCharDB", {})
        Rule(nodes < 12000, "KeepbagCharDB grows without end", nodes)
        Save(KeepbagQuestJunkDB, "KeepbagQuestJunkDB", {})
        for key, limit in pairs(LIMITS) do Rule(#(KeepbagCharDB[key] or {}) <= limit, "a log grows past its end: " .. key) end
        Rule(#KeepbagQuestJunkDB.log <= 200, "a log grows past its end: deletes")
        local marks = Marks()
        for key in pairs(marks.protected) do Rule(not marks.junk[key] or spoilt, "an item is protected and junk", key) end
        if not spoilt then
            for _, key in ipairs({ "columns", "bankColumns", "guildColumns" }) do Rule(ns.settings[key] >= 6 and ns.settings[key] <= 24, "a setting out of its range: " .. key, ns.settings[key]) end
            for _, key in ipairs({ "rows", "bankRows", "guildRows" }) do Rule(ns.settings[key] >= 2 and ns.settings[key] <= 40, "a setting out of its range: " .. key, ns.settings[key]) end
            for _, key in ipairs({ "scale", "bankScale", "guildScale", "goldScale", "optionsScale" }) do Rule(ns.settings[key] >= 0.59 and ns.settings[key] <= 1.61, "a setting out of its range: " .. key, ns.settings[key]) end
        end
    end

    local function CheckBuyback()
        if not Stub.merchant or not ns.settings.buyBack or buybackHurt then return end
        local free = 0
        for bag = 0, 4 do local list = Stub.bags[bag] for slot = 1, list and list.size or 0 do if not list[slot] then free = free + 1 end end end
        for _, content in ipairs(Stub.buyback) do
            if content.protectedWhenSold and content.visit == Stub.visit and Protected(content) and free > 0
                and Stub.money >= truth[content.id].sell * content.count then
                Rule(false, "a protected item stays sold", Key(content))
            end
        end
    end

    local function CheckBankCopy()
        if spoilt then return end
        for name, seen in pairs(bankSeen) do
            local copy = KeepbagDB.banks and KeepbagDB.banks[name]
            if not copy then Rule(false, "a bank's copy is lost", name) else
                for key, what in pairs(seen) do
                    local item = copy.items[key]
                    Rule(item and item.id .. "x" .. item.count == what, "a bank's copy is not what was there", name .. " " .. key .. " " .. what)
                end
                for key in pairs(copy.items) do Rule(seen[key], "a bank's copy holds what was not there", name .. " " .. key) end
            end
        end
    end
    local function CheckGuildCopy()
        if spoilt then return end
        for name, tabs in pairs(guildSeen) do
            local copy = KeepbagDB.guildBanks and KeepbagDB.guildBanks[name .. " - Testrealm"]
            for tab, seen in pairs(tabs) do
                local kept = copy and copy.tabs[tab] and copy.tabs[tab].items
                if not kept then Rule(false, "a guild bank tab's copy is lost", name .. " " .. tab) else
                    local right, count = true, 0
                    for slot, what in pairs(seen) do
                        count = count + 1
                        if not kept[slot] or kept[slot].id .. "x" .. kept[slot].count ~= what then right = false end
                    end
                    local has = 0
                    for slot in pairs(kept) do has = has + 1 if not seen[slot] then right = false end end
                    Rule(right, next(kept) and "a guild bank tab's copy is not what was seen" or "a guild bank tab's copy is emptied", name .. " " .. tab .. ": " .. has .. " stacks for " .. count)
                end
            end
        end
    end

    -- -----------------------------------------------------------------------------------------
    -- What happens
    -- -----------------------------------------------------------------------------------------
    local function Bagged() -- a slot in the bags that holds something
        for _ = 1, 30 do
            local bag = R(0, 4)
            local list = Stub.bags[bag]
            if list and list.size > 0 then
                local slot = R(list.size)
                if list[slot] and not list[slot].locked then return bag, slot, list[slot] end
            end
        end
    end
    local function Changed(bag)
        Stub.fire("BAG_UPDATE", bag)
        if Chance(95) then Stub.fire("BAG_UPDATE_DELAYED") else C_Timer.After(0.2, function() Stub.fire("BAG_UPDATE_DELAYED") end) end
    end
    local function BankSnapshot()
        local copy = {}
        local first, last = BANK_FIRST, client == "forever" and 5 + Stub.bankMax or 4 + NUM_BANKBAGSLOTS
        local function Bag(bag)
            local list = Stub.bags[bag]
            for slot = 1, list and list.size or 0 do if list[slot] then copy[bag .. ":" .. slot] = list[slot].id .. "x" .. list[slot].count end end
        end
        if client ~= "forever" then Bag(-1) end
        for bag = first, last do Bag(bag) end
        return copy
    end
    local function CloseVisits()
        if Stub.merchant then
            Stub.merchant = false
            MerchantFrame:Hide()
            Stub.fire("MERCHANT_CLOSED")
            if Chance(30) then Stub.fire("MERCHANT_CLOSED") end
            CloseAllBags(MerchantFrame)
            Stub.buyback = Chance(50) and Stub.buyback or {}
        end
        if Stub.atBank then
            bankSeen[Me()] = BankSnapshot()
            Stub.closeBank()
            if Chance(30) then Stub.fire("BANKFRAME_CLOSED") end
        end
        if Stub.atGuild then
            guilds[Stub.guildName].money = Stub.guildMoney
            Stub.closeGuild()
            step = step .. ", the guild bank closes"
            CheckGuildCopy()
        end
    end
    -- (a window's own x ends a visit through the game's function)
    local plainCloseBank = Stub.closeBank
    function Stub.closeBank() if Stub.atBank then bankSeen[Me()] = BankSnapshot() end plainCloseBank() end

    local function Click(frame, mouse)
        if frame.kind == "CheckButton" then frame.checked = not frame.checked end
        if frame.scripts.PreClick then frame.scripts.PreClick(frame, mouse, false) end
        if frame.scripts.OnClick then frame.scripts.OnClick(frame, mouse, false) end
    end
    -- The player's click on a slot of a window: the cover takes it when it is up, else the button
    local function ClickSlot(win, key, mouse)
        local button, cover = win.ButtonOf(key), win.Cover(key)
        if not button or not button:IsVisible() then return end
        if cover and cover.shown and cover.mouse and not (cover.passThroughButtons or ""):find(mouse, 1, true) then
            addonClick, deletes = true, 0
            Click(cover, mouse)
            addonClick = false
            return "cover"
        end
        if button.protected then
            local bag, slot = button:GetParent():GetID(), button:GetID()
            local content = Stub.bags[bag] and Stub.bags[bag][slot]
            playerClick = true
            local ok, why = plainCall(Click, button, mouse)
            playerClick = false
            if not ok then error(why, 0) end
            if content and mouse == "RightButton" and Stub.merchant then
                Rule(not (Protected(content) and (content.locked or Stub.bags[bag][slot] ~= content or content.protectedWhenSold)),
                    "a right click sells a protected item", key .. (Stub.lockdown and " in combat" or ""))
            end
            return "button"
        end
        Click(button, mouse)
        return "copy"
    end
    local function VisibleFrames(script)
        local list = {}
        for _, frame in ipairs(Stub.frames) do
            if frame.scripts[script] and not frame.protected and not gameState[frame] and frame.mouse ~= false and frame:IsVisible()
                and not (rawget(frame, "buy") and frame.buy:IsVisible())
                and GuildBankFrame.BuyInfo.PurchaseButton.parent ~= frame then -- (the game's own button lies over that one)
                list[#list + 1] = frame
            end
        end
        return list
    end
    local function RandomKey(win)
        local cells = win.Cells()
        if not cells or #cells == 0 then return end
        for _ = 1, 10 do
            local cell = Any(cells)
            if cell and cell.slot then return cell.slot.key end
        end
    end
    local WORDS = { "", " ", "%", "%d", "[", "(", "fang", "FANG", "^", ".*", "%b()", "caf\195\169", "\255", ("x"):rep(64), "50%", "-", "|cff", "of the" }
    local COMMANDS = { "", "sort", "sortjunk", "bank", "forgetbank", "forgetbank bob", "forgetbank Zo\195\171", "forgetbank tester - testrealm", "forgetbank %",
        "guild", "gold", "gold reset", "options", "config", "welcome", "minimap", "columns", "columns 8", "columns 0", "columns -1", "columns 1e400", "columns nan",
        "columns 7.9", "columns 99999999999", "hitch", "hitch test", "hitch parts", "hitch backpack", "hitch gamepad", "selljunk", "help", "%s%d", "|", "  SORT  ", "\0",
        ("y"):rep(255) }

    local function LootWindow()
        -- Coins that are not like any others, so that the sums can be told apart
        coins.at = coins.at + 1
        local money = Chance(60) and 1000 + coins.at * 7 + R(0, 1) * 10 ^ R(5, 8) or nil
        local items = {}
        for _ = 1, R(0, 3) do local id = Any(ids) items[#items + 1] = { id, truth[id].stack == 1 and 1 or R(5) } end
        return money, items
    end
    local function GoldNow()
        local gold, count, quest = KeepbagCharDB.gold, 0, 0
        for _, entry in pairs(gold.items) do count = count + entry.count quest = quest + (entry.quest or 0) end
        return gold.money, count, gold.questMoney or 0, quest
    end
    local function Line(id, count)
        local text = "You receive loot: " .. Link(id) .. (count > 1 and "x" .. count or "") .. "."
        Stub.fire("CHAT_MSG_LOOT", text)
    end

    local STEPS = {}
    local function Step(weight, name, fn) STEPS[#STEPS + 1] = { weight = weight, name = name, fn = fn } end

    Step(10, "the bags change", function()
        for _ = 1, R(4) do
            local bag = R(10) == 1 and keyring or R(0, 5)
            local list = Stub.bags[bag]
            if list and list.size > 0 then
                local slot = R(list.size)
                if not (list[slot] and list[slot].locked) then
                    local what = R(5)
                    if what == 1 then list[slot] = nil
                    elseif what == 2 and list[slot] then list[slot].count = R(truth[list[slot].id].stack)
                    elseif what == 3 and list[slot] then
                        local content = list[slot]
                        if truth[content.id].equipLoc then content.inSet = Chance(50) or nil end
                        content.refund = Chance(20) and 500 or nil
                    else list[slot] = Content(Any(ids)) end
                end
                Changed(bag)
            end
        end
    end)
    Step(2, "a bag is swapped", function()
        local bag = R(4)
        for slot = 1, Stub.bags[bag].size do if Stub.bags[bag][slot] and Stub.bags[bag][slot].locked then return end end
        if Stub.cursorItem then return end
        local new = { size = Any({ 0, 1, 6, 16, 36 }), family = Chance(30) and Any({ 1, 2, 4, 8, 256, 1024 }) or 0 }
        for slot = 1, new.size do if Chance(50) then new[slot] = Content(Any(ids)) end end
        Stub.bags[bag] = new
        if Chance(30) then Stub.keyring = not Stub.keyring end
        if Chance(20) and client == "forever" then
            NUM_TOTAL_EQUIPPED_BAG_SLOTS, NUM_REAGENTBAG_SLOTS = 5, 1
            Stub.bags[5] = Stub.bags[5] or { size = 12 }
        end
        Stub.fire("BAG_CONTAINER_UPDATE")
        Changed(bag)
    end)
    Step(4, "an item's details arrive", function()
        local id = Any(ids)
        Stub.items[id] = truth[id]
        Stub.fire("GET_ITEM_INFO_RECEIVED", id, true)
    end)
    Step(1, "an item's details don't arrive", function()
        Stub.fire("GET_ITEM_INFO_RECEIVED", Any({ 1, 101, 120, 999999 }), false)
        Stub.fire("GET_ITEM_INFO_RECEIVED")
    end)
    Step(7, "time", function()
        local seconds = Any({ 0, 0.05, 0.1, 0.3, 0.5, 1, 3, 10, 70 })
        step = "time, " .. seconds .. " s"
        Stub.advance(1.1)
        local before, session = ns.Gold.Seconds(), KeepbagCharDB.gold
        Stub.advance(seconds)
        if spoilt or session ~= KeepbagCharDB.gold then return end
        local passed = ns.Gold.Seconds() - before
        if Stub.afk == true then Rule(passed <= 1.01, "the gold clock runs while AFK", passed)
        else Rule(math.abs(passed - seconds) <= 1.01, "the gold clock doesn't follow the time", passed .. " for " .. seconds) end
    end)
    Step(1, "the day changes", function() wall = wall + Any({ 3600, 86400, 86400 * 30, -3600, -86400 }) end)
    Step(1, "AFK", function()
        local new = Any({ true, false, "secret" })
        if new == "secret" then new = Secret() end
        Stub.afk = new
        function UnitIsAFK() return new end
        Stub.advance(1.1)
    end)
    Step(4, "combat", function()
        if Stub.lockdown then
            Stub.lockdown = false
            Stub.fire("PLAYER_REGEN_ENABLED")
        else
            Stub.lockdown = true
        end
        step = Stub.lockdown and "combat starts" or "combat ends"
    end)
    Step(6, "a command", function()
        local word = Any(COMMANDS)
        step = "/kb " .. word
        -- (while a sale is under way this starts no new one)
        if word == "selljunk" and not Stub.parts.Keepbag_JunkSeller.Sell.Running() then sale = { count = 0, allowed = true, seen = {}, limit = true } end
        SlashCmdList.KEEPBAG(word)
        if word:find("^forgetbank %a") then -- (another character's copy, forgotten as asked)
            local who = word:match("^forgetbank (.+)$"):lower()
            for name in pairs(bankSeen) do
                if name ~= Me() and (name:lower() == who or name:lower():match("^(.-) %- ") == who) then bankSeen[name] = nil end
            end
        end
    end)
    Step(14, "a click", function()
        Stub.advance(0) -- (the player sees what is drawn)
        local list = VisibleFrames("OnClick")
        if #list == 0 then return end
        local frame = Any(list)
        step = "a click on " .. plainText(frame.name or frame.tooltip or (frame.label and frame.label.GetText and frame.label:GetText()) or frame.kind):sub(1, 40):gsub("%s+", " ")
        addonClick, deletes = true, 0
        Click(frame, Any({ "LeftButton", "LeftButton", "RightButton" }))
        addonClick = false
    end)
    Step(6, "the mouse on something", function()
        local script = Any({ "OnEnter", "OnEnter", "OnLeave", "OnMouseDown", "OnMouseUp", "OnDragStart", "OnDragStop", "OnReceiveDrag", "OnMouseWheel",
            "OnEscapePressed", "OnEnterPressed", "OnEditFocusGained", "OnEditFocusLost" })
        local list = VisibleFrames(script)
        if #list == 0 then return end
        local frame = Any(list)
        step = script .. " on " .. plainText(frame.name or frame.kind)
        Stub.cursor = { R(0, 1900), R(0, 1000) }
        local arg = (script == "OnMouseWheel" and Any({ 1, -1 })) or ((script == "OnMouseDown" or script == "OnMouseUp") and Any({ "LeftButton", "RightButton" })) or nil
        frame.scripts[script](frame, arg)
    end)
    Step(4, "frames go by", function()
        for _ = 1, R(5) do
            Stub.cursor = { R(0, 1900), R(0, 1000) }
            for _, frame in ipairs({ unpack(Stub.frames) }) do
                if frame.scripts.OnUpdate and frame:IsVisible() then frame.scripts.OnUpdate(frame, Any({ 0.016, 0.2, 1.5 })) end
            end
            Stub.advance(0.02)
        end
    end)
    Step(3, "a slider or a box", function()
        local list = {}
        for _, frame in ipairs(Stub.frames) do
            if (frame.kind == "Slider" or frame.kind == "EditBox") and frame:IsVisible() then list[#list + 1] = frame end
        end
        if #list == 0 then return end
        local frame = Any(list)
        if frame.kind == "Slider" then
            step = "a slider"
            frame:SetValue(frame.low + math.random() * (frame.high - frame.low))
        else
            local word = Any(WORDS)
            step = "typing " .. word
            frame:Type(word)
        end
    end)
    Step(2, "a menu of the game's", function()
        for _, frame in ipairs(Stub.frames) do
            if rawget(frame, "menu") and frame:IsVisible() and Chance(40) then
                local entries = Stub.menu(frame)
                if #entries > 0 then Any(entries).pick() end
                return
            end
        end
    end)
    Step(6, "the mouse on a slot", function()
        Stub.advance(0)
        local win = Any({ Window, Window, Bank, Guild })
        if not win.IsShown() then win.Show() Stub.advance(0) end
        local cells = win.Cells() or {}
        if #cells == 0 then return end
        local at = R(#cells)
        local key = cells[at] and cells[at].slot and cells[at].slot.key
        for _, frame in ipairs({ key and win.Cover(key) or win, key and win.ButtonOf(key) or win, win.BagButton(R(0, 9)) or win, win.TabButton and win.TabButton(R(4)) or win }) do
            if frame ~= win and frame:IsVisible() then
                for _, script in ipairs({ "OnEnter", "OnLeave" }) do
                    if frame.scripts[script] then
                        playerClick = frame.protected
                        frame.scripts[script](frame)
                        playerClick = false
                    end
                end
            end
        end
    end)
    Step(3, "all of an item at once", function()
        Stub.advance(0)
        local win = Any({ Window, Window, Bank, Guild })
        if not win.IsShown() then return end
        local key = RandomKey(win)
        if not key then return end
        step = "all of an item at once, " .. key
        Stub.alt = true
        ClickSlot(win, key, "RightButton")
        Stub.alt = false
        if ns.Bags.Moving() then Count("moves of a whole item") end
        if Chance(50) then Stub.advance(Any({ 0.1, 1, 8 })) end
    end)
    Step(3, "sizing with the right button", function()
        local list = VisibleFrames("OnMouseDown")
        if #list == 0 then return end
        local frame = Any(list)
        frame.scripts.OnMouseDown(frame, "RightButton")
        for _ = 1, R(4) do
            Stub.cursor = { R(0, 1900), R(0, 1000) }
            ns.Look.ScaleFollow()
        end
        if Chance(80) and frame.scripts.OnMouseUp then frame.scripts.OnMouseUp(frame, "RightButton") end
    end)
    Step(3, "a choice from a list", function()
        -- (a drop-down of Keepbag's own: its button, then one of the rows)
        local rows = {}
        for _, frame in ipairs(Stub.frames) do if rawget(frame, "option") and frame.kind == "Button" and frame:IsVisible() then rows[#rows + 1] = frame end end
        if #rows == 0 then
            ns.Options.Show(Any({ "general", "appearance", "gold" }))
            for _, control in pairs(ns.Options.controls) do
                if plainType(control) == "table" and rawget(control, "onSelect") and Chance(50) then
                    local click = control.scripts.OnClick or control.scripts.OnMouseDown
                    if click then click(control, "LeftButton") break end
                end
            end
            for _, frame in ipairs(Stub.frames) do if rawget(frame, "option") and frame.kind == "Button" and frame:IsVisible() then rows[#rows + 1] = frame end end
        end
        if #rows == 0 then return end
        local row = Any(rows)
        step = "the choice " .. plainText(row.option.text)
        Click(row, "LeftButton")
    end)
    Step(2, "a minimap addon", function()
        local what = R(4)
        if what == 1 then Keepbag_OnAddonCompartmentClick("Keepbag", Any({ "LeftButton", "RightButton", nil }))
        elseif what == 2 then Keepbag_OnAddonCompartmentEnter("Keepbag", nil) Keepbag_OnAddonCompartmentLeave()
        elseif broker then
            if what == 3 then broker.OnClick(nil, Any({ "LeftButton", "RightButton" })) else broker.OnTooltipShow(GameTooltip) end
            if place then
                place.minimapPos = Any({ 0, 359, 12.5 })
                place.hide = Chance(50)
                Rule(ns.settings.minimapButton == not place.hide, "the minimap library and the settings differ")
            end
        end
    end)
    Step(3, "options", function() ns.Options.Show(Any({ "general", "appearance", "banks", "gold", nil })) end)
    Step(3, "a setting", function()
        local key = Any({ "sellJunk", "sellLimit", "priceSource", "junkUnusable", "junkOutgrown", "buyBack", "takeOver", "sections", "search", "bagBar", "handedItems", "goldWindow",
            "hideGameBagBar", "bankTakeOver", "guildTakeOver", "minimapButton", "auctionCut" })
        step = "setting " .. key
        if key == "priceSource" then ns.settings[key] = Any({ "auto", "vendor", "auctionator", "tsm-market", "auctioneer", "aux-latest", "aux-usual", "recrystallize", "oribos", "gone" })
        else ns.settings[key] = not ns.settings[key] end
        if key == "buyBack" then buybackHurt = true end
        if key == "sellLimit" then sale.limit = false end
        ns.Fire("SETTINGS")
    end)
    Step(1, "another look", function()
        ns.settings.theme = Any(ns.Look.THEMES).key
        local scheme = ns.Look.Theme(ns.settings.theme)
        if scheme.schemes then ns.Look.SetScheme(scheme, Any(scheme.schemes).key) end
        ns.settings.accentMode = Any({ "theme", "class", "custom" })
        if Chance(50) then ns.settings.accentColor = { math.random(), math.random(), math.random() } end
        step = "the look " .. ns.settings.theme
        ns.Look.ApplyTheme()
        ns.Fire("SETTINGS")
    end)
    Step(1, "the colour picker", function()
        local info = ColorPickerFrame.info
        if not info then return end
        ColorPickerFrame.picked = { math.random(), math.random(), math.random() }
        if Chance(70) then info.swatchFunc() else info.cancelFunc() end
    end)
    Step(5, "a vendor", function()
        if Stub.merchant then return CloseVisits() end
        CloseVisits()
        Stub.visit = (Stub.visit or 0) + 1
        vendorDelay, vendorRefuses = Any({ 0, 0, 0.1, 0.25, 0.8, 4 }), Chance(5)
        buybackHurt = false
        sale = { count = 0, allowed = false, seen = {}, limit = true }
        if Chance(25) then -- (after a long day: bags full of greys)
            local greys = {}
            for _, id in ipairs(ids) do if truth[id].quality == 0 and truth[id].sell > 0 and truth[id].class ~= 12 then greys[#greys + 1] = id end end
            for bag = 0, 4 do
                for slot = 1, #greys > 0 and Stub.bags[bag].size or 0 do
                    if Chance(60) and not (Stub.bags[bag][slot] and Stub.bags[bag][slot].locked) then Stub.bags[bag][slot] = Content(Any(greys)) end
                end
                Changed(bag)
            end
            Stub.advance(1)
        end
        step = "a vendor opens, " .. vendorDelay
        Stub.openMerchant()
    end)
    Step(5, "a bank", function()
        if Stub.atBank then return CloseVisits() end
        CloseVisits()
        Stub.visit = (Stub.visit or 0) + 1
        if Chance(30) then -- (the game's frame before the event)
            Stub.atBank = true
            ShowUIPanel(BankFrame)
            Stub.fire("BANKFRAME_OPENED")
            OpenAllBags(BankFrame)
        else
            Stub.openBank()
        end
        bankSeen[Me()] = BankSnapshot()
    end)
    Step(5, "a guild bank", function()
        if Stub.atGuild then return CloseVisits() end
        CloseVisits()
        if not Stub.guildName then return end
        Stub.visit = (Stub.visit or 0) + 1
        guildDelay = Any({ 0, 0.05, 0.3, 1.2 })
        Stub.guildHideDelay, Stub.guildNeverHides = Any({ 0.05, 0.5, nil }), Chance(10)
        Stub.guildLeader, Stub.canEditTabs = Chance(30), Chance(40)
        for _, tab in ipairs(Stub.guildTabs) do
            tab.viewable = not Chance(20)
            for slot = 1, 98 do if Chance(5) then tab.items[slot] = Chance(50) and { id = Any(ids), count = R(20) } or nil end end
        end
        if Stub.guildTab > math.max(1, #Stub.guildTabs) then Stub.guildTab = 1 end
        Stub.openGuild()
    end)
    Step(4, "at the guild bank", function()
        if not Stub.atGuild or #Stub.guildTabs == 0 then return end
        local what = R(6)
        step = "at the guild bank, " .. what
        if what == 1 then
            local button = Guild.TabButton(R(#Stub.guildTabs))
            if button and button:IsVisible() then Click(button, Any({ "LeftButton", "RightButton" })) end
        elseif what == 2 then -- another member changes the tab shown
            local tab = Stub.guildTab
            if Stub.guildTabs[tab] and Stub.guildSent[tab] then
                Stub.guildTabs[tab].items[R(98)] = Chance(50) and { id = Any(ids), count = R(20) } or nil
                Stub.sendGuildTab(tab)
            end
        elseif what == 3 then
            local tab = Any(Stub.guildTabs)
            tab.viewable = not Chance(30)
            Stub.fire("GUILDBANK_UPDATE_TABS")
        elseif what == 4 then
            Stub.guildMoney = R(0, 9) * 10 ^ R(0, 10)
            Stub.fire(Any({ "GUILDBANK_UPDATE_MONEY", "GUILDBANK_UPDATE_WITHDRAWMONEY" }))
        else
            local key = RandomKey(Guild)
            Stub.alt = Chance(30)
            if key then ClickSlot(Guild, key, Any({ "LeftButton", "RightButton" })) end
            Stub.alt = false
        end
    end)
    Step(9, "a click on a slot", function()
        Stub.advance(0) -- (the player sees what is drawn)
        local win = Any({ Window, Window, Bank })
        if not win.IsShown() then return end
        local key = RandomKey(win)
        if not key then return end
        Stub.alt, Stub.shift, Stub.ctrl = Chance(15), Chance(5), Chance(5)
        local mouse = Any({ "LeftButton", "RightButton", "RightButton" })
        step = mouse .. " on " .. key .. (Stub.merchant and " at a vendor" or Stub.atBank and " at a bank" or Stub.atGuild and " at a guild bank" or "")
        ClickSlot(win, key, mouse)
        Stub.alt, Stub.shift, Stub.ctrl = false, false, false
    end)
    Step(6, "a mark", function()
        local win = Any({ Window, Window, Bank, Guild })
        if not win.IsShown() then win.Show() end
        local mode = Any({ "pin", "pin", "protect", "protect", "junk", "junk" })
        step = "marks: " .. mode
        if win.Mode() ~= mode then win.SetMode(mode) end
        for _ = 1, R(4) do
            Stub.advance(0)
            local key = RandomKey(win)
            if key then ClickSlot(win, key, Any({ "LeftButton", "LeftButton", "LeftButton", "RightButton" })) end
        end
        if win.Mode() and Chance(80) then win.SetMode(win.Mode()) end
    end)
    Step(8, "at the vendor", function()
        if not Stub.merchant then return end
        if Chance(50) then
            step = "another addon sells a protected item"
            local twin = Chance(40) and Bagged() and select(3, Bagged()) -- (several of the very same thing)
            for _ = 1, Any({ 1, 1, 2, 6, 14 }) do
                local bag, slot, content = Bagged()
                if not bag then return end
                if twin then
                    content = {}
                    for key, value in pairs(twin) do content[key] = value end
                    content.locked = nil
                    Stub.bags[bag][slot] = content
                    Changed(bag)
                end
                local key = Key(content)
                if not Protected(content) and Chance(50) then ns.Data.SetProtected(key, true) end
                playerClick = true
                C_Container.UseContainerItem(bag, slot)
                playerClick = false
                if Chance(30) then Stub.advance(0.1) end
            end
        elseif #Stub.buyback > 0 then
            step = "the player buys back"
            BuybackItem(R(#Stub.buyback))
        end
    end)
    Step(3, "something in hand", function()
        if Stub.cursorKind then return ClearCursor() end
        local bag, slot = Bagged()
        if not bag then return end
        playerClick = true
        C_Container.PickupContainerItem(bag, slot)
        if Chance(60) then
            local to = R(0, 4)
            if Stub.bags[to].size > 0 then C_Container.PickupContainerItem(to, R(Stub.bags[to].size)) end
        end
        playerClick = false
        if Chance(40) then ClearCursor() end
        Stub.fire("ITEM_LOCK_CHANGED", bag, slot)
    end)
    Step(3, "the junk sort", function()
        Stub.moveDelay, Stub.refuseMoves = Any({ 0.05, 0.2, 0.9, 7 }), Chance(10)
        ns.JunkSort.Click()
        if Stub.merchant or Chance(50) then return end
        -- (left alone until it is done: the junk really is in order then)
        Stub.advance(1)
        for _ = 1, 40 do if ns.JunkSort.Running() then Stub.advance(1) end end
        Rule(not ns.JunkSort.Running(), "the junk sort never ends")
        local direction = plainText(Stub.chat[#Stub.chat]):match("Junk sorted, (%a+)")
        if not direction then return end
        Count("sorted orders checked")
        local last
        for bag = 0, 4 do
            local list = Stub.bags[bag]
            for slot = 1, list and (list.family or 0) == 0 and KeepbagCharDB.hiddenBags[bag] ~= true and list.size or 0 do
                local content = list[slot]
                if content and Junk(content) and Stub.items[content.id] and KeepbagCharDB.pins[Key(content)] == nil then
                    local value = truth[content.id].sell * content.count
                    Rule(not last or (direction == "most" and value <= last) or (direction ~= "most" and value >= last), "the junk is not in the order said", bag .. ":" .. slot)
                    last = value
                end
            end
        end
    end)
    Step(5, "the quest junk button", function()
        local button = Window.pluginButtons.questjunk
        if not button or not button:IsVisible() then return end
        Stub.refuseDelete = Chance(10)
        Stub.targeting = Chance(5)
        addonClick, deletes = true, 0
        if button.scripts.OnEnter then button.scripts.OnEnter(button) end
        local before = #Stub.deleted
        Click(button, Any({ "LeftButton", "LeftButton", "LeftButton", "RightButton" }))
        addonClick = false
        if #Stub.deleted > before then Rule(not Stub.cursorKind, "a delete leaves something in hand") end
        Stub.refuseDelete, Stub.targeting = false, false
    end)
    Step(3, "a quest changes", function()
        local id = 200 + R(40)
        local quest = Stub.quests[id]
        local what = R(5)
        if what == 1 then quest.on = true Stub.fire("QUEST_ACCEPTED", id)
        elseif what == 2 then quest.on = nil Stub.fire("QUEST_REMOVED", id)
        elseif what == 3 then quest.on, quest.done = nil, true Stub.fire("QUEST_TURNED_IN", id, 0, 0)
        elseif what == 4 then Stub.questLogBroken = not Stub.questLogBroken
        else local bag, slot, content = Bagged() if content then content.active = not content.active end end
        Stub.fire("QUEST_LOG_UPDATE")
    end)
    Step(5, "loot", function()
        -- (often on the heels of whatever came before; the sums are checked when nothing was left open)
        local clean = Chance(60)
        if clean then Stub.fire("LOOT_CLOSED") Stub.advance(12) end
        local money, items = LootWindow()
        local kind = Any({ "corpse", "corpse", "fishing" })
        local late = Chance(30)
        step = "loot, " .. kind .. (late and " with its coins late" or "")
        if Chance(20) then Stub.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", Any({ 2575, 2366, 8613, 5, Secret() })) end
        local before, count = GoldNow()
        local wanted = 0
        Stub.lootWindow = { fishing = kind == "fishing", source = kind == "fishing" and "GameObject-0-1" or "Creature-0-5" }
        Stub.fire("LOOT_READY")
        Stub.fire("LOOT_OPENED", true, false)
        if money then
            Stub.money = Stub.money + money
            Stub.fire("PLAYER_MONEY")
            if not late then Stub.fire("CHAT_MSG_MONEY", (Stub.moneyLine and "You loot ") .. math.floor(money / 10000) .. " Gold, " .. math.floor(money / 100) % 100 .. " Silver, " .. money % 100 .. " Copper") end
        end
        for _, entry in ipairs(items) do Line(entry[1], entry[2]) wanted = wanted + entry[2] end
        Stub.lootWindow = nil
        Stub.fire("LOOT_CLOSED")
        if Chance(20) then Stub.fire("LOOT_CLOSED") end
        if late and money then
            Stub.advance(Any({ 0.5, 1.2, 3 }))
            Stub.fire("CHAT_MSG_MONEY", "You loot " .. math.floor(money / 10000) .. " Gold, " .. math.floor(money / 100) % 100 .. " Silver, " .. money % 100 .. " Copper")
        end
        local after, now = GoldNow()
        if spoilt or not clean then return end
        Count("loot checked")
        if kind == "fishing" then
            Rule(after == before and now == count, "what is fished counts as loot", (after - before) .. " " .. (now - count))
        else
            Rule(after - before == (money or 0), "looted coins are not counted once", (after - before) .. " for " .. plainText(money))
            Rule(now - count == wanted, "looted items are not counted once", (now - count) .. " for " .. wanted)
        end
    end)
    Step(3, "something opened", function()
        local money, items = LootWindow()
        local bag, slot, content = Bagged()
        if not bag then return end
        local source = Any({ "named", "later", "never", "none" })
        step = "something opened, " .. source
        local guid = source == "named" and "Item-0-0-" .. content.id or source == "later" and "Item-0-0-" .. content.id or source == "never" and "Item-0-0-x" or nil
        Stub.lootWindow = { source = guid, sourceLater = source == "later" }
        Stub.fire("LOOT_READY")
        Stub.lootWindow.sent = true
        Stub.fire("LOOT_OPENED", true, Chance(70))
        if money then
            Stub.money = Stub.money + money
            Stub.fire("PLAYER_MONEY")
            Stub.fire("CHAT_MSG_MONEY", "You loot " .. math.floor(money / 10000) .. " Gold, " .. math.floor(money / 100) % 100 .. " Silver, " .. money % 100 .. " Copper")
        end
        for _, entry in ipairs(items) do Line(entry[1], entry[2]) end
        if Chance(80) then
            content.count = content.count - 1
            if content.count == 0 then Stub.bags[bag][slot] = nil end
            Changed(bag)
        end
        Stub.lootWindow = nil
        if Chance(95) then Stub.fire("LOOT_CLOSED") end
        if Chance(50) then Stub.advance(2.5) end
    end)
    Step(2, "odd lines", function()
        local text = Any({ Secret(), "You receive loot: x.", "You receive loot: |Hitem:|h[]|h.", "You receive item: " .. Link(Any(ids)) .. "x99999.", "You loot ", "You loot 0 Copper",
            "You loot 999999 Gold", "", "%s", "Bob receives loot: " .. Link(Any(ids)) .. ".", "Your share of the loot is 3 Silver.",
            "You receive loot: |Hitem:55555:::|h[Not known]|h.", "You receive loot: " .. Link(Any(ids)):gsub("item:", "battlepet:") .. "." })
        local hidden = KeepbagCharDB.goldHidden or 0
        Stub.fire(Any({ "CHAT_MSG_LOOT", "CHAT_MSG_MONEY" }), text)
        if secrets[text] and not spoilt then Rule((KeepbagCharDB.goldHidden or 0) == hidden + 1, "a hidden line leaves no trace") end
    end)
    Step(3, "a quest handed in", function()
        local rewards, choices = {}, {}
        for _ = 1, R(0, 2) do rewards[#rewards + 1] = { Any(ids), R(3) } end
        for _ = 1, R(0, 3) do choices[#choices + 1] = { Any(ids), R(2) } end
        local choice = #choices > 1 and R(#choices) or 0
        coins.at = coins.at + 1
        local q = { id = 200 + R(40), money = Chance(60) and 50 + coins.at * 7 or 0, rewards = rewards, choices = choices, choice = choice,
            noLines = Chance(30), linesFirst = Chance(40), refused = Chance(15), noAsk = Chance(10) }
        step = "a quest handed in" .. (q.refused and ", refused" or "") .. (q.linesFirst and ", lines first" or "")
        local clean = Chance(60)
        if clean then Stub.advance(6) end
        ns.Gold.Reset()
        Stub.questNoLinks = Chance(20)
        Stub.quest(q)
        Stub.questNoLinks = nil
        if spoilt or not clean then return end
        local _, _, money, items = GoldNow()
        local wanted = 0
        for _, entry in ipairs(rewards) do wanted = wanted + entry[2] end
        local chosen = choices[choice] or (#choices == 1 and choices[1])
        if chosen then wanted = wanted + chosen[2] end
        if q.refused then Rule(money == 0 and items == 0, "a quest refused counts", money .. " " .. items)
        else
            Rule(money == q.money, "a quest's coins are not counted once", money .. " for " .. q.money)
            if not (q.noAsk and #choices > 1) then Rule(items == wanted, "a quest's items are not counted once", items .. " for " .. wanted) end
        end
        Stub.advance(Any({ 0, 1, 6 }))
    end)
    Step(5, "the bags' keys", function()
        local name = Any({ "ToggleAllBags", "OpenAllBags", "CloseAllBags", "ToggleBackpack", "OpenBackpack", "ToggleBag", "OpenBag", "CloseBag", "key", "key", "escape" })
        step = "the bags: " .. name
        if name == "key" then
            Stub.advance(0)
            local shown = Window.IsShown()
            if Stub.press("B") then Rule(Window.IsShown() ~= shown, "the bag key does nothing") end
        elseif name == "escape" then
            for _, frame in ipairs(UISpecialFrames) do if _G[frame] and _G[frame]:IsShown() then _G[frame]:Hide() end end
        else
            _G[name](Any({ nil, 0, 1, 4 }))
        end
        if Chance(50) then Stub.advance(0) end
    end)
    Step(3, "a window", function()
        local win = Any({ Window, Window, Bank, Guild })
        local how = R(7)
        step = "a window, " .. how
        if how <= 2 then win.Toggle()
        elseif how == 3 and win.IsShown() then win.Scroll(Any({ 1, -1, 50, -50 }))
        elseif how == 4 then win.SetSearch(Any(WORDS))
        elseif how == 5 and win.IsShown() then win.StartSizing() Stub.cursor = { R(0, 1900), R(0, 1000) } win.FollowCorner() win.StopSizing()
        elseif how == 6 then win.Sort()
        else win.Show() end
    end)
    Step(2, "another character's bank", function()
        local list = ns.Bags.BankCharacters()
        if #list == 0 then return end
        local entry = Any(list)
        if Chance(85) then ns.Bags.ViewBank(entry.key) Bank.Show()
        elseif not entry.me then ns.Bags.ForgetBank(entry.key) bankSeen[entry.key] = nil end
    end)
    Step(2, "what is worn", function()
        local gear = {}
        for _, id in ipairs(ids) do if truth[id].equipLoc then gear[#gear + 1] = id end end
        Stub.worn[Any({ "HeadSlot", "ChestSlot", "Finger0Slot", "Finger1Slot", "MainHandSlot", "SecondaryHandSlot", "RangedSlot", "BackSlot" })] = Chance(80) and Any(gear) or nil
        for _, id in pairs(Stub.worn) do -- (the game knows what is worn)
            if not Stub.items[id] then
                Stub.items[id] = truth[id]
                Stub.fire("GET_ITEM_INFO_RECEIVED", id, true)
            end
        end
        Stub.fire("PLAYER_EQUIPMENT_CHANGED", 1, true)
        if Chance(30) then Stub.fire(Any({ "PLAYER_LEVEL_UP", "SKILL_LINES_CHANGED", "SPELLS_CHANGED" })) end
    end)
    Step(2, "many events at once", function()
        Stub.advance(1.5)
        reads = 0
        local slots = 0
        for _, list in pairs(Stub.bags) do slots = slots + list.size end
        for _ = 1, 60 do
            Stub.fire("BAG_UPDATE", R(0, 4))
            Stub.fire("BAG_UPDATE_DELAYED")
            Stub.fire("ITEM_LOCK_CHANGED", 0, 1)
            Stub.fire("BAG_UPDATE_COOLDOWN")
            Stub.fire("QUEST_LOG_UPDATE")
        end
        local at = Stub.atBank and "at the bank" or "away"
        Rule(reads <= (Stub.atBank and 70 or 8) * (slots + 10), "the bags are read over and over, " .. at, reads .. " for " .. slots .. " slots")
        local timers = #Stub.timers
        Rule(timers < 60, "timers pile up", timers)
    end)
    Step(1, "events out of the blue", function()
        local seen, list = {}, {}
        for _, frame in ipairs(Stub.frames) do for event in pairs(frame.events) do
            if not seen[event] and not event:find("OPENED") and not event:find("CLOSED") and not event:find("PLAYER_LOG") and not event:find("PLAYER_ENTERING")
                and not event:find("MERCHANT_SHOW") and event ~= "PLAYER_REGEN_ENABLED" and event ~= "GUILDBANKBAGSLOTS_CHANGED" and event ~= "ADDON_LOADED"
                and event ~= "UNIT_SPELLCAST_SUCCEEDED" and not event:find("^LOOT") and not event:find("CHAT_MSG") then
                seen[event] = true
                list[#list + 1] = event
            end
        end end
        table.sort(list)
        local event = Any(list)
        step = "the event " .. event
        if event == "QUEST_TURNED_IN" then Stub.fire(event, Any({ 201, Secret(), 0 }), Any({ 1, Secret() }), Any({ 0, Secret() }))
        elseif event == "QUEST_COMPLETE" then Stub.questOffer = nil Stub.fire(event)
        else Stub.fire(event) end
    end)
    Step(spoil and 12 or 3, "a reload", function()
        local how = Any({ "reload", "login", "another" })
        CloseVisits()
        Stub.advance(Any({ 0, 0.05, 1 }))
        if Chance(80) or how ~= "reload" then
            if Stub.lockdown then Stub.lockdown = false Stub.fire("PLAYER_REGEN_ENABLED") end
        end
        step = "a " .. how
        Stub.fire("PLAYER_LOGOUT")
        CheckSaved()
        CheckBankCopy()
        CheckGuildCopy()
        nodes = 0
        KeepbagDB, KeepbagQuestJunkDB = Save(KeepbagDB, "", {}), Save(KeepbagQuestJunkDB, "", {})
        local who = people[me]
        who.char, who.money, who.tabs = Save(KeepbagCharDB, "", {}), Stub.money, Stub.bankTabs
        who.settings, who.marks = Save(KeepbagDB.characters[Me()], "", {}), Save(Marks(), "", {})
        Forget()
        local next = how == "another" and Any(NAMES_OF) or me
        if next ~= me then
            for _, item in ipairs({ Any(ids), Any(ids) }) do if Chance(30) then Stub.items[item] = nil end end
            for _, id in pairs(Stub.worn) do Stub.items[id] = truth[id] end
        end
        GetName(next)
        if spoil and Chance(60) then
            spoilt = true
            for _ = 1, R(2) do step = step .. ", spoilt " .. Spoil(Any({ KeepbagDB, KeepbagDB, KeepbagCharDB, KeepbagCharDB, KeepbagQuestJunkDB })) end
        end
        trail[#trail + 1] = step
        who = people[me]
        local char, marks, settings = Save(KeepbagCharDB, "", {}), who.marks, who.settings
        local account = Save(KeepbagDB, "", {})
        Boot(how ~= "reload")
        if not spoilt then
            -- (every part of the account's file, whoever's it is, to the last value)
            for _, key in ipairs({ "banks", "guildBanks", "characters", "marks", "openables", "hitch", "hitchTest" }) do
                local before, after = account and account[key], KeepbagDB[key]
                if plainType(before) == "table" then
                    for name, value in pairs(before) do
                        local ok, where = Same(value, after and after[name], key .. "." .. plainText(name))
                        Rule(ok, "a reload changes the account's saved data", where)
                    end
                end
            end
        end
        if not spoilt and char then
            for _, key in ipairs({ "pins", "bankPins", "hiddenBags", "position", "bankPosition", "guildPosition", "goldPosition", "goldCollapsed", "fished", "looted",
                "goldLog", "questLog", "goldHidden", "goldLoose", "guildTab" }) do
                local ok, where = Same(char[key], KeepbagCharDB[key], key)
                Rule(ok, "a reload loses saved data", where)
            end
            local ok, where = Same(marks, Marks(), "marks")
            Rule(ok, "a reload loses marks", where)
            ok, where = Same(settings, ns.settings, "settings")
            Rule(ok, "a reload loses settings", where)
            if how == "reload" then
                ok, where = Same(char.gold, KeepbagCharDB.gold, "gold")
                Rule(ok, "a reload loses the gold session", where)
            end
        end
        if Chance(50) then Stub.advance(8) end
    end)

    local wheel = {}
    for _, entry in ipairs(STEPS) do for _ = 1, entry.weight do wheel[#wheel + 1] = entry end end

    -- -----------------------------------------------------------------------------------------
    -- The run
    -- -----------------------------------------------------------------------------------------
    -- (work without end is stopped: a step takes well under a hundred million of Lua's instructions)
    local function Safe(name, fn)
        local turns = 0
        debug.sethook(function()
            turns = turns + 1
            if turns > 100 then
                debug.sethook()
                Rule(false, "work without end", debug.traceback("", 2):gsub("%s+", " "):sub(1, 260))
                error("work without end", 0)
            end
        end, "", 1000000)
        local ok, why = plainCall(fn)
        debug.sethook()
        playerClick, addonClick = false, false
        if not ok then Rule(false, name .. plainText(why):sub(1, 170)) end
        return ok
    end

    local theme = Any({ "keepnet", "rounded", "glass", "win95", "forever", "matrix" })
    if Chance(70) then
        KeepbagDB = { settings = { theme = theme, sellJunk = Chance(50), junkUnusable = Chance(40), junkOutgrown = Chance(40), sellLimit = Chance(70), sections = Chance(40), goldWindow = Chance(40) } }
        if Chance(30) then -- (as an old version left it)
            KeepbagDB.settings.borders, KeepbagDB.settings.autoSort, KeepbagDB.settings.marks = "thick", true, "coin"
            KeepbagDB.protected, KeepbagDB.junk, KeepbagDB.notJunk = { ["101"] = true }, { ["102"] = true }, { ["103"] = true }
            KeepbagDB.guildPins = { ["guild:Keepers - Testrealm:1"] = { ["104"] = 3 } }
        end
    end
    GetName(NAMES_OF[1])
    if KeepbagDB and KeepbagDB.protected then
        KeepbagCharDB = { pins = { ["105"] = 4 }, order = { 1, 2 }, goldWindow = true, bank = { seen = 5, max = 6, bought = 1, bags = { [6] = { size = 3 } }, items = { ["6:1"] = { id = 101, link = Link(101), count = 2 } } } }
    end
    if Chance(10) then Stub.lockdown = true end
    if not Safe("loading fails: ", function() Boot(true) end) then return Text() end
    if Chance(80) then Safe("starting fails: ", function() Stub.advance(6) end) end
    for number = 1, steps do
        local entry = Any(wheel)
        step = entry.name
        local at = #trail + 1
        trail[at] = "?"
        Count("steps")
        local alive = Safe("a step fails: ", entry.fn)
        trail[at] = number .. " " .. step
        Listen()
        if (entry.name == "a reload" and not alive) or broken["work without end"] then break end
        -- Settled: what is on screen is what there is
        if Chance(35) then
            Safe("time fails: ", Settle)
            Listen()
            step = "after " .. step
            Safe("a rule fails: ", function()
                CheckWindow(Window, "bags")
                if ns.Bags.BankLive() then CheckWindow(Bank, "bank") end
            end)
            Safe("a rule fails: ", CheckBuyback)
        end
        Safe("a rule fails: ", CheckGold)
        if number % 10 == 0 then Safe("a rule fails: ", CheckSaved) end
        Rule(not Stub.blocked, "the game blocks a call in combat")
        Listen()
        if only and broken[only] then break end
        if #found >= 12 then break end
    end
    -- Doing the same over and over makes nothing new
    Safe("the end fails: ", function()
        step = "over and over"
        CloseVisits()
        if Stub.lockdown then Stub.lockdown = false Stub.fire("PLAYER_REGEN_ENABLED") end
        local function Round()
            Window.Show() Bank.Show() Guild.Show() ns.Options.Show()
            Stub.advance(1)
            ns.Look.ApplyTheme()
            ns.Fire("SETTINGS")
            Window.Hide() Bank.Hide() Guild.Hide() ns.Options.Hide()
            Stub.advance(1)
        end
        Round()
        Round()
        local frames = #Stub.frames
        for _ = 1, 4 do Round() end
        local new = Stub.frames[#Stub.frames]
        Rule(#Stub.frames == frames, "frames are made without end", (#Stub.frames - frames) .. ", the last a " .. new.kind .. " in " .. plainText(new.parent and (new.parent.name or new.parent.kind)))
        Rule(#Stub.timers < 60, "timers pile up", #Stub.timers)
        CheckSaved() CheckBankCopy() CheckGuildCopy()
    end)
    Listen()
    for name in pairs(_G) do
        if not names[name] then Rule(false, "an accidental global: " .. plainText(name)) end
    end
    pcall, type, tostring, string.format = plainCall, plainType, plainText, plainFormat
    return Text()
end

return F
