-- A stand-in for the game, just enough of it to load Keepbag outside World of Warcraft: frames
-- that remember their scripts, events, timers on a clock the test moves by hand, bags, a vendor
-- with its buyback list, and the game's bag functions.
--
-- It models how the game behaves as far as is known. It is NOT the game: a pass here means the
-- addon's own logic holds together, not that the client agrees.
Stub = {
    now = 1000,
    timers = {},
    frames = {},
    chat = {},
    missing = {},
    lockdown = false,
    passed = 0,
    failed = {},
    bags = {},       -- bag -> { size = n, [slot] = { id, count, quality, link } }
    items = {},      -- id -> { name, quality, level, class, subclass, equipLoc }
    merchant = false,
    buyback = {},    -- what was sold, newest last: { id, count, quality, link }
    sold = {},       -- every sale, in order
    boughtBack = {}, -- every buyback, in order
    money = 100000,
    hooks = {},      -- function name -> { fn }
    calls = {},      -- the game's bag functions that ran: name -> count
}

function Stub.check(ok, message)
    if ok then
        Stub.passed = Stub.passed + 1
    else
        Stub.failed[#Stub.failed + 1] = message or "check failed"
    end
end

-- Undefined globals the addon reads are noted (old-client fallbacks, or typos)
setmetatable(_G, {
    __index = function(_, key)
        Stub.missing[key] = true
        return nil
    end,
})

-- ---------------------------------------------------------------------------------------------
-- Frames
-- ---------------------------------------------------------------------------------------------
local Frame = {}
Frame.__index = function(self, key)
    local method = Frame[key]
    if method then return method end
    -- Any other method the addon calls (they start with a capital) does nothing and returns
    -- nothing; a field never set is nil
    if type(key) == "string" and key:match("^%u") then return function() end end
    return nil
end

local function NewObject(kind, name, parent)
    local object = setmetatable({
        kind = kind, name = name, parent = parent, scripts = {}, events = {}, shown = true,
        points = {}, id = 0, children = {}, width = 0, height = 0,
    }, Frame)
    if parent and parent.children then table.insert(parent.children, object) end
    return object
end

function Frame:SetScript(event, fn) self.scripts[event] = fn end
function Frame:GetScript(event) return self.scripts[event] end
function Frame:HookScript(event, fn)
    local old = self.scripts[event]
    self.scripts[event] = function(...)
        if old then old(...) end
        fn(...)
    end
end
-- (Stub.knownEvents, the client's event list, is set by run_tests.py: an event the game doesn't
-- have is an error there, and here)
local known
function Frame:RegisterEvent(event)
    if Stub.knownEvents and not known then
        known = {}
        for _, name in ipairs(Stub.knownEvents) do known[name] = true end
    end
    if known and not known[event] and not event:match("^STUB_") then
        error("Attempt to register unknown event \"" .. tostring(event) .. "\"", 2)
    end
    self.events[event] = true
end
-- (one unit's events only: Stub.fire sends them whatever the unit, as a test names it)
function Frame:RegisterUnitEvent(event, ...)
    self:RegisterEvent(event)
    self.unitEvents = self.unitEvents or {}
    self.unitEvents[event] = { ... }
end
function Frame:UnregisterEvent(event) self.events[event] = nil end
function Frame:IsEventRegistered(event) return self.events[event] == true end
function Frame:Show()
    local was = self:IsVisible()
    self.shown = true
    if not was and self:IsVisible() and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Frame:Hide()
    local was = self:IsVisible()
    self.shown = false
    if was and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Frame:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Frame:IsShown() return self.shown end
function Frame:IsVisible()
    local frame = self
    while frame do
        if not frame.shown then return false end
        frame = frame.parent
    end
    return true
end
function Frame:SetID(id) self.id = id end
function Frame:GetID() return self.id end
function Frame:GetParent() return self.parent end
function Frame:SetParent(parent) self.parent = parent end
function Frame:GetName() return self.name end
function Frame:SetSize(w, h) self.width, self.height = w, h end
function Frame:SetWidth(w) self.width = w end
function Frame:SetHeight(h) self.height = h end
function Frame:GetWidth() return self.width end
function Frame:GetHeight() return self.height end
function Frame:SetPoint(...) table.insert(self.points, { ... }) end
function Frame:ClearAllPoints() self.points = {} end
function Frame:GetEffectiveScale() return 1 end
function Frame:GetScale() return self.scale or 1 end
function Frame:SetScale(scale) self.scale = scale end
function Frame:SetText(text) self.text = text end
function Frame:GetText() return self.text end
function Frame:GetStringWidth() return #(tostring(self.text or "")) * 6 end
function Frame:SetChecked(on) self.checked = on end
function Frame:GetChecked() return self.checked end
function Frame:IsMouseOver() return false end
function Frame:EnableMouse(on) self.mouse = on and true or false end
function Frame:GetFrameLevel() return self.level or 1 end
function Frame:SetFrameLevel(level) self.level = level end
-- (a toplevel frame is lifted whole above its strata by a click; Raise does it from code)
function Frame:SetFrameStrata(strata) self.strata = strata end
function Frame:GetFrameStrata() return self.strata end
function Frame:SetToplevel(on) self.toplevel = on and true or false end
function Frame:IsToplevel() return self.toplevel == true end
function Frame:Raise() self.raised = (self.raised or 0) + 1 end
function Frame:SetAttribute(key, value)
    self.attributes = self.attributes or {}
    self.attributes[key] = value
end
function Frame:GetAttribute(key) return self.attributes and self.attributes[key] end
function Frame:IsProtected() return self.protected == true end
function Frame:CreateTexture(name) return NewObject("Texture", name, self) end
function Frame:CreateFontString(name) return NewObject("FontString", name, self) end
function Frame:SetFontObject(font) self.font = font end
function Frame:GetFont() return "Fonts\\FRIZQT__.TTF", 12, "" end
function Frame:SetTexture(texture) self.texture = texture end
function Frame:SetDesaturated(on) self.desaturated = on end
function Frame:SetVertexColor(r, g, b, a) self.vertex = { r, g, b, a } end
function Frame:SetAlpha(alpha) self.alpha = alpha end
function Frame:GetAlpha() return self.alpha or 1 end
function Frame:SetBackdropBorderColor(r, g, b, a) self.borderColor = { r, g, b, a } end
-- What a frame, a texture or a text was last coloured, for the tests of the looks
function Frame:SetBackdrop(backdrop) self.backdrop = backdrop end
function Frame:SetBackdropColor(r, g, b, a) self.backdropColor = { r, g, b, a } end
function Frame:SetColorTexture(r, g, b, a) self.color = { r, g, b, a } end
function Frame:SetGradient(orientation, from, to) self.gradient = { orientation, from, to } end
function Frame:SetTextColor(r, g, b, a) self.textColor = { r, g, b, a } end
function Frame:GetTextColor()
    local color = self.textColor
    if color then return color[1], color[2], color[3], color[4] end
end
-- Text boxes: typing fires OnTextChanged; focus is remembered
function Frame:HasFocus() return self.focus == true end
function Frame:SetFocus() self.focus = true end
function Frame:ClearFocus() self.focus = false end
function Frame:Type(text)
    self.text = text
    if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self, true) end
end
-- Sliders: SetValue fires OnValueChanged
function Frame:SetMinMaxValues(low, high) self.low, self.high = low, high end
function Frame:SetValue(value)
    self.sliderValue = value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value, true) end
end
function Frame:GetValue() return self.sliderValue end
-- Scroll frames
function Frame:SetScrollChild(child) self.scrollChild = child end
function Frame:SetVerticalScroll(offset) self.verticalScroll = offset end
function Frame:GetVerticalScroll() return self.verticalScroll or 0 end
-- Where a frame is: as the test sets it, or the middle of the screen
function Frame:GetLeft() return self.left or 500 end
-- (none for a frame that was never given a place, as in the game)
function Frame:GetRight() return #self.points > 0 and self:GetLeft() + (self.width or 0) or nil end
function Frame:GetTop() return self.top or 600 end
function Frame:GetBottom() return self.bottom or (self:GetTop() - (self.height or 0)) end
function Frame:GetCenter() return 700, 500 end
function Frame:SetBlendMode() end
-- Allowed out of combat only, as in the game (where it is "blocked" even inside pcall)
function Frame:SetPassThroughButtons(...)
    if Stub.lockdown then
        Stub.blocked = (Stub.blocked or 0) + 1
        error("ADDON_ACTION_BLOCKED SetPassThroughButtons")
    end
    self.passThroughButtons = table.concat({ ... }, ",")
end
function Frame:SetTexCoord(...) self.texCoord = { ... } end
function Frame:SetAtlas(name) self.atlas = name end
-- The game's named pictures (atlases) this stand-in knows; Stub.atlases can be changed by a test
-- (Keepbag's marks used these until 0.11.3; nothing of its own asks for one now)
Stub.atlases = { ["bags-junkcoin"] = true, ["Legionfall_Padlock"] = true, ["ui-achievement-shield-1"] = true }
C_Texture = {}
function C_Texture.GetAtlasInfo(name)
    if Stub.atlases[name] then return { width = 13, height = 13 } end
end
function Frame:Click(button)
    -- A tick box flips before its OnClick runs, as in the game
    if self.kind == "CheckButton" then self.checked = not self.checked end
    if self.scripts.PreClick then self.scripts.PreClick(self, button or "LeftButton") end
    if self.scripts.OnClick then self.scripts.OnClick(self, button or "LeftButton") end
end

-- Templates the addon may use: only what Keepbag reads from them
local TEMPLATES = {}
function TEMPLATES.ContainerFrameItemButtonTemplate(button)
    button.protected = true -- (taken as protected: the stand-in moves it only out of combat)
    button.icon = button:CreateTexture()
    button.Count = button:CreateFontString()
    button.IconBorder = button:CreateTexture()
    button.JunkIcon = button:CreateTexture()
    button.Cooldown = NewObject("Cooldown", nil, button)
    function button:GetBagID() return self:GetParent():GetID() end
    -- The game's check of a slot against what is open (a bank, a guild bank), which decides the
    -- shade over the item: Stub.contextChecks notes which slots asked ("bag:slot" -> how often)
    function button:UpdateItemContextMatching()
        Stub.contextChecks = Stub.contextChecks or {}
        local key = self:GetBagID() .. ":" .. self:GetID()
        Stub.contextChecks[key] = (Stub.contextChecks[key] or 0) + 1
    end
    -- The game's own click: a right click at a vendor sells, otherwise uses
    button.scripts.OnClick = function(self, mouse)
        if mouse == "RightButton" then
            C_Container.UseContainerItem(self:GetBagID(), self:GetID())
        end
    end
end

-- The game's own templates the Forever look builds with (UI\Native.lua), with the named parts
-- each gives a frame
local function Part(frame, key, kind) frame[key] = NewObject(kind or "Texture", nil, frame) end
function TEMPLATES.BasicFrameTemplateWithInset(frame)
    Part(frame, "TitleText", "FontString")
    Part(frame, "CloseButton", "Button")
    Part(frame, "Bg")
    Part(frame, "InsetBg")
    Part(frame, "Inset", "Frame")
end
function TEMPLATES.UIPanelButtonTemplate(button)
    Part(button, "Text", "FontString")
    function button:GetFontString() return self.Text end
end
function TEMPLATES.UICheckButtonTemplate(check) Part(check, "Text", "FontString") end
function TEMPLATES.OptionsSliderTemplate(slider)
    Part(slider, "Low", "FontString")
    Part(slider, "High", "FontString")
    Part(slider, "Text", "FontString")
end
function TEMPLATES.InputBoxTemplate() end
function TEMPLATES.PanelTabButtonTemplate(tab) Part(tab, "Text", "FontString") end
-- The game's drop-down: remembers how to build its menu; Stub.menu(dropdown) opens it and
-- returns the entries, each with a pick() to choose it
function TEMPLATES.WowStyle1DropdownTemplate(dropdown)
    function dropdown:SetupMenu(generator) self.menu = generator end
end
function Stub.menu(dropdown)
    local entries = {}
    local root = {}
    function root:SetScrollMode() end
    function root:CreateRadio(text, isSelected, setSelected, value)
        entries[#entries + 1] = {
            text = text, value = value, selected = isSelected(value) and true or false,
            pick = function() setSelected(value) end,
        }
    end
    dropdown.menu(dropdown, root)
    return entries
end
-- The game's button for addons that buys a bank tab (Mainline/BankFrameTemplates.xml,
-- BankPanelPurchaseTabButtonMixin): its click is the game's own code, which reads the bank from
-- the attribute and puts the question itself. Stub.popupByGame says the last question came so:
-- the purchase is protected, and the game refuses it after a question put by an addon.
function TEMPLATES.BankPanelPurchaseButtonScriptTemplate(button)
    button.scripts.OnClick = function(self)
        Stub.gameAsks = true
        StaticPopup_Show("CONFIRM_BUY_BANK_TAB", nil, nil, { bankType = self:GetAttribute("overrideBankType") })
        Stub.gameAsks = nil
    end
end
TEMPLATES.BackdropTemplate = function() end
function DoesTemplateExist(template) return TEMPLATES[template] ~= nil end
function PanelTemplates_SelectTab(tab) tab.selectedTab = true end
function PanelTemplates_DeselectTab(tab) tab.selectedTab = false end
function PanelTemplates_TabResize() end

function CreateFrame(kind, name, parent, templates)
    local frame = NewObject(kind, name, parent)
    table.insert(Stub.frames, frame)
    if name then _G[name] = frame end
    for template in tostring(templates or ""):gmatch("[^,%s]+") do
        if TEMPLATES[template] then TEMPLATES[template](frame) end
    end
    return frame
end

function CreateFont(name)
    local font = NewObject("Font", name)
    -- A copy takes the colour of what it copies, as in the game
    function font:CopyFontObject(source)
        if source and source.textColor then
            self.textColor = { source.textColor[1], source.textColor[2], source.textColor[3], source.textColor[4] }
        end
    end
    function font:SetFont(file) self.file = file end
    if name then _G[name] = font end
    return font
end

UIParent = CreateFrame("Frame", "UIParent")
WorldFrame = CreateFrame("Frame", "WorldFrame")
GameTooltip = CreateFrame("GameTooltip", "GameTooltip", UIParent)
GameFontHighlightSmall = CreateFont("GameFontHighlightSmall")
GameFontNormalSmall = CreateFont("GameFontNormalSmall")
GameFontDisableSmall = CreateFont("GameFontDisableSmall")
GameFontNormal = CreateFont("GameFontNormal")
GameFontHighlight = CreateFont("GameFontHighlight")
GameFontNormalLarge = CreateFont("GameFontNormalLarge")
function GameFontHighlightSmall:GetFont() return "Fonts\\FRIZQT__.TTF", 10, "" end
for _, font in ipairs({ GameFontNormalSmall, GameFontDisableSmall, GameFontNormal, GameFontHighlight, GameFontNormalLarge }) do
    font.GetFont = GameFontHighlightSmall.GetFont
end
-- The game's fonts are white, the game's gold, or grey
for _, font in ipairs({ GameFontHighlightSmall, GameFontNormalSmall, GameFontDisableSmall, GameFontNormal, GameFontHighlight, GameFontNormalLarge }) do
    local name = font.name
    font.textColor = name:find("Normal") and { 1, 0.82, 0, 1 } or name:find("Disable") and { 0.5, 0.5, 0.5, 1 } or { 1, 1, 1, 1 }
end
-- What the looks ask of the game: colours, the player's class, the colour picker, a question
-- with a Reload button (answered Yes at once: Stub.popup says which), the reload itself
function CreateColor(r, g, b, a) return { r = r, g = g, b = b, a = a } end
function UnitClass() return "Mage", "MAGE", 8 end
RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
ColorPickerFrame = { picked = { 1, 1, 1 } }
function ColorPickerFrame:SetupColorPickerAndShow(info) self.info = info end
function ColorPickerFrame:GetColorRGB() return unpack(self.picked) end
Stub.reloads = 0
function ReloadUI() Stub.reloads = Stub.reloads + 1 end
function StaticPopup_Show(which, text1, text2, data)
    Stub.popup, Stub.popupData = which, data
    Stub.popupByGame = Stub.gameAsks == true
    StaticPopupDialogs[which].OnAccept(nil, data)
end
-- (which questions were closed, in order)
Stub.popupsHidden = {}
function StaticPopup_Hide(which) table.insert(Stub.popupsHidden, which) end
-- Another addon's LibSharedMedia, when Stub.sharedFonts (name -> file) is set
function LibStub(name)
    if name ~= "LibSharedMedia-3.0" or not Stub.sharedFonts then return nil end
    local media = {}
    function media:List(kind)
        local names = {}
        if kind == "font" then for key in pairs(Stub.sharedFonts) do names[#names + 1] = key end end
        table.sort(names)
        return names
    end
    function media:Fetch(kind, key) return kind == "font" and Stub.sharedFonts[key] or nil end
    function media.RegisterCallback() end
    return media
end
-- The game's message board between its own parts (and addons that listen)
EventRegistry = { fired = {} }
function EventRegistry:TriggerEvent(name) self.fired[#self.fired + 1] = name end
Minimap = CreateFrame("Minimap", "Minimap", UIParent)
Minimap.width, Minimap.height = 140, 140
BagsBar = CreateFrame("Frame", "BagsBar", UIParent)
Stub.cursor = { 0, 0 }
function GetCursorPosition() return Stub.cursor[1], Stub.cursor[2] end
-- The game's Options > AddOns: categories registered by addons
Stub.categories = {}
Settings = {}
function Settings.RegisterCanvasLayoutCategory(frame, name)
    local category = { frame = frame, name = name }
    return category
end
function Settings.RegisterAddOnCategory(category) table.insert(Stub.categories, category) end
-- The keyring: shown when Stub.keyring is set
C_ActionBar = {}
function C_ActionBar.ShouldShowKeyring() return Stub.keyring == true end
Stub.cursorItem = nil
function CursorHasItem() return Stub.cursorItem ~= nil end
function PutItemInBag(slot) Stub.putInBag = slot end
function PickupBagFromSlot(slot) Stub.pickedBag = slot end
function GetInventoryItemTexture() return 555 end
MerchantFrame = CreateFrame("Frame", "MerchantFrame", UIParent)
MerchantFrame.shown = false

DEFAULT_CHAT_FRAME = { AddMessage = function(_, text) table.insert(Stub.chat, text) end }
UISpecialFrames = {}
SlashCmdList = {}
StaticPopupDialogs = {}
ITEM_QUALITY_COLORS = {}
NUM_BAG_SLOTS = 4
function GetLocale() return "enUS" end
function GetTime() return Stub.now end
function date() return "12-06 10:00:00" end
function debugprofilestop() return Stub.now * 1000 end
-- The game's addon profiler: Stub.profile = { addons = ms, game = ms, top = { {name, ms}, ... } }
Stub.profile = { addons = 0, game = 0, top = {} }
C_AddOnProfiler = {}
function C_AddOnProfiler.IsEnabled() return true end
function C_AddOnProfiler.GetOverallMetric() return Stub.profile.addons end
function C_AddOnProfiler.GetApplicationMetric() return Stub.profile.game end
-- Runs the function; Stub.callCost (ms) is how long it "took"
function C_AddOnProfiler.MeasureCall(fn, ...)
    fn(...)
    return { elapsedMilliseconds = Stub.callCost or 1, allocatedBytes = 1048576 }
end
function C_AddOnProfiler.GetTopKAddOnsForMetric(_, k)
    local out = {}
    for index = 1, math.min(k, #Stub.profile.top) do
        local entry = Stub.profile.top[index]
        out[index] = { addOnName = entry[1], metricValue = entry[2] }
    end
    return out
end
function InCombatLockdown() return Stub.lockdown end
function geterrorhandler() return function(err) table.insert(Stub.chat, "ERROR " .. tostring(err)) end end
function IsShiftKeyDown() return Stub.shift == true end
function IsAltKeyDown() return Stub.alt == true end
function IsControlKeyDown() return Stub.ctrl == true end
function PlaySound() end
function GetMoney() return Stub.money end
-- (No GetCoinTextureString: the Forever client showed no money with it, 0.4.2)
function UnitGUID() return "Player-0000-00000001" end

-- ---------------------------------------------------------------------------------------------
-- Events and timers
-- ---------------------------------------------------------------------------------------------
function Stub.fire(event, ...)
    for _, frame in ipairs(Stub.frames) do
        local wanted = frame.events[event] and frame.scripts.OnEvent
        local units = wanted and frame.unitEvents and frame.unitEvents[event]
        if units then
            wanted = false
            for _, unit in ipairs(units) do
                if unit == (...) then wanted = true end
            end
        end
        if wanted then frame.scripts.OnEvent(frame, event, ...) end
    end
end

C_Timer = {}
function C_Timer.After(delay, fn)
    table.insert(Stub.timers, { at = Stub.now + delay, fn = fn })
end
function C_Timer.NewTicker(delay, fn)
    local ticker = { delay = delay, fn = fn }
    function ticker:Cancel() self.cancelled = true end
    local function Tick()
        if ticker.cancelled then return end
        fn(ticker)
        C_Timer.After(delay, Tick)
    end
    C_Timer.After(delay, Tick)
    return ticker
end

-- Moves the clock on and runs every timer that comes due (timers added meanwhile too)
function Stub.advance(seconds)
    local stop = Stub.now + (seconds or 0)
    while true do
        -- (the soonest; of several due at the same moment the one asked for first: table.sort
        -- shuffles equals, and one more waiting timer changed which ran first)
        local first
        for i, entry in ipairs(Stub.timers) do
            if not first or entry.at < Stub.timers[first].at then first = i end
        end
        local timer = first and Stub.timers[first]
        if not timer or timer.at > stop then break end
        table.remove(Stub.timers, first)
        Stub.now = math.max(Stub.now, timer.at)
        timer.fn()
    end
    Stub.now = stop
end

function hooksecurefunc(target, name, fn)
    if type(target) == "string" then target, name, fn = _G, target, name end
    local old = target[name]
    target[name] = function(...)
        local a, b, c = old(...)
        fn(...)
        return a, b, c
    end
end

-- ---------------------------------------------------------------------------------------------
-- Items and bags
-- ---------------------------------------------------------------------------------------------
-- (Forever's own numbers: Blizzard_APIDocumentationGenerated, BagIndex and BankType)
Enum = {
    ItemQuality = { Poor = 0, Common = 1, Uncommon = 2, Rare = 3, Epic = 4 },
    BagIndex = { Accountbanktab = -3, Characterbanktab = -2, Keyring = -1, Backpack = 0, ReagentBag = 5,
        CharacterBankTab_1 = 6, AccountBankTab_1 = 15 },
    BankType = { Character = 0, Guild = 1, Account = 2 },
}

-- Puts an item in a slot: Stub.put(0, 3, 1234, 5) (count defaults to 1)
function Stub.put(bag, slot, id, count, link)
    local info = Stub.items[id] or {}
    Stub.bags[bag] = Stub.bags[bag] or { size = 16 }
    Stub.bags[bag][slot] = {
        id = id, count = count or 1, quality = info.quality or 1, quest = info.quest, noValue = info.noValue,
        link = link or ("|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. (info.name or id) .. "]|h|r"),
    }
end

function Stub.item(id, fields)
    Stub.items[id] = fields
end

local function Content(bag, slot)
    return Stub.bags[bag] and Stub.bags[bag][slot]
end

C_Container = {}
function C_Container.GetContainerNumSlots(bag)
    return Stub.bags[bag] and Stub.bags[bag].size or 0
end
function C_Container.GetContainerItemInfo(bag, slot)
    local content = Content(bag, slot)
    if not content then return nil end
    return {
        itemID = content.id, stackCount = content.count, quality = content.quality,
        hyperlink = content.link, iconFileID = 100 + content.id, isLocked = content.locked or false,
        hasNoValue = content.noValue or false, isBound = content.bound or false,
    }
end
-- A slot's content can say: refund = seconds left to hand it back, inSet = in an equipment set,
-- unusable = "type" (the type at the right in red) or "class" (the Classes line in red),
-- levelTooLow = true (a red "Requires Level" line, which is not "can't use")
function C_Container.GetContainerItemPurchaseInfo(bag, slot)
    local content = Content(bag, slot)
    return { refundSeconds = content and content.refund or 0 }
end
function C_Container.GetContainerItemEquipmentSetInfo(bag, slot)
    local content = Content(bag, slot)
    return content and content.inSet or false, nil
end
-- What the character wears: Stub.worn["HeadSlot"] = item id (its level is the item's)
Stub.worn = {}
local WORN_SLOTS = { HeadSlot = 1, NeckSlot = 2, ShoulderSlot = 3, ChestSlot = 5, WaistSlot = 6, LegsSlot = 7,
    FeetSlot = 8, WristSlot = 9, HandsSlot = 10, Finger0Slot = 11, Finger1Slot = 12, BackSlot = 15,
    MainHandSlot = 16, SecondaryHandSlot = 17, RangedSlot = 18 }
function GetInventorySlotInfo(name)
    if name == "RangedSlot" and Stub.noRangedSlot then error("Invalid inventory slot in GetInventorySlotInfo") end
    return WORN_SLOTS[name]
end
function GetInventoryItemLink(unit, id)
    for name, slot in pairs(WORN_SLOTS) do
        if slot == id and Stub.worn[name] then
            Stub.calls.WornReads = (Stub.calls.WornReads or 0) + 1
            return "|cffffffff|Hitem:" .. Stub.worn[name] .. "::::::::60:::::|h[Worn]|h|r"
        end
    end
end
C_TooltipInfo = {}
function C_TooltipInfo.GetBagItem(bag, slot)
    local content = Content(bag, slot)
    if not content then return nil end
    Stub.calls.TooltipReads = (Stub.calls.TooltipReads or 0) + 1
    local white, red = { r = 1, g = 1, b = 1 }, { r = 1, g = 0.125, b = 0.125 }
    return { lines = {
        { leftText = "Item " .. content.id, leftColor = white },
        { leftText = "Chest", leftColor = white, rightText = "Plate", rightColor = content.unusable == "type" and red or white },
        { leftText = "Classes: Warrior", leftColor = content.unusable == "class" and red or white },
        { leftText = "Requires Level 40", leftColor = content.levelTooLow and red or white },
        content.use and { leftText = "Use: Does something.", leftColor = white } or nil,
    } }
end
function C_Container.GetContainerItemLink(bag, slot)
    local content = Content(bag, slot)
    return content and content.link
end
function C_Container.GetContainerItemID(bag, slot)
    local content = Content(bag, slot)
    return content and content.id
end
function C_Container.GetContainerItemCooldown() return 0, 0, 0 end
-- A bag's family: Stub.bags[bag].family (0 or nil for a normal bag)
function C_Container.GetContainerNumFreeSlots(bag)
    local list = Stub.bags[bag]
    if not list then return 0, 0 end
    local free = 0
    for slot = 1, list.size do if not list[slot] then free = free + 1 end end
    return free, list.family or 0
end
function C_Container.ContainerIDToInventoryID(bag) return 30 + bag end
-- The game's Clean Up Bags: only counted (the real one moves items over the server)
function C_Container.SortBags() Stub.calls.SortBags = (Stub.calls.SortBags or 0) + 1 end
function C_Container.GetBagName(bag) return "Bag " .. bag end
function C_Container.GetContainerItemQuestInfo(bag, slot)
    local content = Content(bag, slot)
    return { isQuestItem = content and content.quest or false }
end
-- At a vendor a right click sells; the sold item goes on the buyback list
function C_Container.UseContainerItem(bag, slot)
    local content = Content(bag, slot)
    if not content then return end
    if Stub.merchant then
        Stub.bags[bag][slot] = nil
        table.insert(Stub.buyback, content)
        table.insert(Stub.sold, content)
        while #Stub.buyback > 12 do table.remove(Stub.buyback, 1) end
        Stub.fire("BAG_UPDATE", bag)
        Stub.fire("BAG_UPDATE_DELAYED")
        Stub.fire("MERCHANT_UPDATE")
    elseif Stub.atGuild and Stub.guildTabs[Stub.guildTab] then
        -- At the guild bank a right click puts it in the tab shown (its first free slot)
        local t = Stub.guildTabs[Stub.guildTab]
        t.items = t.items or {}
        for free = 1, 98 do
            if not t.items[free] then
                t.items[free] = { id = content.id, count = content.count }
                Stub.bags[bag][slot] = nil
                Stub.fire("BAG_UPDATE", bag)
                Stub.fire("BAG_UPDATE_DELAYED")
                Stub.fire("GUILDBANKBAGSLOTS_CHANGED")
                return
            end
        end
    else
        content.used = (content.used or 0) + 1
    end
end

C_Item = {}
function C_Item.GetItemInfoInstant(id)
    local info = Stub.items[id] or {}
    return id, nil, nil, info.equipLoc or "", 100 + id, info.class or 15, info.subclass or 0
end
local QUALITY_COLORS = { [2] = { 0.12, 1, 0 }, [3] = { 0, 0.44, 0.87 }, [4] = { 0.64, 0.21, 0.93 }, [5] = { 1, 0.5, 0 } }
-- (Stub.items[id].use: the item has a Use effect)
function C_Item.GetItemSpell(id)
    local info = Stub.items[id] or {}
    if info.use then return "Use it", 1000 + id end
    return nil
end
function C_Item.GetItemQualityByID(id)
    local info = Stub.items[id]
    return info and (info.quality or 1) or nil
end
function C_Item.GetItemNameByID(id)
    local info = Stub.items[id]
    return info and (info.name or ("Item " .. id)) or nil
end
function C_Item.GetItemQualityColor(quality)
    local color = QUALITY_COLORS[quality] or { 1, 1, 1 }
    return color[1], color[2], color[3]
end
function C_Item.GetItemInfo(item)
    local id = type(item) == "number" and item or tonumber(tostring(item):match("item:(%d+)"))
    local info = Stub.items[id]
    if not info then return nil end
    -- name, link, quality, level, min level, type, subtype, stack, slot, icon, sell price,
    -- class, subclass, bind (1 = when picked up)
    return info.name or ("Item " .. id), nil, info.quality or 1, info.level or 1, 1, nil, nil, 20, "",
        100 + id, info.sell or 0, info.class or 15, info.subclass or 0, info.bind or 0
end
-- How many of an item are in the bags
function C_Item.GetItemCount(id)
    local count = 0
    for _, list in pairs(Stub.bags) do
        for slot = 1, list.size or 0 do
            if list[slot] and list[slot].id == id then count = count + list[slot].count end
        end
    end
    return count
end
-- An opened item's GUID: "Item-0-0-<id>"
function C_Item.GetItemIDByGUID(guid)
    return tonumber(tostring(guid):match("^Item%-0%-0%-(%d+)$"))
end
-- The game's own "<Right Click to Open>" on items marked openable
C_TooltipInfo = C_TooltipInfo or {}
function C_TooltipInfo.GetItemByID(id)
    local info = Stub.items[id] or {}
    local lines = { { leftText = info.name or ("Item " .. id) } }
    if info.openable then lines[2] = { leftText = "<Right Click to Open>" } end
    return { lines = lines }
end

-- ---------------------------------------------------------------------------------------------
-- Loot: Stub.loot{ fishing = true, source = guid or nil, items = { { id, count } }, money = copper,
-- sourceLater = true (the game only names the source on the second sending) } opens a loot
-- window, sends the game's loot lines, and closes it
-- ---------------------------------------------------------------------------------------------
Stub.lootWindow = nil
function IsFishingLoot() return Stub.lootWindow ~= nil and Stub.lootWindow.fishing == true end
function GetNumLootItems() return Stub.lootWindow and 1 or 0 end
function GetLootSourceInfo()
    local w = Stub.lootWindow
    if not w or (w.sourceLater and not w.sent) then return nil end
    return w.source
end
function UnitIsAFK() return Stub.afk == true end

function Stub.lootLine(id, count)
    local info = Stub.items[id] or {}
    local link = "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. (info.name or id) .. "]|h|r"
    if count and count > 1 then
        Stub.fire("CHAT_MSG_LOOT", "You receive loot: " .. link .. "x" .. count .. ".")
    else
        Stub.fire("CHAT_MSG_LOOT", "You receive loot: " .. link .. ".")
    end
end

-- A quest's reward window (Blizzard_UIPanels_Game QuestInfo.lua: the calls it reads the rewards
-- with), and the handing in. Stub.quest({ id = 11, money = 500, rewards = { { ITEM, 2 } },
-- choices = { { A, 1 }, { B, 1 } }, choice = 2 }) plays one through:
--   the window shows (QUEST_COMPLETE), the reward is asked for (GetQuestReward, unless
--   noAsk), the game says it is handed in (QUEST_TURNED_IN, unless refused), the window closes
--   (QUEST_FINISHED), the chat lines come ("You receive item", unless noLines; before
--   QUEST_TURNED_IN with linesFirst).
local function QuestList(kind)
    local q = Stub.questOffer
    if not q then return {} end
    if kind == "choice" then return q.choices or {} end
    return q.rewards or {}
end
local function ItemLink(id)
    local info = Stub.items[id] or {}
    return "|cffffffff|Hitem:" .. id .. "::::::::60:::::|h[" .. (info.name or id) .. "]|h|r"
end
function GetQuestID() return Stub.questOffer and Stub.questOffer.id or 0 end
function GetNumQuestRewards() return #QuestList("reward") end
function GetNumQuestChoices() return #QuestList("choice") end
function GetQuestItemLink(kind, index)
    local entry = QuestList(kind)[index]
    if not entry or Stub.questNoLinks then return nil end
    return ItemLink(entry[1])
end
function GetQuestItemInfo(kind, index)
    local entry = QuestList(kind)[index]
    if not entry then return nil end
    local info = Stub.items[entry[1]] or {}
    return info.name or tostring(entry[1]), 134400, entry[2] or 1, info.quality or 1, true, entry[1]
end
function GetQuestReward(choice) Stub.questAsked = choice end

function Stub.handedLine(id, count)
    if count and count > 1 then
        Stub.fire("CHAT_MSG_LOOT", "You receive item: " .. ItemLink(id) .. "x" .. count .. ".")
    else
        Stub.fire("CHAT_MSG_LOOT", "You receive item: " .. ItemLink(id) .. ".")
    end
end

function Stub.quest(q)
    Stub.questOffer = q
    Stub.fire("QUEST_COMPLETE")
    if not q.noAsk then GetQuestReward(q.choice or 0) end
    local given = {}
    for _, entry in ipairs(q.rewards or {}) do given[#given + 1] = entry end
    local chosen = q.choices and (q.choices[q.choice or 0] or (#q.choices == 1 and q.choices[1]))
    if chosen then given[#given + 1] = chosen end
    local function Lines()
        if q.noLines or q.refused then return end
        for _, entry in ipairs(given) do Stub.handedLine(entry[1], entry[2]) end
    end
    if q.linesFirst then Lines() end
    if not q.refused then
        Stub.money = (Stub.money or 0) + (q.money or 0)
        Stub.fire("PLAYER_MONEY")
        Stub.fire("QUEST_TURNED_IN", q.id, 100, q.money or 0)
    end
    Stub.questOffer = nil
    Stub.fire("QUEST_FINISHED")
    if not q.linesFirst then Lines() end
end

function Stub.moneyLine(copper)
    local parts = {}
    local gold, silver, cop = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    if gold > 0 then parts[#parts + 1] = gold .. " Gold" end
    if silver > 0 then parts[#parts + 1] = silver .. " Silver" end
    if cop > 0 then parts[#parts + 1] = cop .. " Copper" end
    Stub.fire("CHAT_MSG_MONEY", "You loot " .. table.concat(parts, ", "))
end

function Stub.loot(w)
    Stub.lootWindow = w
    Stub.fire("LOOT_READY")
    w.sent = true
    Stub.fire("LOOT_OPENED", true, w.fromItem == true)
    if w.money then Stub.moneyLine(w.money) end
    for _, entry in ipairs(w.items or {}) do Stub.lootLine(entry[1], entry[2]) end
    -- an opened item leaves the bags
    if w.opens then
        for _, list in pairs(Stub.bags) do
            for slot = 1, list.size or 0 do
                local content = list[slot]
                if content and content.id == w.opens then
                    content.count = content.count - 1
                    if content.count <= 0 then list[slot] = nil end
                    w.opens = nil
                    break
                end
            end
            if not w.opens then break end
        end
    end
    Stub.lootWindow = nil
    Stub.fire("LOOT_CLOSED")
end

-- ---------------------------------------------------------------------------------------------
-- A vendor
-- ---------------------------------------------------------------------------------------------
function Stub.openMerchant()
    Stub.merchant = true
    MerchantFrame:Show()
    Stub.fire("MERCHANT_SHOW")
    OpenAllBags(MerchantFrame)
end

function Stub.closeMerchant()
    Stub.merchant = false
    MerchantFrame:Hide()
    Stub.fire("MERCHANT_CLOSED")
    CloseAllBags(MerchantFrame)
end

-- ---------------------------------------------------------------------------------------------
-- A banker, Forever's modern bank (Camelot\BankFrame.lua on Mainline's BankPanel): bank tabs are
-- containers 6 on (tab 1 the bank's own slots, Stub.bags[6]; each further tab a bank bag slot,
-- whose bag item is Stub.bags[-2][tab]); Stub.bankTabs of Stub.bankMax are bought;
-- Stub.bankMoney is kept in it. Stub.openBank() as the game does it: BANKFRAME_OPENED, its
-- BankFrame shown with ShowUIPanel (and the bags opened by it); Stub.closeBank() the event and
-- HideUIPanel.
-- ---------------------------------------------------------------------------------------------
Stub.bankTabs = 2
Stub.bankMax = 6
Stub.bankMoney = 0
Stub.atBank = false
BankFrame = CreateFrame("Frame", "BankFrame", UIParent)
BankFrame:Hide()
BankFrame:SetScript("OnHide", function() Stub.calls.BankOnHide = (Stub.calls.BankOnHide or 0) + 1 end)
function ShowUIPanel(frame) frame:Show() end
function HideUIPanel(frame) frame:Hide() end
C_Bank = {}
function C_Bank.FetchMaxNumBankTabs() return Stub.bankMax end
function C_Bank.FetchNumPurchasedBankTabs() return Stub.bankTabs end
function C_Bank.FetchNextPurchasableBankTabData()
    if Stub.bankTabs >= Stub.bankMax then return nil end
    return { tabCost = 10000 * Stub.bankTabs, canAfford = true }
end
function C_Bank.DoesBankTypeSupportMoneyTransfer(bankType) return bankType == 0 end
function C_Bank.CanViewBank() return true end
function C_Bank.FetchDepositedMoney() return Stub.bankMoney end
function C_Bank.CloseBankFrame()
    Stub.calls.CloseBankFrame = (Stub.calls.CloseBankFrame or 0) + 1
    if Stub.atBank then Stub.closeBank() end
end
function C_Container.SortBank(bankType)
    Stub.calls.SortBank = (Stub.calls.SortBank or 0) + 1
    Stub.sortedBankType = bankType
end
-- Picking an item up and putting it down. Always noted (Stub.calls.Pickup). With
-- Stub.realMoves on it also works as the game's: the first call takes the stack in hand (its
-- slot marked as moving), the second on another slot puts it there. Both slots stay marked
-- until the server answers, Stub.moveDelay seconds later (0.2 when not set); only then do the
-- bags change: an empty slot takes the stack, another item changes places with it, and a
-- stack of the same item takes what it has room for (Stub.items[id].stack, 20 when not set;
-- a full one changes places). Stub.refuseMoves: the server answers and nothing has moved.
function C_Container.PickupContainerItem(bag, slot)
    Stub.calls.Pickup = Stub.calls.Pickup or {}
    table.insert(Stub.calls.Pickup, bag .. ":" .. slot)
    if not Stub.realMoves then return end
    local list = Stub.bags[bag]
    if not list or slot < 1 or slot > (list.size or 0) then return end
    local there = list[slot]
    local held = Stub.cursorItem
    if not held then
        if not there or there.locked then return end
        there.locked = true
        Stub.cursorItem = { bag = bag, slot = slot }
        Stub.cursorKind = "item"
        return
    end
    if there and there.locked then return end -- (the game refuses: still in hand)
    Stub.cursorItem, Stub.cursorKind = nil, nil
    local from = Stub.bags[held.bag]
    local moved = from[held.slot]
    if held.bag == bag and held.slot == slot then
        moved.locked = nil
        return
    end
    if there then there.locked = true end
    Stub.moves = (Stub.moves or 0) + 1
    C_Timer.After(Stub.moveDelay or 0.2, function()
        moved.locked = nil
        if there then there.locked = nil end
        if not Stub.refuseMoves then
            local most = (Stub.items[moved.id] or {}).stack or 20
            if there and there.id == moved.id and there.count < most then
                local pour = math.min(moved.count, most - there.count)
                there.count = there.count + pour
                moved.count = moved.count - pour
                if moved.count == 0 then from[held.slot] = nil end
            else
                from[held.slot], list[slot] = there, moved
            end
        end
        Stub.fire("ITEM_LOCK_CHANGED", bag, slot)
        Stub.fire("BAG_UPDATE", bag)
        Stub.fire("BAG_UPDATE_DELAYED")
    end)
end
function Stub.openBank()
    Stub.atBank = true
    Stub.fire("BANKFRAME_OPENED")
    ShowUIPanel(BankFrame)
    OpenAllBags(BankFrame)
end
function Stub.closeBank()
    Stub.atBank = false
    Stub.fire("BANKFRAME_CLOSED")
    HideUIPanel(BankFrame)
end

-- With a bank type at the bank, UseContainerItem moves the item: from the bags into the first
-- free bank slot, from the bank into the first free bag slot (as the game does)
local function FirstFree(from, to)
    for bag = from, to do
        local size = Stub.bags[bag] and Stub.bags[bag].size or 0
        for slot = 1, size do
            if not Stub.bags[bag][slot] then return bag, slot end
        end
    end
end
local plainUse = C_Container.UseContainerItem
function C_Container.UseContainerItem(bag, slot, target, bankType)
    if bankType == nil or not Stub.atBank then return plainUse(bag, slot) end
    local content = Stub.bags[bag] and Stub.bags[bag][slot]
    if not content then return end
    local toBag, toSlot
    if bag >= 6 then toBag, toSlot = FirstFree(0, 5) else toBag, toSlot = FirstFree(6, 5 + Stub.bankMax) end
    Stub.calls.BankMoves = (Stub.calls.BankMoves or 0) + 1
    if not toBag then return end
    Stub.bags[bag][slot] = nil
    Stub.bags[toBag][toSlot] = content
    Stub.fire("BAG_UPDATE", bag)
    Stub.fire("BAG_UPDATE", toBag)
    Stub.fire("BAG_UPDATE_DELAYED")
end

-- ---------------------------------------------------------------------------------------------
-- A guild bank (Forever's Blizzard_GuildBankUI\Mainline). Stub.guildName (nil: in no guild);
-- Stub.guildTabs = { { name, icon, viewable, deposit, withdraw, remaining, items = { [slot] =
-- { id, count, locked } } } }; Stub.guildMoney. The server sends a tab's items only when asked
-- (QueryGuildBankTab): Stub.sendGuildTab(tab) delivers them (GUILDBANKBAGSLOTS_CHANGED).
-- Stub.openGuild() / Stub.closeGuild() as the game: the event, its GuildBankFrame with
-- ShowUIPanel / HideUIPanel.
-- ---------------------------------------------------------------------------------------------
MAX_GUILDBANK_SLOTS_PER_TAB = 98
MAX_GUILDBANK_TABS = 8
MAX_BUY_GUILDBANK_TABS = 6
Stub.guildTabs = {}
Stub.guildMoney = 0
Stub.guildTab = 1
Stub.guildSent = {}
Stub.atGuild = false
GuildBankFrame = CreateFrame("Frame", "GuildBankFrame", UIParent)
GuildBankFrame:Hide()
GuildBankFrame:SetScript("OnHide", function() Stub.calls.GuildOnHide = (Stub.calls.GuildOnHide or 0) + 1 end)
-- Its page for buying a tab, hidden unless the buying tab is chosen, and the Purchase button on
-- it (Blizzard_GuildBankUI.xml): the click is the game's own code, which puts the question
GuildBankFrame.BuyInfo = CreateFrame("Frame", nil, GuildBankFrame)
GuildBankFrame.BuyInfo:Hide()
do
    local purchase = CreateFrame("Button", nil, GuildBankFrame.BuyInfo)
    GuildBankFrame.BuyInfo.PurchaseButton = purchase
    purchase:SetSize(124, 21)
    purchase:SetPoint("LEFT", GuildBankFrame.BuyInfo, "RIGHT", 12, 0)
    function purchase:GetNumPoints() return #self.points end
    function purchase:GetPoint(index) return unpack(self.points[index or 1] or {}) end
    function purchase:GetSize() return self.width, self.height end
    function purchase:Enable() self.disabled = nil end
    function purchase:Disable() self.disabled = true end
    purchase:SetScript("OnClick", function()
        Stub.gameAsks = true
        StaticPopup_Show("CONFIRM_BUY_GUILDBANK_TAB")
        Stub.gameAsks = nil
    end)
end
-- Its picker for a tab's name and icon (GuildBankPopupFrame): its OnShow measures from the
-- game's frame, its Okay writes to the tab shown then. Stub.canEditTabs: the rank may.
function GetScreenWidth() return 1920 end
GuildBankPopupFrame = CreateFrame("Frame", "GuildBankPopupFrame", GuildBankFrame)
GuildBankPopupFrame:Hide()
GuildBankPopupFrame:SetSize(525, 495)
IconSelectorPopupFrameModes = { New = 1, Edit = 2 }
GuildBankPopupFrame:SetScript("OnShow", function(self)
    Stub.calls.TabPicker = (Stub.calls.TabPicker or 0) + 1
    self.measured = GetScreenWidth() - GuildBankFrame:GetRight()
    self.name, self.icon = GetGuildBankTabInfo(GetCurrentGuildBankTab())
end)
function GuildBankPopupFrame:OkayButton_OnClick()
    self:Hide()
    SetGuildBankTabInfo(GetCurrentGuildBankTab(), self.name, self.icon)
end
function CanEditGuildBankTabInfo() return Stub.canEditTabs or false end
function SetGuildBankTabInfo(tab, name, icon)
    Stub.guildTabs[tab].name, Stub.guildTabs[tab].icon = name, icon
    Stub.fire("GUILDBANK_UPDATE_TABS")
end
function GetGuildInfo() return Stub.guildName end
function IsInGuild() return Stub.guildName ~= nil end
function GetRealmName() return "Testrealm" end
-- The character: Stub.playerName ("Tester" when not set)
function UnitName(unit) if unit == "player" then return Stub.playerName or "Tester" end end
function IsGuildLeader() return Stub.guildLeader or false end
function GetNumGuildBankTabs() return #Stub.guildTabs end
function GetGuildBankTabInfo(tab)
    local t = Stub.guildTabs[tab]
    if not t then return nil end
    return t.name, t.icon, t.viewable ~= false, t.deposit ~= false, t.withdraw or 0, t.remaining or 0
end
function GetGuildBankTabCost() return 500000 end
function GetCurrentGuildBankTab() return Stub.guildTab end
function SetCurrentGuildBankTab(tab) Stub.guildTab = tab end
function QueryGuildBankTab(tab)
    Stub.queried = Stub.queried or {}
    Stub.queried[#Stub.queried + 1] = tab
end
function Stub.sendGuildTab(tab)
    Stub.guildSent[tab] = true
    Stub.fire("GUILDBANKBAGSLOTS_CHANGED")
end
local function GuildContent(tab, slot)
    if not Stub.atGuild or not Stub.guildSent[tab] then return nil end
    local t = Stub.guildTabs[tab]
    return t and t.items and t.items[slot]
end
function GetGuildBankItemInfo(tab, slot)
    local c = GuildContent(tab, slot)
    if not c then return nil end
    local info = Stub.items[c.id] or {}
    return 100 + c.id, c.count or 1, c.locked or false, false, info.quality or 1
end
function GetGuildBankItemLink(tab, slot)
    local c = GuildContent(tab, slot)
    if not c then return nil end
    local info = Stub.items[c.id] or {}
    return "|cffffffff|Hitem:" .. c.id .. "::::::::60:::::|h[" .. (info.name or c.id) .. "]|h|r"
end
function GetGuildBankMoney() return Stub.guildMoney end
function DepositGuildBankMoney(amount) Stub.guildMoney = Stub.guildMoney + amount end
function DropCursorMoney() Stub.cursorKind, Stub.cursorAmount = nil, nil end
function CanWithdrawGuildBankMoney() return true end
function GetGuildBankWithdrawMoney() return 10000 end
function GetCursorInfo()
    -- (an item in hand: its kind and its number, as the game says it)
    local held = Stub.cursorItem
    if Stub.cursorKind == "item" and type(held) == "table" and Stub.bags[held.bag] and Stub.bags[held.bag][held.slot] then
        return "item", Stub.bags[held.bag][held.slot].id
    end
    return Stub.cursorKind, Stub.cursorAmount
end
-- Deleting what is in hand (needs Stub.realMoves, so that a stack can be in hand). The stack
-- is gone at once; the bag events follow a moment later. Stub.refuseDelete: the game says no
-- and the stack stays in hand. Every delete is noted in Stub.deleted ("bag:slot:id:count").
Stub.deleted = {}
function DeleteCursorItem()
    local held = Stub.cursorItem
    if type(held) ~= "table" or Stub.refuseDelete then return end
    local list = Stub.bags[held.bag]
    local gone = list and list[held.slot]
    if not gone then return end
    table.insert(Stub.deleted, held.bag .. ":" .. held.slot .. ":" .. gone.id .. ":" .. gone.count)
    list[held.slot] = nil
    Stub.cursorKind, Stub.cursorAmount, Stub.cursorItem = nil, nil, nil
    C_Timer.After(0.1, function()
        Stub.fire("BAG_UPDATE", held.bag)
        Stub.fire("BAG_UPDATE_DELAYED")
    end)
end
function SpellIsTargeting() return Stub.targeting == true end
-- (the game's bit library: only what the addon uses)
bit = {}
function bit.band(a, b)
    local result, place = 0, 1
    while a > 0 and b > 0 do
        if a % 2 == 1 and b % 2 == 1 then result = result + place end
        a, b, place = math.floor(a / 2), math.floor(b / 2), place * 2
    end
    return result
end

-- The quest log (for the Quest Junk part). Stub.quests: quest number -> { title, on = in the
-- log, done = flagged completed, again = can be done again, items = { item numbers its
-- objectives name } }.
Stub.quests = {}
C_QuestLog = {}
local function LogList()
    local list = {}
    for id, quest in pairs(Stub.quests) do
        if quest.on then list[#list + 1] = id end
    end
    table.sort(list)
    return list
end
function C_QuestLog.GetNumQuestLogEntries()
    if Stub.questLogBroken then error("no quest log") end
    return #LogList()
end
function C_QuestLog.GetInfo(index)
    local id = LogList()[index]
    return id and { questID = id, title = Stub.quests[id].title, isHeader = false } or nil
end
function C_QuestLog.GetQuestIDForLogIndex(index) return LogList()[index] end
function C_QuestLog.GetQuestObjectives(id)
    local out = {}
    for _, item in ipairs((Stub.quests[id] or {}).items or {}) do
        out[#out + 1] = { type = "item", objectID = item, text = "0/1 thing" }
    end
    return out
end
function C_QuestLog.IsQuestFlaggedCompleted(id) return (Stub.quests[id] or {}).done == true end
function C_QuestLog.IsOnQuest(id) return (Stub.quests[id] or {}).on == true end
function C_QuestLog.IsRepeatableQuest(id) return (Stub.quests[id] or {}).again == true end
function C_QuestLog.GetTitleForQuestID(id) return (Stub.quests[id] or {}).title end
function UnitRace() return "Human", "Human", 1 end
function ClearCursor()
    -- (a stack in hand goes back to its slot)
    local held = Stub.cursorItem
    if type(held) == "table" and Stub.bags[held.bag] and Stub.bags[held.bag][held.slot] then
        Stub.bags[held.bag][held.slot].locked = nil
    end
    Stub.cursorKind, Stub.cursorAmount, Stub.cursorItem = nil, nil, nil
end
function HandleModifiedItemClick() return false end
-- A right click moves the item to the bags; a left click picks it up
-- (and moves it: into the first free bag slot, as the game's own right click)
function AutoStoreGuildBankItem(tab, slot)
    Stub.guildMoves = Stub.guildMoves or {}
    table.insert(Stub.guildMoves, "store " .. tab .. ":" .. slot)
    local t = Stub.guildTabs[tab]
    local c = t and t.items and t.items[slot]
    if not c or not Stub.atGuild then return end
    for bag = 0, 5 do
        local list = Stub.bags[bag]
        for free = 1, list and list.size or 0 do
            if not list[free] then
                t.items[slot] = nil
                Stub.put(bag, free, c.id, c.count)
                Stub.fire("BAG_UPDATE", bag)
                Stub.fire("BAG_UPDATE_DELAYED")
                Stub.fire("GUILDBANKBAGSLOTS_CHANGED")
                return
            end
        end
    end
end
function PickupGuildBankItem(tab, slot)
    Stub.guildMoves = Stub.guildMoves or {}
    table.insert(Stub.guildMoves, "pickup " .. tab .. ":" .. slot)
end
function SplitGuildBankItem(tab, slot, count)
    Stub.guildMoves = Stub.guildMoves or {}
    table.insert(Stub.guildMoves, "split " .. tab .. ":" .. slot .. " " .. count)
end
function CloseGuildBankFrame()
    Stub.calls.CloseGuildBankFrame = (Stub.calls.CloseGuildBankFrame or 0) + 1
    if Stub.atGuild then Stub.closeGuild() end
end
function Stub.openGuild()
    Stub.atGuild = true
    Stub.fire("GUILDBANKFRAME_OPENED")
    ShowUIPanel(GuildBankFrame)
end
-- Stub.guildHideDelay: seconds the game takes to hide its own frame after the visit ends
-- (nil: at once); Stub.guildNeverHides: the game leaves its frame shown
function Stub.closeGuild()
    Stub.atGuild = false
    Stub.guildSent = {}
    Stub.fire("GUILDBANKFRAME_CLOSED")
    if Stub.guildNeverHides then return end
    if Stub.guildHideDelay then
        C_Timer.After(Stub.guildHideDelay, function() HideUIPanel(GuildBankFrame) end)
    else
        HideUIPanel(GuildBankFrame)
    end
end

function GetNumBuybackItems() return #Stub.buyback end
function GetBuybackItemLink(index)
    local content = Stub.buyback[index]
    return content and content.link
end
function GetBuybackItemInfo(index)
    local content = Stub.buyback[index]
    if not content then return nil end
    return "Item " .. content.id, 100 + content.id, 10, content.count
end
-- Puts it back in the first free slot
function BuybackItem(index)
    local content = table.remove(Stub.buyback, index)
    if not content then return end
    table.insert(Stub.boughtBack, content)
    for bag = 0, NUM_BAG_SLOTS do
        local list = Stub.bags[bag]
        if list then
            for slot = 1, list.size do
                if not list[slot] then
                    list[slot] = content
                    Stub.fire("BAG_UPDATE_DELAYED")
                    Stub.fire("MERCHANT_UPDATE")
                    return
                end
            end
        end
    end
end

-- ---------------------------------------------------------------------------------------------
-- Key bindings: Stub.bindings[command] = { keys }; overrides by owner, key -> action
-- ---------------------------------------------------------------------------------------------
Stub.bindings = { OPENALLBAGS = { "B" }, TOGGLEBACKPACK = { "F12", "SHIFT-B" }, TOGGLEBAG1 = {} }
Stub.overrides = {}
function GetBindingKey(command)
    local keys = Stub.bindings[command]
    if not keys then return nil end
    return unpack(keys)
end
function SetOverrideBinding(owner, _, key, action)
    if Stub.lockdown then error("SetOverrideBinding in combat") end
    Stub.overrides[key] = { owner = owner, action = action }
end
function ClearOverrideBindings(owner)
    if Stub.lockdown then error("ClearOverrideBindings in combat") end
    for key, entry in pairs(Stub.overrides) do
        if entry.owner == owner then Stub.overrides[key] = nil end
    end
end
-- A key pressed: its override if there is one (a CLICK clicks that button, down then up)
function Stub.press(key)
    local entry = Stub.overrides[key]
    if not entry then return false end
    local name = entry.action:match("^CLICK ([^:]+)")
    local button = name and _G[name]
    if button and button.scripts.OnClick then
        button.scripts.OnClick(button, "LeftButton", true)
        button.scripts.OnClick(button, "LeftButton", false)
    end
    return true
end

-- ---------------------------------------------------------------------------------------------
-- The game's own bags: the functions a bag addon takes over
-- ---------------------------------------------------------------------------------------------
for _, name in ipairs({ "ToggleAllBags", "OpenAllBags", "CloseAllBags", "ToggleBackpack", "OpenBackpack",
    "CloseBackpack", "ToggleBag", "OpenBag", "CloseBag" }) do
    _G[name] = function() Stub.calls[name] = (Stub.calls[name] or 0) + 1 end
end
-- As the game's own (Mainline ContainerFrame.lua): OpenAllBags opens the backpack and the bags,
-- and OpenBackpack toggles the backpack when the game's own backpack frame isn't open (under
-- Keepbag it never is)
function OpenBackpack()
    Stub.calls.OpenBackpack = (Stub.calls.OpenBackpack or 0) + 1
    ToggleBackpack()
end
function OpenAllBags()
    Stub.calls.OpenAllBags = (Stub.calls.OpenAllBags or 0) + 1
    OpenBackpack()
    for bag = 1, 4 do OpenBag(bag) end
end
-- (ToggleAllBags opens the backpack on its way, inside itself: its own hook is heard last)
function ToggleAllBags()
    Stub.calls.ToggleAllBags = (Stub.calls.ToggleAllBags or 0) + 1
    OpenBackpack()
end

-- ---------------------------------------------------------------------------------------------
-- /reload: the game throws away every frame, timer and Lua variable of the addon (and the
-- functions it followed go back to the game's own), keeps the saved data, and loads the addon
-- again. Stub.loadAddon is supplied by run_tests.py. Returns the new addon table.
-- ---------------------------------------------------------------------------------------------
local GAME_FUNCTIONS = {}
for _, name in ipairs({ "ToggleAllBags", "OpenAllBags", "CloseAllBags", "ToggleBackpack", "OpenBackpack",
    "CloseBackpack", "ToggleBag", "OpenBag", "CloseBag" }) do
    GAME_FUNCTIONS[name] = _G[name]
end

function Stub.reload()
    Stub.fire("PLAYER_LOGOUT")
    for name, fn in pairs(GAME_FUNCTIONS) do _G[name] = fn end
    Stub.frames = { UIParent, WorldFrame, GameTooltip, Minimap, BagsBar, MerchantFrame }
    BagsBar:SetParent(UIParent)
    Stub.timers = {}
    Stub.overrides = {}
    Stub.categories = {}
    UISpecialFrames = {}
    for _, name in ipairs({ "KeepbagWindow", "KeepbagBankWindow", "KeepbagGuildWindow", "KeepbagOptions", "KeepbagWelcome", "KeepbagGold", "KeepbagMinimapButton", "KeepbagOptionsTab1",
        "KeepbagOptionsTab2", "KeepbagOptionsTab3" }) do
        _G[name] = nil
    end
    local ns = Stub.loadAddon()
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    return ns
end

-- ---------------------------------------------------------------------------------------------
-- A Classic client (0.13.0), for a test's `before`: Stub.classic("era" | "tbc" | "wrath" |
-- "mists"). What those clients' own interface files show (C:\Tools\wow-ui-source, the classic
-- branches): the bank of before bank tabs (container Bank = -1 for its own slots, the bank bag
-- slots as containers after the bags worn, GetNumBankSlots, PurchaseSlot behind the question
-- CONFIRM_BUY_BANK_SLOT, the bank frame's Purchase button a template), no C_Bank, no clean up
-- calls, no C_TooltipInfo, the keyring at -2 where there is one (HasKey), and an item button
-- with no methods of its own. Stub.bankSlots: bank bag slots bought.
-- ---------------------------------------------------------------------------------------------
function Frame:GetChildren() return unpack(self.children or {}) end
function Frame:GetObjectType() return self.kind end

function Stub.classic(kind)
    kind = kind or "era"
    Stub.client = kind
    local first = kind == "era"
    Enum.BagIndex = { Accountbanktab = -5, Bankbag = -4, Reagentbank = -3, Keyring = -2, Bank = -1, Backpack = 0,
        ReagentBag = 5, BankBag_1 = 6 }
    BANK_CONTAINER, KEYRING_CONTAINER = -1, -2
    NUM_BAG_SLOTS, NUM_BANKBAGSLOTS, NUM_BANKGENERIC_SLOTS = 4, first and 6 or 7, first and 24 or 28
    NUM_TOTAL_EQUIPPED_BAG_SLOTS, NUM_REAGENTBAG_SLOTS = nil, nil
    C_Bank, C_TooltipInfo, TooltipUtil, ContainerFrameCombinedBags = nil, nil, nil, nil
    C_Container.SortBags, C_Container.SortBank, C_Container.SortBankBags = nil, nil, nil
    C_ActionBar.ShouldShowKeyring = nil
    if kind ~= "mists" then
        function HasKey() return Stub.keyring == true end
    end

    -- The events: the bag slots bought, not the bank's tabs
    local events = {}
    for _, name in ipairs(Stub.knownEvents or {}) do
        if name ~= "BANK_TABS_CHANGED" then events[#events + 1] = name end
    end
    events[#events + 1] = "PLAYERBANKBAGSLOTS_CHANGED"
    Stub.knownEvents, known = events, nil
    C_EventUtils = { IsEventValid = function(event)
        for _, name in ipairs(events) do if name == event then return true end end
        return false
    end }

    -- The bank
    Stub.bankSlots = 2
    Stub.bags[-1] = { size = NUM_BANKGENERIC_SLOTS }
    function GetNumBankSlots() return Stub.bankSlots, Stub.bankSlots >= NUM_BANKBAGSLOTS end
    function GetBankSlotCost(bought) return 1000 * ((bought or 0) + 1) end
    function PurchaseSlot()
        Stub.calls.PurchaseSlot = (Stub.calls.PurchaseSlot or 0) + 1
        Stub.bankSlots = Stub.bankSlots + 1
        Stub.fire("PLAYERBANKBAGSLOTS_CHANGED")
    end
    StaticPopupDialogs.CONFIRM_BUY_BANK_SLOT = { OnAccept = function() PurchaseSlot() end }
    TEMPLATES.BankPanelPurchaseButtonScriptTemplate = nil
    -- (the bank frame's Purchase button, which its XML writes as a template: the game's click)
    if not Stub.noPurchaseTemplate then
        function TEMPLATES.BankFramePurchaseButton(button)
            button.scripts.OnClick = function()
                Stub.gameAsks = true
                StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
                Stub.gameAsks = nil
            end
        end
    end
    function CloseBankFrame()
        Stub.calls.CloseBankFrame = (Stub.calls.CloseBankFrame or 0) + 1
        if Stub.atBank then Stub.closeBank() end
    end
    -- Inventory slots: a bag worn 30 + bag; a bank bag 80 + its number; a slot of the bank 40 + slot
    function C_Container.ContainerIDToInventoryID(bag)
        if bag > NUM_BAG_SLOTS then return 80 + bag - NUM_BAG_SLOTS end
        return 30 + bag
    end
    function BankButtonIDToInvSlotID(id, isBag) return (isBag and 80 or 40) + id end
    -- (Stub.bankBagItems[inventory slot] = item id: the bag put in a bank bag slot)
    Stub.bankBagItems = {}
    local wornLink, wornTexture = GetInventoryItemLink, GetInventoryItemTexture
    function GetInventoryItemLink(unit, id)
        local bag = Stub.bankBagItems[id]
        if bag then return "|cffffffff|Hitem:" .. bag .. "::::::::60:::::|h[Bank Bag " .. bag .. "]|h|r" end
        if id > 80 then return nil end
        return wornLink(unit, id)
    end
    function GetInventoryItemTexture(unit, id)
        if id > 80 then return Stub.bankBagItems[id] and 777 or nil end
        return wornTexture(unit, id)
    end

    -- The item button: the old one, whose bag is its holder's number, with no methods; its
    -- cooldown is a child reached by name only (so not at all, on a button without a name)
    function TEMPLATES.ContainerFrameItemButtonTemplate(button)
        button.protected = true
        button.icon = button:CreateTexture()
        button.Count = button:CreateFontString()
        button.IconBorder = button:CreateTexture()
        NewObject("Cooldown", nil, button)
        -- (the newer button's methods are not there: `false`, so that calling one is an error)
        for _, method in ipairs({ "GetBagID", "SetHasItem", "SetItemButtonTexture", "SyncAppearanceWithHasItem",
            "UpdateQuestItem", "UpdateNewItem", "UpdateItemContextMatching", "UpdateCooldown", "SetReadable",
            "CheckUpdateTooltip", "SetMatchesSearch" }) do
            button[method] = false
        end
        button.scripts.OnClick = function(self, mouse)
            if mouse == "RightButton" then
                C_Container.UseContainerItem(self:GetParent():GetID(), self:GetID(), nil, nil, false)
            end
        end
        button.scripts.OnEnter = function(self)
            Stub.tooltipAsked = "bag " .. self:GetParent():GetID() .. ":" .. self:GetID()
        end
    end
    function GameTooltip:SetInventoryItem(unit, id) Stub.tooltipAsked = "inventory " .. id end
    function GameTooltip:SetBagItem(bag, slot) Stub.tooltipAsked = "bag " .. bag .. ":" .. slot end
    function CooldownFrame_Set(cooldown, start, duration, enable)
        cooldown.set = { start, duration, enable }
    end
    function C_Container.GetContainerItemCooldown(bag, slot)
        local set = Stub.cooldowns and Stub.cooldowns[bag .. ":" .. slot]
        if set then return set[1], set[2], 1 end
        return 0, 0, 1
    end

    -- At a banker, using an item moves it across, whatever else the call is given. A number
    -- where these clients want the reagent bank's yes or no is noted (Stub.calls.BadUse).
    local away = C_Container.UseContainerItem
    local function Free(list)
        for _, bag in ipairs(list) do
            local size = Stub.bags[bag] and Stub.bags[bag].size or 0
            for slot = 1, size do
                if not Stub.bags[bag][slot] then return bag, slot end
            end
        end
    end
    function C_Container.UseContainerItem(bag, slot, target, bankType, reagent)
        if bankType ~= nil then Stub.calls.BadUse = (Stub.calls.BadUse or 0) + 1 end
        if not Stub.atBank then return away(bag, slot) end
        local content = Stub.bags[bag] and Stub.bags[bag][slot]
        if not content then return end
        local carried, bank = { 0, 1, 2, 3, 4 }, { -1 }
        for index = 1, Stub.bankSlots do bank[#bank + 1] = NUM_BAG_SLOTS + index end
        local inBank = bag == -1 or bag > NUM_BAG_SLOTS
        local toBag, toSlot = Free(inBank and carried or bank)
        Stub.calls.BankMoves = (Stub.calls.BankMoves or 0) + 1
        if not toBag then return end
        Stub.bags[bag][slot] = nil
        Stub.bags[toBag][toSlot] = content
        Stub.fire("BAG_UPDATE", bag)
        Stub.fire("BAG_UPDATE", toBag)
        if bag == -1 or toBag == -1 then Stub.fire("PLAYERBANKSLOTS_CHANGED", bag == -1 and slot or toSlot) end
        Stub.fire("BAG_UPDATE_DELAYED")
    end
end
