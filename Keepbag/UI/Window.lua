-- Keepbag: the window. All bags in one grid of cells, in the look chosen under Options >
-- Appearance (UI\Look.lua: Keepnet's looks; the cells and the bag bar are item slots to it).
--
--   [bag][bag][bag][bag][bag][reagent][keys]       (the bag bar: click a bag to hide or show it)
--   [Keepbag v0.2.0]                                     [Search    ] [x]
--   [Sort] [Sort junk] [Pin] [Protect] [Junk]                     [Options]
--   [Bank] [whose bank v] [Guild bank]            (the bags' window only: its second row)
--   [cells ... (the mouse wheel scrolls when there are more rows than shown)]
--   38/80 free                         (what a mode does)          12g 3s :
--
-- Every bag slot has its own item button, made from the game's own bag button
-- (ContainerFrameItemButtonTemplate) so that clicking, dragging, using in combat, selling,
-- splitting stacks and the tooltip are the game's own. The button only knows its bag (the ID
-- of the frame holding it) and its slot (its own ID); Layout.lua says which cell it is drawn
-- in. Keepbag never overrides the button's own code, so using an item stays the game's secure
-- click.
--
-- Over each button lies Keepbag's own "cover" (a plain frame, never the game's): it draws the
-- marks (protected, junk, pinned) and the stronger item borders and, while a mode is on or at a
-- vendor over a protected item, it takes the clicks itself so nothing gets used or sold.
--
-- The grid sits in a scroll frame: as many cells across as the settings say, as many rows as
-- they say before it scrolls. The corner at the bottom right sizes the window: sideways for
-- the cells across, up and down for the rows, redrawn while it is dragged.
--
-- The search box dims every item whose name doesn't hold what is typed, letter by letter.
--
-- The bag bar shows each bag; a click hides its slots from the window or shows them again, and
-- with the mouse on a bag every other slot dims. The arrow left of the search box folds the bag
-- bar away (pointing down) and brings it back (pointing up): the same setting as in Options.
-- Empty cells of special bags (reagent bag, quiver, ammo pouch, soul bag, profession bag,
-- keyring) show that bag's own icon, faded, and each kind has rows of its own at the bottom
-- (Layout.Sections).
--
-- The header's buttons are pictures: Sort (bars), Pin, Protect and Junk (the marks they set)
-- and Options (the game's small cog, as Keepnet uses); each names itself in its tooltip.
--
-- In combat the game may refuse to move its buttons, so the cells are only rearranged out of
-- combat; what each button shows is always kept up to date.
local _, ns = ...
local W = ns.Look
local Layout, Data, Bags = ns.Layout, ns.Data, ns.Bags

-- Two windows are made from this code (0.9.0): the bags' (ns.Window) and the bank's
-- (ns.BankWindow). Make(spec) builds one, with its own frames, cells and state; spec says what
-- differs (see the two calls at the end of the file).
local function Make(spec)
local Window = {}
Window.spec = spec

-- A cell's size and the gap between cells, in the window's own units: Options > Appearance >
-- Size, "Icon size" and "Icon padding" (0.8.1). Every cell frame (the game's item button, its
-- back, cover and kept-place picture) is made BASE wide, the size the game's item button is
-- drawn for, and scaled to SIZE (CELL_SCALE), so the button's own art stays right at any size.
-- Read again before each layout, never in combat (the cells are only moved out of combat).
local BASE = 37
local SIZE = BASE   -- a cell
local GAP = 4
local KIND_EDGE = 1 -- the outline round a special bag's slot, outside the cell (in the gap)
local STEP = SIZE + GAP
local CELL_SCALE = 1
local ICON_MIN, ICON_MAX, PADDING_MIN, PADDING_MAX = 24, 56, 0, 12
local function CellMetrics()
    if InCombatLockdown() then return end
    local settings = ns.settings or {}
    -- (each window its own: the bags' iconSize / iconPadding, the bank's bankIconSize ..., 0.9.3)
    SIZE = math.max(ICON_MIN, math.min(ICON_MAX, math.floor(tonumber(settings[spec.iconSize]) or BASE)))
    GAP = math.max(PADDING_MIN, math.min(PADDING_MAX, math.floor(tonumber(settings[spec.iconPadding]) or 4)))
    STEP = SIZE + GAP
    CELL_SCALE = SIZE / BASE
end
-- Where this window's pins are kept: the bags' (nil), the bank's ("bank"), or for the guild bank
-- the tab shown's ("guild:<guild>:<tab>", this character's since 0.13.3: Data.Pins)
local function PinScope()
    -- (another character's bank on show has no pins: they are each character's own)
    if spec.where == "bank" and Bags.Viewing() then return "none" end
    if spec.where ~= "guild" then return spec.pins end
    return "guild:" .. (Bags.GuildKey() or "none") .. ":" .. Bags.GuildTab()
end
local PAD = 10     -- inside the window's edge
-- title and buttons above the grid. The bags' window has two rows of buttons since 0.10.12
-- (the owner: "our button row is too long, maybe we should make it two rows"): what works on
-- the bags, then the banks.
local ROW = 26     -- a row of buttons
local TOP = spec.bankButton and (66 + ROW) or 66
local BAR = 32     -- the bag bar above the title, when shown
local BOTTOM = 40  -- the line under it (the money between "Hover for tracking" and "Right Click to reset")
local MIN_WIDTH = 330 -- room for the buttons along the top; a narrower grid is centred
local MONEY_ARROW = 16 -- the arrow on the guild bank's Deposit and Withdraw buttons
-- (the arrows are white, as drawn: 0.10.19 coloured them, gold for in and red for out, and
-- the owner on seeing the two side by side: "keep the white, it is cleaner". Don't colour them.)
local COLUMNS_MIN, COLUMNS_MAX = 6, 24
local ROWS_MIN, ROWS_MAX = 2, 40
local DIM = 0.22   -- how much of an item that doesn't match the search still shows
local GLOW = 10    -- how far the glow of the "glow" borders reaches outside a cell

local MEDIA = "Interface\\AddOns\\Keepbag\\Media\\"
local COG = "Interface\\Buttons\\UI-OptionsButton"
local BANK_ICON = "Interface\\Minimap\\Tracking\\Banker" -- (the game's banker picture)
-- (the guild bank's: the game's own, Camelot BankFrame.xml uses it for a bank page tab)
local GUILD_ICON = "Interface\\Icons\\Achievement_GuildPerk_MobileBanking"
local GLYPH = 16 -- the size of the picture on a header button
local JUNK_SORT_COIN = 11 -- the junk mark in the corner of the junk sort's picture

-- The marks are the corner marks (UI\Look.lua, W.CORNERS): 0.11.1, and the only ones since
-- 0.11.3. Before them they were the game's own pictures, a coin icon, a padlock and an
-- achievement shield, which the owner had picked in the game in 0.7.5; on living with the
-- corners: "remove all old icons. i like it the way it is right now".
--
-- A mark on an item (a cover's or a ghost's texture): in its corner, turned and coloured
local function DressMark(texture, mark)
    W.DressCorner(texture, mark)
end
-- A mark's picture on a button (the Pin, Protect and Junk buttons, the junk sort's small one):
-- the mark itself, as items wear it, turned and coloured the same (0.11.2; the owner: "make
-- buttons follow"). Its place and size on the button are the caller's.
local function DressGlyph(texture, mark)
    local corner = W.CORNERS[mark]
    texture:SetTexture(corner.file)
    texture:SetTexCoord(unpack(W.CORNER_TURN[corner.point]))
    texture:SetVertexColor(corner.color[1], corner.color[2], corner.color[3])
end
-- A part's button (Plugins.lua): one of the corner marks by name, or a picture of its own
local function DressPluginGlyph(texture, def)
    if def.mark and W.CORNERS[def.mark] then
        DressGlyph(texture, def.mark)
        return
    end
    texture:SetTexCoord(0, 1, 0, 1)
    texture:SetVertexColor(1, 1, 1)
    texture:SetTexture(def.texture)
end
-- A mark's colour again, after the look's colours changed (the pinned one is the accent)
local function Recolour(texture, mark)
    local color = W.CORNERS[mark].color
    texture:SetVertexColor(color[1], color[2], color[3])
end
local QUEST_COLOR = { 1, 0.82, 0 }

local MODE_HINTS = {
    pin = "Click an item, then the cell to pin it to. Right-click a pinned item to unpin it.",
    protect = "Click an item to protect it from selling, or to take the protection off.",
    junk = "Click an item to mark it as junk, or to take the mark off.",
}

local frame, header, view, grid, footer, money, hint, modeButtons, search, grip, track, thumb
local moneyAbove, moneyBelow, moneyHover -- the hints round the money, and its hover
local titleRule -- the line under the title

-- The money's hover is as wide as the widest of the money and its two hints
local function MoneyHoverWidth()
    if not moneyHover then return end
    local widest = 0
    for _, text in ipairs({ money, moneyAbove, moneyBelow }) do
        widest = math.max(widest, math.ceil(text:GetStringWidth() or 0))
    end
    moneyHover:SetWidth(widest + 8)
end
local fold -- the arrow that folds the bag bar away and back
local bagBar, bagButtons = nil, {}
local focusBag      -- the bag the mouse is on in the bag bar: every other slot dims
local holders = {}  -- bag -> the frame whose ID is the bag
local buttons = {}  -- slot name -> item button
local covers = {}   -- slot name -> cover
local backs = {}    -- cell -> the cell's background
local ghosts = {}   -- cell -> the faded picture of a pinned item that isn't in the bags
local mode          -- nil, "pin", "protect", "junk"
local picked        -- in pin mode: the item key picked to be pinned
local slots, cells = {}, {}
local total = 0     -- cells in the grid
local mainTotal = 0 -- of which the normal bags' part (special bags have rows of their own after it)
local heads = {}    -- [row] = the name of the section that starts on that row (item sections on)
local headTexts = {} -- the headings' texts, made as needed
local HEAD = 16     -- the height a heading adds above its section's first row
local placed = {}   -- slot name -> the cell its button is drawn in now
local relayout = false -- cells waiting for the end of combat
local searchText = "" -- what the search box holds, in lower case, spaces trimmed
local firstRow = 0  -- how far the grid is scrolled, in rows

-- ---------------------------------------------------------------------------------------------
-- Building
-- ---------------------------------------------------------------------------------------------
local function Columns()
    return math.max(COLUMNS_MIN, math.min(COLUMNS_MAX, math.floor(tonumber(ns.settings[spec.columns]) or spec.defaultColumns)))
end

local function RowsShown()
    return math.max(ROWS_MIN, math.min(ROWS_MAX, math.floor(tonumber(ns.settings[spec.rows]) or spec.defaultRows)))
end

-- How far down the grid a row's top is (0-based row): the rows above it, and a heading's
-- height for each section that starts on or above it
local function RowY(row)
    local y = row * STEP
    for headRow in pairs(heads) do
        if headRow <= row then y = y + HEAD end
    end
    return y
end

local function CellPoint(cell)
    local columns = Columns()
    local index = cell - 1
    return (index % columns) * STEP, -RowY(math.floor(index / columns))
end

-- The headings over the sections, where Place put the cells
local function PlaceHeads()
    for _, text in pairs(headTexts) do text:Hide() end
    local index = 0
    local rows = {}
    for row in pairs(heads) do rows[#rows + 1] = row end
    table.sort(rows)
    for _, row in ipairs(rows) do
        index = index + 1
        local text = headTexts[index]
        if not text then
            text = W.Text(grid, "GameFontNormalSmall", "")
            text:SetJustifyH("LEFT")
            headTexts[index] = text
        end
        text:ClearAllPoints()
        text:SetPoint("BOTTOMLEFT", grid, "TOPLEFT", 2, -RowY(row) + 3)
        text:SetText(heads[row])
        text:Show()
    end
end

local function Holder(bag)
    local holder = holders[bag]
    if not holder then
        holder = CreateFrame("Frame", nil, grid)
        holder:SetID(bag)
        holder:SetAllPoints(grid)
        holders[bag] = holder
    end
    return holder
end

local Cover -- further down
local BankRightClick -- just below

-- Shift + click puts a remembered item's link in the chat line being typed, Ctrl + click tries it
-- on: the game's own way with a link (0.15.1). A plain click does nothing: the item isn't here.
local function CopyClick(self)
    local item = self.slot and self.slot.copy and self.slot.item
    if not item then return end
    local link = item.link
    if type(link) ~= "string" and item.id then link = select(2, C_Item.GetItemInfo(item.id)) end
    if link and HandleModifiedItemClick then HandleModifiedItemClick(link) end
end

-- A cell of the bank's copy (0.9.0): a picture, its count, its tooltip and its link. Not
-- the game's button: away from the bank there is nothing to use or move, and a plain frame
-- can be made at any time, in combat too.
local function CopyButton(slot)
    local button = CreateFrame("Button", nil, grid)
    button:SetSize(BASE, BASE)
    button:SetFrameLevel(grid:GetFrameLevel() + 5)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 1, -1)
    button.icon:SetPoint("BOTTOMRIGHT", -1, 1)
    button.icon:SetTexCoord(0.06, 0.94, 0.06, 0.94)
    button.count = W.Text(button, "NumberFontNormal", "")
    button.count:SetPoint("BOTTOMRIGHT", -2, 2)
    button.copy = slot.copy and true or nil
    button.plain = true
    button:SetScript("OnEnter", function(self)
        if not (self.slot and self.slot.item) then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        Window.ItemTooltip(self.slot)
        if self.slot.copy then
            GameTooltip:AddLine(self.slot.guild and "As last seen at the guild bank" or "As last seen at the bank",
                0.62, 0.62, 0.62)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    button:SetScript("OnClick", CopyClick)
    return button
end

-- Alt held (nothing else): every stack of the item (Bags.MoveAll, 0.10.1)
local function MoveAllClick()
    return IsAltKeyDown and IsAltKeyDown() and not (IsShiftKeyDown and IsShiftKeyDown())
        and not (IsControlKeyDown and IsControlKeyDown())
end
Window.MoveAllClick = MoveAllClick

-- A guild bank slot's clicks, as the game's own (Blizzard_GuildBankUI\Mainline,
-- GuildBankItemButtonMixin) and Bagnon's (BagBrother frames\guild\item.lua): a link or dress-up
-- click, a split, money on the cursor, a right click to the bags, a left click to pick it up.
local function GuildClick(self, mouse)
    local slot = self.slot
    if not slot or slot.copy then return end
    if mouse == "RightButton" and MoveAllClick() then return Bags.MoveAllGuild(slot.tab, slot.slot) end
    local link = slot.item and slot.item.link
    if link and HandleModifiedItemClick and HandleModifiedItemClick(link) then return end
    if IsModifiedClick and IsModifiedClick("SPLITSTACK") then
        local item = slot.item
        if item and not item.locked and (item.count or 1) > 1 and not (CursorHasItem and CursorHasItem())
            and StackSplitFrame and StackSplitFrame.OpenStackSplitFrame then
            StackSplitFrame:OpenStackSplitFrame(item.count, self, "BOTTOMLEFT", "TOPLEFT")
        end
        return
    end
    local kind, amount
    if GetCursorInfo then kind, amount = GetCursorInfo() end -- (both values: "a and f()" keeps one)
    if kind == "money" then
        DepositGuildBankMoney(amount)
        ClearCursor()
    elseif kind == "guildbankmoney" then
        DropCursorMoney()
        ClearCursor()
    elseif mouse == "RightButton" then
        AutoStoreGuildBankItem(slot.tab, slot.slot)
    else
        PickupGuildBankItem(slot.tab, slot.slot)
    end
end

local function GuildPickup(self)
    if self.slot and not self.slot.copy and PickupGuildBankItem then PickupGuildBankItem(self.slot.tab, self.slot.slot) end
end

local function GuildButton(slot)
    local button = CopyButton(slot)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnClick", GuildClick)
    button:SetScript("OnDragStart", GuildPickup)
    button:SetScript("OnReceiveDrag", GuildPickup)
    button.SplitStack = function(self, split)
        if self.slot and SplitGuildBankItem then SplitGuildBankItem(self.slot.tab, self.slot.slot, split) end
    end
    return button
end

-- (Keepbag's bank in place of the game's only: otherwise the game's own click reaches its bank)
BankRightClick = function(self, mouse)
    if mouse == "RightButton" and MoveAllClick() then
        -- (the game's own click with Alt held does nothing: no stack goes twice)
        local holder = self:GetParent()
        if holder and holder.GetID and not InCombatLockdown() then Bags.MoveAll(holder:GetID(), self:GetID()) end
        return
    end
    if mouse ~= "RightButton" or not Bags.AtBank() or InCombatLockdown() then return end
    if not (ns.settings and ns.settings.bankTakeOver) then return end
    if IsModifiedClick and (IsModifiedClick("SPLITSTACK") or IsModifiedClick("CHATLINK") or IsModifiedClick("DRESSUP")) then
        return
    end
    -- (where the game's own click already names a bank, it moves the item itself: never twice)
    if BankFrame and BankFrame.GetActiveBankType then
        local ok, bankType = pcall(BankFrame.GetActiveBankType, BankFrame)
        if ok and bankType ~= nil then return end
    end
    local holder = self:GetParent()
    if holder and holder.GetID then Bags.UseAtBank(holder:GetID(), self:GetID()) end
end

local function Button(slot)
    local button = buttons[slot.key]
    if button then return button end
    if slot.copy or slot.guild then
        button = slot.copy and CopyButton(slot) or GuildButton(slot)
        buttons[slot.key] = button
        covers[slot.key] = Cover(slot.key)
        return button
    end
    if InCombatLockdown() then return nil end -- made after combat
    -- The game's bag item button, for the bank's tabs too (they are containers like the bags)
    local template = "ContainerFrameItemButtonTemplate"
    local ok, made = pcall(CreateFrame, "ItemButton", nil, Holder(slot.bag), template)
    if not ok or not made then
        made = CreateFrame("Button", nil, Holder(slot.bag), template)
    end
    button = made
    -- Right-click at the bank: into the bank or back into the bags (Bags.UseAtBank, Bagnon's way)
    button:HookScript("PreClick", BankRightClick)
    if Bags.OLD_BANK and slot.bag == Bags.BANK then
        -- The Classic clients' item button asks the tooltip for a bag's slot, which their bank's
        -- own slots are not: after it, the tooltip is filled the way their bank frame does it
        button:HookScript("OnEnter", function(self)
            if not (BankButtonIDToInvSlotID and GameTooltip.SetInventoryItem) then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(self:GetID()))
            GameTooltip:Show()
        end)
    end
    button:SetID(slot.slot)
    button:SetSize(BASE, BASE)
    -- Above the cell's background, under Keepbag's cover with the marks
    button:SetFrameLevel(grid:GetFrameLevel() + 5)
    -- The game's slot frame is not drawn: the cell behind is Keepbag's
    local normal = button.GetNormalTexture and button:GetNormalTexture()
    if normal then normal:SetAlpha(0) end
    buttons[slot.key] = button
    covers[slot.key] = Cover(slot.key)
    return button
end

local function Back(cell)
    local back = backs[cell]
    if not back then
        back = CreateFrame("Frame", nil, grid, "BackdropTemplate")
        back:SetSize(BASE, BASE)
        -- An item slot, as Keepnet skins its item slots: each look draws it its own way
        W.Skin(back, W.COLORS.button, nil, "slot")
        back:SetFrameLevel(grid:GetFrameLevel() + 1)
        backs[cell] = back
    end
    return back
end

local function GhostID(itemKey)
    return tonumber(tostring(itemKey):match("^(%d+)"))
end

local function Ghost(cell)
    local ghost = ghosts[cell]
    if not ghost then
        ghost = CreateFrame("Button", nil, grid)
        ghost:SetSize(BASE, BASE)
        ghost:SetFrameLevel(grid:GetFrameLevel() + 2)
        ghost.icon = ghost:CreateTexture(nil, "ARTWORK")
        ghost.icon:SetPoint("TOPLEFT", 2, -2)
        ghost.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        ghost.icon:SetDesaturated(true)
        ghost.icon:SetAlpha(0.35)
        ghost.pin = ghost:CreateTexture(nil, "OVERLAY")
        DressMark(ghost.pin, "pinned")
        ghost:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        ghost:SetScript("OnClick", function(self, mouse) Window.ClickCell(self.cell, nil, mouse) end)
        ghost:SetScript("OnEnter", function(self)
            if not self.itemKey then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            local id = GhostID(self.itemKey)
            if id and GameTooltip.SetItemByID then GameTooltip:SetItemByID(id) end
            local accent = W.COLORS.accent
            GameTooltip:AddLine("Keepbag: this cell is kept for it. Right-click to unpin.", accent[1], accent[2], accent[3], true)
            GameTooltip:Show()
        end)
        ghost:SetScript("OnLeave", function() GameTooltip:Hide() end)
        ghosts[cell] = ghost
    end
    return ghost
end

-- The cover over a slot's button: the marks, the stronger borders, and the clicks while a mode
-- is on
function Cover(slotKey)
    local cover = CreateFrame("Button", nil, grid)
    cover.slotKey = slotKey
    cover:SetSize(BASE, BASE)
    cover:SetFrameLevel(grid:GetFrameLevel() + 10)
    cover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    cover:EnableMouse(false)

    -- The stronger border: four strips inside the cell's edge, under the marks
    cover.edges = {}
    for i = 1, 4 do
        cover.edges[i] = cover:CreateTexture(nil, "ARTWORK")
    end
    -- The glow round it, reaching out of the cell
    cover.glow = cover:CreateTexture(nil, "BACKGROUND")
    cover.glow:SetTexture(MEDIA .. "Glow")
    cover.glow:SetBlendMode("ADD")
    cover.glow:SetPoint("TOPLEFT", -GLOW, GLOW)
    cover.glow:SetPoint("BOTTOMRIGHT", GLOW, -GLOW)
    cover.glow:Hide()

    cover.junk = cover:CreateTexture(nil, "OVERLAY")
    DressMark(cover.junk, "junk")
    cover.protected = cover:CreateTexture(nil, "OVERLAY")
    DressMark(cover.protected, "protected")
    cover.pin = cover:CreateTexture(nil, "OVERLAY")
    DressMark(cover.pin, "pinned")
    -- The edge of the item picked to be pinned
    cover.edge = CreateFrame("Frame", nil, cover, "BackdropTemplate")
    cover.edge:SetAllPoints()
    cover.edge:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
    -- (in the accent colour: painted again with the marks when the look's colours change)
    cover.edge:SetBackdropBorderColor(W.COLORS.accent[1], W.COLORS.accent[2], W.COLORS.accent[3], 1)
    cover.edge:Hide()
    -- The outline of a special bag's slot (reagent bag, quiver, ...) in its kind's colour
    -- (W.KINDS, as on the bag bar). It lies just outside the cell, in the gap between cells, so
    -- it shows round full slots too and never meets the quality border inside the cell's edge.
    cover.kindEdge = CreateFrame("Frame", nil, cover, "BackdropTemplate")
    cover.kindEdge:SetPoint("TOPLEFT", -KIND_EDGE, KIND_EDGE)
    cover.kindEdge:SetPoint("BOTTOMRIGHT", KIND_EDGE, -KIND_EDGE)
    cover.kindEdge:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = KIND_EDGE })
    cover.kindEdge:Hide()

    cover:SetScript("OnClick", function(self, mouse) Window.ClickCell(placed[self.slotKey], self.slotKey, mouse) end)
    cover:SetScript("OnEnter", function(self)
        local slot = self.slot
        if not slot then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        Window.ItemTooltip(slot)
        GameTooltip:Show()
    end)
    cover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return cover
end

-- An item's tooltip: the bags' as the game's bags show it, the bank's own slots as the game's
-- bank does (by the inventory slot), the copy by the item's link
function Window.ItemTooltip(slot)
    local item = slot and slot.item
    if not item then return end
    if slot.copy then
        if item.link and GameTooltip.SetHyperlink then GameTooltip:SetHyperlink(item.link) end
    elseif slot.guild then
        if GameTooltip.SetGuildBankItem then GameTooltip:SetGuildBankItem(slot.tab, slot.slot) end
    elseif Bags.OLD_BANK and slot.bag == Bags.BANK and BankButtonIDToInvSlotID and GameTooltip.SetInventoryItem then
        -- (the Classic clients' bank: its own slots are read as the game's bank reads them)
        GameTooltip:SetInventoryItem("player", BankButtonIDToInvSlotID(slot.slot))
    elseif GameTooltip.SetBagItem then
        GameTooltip:SetBagItem(slot.bag, slot.slot)
    end
end

-- ---------------------------------------------------------------------------------------------
-- Drawing
-- ---------------------------------------------------------------------------------------------
-- Calls one of the button's own methods, when this client's button has it
local function Call(button, method, ...)
    local fn = button[method]
    if type(fn) == "function" then pcall(fn, button, ...) end
end

-- Draws a slot's item on its button. The same steps, in the same order, as the game's own bags
-- (ContainerFrameMixin:UpdateItems in the client's ContainerFrame.lua), less the game's junk
-- coin and search dimming: Keepbag draws its own marks and dims its own way.
-- An item's cooldown, on the Classic clients, whose item button has no method for it. (Their
-- ContainerFrame_UpdateCooldown finds the cooldown by the button's name, and Keepbag's buttons
-- have none: so it is found among the button's children once, and set the same way.)
local function OldCooldown(button, slot)
    if button.UpdateCooldown or not slot then return end
    if not (C_Container and C_Container.GetContainerItemCooldown and CooldownFrame_Set) then return end
    if button.keepbagCooldown == nil then
        button.keepbagCooldown = false
        for _, child in ipairs({ button:GetChildren() }) do
            if child.GetObjectType and child:GetObjectType() == "Cooldown" then
                button.keepbagCooldown = child
                break
            end
        end
    end
    local cooldown = button.keepbagCooldown
    if not cooldown then return end
    local ok, start, duration, enable = pcall(C_Container.GetContainerItemCooldown, slot.bag, slot.slot)
    if ok then pcall(CooldownFrame_Set, cooldown, start or 0, duration or 0, enable) end
end

local function ShowCopy(button, slot)
    button.slot = slot
    local item = slot.item
    button.icon:SetTexture(item and item.icon or nil)
    button.icon:SetShown(item ~= nil)
    button.count:SetText(item and item.count and item.count > 1 and tostring(item.count) or "")
    -- (an item being moved, as the game's: greyed)
    button.icon:SetDesaturated(item and item.locked and true or false)
end

local function ShowItem(button, slot)
    if button.plain then return ShowCopy(button, slot) end
    local item = slot.item
    local texture = item and item.icon or nil
    if ClearItemButtonOverlay then pcall(ClearItemButtonOverlay, button) end
    Call(button, "SetHasItem", texture)
    if button.SetItemButtonTexture then
        Call(button, "SetItemButtonTexture", texture)
    elseif SetItemButtonTexture then
        SetItemButtonTexture(button, texture)
    end
    Call(button, "SyncAppearanceWithHasItem")
    if SetItemButtonQuality then
        pcall(SetItemButtonQuality, button, item and item.quality or nil, item and item.link or nil, false,
            item and item.bound or nil)
    end
    if SetItemButtonCount then SetItemButtonCount(button, item and item.count or 0) end
    if SetItemButtonDesaturated then SetItemButtonDesaturated(button, item and item.locked or false) end
    local quest = item and C_Container.GetContainerItemQuestInfo and C_Container.GetContainerItemQuestInfo(slot.bag, slot.slot)
    Call(button, "UpdateQuestItem", quest and quest.isQuestItem, quest and quest.questID, quest and quest.isActive)
    Call(button, "UpdateNewItem", item and item.quality or nil)
    if type(button.JunkIcon) == "table" then button.JunkIcon:Hide() end
    -- The game's shade over an item the open bank or guild bank won't take (0.10.7). The button
    -- keeps the answer of its last check, and checks by itself only when it is shown or a bank
    -- opens or closes: without this step, as in the game's own UpdateItems, the shade stayed on
    -- a slot whose item had left it and was missing on the slot the item went to.
    Call(button, "UpdateItemContextMatching")
    Call(button, "UpdateCooldown", texture)
    OldCooldown(button, slot)
    Call(button, "SetReadable", item and item.readable or nil)
    Call(button, "CheckUpdateTooltip", GameTooltip.GetOwner and GameTooltip:GetOwner())
    Call(button, "SetMatchesSearch", true)
end

-- The colour of an item's border: quest items in the quest colour, then uncommon (green) and
-- up in the game's colour of their quality; nil for common and poor items
function Window.BorderColor(item)
    if not item then return nil end
    if item.quest then return QUEST_COLOR end
    local quality = item.quality
    if not quality or quality < 2 then return nil end
    if C_Item and C_Item.GetItemQualityColor then
        local r, g, b = C_Item.GetItemQualityColor(quality)
        if r then return { r, g, b } end
    end
    local color = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color and color.r then return { color.r, color.g, color.b } end
end

-- The stronger border of a cover (Options: Item borders). (The setting is "itemBorders":
-- "borders" is the look's, the thin borders round the frames.)
local function ShowBorder(cover, item)
    local style = ns.settings.itemBorders
    local color = style ~= "game" and Window.BorderColor(item) or nil
    local edges = cover.edges
    if not color then
        for _, edge in ipairs(edges) do edge:Hide() end
        cover.glow:Hide()
        return
    end
    local size = math.max(1, math.min(4, math.floor(tonumber(ns.settings.borderSize) or 2)))
    local top, bottom, left, right = edges[1], edges[2], edges[3], edges[4]
    for _, edge in ipairs(edges) do
        edge:ClearAllPoints()
        edge:SetColorTexture(color[1], color[2], color[3], 1)
        edge:Show()
    end
    top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT"); top:SetHeight(size)
    bottom:SetPoint("BOTTOMLEFT"); bottom:SetPoint("BOTTOMRIGHT"); bottom:SetHeight(size)
    left:SetPoint("TOPLEFT", 0, -size); left:SetPoint("BOTTOMLEFT", 0, size); left:SetWidth(size)
    right:SetPoint("TOPRIGHT", 0, -size); right:SetPoint("BOTTOMRIGHT", 0, size); right:SetWidth(size)
    if style == "glow" then
        cover.glow:SetVertexColor(color[1], color[2], color[3], 0.9)
        cover.glow:Show()
    else
        cover.glow:Hide()
    end
end

-- Whether an item's name holds what is typed in the search box (any part of the name, from the
-- first letter typed)
function Window.Matches(item)
    if searchText == "" then return true end
    local name = item and item.name
    if type(name) ~= "string" then return false end
    return name:lower():find(searchText, 1, true) ~= nil
end

-- The cover's marks, and whether it takes the clicks
local function ShowCover(cover, slot)
    cover.slot = slot
    local item = slot.item
    cover.junk:SetShown(item and item.junk or false)
    cover.protected:SetShown(item and item.protected or false)
    local pins = Data.Pins(PinScope())
    local pinned = item and pins[item.key] ~= nil and placed[slot.key] == pins[item.key]
    cover.pin:SetShown(pinned and true or false)
    cover.edge:SetShown(mode == "pin" and picked ~= nil and item ~= nil and item.key == picked)
    ShowBorder(cover, item)
    local tint = W.KINDS[slot.kind or "normal"]
    if tint then cover.kindEdge:SetBackdropBorderColor(tint[1], tint[2], tint[3], 1) end
    cover.kindEdge:SetShown(tint ~= nil)
    -- The marks of Keepbag's extra parts (Plugins.lua, 0.11.0): each is asked for this slot,
    -- and its picture is made the first time it has one to show
    for _, mark in ipairs(ns.Plugins.marks) do
        local texture = cover.extra and cover.extra[mark.key]
        local ok, picture, r, g, b = false, nil, nil, nil, nil
        if item then ok, picture, r, g, b = ns.Plugins.Call(mark.test, slot, spec.where) end
        if ok and type(picture) == "string" then
            if not texture then
                cover.extra = cover.extra or {}
                texture = cover:CreateTexture(nil, "OVERLAY")
                cover.extra[mark.key] = texture
            end
            if W.CORNERS[picture] then
                -- (one of Keepbag's corner marks, by name: "quest", "check")
                W.DressCorner(texture, picture)
            else
                local size = tonumber(mark.size) or 14
                texture:ClearAllPoints()
                texture:SetSize(size, size)
                texture:SetPoint(mark.point or "TOP", mark.x or 0, mark.y or 0)
                texture:SetTexCoord(0, 1, 0, 1)
                texture:SetTexture(picture)
                texture:SetVertexColor(r or 1, g or 1, b or 1)
            end
            texture:Show()
        elseif texture then
            texture:Hide()
        end
    end
    -- Clicks: every click while a mode is on; at a vendor, the clicks on a protected item
    local guard = ns.atMerchant and item and item.protected
    cover:EnableMouse((mode ~= nil or guard) and true or false)
    -- A left click still reaches the button under a vendor guard (pick it up, move it); only
    -- selling is stopped. The game allows SetPassThroughButtons out of combat only (in combat
    -- it reports ADDON_ACTION_BLOCKED even inside pcall), so it is only called when the choice
    -- changes, and never in combat: there the guard takes left clicks too until combat ends.
    local through = (guard and not mode) and "LeftButton" or ""
    if cover.SetPassThroughButtons and (cover.passThrough or "") ~= through and not InCombatLockdown() then
        local ok
        if through == "" then
            ok = pcall(cover.SetPassThroughButtons, cover)
        else
            ok = pcall(cover.SetPassThroughButtons, cover, through)
        end
        if ok then cover.passThrough = through end
    end
end

-- Dims what doesn't match the search; everything shows fully when the box is empty
local function Dim()
    for _, slot in ipairs(slots) do
        local button = buttons[slot.key]
        if button then
            local alpha = (Window.Matches(slot.item) and (focusBag == nil or focusBag == slot.bag)) and 1 or DIM
            button:SetAlpha(alpha)
            covers[slot.key]:SetAlpha(alpha)
        end
    end
    for _, ghost in pairs(ghosts) do
        local id = ghost.itemKey and GhostID(ghost.itemKey)
        local name = id and C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(id)
        ghost:SetAlpha((Window.Matches({ name = name }) and focusBag == nil) and 1 or DIM)
    end
end

-- The scroll bar on the right: only when the grid is taller than what is shown. It scrolls a
-- row at a time (a row with a heading shows its heading); the last step stops at the bottom.
local function ShowScroll(needed, gridHeight, viewHeight)
    local deepest = math.max(0, gridHeight - viewHeight)
    local function Offset(row) return RowY(row) - (heads[row] and HEAD or 0) end
    local most = 0
    while most < needed - 1 and Offset(most) < deepest do most = most + 1 end
    firstRow = math.max(0, math.min(most, firstRow))
    view:SetVerticalScroll(math.min(Offset(firstRow), deepest))
    if deepest <= 0 then
        track:Hide()
        return
    end
    track:Show()
    local part = math.max(16, viewHeight * viewHeight / gridHeight)
    thumb:SetHeight(part)
    thumb:ClearAllPoints()
    thumb:SetPoint("TOP", track, "TOP", 0, -(viewHeight - part) * firstRow / math.max(1, most))
end

local function Size()
    CellMetrics()
    local columns = Columns()
    local needed = math.max(1, math.ceil(total / columns))
    local width = columns * SIZE + (columns - 1) * GAP
    local gridHeight = RowY(needed) - GAP
    local viewHeight = math.min(RowsShown() * STEP - GAP, gridHeight)
    grid:SetSize(width, gridHeight)
    view:SetSize(width, viewHeight)
    -- (the bag bar, and a look's own title bar, push everything else down)
    local bar = (ns.settings[spec.bar] and BAR or 0) + W.ChromeTop(frame)
    if fold then
        if ns.settings[spec.bar] then
            fold.icon:SetTexCoord(0, 1, 0, 1)
            fold.tooltip = "Fold the bag bar away"
        else
            fold.icon:SetTexCoord(0, 1, 1, 0) -- upside down: pointing up
            fold.tooltip = "Show the bag bar"
        end
    end
    header:ClearAllPoints()
    header:SetPoint("TOPLEFT", 0, -bar)
    header:SetPoint("TOPRIGHT", 0, -bar)
    frame:SetSize(math.max(MIN_WIDTH, width + 2 * PAD), viewHeight + TOP + BOTTOM + bar + W.ChromeBottom(frame))
    titleRule:SetWidth(math.floor(frame:GetWidth() * 0.75 + 0.5))
    titleRule:SetShown(not frame.nativeFrame and not W.retro)
    ShowScroll(needed, gridHeight, viewHeight)
end

local BagIcon -- (below, with the bag bar)

-- A cell's background. A slot of a special bag (reagent bag, quiver, ammo pouch, soul bag,
-- profession bag, keyring) shows that bag's own icon, grey and faded, as the game's combined
-- bag does for its empty slots (ContainerFrameItemButtonMixin:SetAppearanceToEmptyBagSlot,
-- Forever's Camelot code); an item in the slot covers it. Normal bags' slots stay plain.
local FADED = 0.4
-- (The cell itself is painted by the look: W.Skin, and again by W.ApplyTheme on a change of
-- colours.)
local function PaintBack(back, slot)
    if not back.bagIcon then
        back.bagIcon = back:CreateTexture(nil, "ARTWORK")
        back.bagIcon:SetPoint("TOPLEFT", 2, -2)
        back.bagIcon:SetPoint("BOTTOMRIGHT", -2, 2)
        back.bagIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    local special = slot and slot.kind and slot.kind ~= "normal"
    if special then
        back.bagIcon:SetTexture(BagIcon(slot.bag))
        back.bagIcon:SetDesaturated(true)
        back.bagIcon:SetVertexColor(0.8, 0.8, 0.8, FADED)
        back.bagIcon.bag = slot.bag
    else
        back.bagIcon.bag = nil
    end
    back.bagIcon:SetShown(special and true or false)
end

-- Puts every button, cover, background and ghost in its cell (out of combat only)
local function Place()
    Size()
    for _, back in pairs(backs) do back:Hide() end
    for _, ghost in pairs(ghosts) do
        ghost:Hide()
        ghost.itemKey = nil
    end
    placed = {}
    for cell = 1, total do
        local x, y = CellPoint(cell)
        x, y = x / CELL_SCALE, y / CELL_SCALE -- (offsets of a scaled frame are in its own units)
        local entry = cells[cell]
        local back = Back(cell)
        back:ClearAllPoints()
        back:SetScale(CELL_SCALE)
        back:SetPoint("TOPLEFT", grid, "TOPLEFT", x, y)
        back:SetShown(entry ~= false)
        PaintBack(back, entry and entry.slot)
        if entry and entry.slot then
            local button = Button(entry.slot)
            if button then
                button:ClearAllPoints()
                button:SetScale(CELL_SCALE)
                button:SetPoint("TOPLEFT", grid, "TOPLEFT", x, y)
                button:Show()
                local cover = covers[entry.slot.key]
                cover:ClearAllPoints()
                cover:SetScale(CELL_SCALE)
                cover:SetPoint("TOPLEFT", grid, "TOPLEFT", x, y)
                cover:Show()
                placed[entry.slot.key] = cell
            end
        elseif entry and entry.ghost then
            local ghost = Ghost(cell)
            ghost.cell, ghost.itemKey = cell, entry.ghost
            local id = GhostID(entry.ghost)
            local icon = id and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
            ghost.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            ghost:ClearAllPoints()
            ghost:SetScale(CELL_SCALE)
            ghost:SetPoint("TOPLEFT", grid, "TOPLEFT", x, y)
            ghost:Show()
        end
    end
    PlaceHeads()
    -- Buttons of slots that are gone (a bag taken off)
    for key, button in pairs(buttons) do
        if not placed[key] then
            button:Hide()
            covers[key]:Hide()
        end
    end
end

-- The character's money, "12 [g] 3 [s] 74 [c]" with the game's coin pictures. Keepbag builds
-- it itself: on this client the window showed nothing there (0.4.2), the game's own
-- GetCoinTextureString most likely being missing (the line was skipped without it).
local COINS = {
    { 10000, "Interface\\MoneyFrame\\UI-GoldIcon" },
    { 100, "Interface\\MoneyFrame\\UI-SilverIcon" },
    { 1, "Interface\\MoneyFrame\\UI-CopperIcon" },
}
function Window.MoneyText(copper)
    copper = math.max(0, math.floor(tonumber(copper) or 0))
    local parts = {}
    for _, coin in ipairs(COINS) do
        local count = math.floor(copper / coin[1])
        copper = copper - count * coin[1]
        -- ("%.0f", not "%d": the game's "%d" stops with an error past 2^31, and "no limit" comes
        -- from the game as a number far past that; seen in the game's error log, 0.10.0)
        if count > 0 then parts[#parts + 1] = ("%.0f|T%s:0:0:2:0|t"):format(count, coin[2]) end
    end
    if #parts == 0 then parts[1] = ("0|T%s:0:0:2:0|t"):format(COINS[3][2]) end
    return table.concat(parts, " ")
end

-- How much this character may still take from the guild bank today, " (12g left today)", or ""
-- when the game doesn't say. Never more than the bank holds, as the game's own guild bank shows
-- it (Blizzard_GuildBankUI, UpdateWithdrawMoney): a guild leader's "no limit" comes as a number
-- far past any bank (about 2^64), which is not an amount to show.
local NO_LIMIT = 1e15
function Window.WithdrawNote()
    local left = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney()
    if type(left) ~= "number" or left < 0 then return "" end
    local kept = Bags.GuildMoney()
    if type(kept) == "number" then left = math.min(left, kept) end
    if left >= NO_LIMIT then return "" end
    return " (" .. Window.MoneyText(left) .. " left today)"
end

-- Whether this character can take money from the guild bank now; if not, the reason as a
-- second value. As the game's own Withdraw button decides it (Blizzard_GuildBankUI, Update and
-- UpdateWithdrawMoney): the rank must allow it, and what is left today, never more than the
-- bank holds, must not be nothing.
function Window.CanWithdraw()
    if not (CanWithdrawGuildBankMoney and CanWithdrawGuildBankMoney()) then
        return false, "Your guild rank can't take money from the guild bank."
    end
    local kept = Bags.GuildMoney()
    if kept == 0 then return false, "The guild bank holds no money." end
    local left = GetGuildBankWithdrawMoney and GetGuildBankWithdrawMoney()
    if left == 0 then return false, "You have taken all the money you may today." end
    return true
end

-- The game's own question to put money in ("GUILDBANK_DEPOSIT") or take it out
-- ("GUILDBANK_WITHDRAW"), as its two buttons ask it: the other question goes, and a second
-- click takes this one away again. Only at the guild bank.
function Window.AskGuildMoney(which)
    if not Bags.AtGuild() or not StaticPopup_Show then return end
    if which == "GUILDBANK_WITHDRAW" and not Window.CanWithdraw() then return end
    local other = which == "GUILDBANK_WITHDRAW" and "GUILDBANK_DEPOSIT" or "GUILDBANK_WITHDRAW"
    if StaticPopup_Hide then StaticPopup_Hide(other) end
    if StaticPopup_Visible and StaticPopup_Hide and StaticPopup_Visible(which) then
        StaticPopup_Hide(which)
    else
        StaticPopup_Show(which)
    end
end

-- The guild bank window's Deposit and Withdraw buttons: there at the guild bank only (the copy
-- seen elsewhere has nothing to put in or take out), Withdraw dimmed when nothing can be taken,
-- its tooltip saying why under its word. The line in the middle ends where they begin, or at
-- the money when they are away.
function Window.MoneyButtons()
    local deposit, withdraw = Window.depositButton, Window.withdrawButton
    if not deposit then return end
    local at = Bags.AtGuild() and true or false
    deposit:SetShown(at)
    withdraw:SetShown(at)
    if hint then
        hint:ClearAllPoints()
        hint:SetPoint("LEFT", footer, "RIGHT", 12, 0)
        hint:SetPoint("RIGHT", at and deposit or money, "LEFT", -8, 0)
    end
    if not at then return end
    local can, why = Window.CanWithdraw()
    withdraw:SetAlpha(can and 1 or 0.45)
    withdraw.tooltip = can and "Withdraw" or ("Withdraw\n" .. why)
end

-- When the bank's copy was made, "today 14:05" or "3 Dec 14:05"
local function Seen(stamp)
    if not stamp or stamp == 0 or not date then return "never" end
    local day = date("%d %b", stamp)
    if day == date("%d %b") then day = "today" end
    return day .. " " .. date("%H:%M", stamp)
end

-- What the guild bank's footer says: the tab, and whether it is the guild bank itself or as
-- last seen
function Window.GuildStatus()
    if not Bags.GuildKey() then return "Not in a guild" end
    local tab = Bags.GuildTab()
    local info = Bags.GuildTabs()[tab]
    local name = info and info.name and info.name ~= "" and info.name or ("Tab " .. tab)
    if Bags.AtGuild() then
        if not info then return "No tabs bought yet" end
        if not info.viewable then return name .. ": you can't view this tab" end
        return name .. ": at the guild bank"
    end
    local copy = Bags.GuildCopy()
    if not copy then return "Visit your guild bank to see it here" end
    local seen = copy.tabs and copy.tabs[tab]
    if not seen or not seen.items then return name .. ": not seen yet" end
    return name .. ": as last seen " .. Seen(seen.seen)
end

-- The buttons of Keepbag's extra parts (Plugins.lua, 0.11.0), in the bag window's first row
-- after Junk: each is made the first time this runs with the window there, and asked every
-- time whether it shows and whether it has anything to do (dimmed when not).
Window.pluginButtons = {}
function Window.PluginButtons()
    if spec.where ~= "bags" or not frame or not Window.rowEnd then return end
    for _, def in ipairs(ns.Plugins.buttons) do
        local button = Window.pluginButtons[def.key]
        if not button then
            button = W.Button(header, "", 30, 22)
            button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            local function Tip(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                ns.Plugins.Call(def.tooltip, GameTooltip)
                GameTooltip:Show()
            end
            -- (the click itself runs the part's function, at once: what the game allows only
            -- on a click, deleting an item, has to happen inside it)
            button:SetScript("OnClick", function(self, mouse)
                ns.Plugins.Call(def.click, mouse)
                if self.IsMouseOver and self:IsMouseOver() then Tip(self) end
            end)
            button:SetScript("OnEnter", function(self)
                if not W.retro then self:SetBackdropColor(unpack(W.COLORS.buttonHover)) end
                Tip(self)
            end)
            button:SetPoint("LEFT", Window.rowEnd, "RIGHT", 4, 0)
            Window.rowEnd = button
            button.glyph = button:CreateTexture(nil, "OVERLAY")
            button.glyph:SetSize(16, 16)
            button.glyph:SetPoint("CENTER")
            if def.corner then
                button.glyph:ClearAllPoints()
                button.glyph:SetPoint("CENTER", -2, 1)
                button.corner = button:CreateTexture(nil, "OVERLAY", nil, 1)
                button.corner:SetSize(11, 11)
                button.corner:SetPoint("BOTTOMRIGHT", button.glyph, "BOTTOMRIGHT", 4, -3)
                button.corner:SetTexture(def.corner)
            end
            Window.pluginButtons[def.key] = button
        end
        DressPluginGlyph(button.glyph, def)
        local ok, shown, enabled = ns.Plugins.Call(def.state)
        button:SetShown(ok and shown and true or false)
        button:SetAlpha(ok and enabled and 1 or 0.45)
    end
end

local function Footer()
    local free, count = Bags.Space(slots)
    footer.label:SetText(("%d/%d free"):format(free, count))
    footer:SetWidth((footer.label:GetStringWidth() or 60) + 4)
    if spec.money then
        money:SetText(Window.MoneyText(GetMoney and GetMoney() or 0))
        MoneyHoverWidth()
    else
        local kept
        if spec.where == "guild" then kept = Bags.GuildMoney() else kept = Bags.BankMoney() end
        money:SetText(kept and Window.MoneyText(kept) or "")
        if spec.where == "guild" then Window.MoneyButtons() end
    end
    local status = ""
    if spec.where == "guild" then
        status = Window.GuildStatus()
    elseif not spec.money then
        local copy = Bags.BankCopy()
        local other = Bags.Viewing()
        if Bags.BankLive() then
            status = "At the bank"
        elseif other then
            local name = copy and copy.name or other
            status = copy and (name .. "'s bank, as last seen: " .. Seen(copy.seen)) or (name .. "'s bank: not seen yet")
        else
            status = copy and ("As last seen: " .. Seen(copy.seen)) or "Visit a banker to see your bank here"
        end
    end
    hint:SetText(mode and MODE_HINTS[mode] or status)
    for key, button in pairs(modeButtons) do button:SetOn(mode == key) end
    Window.PluginButtons()
end

-- Reads the bags and works out which slot goes in which cell
local function Arrange()
    slots = Bags.Read(spec.where)
    -- What the window shows: the slots of the bags not hidden, and the pins of items that
    -- aren't only in a hidden bag (those would show as kept cells otherwise)
    local visible, inHidden, seen = {}, {}, {}
    for _, slot in ipairs(slots) do
        if Data.BagHidden(slot.bag) then
            if slot.item then inHidden[slot.item.key] = true end
        else
            visible[#visible + 1] = slot
            if slot.item then seen[slot.item.key] = true end
        end
    end
    local pins = {}
    for itemKey, cell in pairs(Data.Pins(PinScope())) do
        if seen[itemKey] or not inHidden[itemKey] then pins[itemKey] = cell end
    end
    cells, total, mainTotal, heads = Layout.Sections(visible, pins, Columns(), ns.settings.sections)
    heads = heads or {}
end

-- Reads the bags and draws everything again
function Window.Refresh()
    if not frame or not frame:IsShown() then return end
    search:SetShown(ns.settings.search and true or false)
    Arrange()
    Window.RefreshBagBar()
    if InCombatLockdown() then
        relayout = true
    else
        relayout = false
        Place()
    end
    for _, slot in ipairs(slots) do
        local button = buttons[slot.key]
        if button then
            ShowItem(button, slot)
            ShowCover(covers[slot.key], slot)
        end
    end
    Dim()
    Footer()
end

-- Puts every slot in its cell while the window is closed (0.6.3). The buttons are only moved
-- out of combat, so a window opened for the first time in combat used to show its frame with
-- no slots until combat ended (the owner: "the outer frame loads but no slots or items").
-- Laid out ahead, at login and after every change out of combat, opening it in combat finds
-- every button already in its cell; only a change to the bags during that combat waits.
function Window.Layout()
    if not frame then return end
    if InCombatLockdown() then
        -- (owed: done when combat ends. Until 0.10.3 a change in combat with the window closed
        -- was forgotten, so pins and sections could stand in old cells at the next opening)
        relayout = true
        return
    end
    if frame:IsShown() then
        Window.Refresh()
        return
    end
    Arrange()
    relayout = false
    Place()
end

-- Many changes come in one go (a loot, the game sending item details): drawn once, next frame.
-- With the window closed only the buttons and the layout are kept up, a moment later (looting
-- with the bags closed stays cheap). This is the only place a change is worked off (0.10.3):
-- until then every bag event also read the bags and laid out all three windows at once, as
-- often as the events came.
local pending, pendingLayout = false, false
function Window.Soon()
    if not frame then return end
    if not frame:IsShown() then
        if pendingLayout then return end
        pendingLayout = true
        C_Timer.After(0.5, function()
            pendingLayout = false
            Window.Prepare()
        end)
        return
    end
    if pending then return end
    pending = true
    C_Timer.After(0, function()
        pending = false
        if InCombatLockdown() then Window.Refresh() else Window.Prepare() end
    end)
end

-- ---------------------------------------------------------------------------------------------
-- What the player does
-- ---------------------------------------------------------------------------------------------
-- The game's own Clean Up Bags (C_Container.SortBags, what the game's bag menu calls): it
-- really moves the items, and the window, in bag order, shows them where they land as the
-- bags change. Pinned items keep their cells.
-- Whether this client has a clean up for this window (the Classic clients have none)
function Window.CanSort()
    if spec.where == "guild" or not C_Container then return false end
    if spec.where == "bank" then return (C_Container.SortBank or C_Container.SortBankBags) ~= nil end
    return C_Container.SortBags ~= nil
end

function Window.Sort()
    if spec.where == "guild" then
        ns.Print("The game has no clean up for the guild bank.")
        return
    end
    if spec.where == "bank" then
        if Bags.Viewing() then
            ns.Print("That is another character's bank as last seen: it can only be sorted by that character, at a banker.")
        elseif not Bags.AtBank() then
            ns.Print("The bank can only be sorted at a banker.")
        elseif C_Container and C_Container.SortBank then
            C_Container.SortBank(Bags.BANK_TYPE)
        elseif C_Container and C_Container.SortBankBags then
            C_Container.SortBankBags()
        else
            ns.Print("This client has no Clean Up Bank.")
        end
        return
    end
    if C_Container and C_Container.SortBags then
        C_Container.SortBags()
    else
        ns.Print("This client has no Clean Up Bags.")
    end
end

function Window.SetMode(new)
    if new == "pin" and mode ~= "pin" and spec.where == "bank" and Bags.Viewing() then
        ns.Print("Pins are each character's own: log in as that character to pin in its bank.")
        return
    end
    if mode == new then new = nil end
    mode, picked = new, nil
    Window.Refresh()
end

function Window.Mode()
    return mode, picked
end

-- What the search box holds; every letter typed or taken away redraws at once
function Window.SetSearch(text)
    searchText = tostring(text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if frame and frame:IsShown() then Dim() end
end

function Window.Search()
    return searchText
end

local function SlotByKey(slotKey)
    for _, slot in ipairs(slots) do
        if slot.key == slotKey then return slot end
    end
end

-- A click on a cell while a mode is on, or on a guarded item at a vendor.
-- cell: the cell clicked; slotKey: the slot shown there (nil for a ghost); mouse: the button
function Window.ClickCell(cell, slotKey, mouse)
    local slot = slotKey and SlotByKey(slotKey)
    local item = slot and slot.item
    if not mode then
        if not slotKey and mouse == "RightButton" then
            -- A kept cell, right-clicked: unpinned
            local pinnedHere = Data.PinAt(cell, PinScope())
            if pinnedHere then Data.Unpin(pinnedHere, PinScope()) end
        elseif item and item.protected then
            -- The guard at a vendor: this item is protected
            ns.Protect.Refuse(item.link)
        end
        return
    end
    if mode == "protect" then
        if item then Data.SetProtected(item.key, not item.protected) end
    elseif mode == "junk" then
        if item and not Data.ToggleJunk(item.key, item.quality, item.noValue, item.autoJunk) then
            ns.Print("That item is protected, so it can't be junk. Take the protection off first.")
        end
    elseif mode == "pin" then
        -- Pins are for the normal bags' part of the window: a pin's cell is one of the main part's.
        -- An item of the normal bags shown in a section of its own type (item sections on) can
        -- still be picked there, to be pinned to a cell of the main part (0.10.3: it was
        -- refused, with the special bags' message).
        local special = slot ~= nil and (slot.kind or "normal") ~= "normal"
        if cell and cell > mainTotal and mouse ~= "RightButton" and (picked or special or not item) then
            if picked then
                ns.Print("Pins go in the main part of the window: the sections under it keep their own rows.")
            elseif special then
                ns.Print("Items in special bags (reagent bag, quiver ...) stay in their own rows and can't be pinned.")
            end
            picked = nil
            Window.Refresh()
            return
        end
        local pinnedHere = Data.PinAt(cell, PinScope())
        if mouse == "RightButton" then
            if pinnedHere then Data.Unpin(pinnedHere, PinScope()) end
            picked = nil
        elseif picked then
            if item and item.key == picked and pinnedHere == picked then
                Data.Unpin(picked, PinScope())
            else
                Data.Pin(picked, cell, PinScope())
            end
            picked = nil
        elseif item then
            picked = item.key
        end
    end
    Window.Refresh()
end

function Window.SetColumns(columns)
    columns = math.floor(tonumber(columns) or 10)
    ns.settings[spec.columns] = math.max(COLUMNS_MIN, math.min(COLUMNS_MAX, columns))
    Window.Refresh()
end

function Window.SetRows(rows)
    rows = math.floor(tonumber(rows) or 12)
    ns.settings[spec.rows] = math.max(ROWS_MIN, math.min(ROWS_MAX, rows))
    Window.Refresh()
end

-- One row up (delta 1) or down (-1)
function Window.Scroll(delta)
    firstRow = firstRow - delta
    if frame and frame:IsShown() then Size() end
end

-- ---------------------------------------------------------------------------------------------
-- Where the window is, and sizing it by its corner
-- ---------------------------------------------------------------------------------------------
-- The window is held by its top left corner, so that sizing it by the bottom right one leaves
-- that corner where it is, and a window that gets more rows grows downwards
local function HoldTopLeft()
    local left, top = frame:GetLeft(), frame:GetTop()
    if not (left and top) then return end
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
    ns.char[spec.position] = { "TOPLEFT", "BOTTOMLEFT", left, top }
end

local sizing -- while the corner is dragged: where it started

local function Cursor()
    local x, y = GetCursorPosition()
    local scale = frame:GetEffectiveScale() or 1
    return x / scale, y / scale
end

local function FollowCorner()
    if not sizing then return end
    if InCombatLockdown() then
        sizing = nil
        return
    end
    CellMetrics()
    local x, y = Cursor()
    local width = sizing.width + (x - sizing.x)
    local height = sizing.height + (sizing.y - y)
    local bar = (ns.settings[spec.bar] and BAR or 0) + W.ChromeTop(frame)
    local columns = math.floor((width - 2 * PAD + GAP) / STEP + 0.5)
    local rows = math.floor((height - TOP - BOTTOM - bar - W.ChromeBottom(frame) + GAP) / STEP + 0.5)
    columns = math.max(COLUMNS_MIN, math.min(COLUMNS_MAX, columns))
    rows = math.max(ROWS_MIN, math.min(ROWS_MAX, rows))
    if columns ~= ns.settings[spec.columns] or rows ~= ns.settings[spec.rows] then
        ns.settings[spec.columns], ns.settings[spec.rows] = columns, rows
        Window.Refresh()
        ns.Fire("SETTINGS")
    end
end

function Window.StartSizing()
    if InCombatLockdown() then
        ns.Print("The window can't be sized in combat.")
        return
    end
    HoldTopLeft()
    local x, y = Cursor()
    sizing = { x = x, y = y, width = frame:GetWidth(), height = frame:GetHeight() }
end

function Window.StopSizing()
    sizing = nil
end

-- (for the tests) one step of the drag, as if the mouse had moved there
Window.FollowCorner = FollowCorner

-- ---------------------------------------------------------------------------------------------
-- The bag bar: one button per bag, in Keepbag's colours. A click hides that bag's slots from
-- the window or shows them again; with the mouse on one, every other bag's slots dim.
-- ---------------------------------------------------------------------------------------------
local BAG_SIZE = 24
local BACKPACK_ICON = "Interface\\Buttons\\Button-Backpack-Up"
local EMPTY_BAG_ICON = "Interface\\PaperDoll\\UI-PaperDoll-Slot-Bag"
local KEYRING_ICON = "Interface\\Icons\\INV_Misc_Key_03"

BagIcon = function(bag)
    if bag == 0 then return BACKPACK_ICON end
    if bag == Bags.KEYRING then return KEYRING_ICON end
    if bag == Bags.BANK then return BANK_ICON end
    if Bags.IsBank(bag) then
        if Bags.BankLive() then return Bags.BankBagItem(bag) or EMPTY_BAG_ICON end
        local copy = Bags.BankCopy()
        local seen = copy and copy.bags and copy.bags[bag]
        return seen and seen.icon or EMPTY_BAG_ICON
    end
    local slot = C_Container.ContainerIDToInventoryID and C_Container.ContainerIDToInventoryID(bag)
    local icon = slot and GetInventoryItemTexture and GetInventoryItemTexture("player", slot)
    return icon or EMPTY_BAG_ICON
end

local function BagName(bag)
    if bag == 0 then return "Backpack" end
    if bag == Bags.KEYRING then return "Keyring" end
    if bag == Bags.BANK then return "Bank" end
    if Bags.IsBank(bag) then
        if Bags.BankLive() then
            local _, link = Bags.BankBagItem(bag)
            return link and link:match("%[(.-)%]") or nil
        end
        local copy = Bags.BankCopy()
        local seen = copy and copy.bags and copy.bags[bag]
        return seen and seen.name
    end
    local name = C_Container.GetBagName and C_Container.GetBagName(bag)
    return name
end

local GuildTabClick, GuildTabTooltip -- (the guild bank's tabs: further down)

-- Buying a bank bag slot (0.12.2). C_Bank.PurchaseBankTab is a protected function: the game
-- refuses it ("AddOn 'Keepbag' tried to call the protected function 'PurchaseBankTab()'") when
-- the question CONFIRM_BUY_BANK_TAB was put by addon code, as Keepbag's own click did until
-- 0.12.1. The game has a button for addons for just this (BankFrameTemplates.xml, "Script-only
-- template for use by addons to create buttons that open the bank tab purchase dialog"): its
-- click is the game's own code, which reads the bank from the attribute and puts the question
-- itself. One lies unseen over each slot for sale while the bank is open, and takes the click.
-- Nothing may be written to its OnClick, and nothing of Keepbag's kept on it.
--
-- The Classic clients (0.13.0) have no such template, but their bank frame's own Purchase
-- button is written as one (BankFrame.xml: BankFramePurchaseButton, virtual), and its click is
-- the game's code too (it puts CONFIRM_BUY_BANK_SLOT). A button made from it is used the same
-- way. Where neither can be made, the click falls to Keepbag's own (BagButton's OnClick).
local BUY_TEMPLATE = Bags.OLD_BANK and "BankFramePurchaseButton" or "BankPanelPurchaseButtonScriptTemplate"
local function BuyButton(button)
    if button.buy ~= nil then return button.buy end
    button.buy = false
    if DoesTemplateExist and not DoesTemplateExist(BUY_TEMPLATE) then return false end
    local ok, buy = pcall(CreateFrame, "Button", nil, button, BUY_TEMPLATE)
    if not ok or not buy then return false end
    buy:ClearAllPoints()
    buy:SetAllPoints(button)
    if Bags.OLD_BANK then
        -- (a panel button with words on it: unseen, the slot under it is what shows)
        buy:SetAlpha(0)
    else
        buy:SetAttribute("overrideBankType", Bags.BANK_TYPE)
    end
    -- (the slot's own tooltip, and its light)
    buy:SetScript("OnEnter", function()
        local enter = button:GetScript("OnEnter")
        if enter then enter(button) end
    end)
    buy:SetScript("OnLeave", function()
        local leave = button:GetScript("OnLeave")
        if leave then leave(button) end
    end)
    buy:Hide()
    button.buy = buy
    return buy
end

-- Buying a guild bank tab (0.12.3), with the same care, on the owner's word ("do the same fix
-- for guild bank"): whether BuyGuildBankTab is protected on Forever could not be seen without
-- buying a tab. The game has no button for addons here, so its own is borrowed: the Purchase
-- button of its guild bank frame (Blizzard_GuildBankUI.xml, BuyInfo.PurchaseButton), whose click
-- is the game's code and puts the question CONFIRM_BUY_GUILDBANK_TAB itself. While Keepbag's
-- guild window shows a tab for sale it lies unseen over that slot and takes the click; it goes
-- back to its own frame, as it was, when the slot goes or the window closes. Its OnClick is
-- never written to. (The game greys it when the guild's money is short, but only while its own
-- buying page shows: here it is kept enabled, and the game says so itself after the Yes.)
local lent            -- the borrowed button, and how to put it back
local lentHooked = {}
local function ReturnGuildBuy()
    if not lent then return end
    local buy, was = lent.button, lent
    lent = nil
    buy:SetParent(was.parent)
    buy:ClearAllPoints()
    for _, point in ipairs(was.points) do buy:SetPoint(unpack(point, 1, 5)) end
    if was.width and was.height then buy:SetSize(was.width, was.height) end
    buy:SetAlpha(was.alpha or 1)
end

local function LendGuildBuy(slot)
    local frame = GuildBankFrame
    local info = type(frame) == "table" and frame.BuyInfo
    local buy = type(info) == "table" and info.PurchaseButton
    if type(buy) ~= "table" or not buy.SetParent or not buy.GetPoint then return false end
    if lent and lent.button ~= buy then ReturnGuildBuy() end
    if not lent then
        lent = { button = buy, parent = buy:GetParent(), points = {}, alpha = buy:GetAlpha() }
        lent.width, lent.height = buy:GetSize()
        for index = 1, buy:GetNumPoints() or 0 do lent.points[index] = { buy:GetPoint(index) } end
    end
    lent.slot = slot
    if not lentHooked[buy] then
        lentHooked[buy] = true
        -- (the slot's own tooltip while it lies there; nothing otherwise)
        buy:HookScript("OnEnter", function()
            local enter = lent and lent.button == buy and lent.slot:GetScript("OnEnter")
            if enter then enter(lent.slot) end
        end)
        buy:HookScript("OnLeave", function()
            local leave = lent and lent.button == buy and lent.slot:GetScript("OnLeave")
            if leave then leave(lent.slot) end
        end)
    end
    buy:SetParent(slot)
    buy:ClearAllPoints()
    buy:SetAllPoints(slot)
    buy:SetAlpha(0)
    buy:Enable()
    buy:Show()
    return true
end

-- A guild bank tab's name and icon (0.14.0; the owner: "add guild bank tab customization"). The
-- game's own picker is borrowed (Blizzard_GuildBankUI, GuildBankPopupFrame: every icon, its
-- filter, the name), which a right click on a tab opens in the game's frame too
-- (GuildBankTabMixin:OnClick). It is a child of that frame, out of sight under Keepbag, so while
-- it is open it hangs beside this window; it goes back when it closes. Its Okay is the game's
-- code and writes to the tab the game shows then (GetCurrentGuildBankTab), so the picker closes
-- when another tab is shown: a name meant for one tab must not land on another.
local tabEditor          -- { popup, tab, parent, strata, level, clamped }: while it is borrowed
local tabEditorHooked = {}

local function CanEditTab(tab)
    if not Bags.AtGuild() or type(GuildBankPopupFrame) ~= "table" then return false end
    -- (the Classic clients ask by tab, Forever for all of them)
    return CanEditGuildBankTabInfo ~= nil and CanEditGuildBankTabInfo(tab) and true or false
end

local function CloseTabEditor()
    if not tabEditor then return end
    local was, popup = tabEditor, tabEditor.popup
    tabEditor = nil
    popup:Hide()
    popup:SetParent(was.parent)
    popup:SetFrameStrata(was.strata)
    popup:SetFrameLevel(was.level)
    popup:SetClampedToScreen(was.clamped)
    popup:ClearAllPoints()
    popup:SetPoint("TOPLEFT", was.parent, "TOPRIGHT", 0, 5) -- (as in its XML; it places itself on showing)
end

local function OpenTabEditor(tab)
    CloseTabEditor()
    if not CanEditTab(tab) then return end
    local popup = GuildBankPopupFrame
    popup:Hide() -- (its OnShow, which fills it, runs only when it was hidden)
    if not tabEditorHooked[popup] then
        tabEditorHooked[popup] = true
        popup:HookScript("OnHide", CloseTabEditor) -- (Okay, Cancel, Escape)
    end
    -- (its OnShow measures from the game's frame, which must have a place, seen or not)
    if not GuildBankFrame:GetRight() then
        GuildBankFrame:ClearAllPoints()
        GuildBankFrame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
    end
    tabEditor = { popup = popup, tab = tab, parent = popup:GetParent(), strata = popup:GetFrameStrata(),
        level = popup:GetFrameLevel(), clamped = popup:IsClampedToScreen() and true or false }
    popup:SetParent(UIParent)
    popup:SetFrameStrata("DIALOG")
    popup:SetClampedToScreen(true)
    if IconSelectorPopupFrameModes then popup.mode = IconSelectorPopupFrameModes.Edit end
    popup:Show()
    -- (the Classic clients' picker is filled by the click, not by its OnShow)
    if not IconSelectorPopupFrameModes and popup.Update then popup:Update() end
    -- Beside the window: right of it, else left of it, whichever has the room
    local need = (popup:GetWidth() or 0) * popup:GetEffectiveScale()
    local scale, screen = frame:GetEffectiveScale(), (UIParent:GetWidth() or 0) * UIParent:GetEffectiveScale()
    popup:ClearAllPoints()
    if screen - (frame:GetRight() or 0) * scale < need and (frame:GetLeft() or 0) * scale >= need then
        popup:SetPoint("TOPRIGHT", frame, "TOPLEFT", -8, 0)
    else
        popup:SetPoint("TOPLEFT", frame, "TOPRIGHT", 8, 0)
    end
end

local function BagButton(index)
    local button = bagButtons[index]
    if button then return button end
    button = CreateFrame("Button", nil, bagBar, "BackdropTemplate")
    button:SetSize(BAG_SIZE, BAG_SIZE)
    W.Skin(button, W.COLORS.button, nil, "slot")
    button:SetPoint("LEFT", (index - 1) * (BAG_SIZE + 4), 0)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    -- The line under a bag whose slots show, as under a mode button that is on
    button.line = button:CreateTexture(nil, "OVERLAY")
    button.line:SetHeight(2)
    button.line:SetPoint("BOTTOMLEFT", 2, -4)
    button.line:SetPoint("BOTTOMRIGHT", -2, -4)
    W.Accent(button.line)
    -- Like the game's bag slots: a bag dropped here goes on (in place of the one there), an
    -- item dropped here goes into this bag, and a bag can be dragged off. A plain click hides or
    -- shows the bag's slots.
    button:RegisterForDrag("LeftButton")
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp") -- (right: a guild bank tab only)
    local function Drop(self)
        if not (CursorHasItem and CursorHasItem()) then return false end
        if self.bankTab then
            Bags.BankBagPickup(self.bag, true)
        elseif self.bag == 0 then
            if PutItemInBackpack then pcall(PutItemInBackpack) end
        elseif self.inventorySlot and PutItemInBag then
            pcall(PutItemInBag, self.inventorySlot)
        end
        return true
    end
    button:SetScript("OnReceiveDrag", Drop)
    button:SetScript("OnDragStart", function(self)
        if self.bankTab then
            Bags.BankBagPickup(self.bag, false)
        elseif self.inventorySlot and PickupBagFromSlot then
            pcall(PickupBagFromSlot, self.inventorySlot)
        end
    end)
    button:SetScript("OnClick", function(self, mouse)
        if self.guildTab then return GuildTabClick(self, mouse) end
        if mouse == "RightButton" then return end
        if self.forSale then
            -- The game's own question (Camelot BankFrame.lua); only the next slot can be bought.
            -- Reached only where the game's button for it could not be made (BuyButton above,
            -- which lies over this slot and takes the click): on Forever the game refuses the
            -- purchase when the question comes from here.
            if Bags.BankLive() and StaticPopup_Show then
                if Bags.OLD_BANK then
                    -- (the Classic clients' question shows the price it reads from the game's
                    -- bank frame, which sets it itself while it is "shown": only if it is missing)
                    if BankFrame and BankFrame.nextSlotCost == nil then BankFrame.nextSlotCost = Bags.BankSlotCost() end
                    StaticPopup_Show("CONFIRM_BUY_BANK_SLOT")
                else
                    StaticPopup_Show("CONFIRM_BUY_BANK_TAB", nil, nil, { bankType = Bags.BANK_TYPE })
                end
            end
            return
        end
        if Drop(self) then return end
        if not self.size or self.size == 0 then return end
        Data.SetBagHidden(self.bag, not Data.BagHidden(self.bag))
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        if self.guildTab then
            GuildTabTooltip(self)
            GameTooltip:Show()
            return
        end
        local name = BagName(self.bag)
        local accent = W.COLORS.accent
        if self.forSale then
            GameTooltip:AddLine("Bank bag slot not bought yet", 0.62, 0.62, 0.62)
            if Bags.Viewing() then
                -- (another character's bank: nothing to buy from here)
            elseif Bags.AtBank() then
                local cost = Bags.BankSlotCost()
                GameTooltip:AddLine("Click to buy it" .. (cost and (" for " .. Window.MoneyText(cost)) or "") .. ".",
                    accent[1], accent[2], accent[3], true)
            else
                GameTooltip:AddLine("It can be bought at a banker.", accent[1], accent[2], accent[3], true)
            end
        elseif not self.size or self.size == 0 then
            GameTooltip:AddLine(name or "No bag here", 0.62, 0.62, 0.62)
            if self.inventorySlot or self.bankTab then
                GameTooltip:AddLine("Drop a bag here to put it on.", accent[1], accent[2], accent[3], true)
            end
        else
            GameTooltip:AddLine(name or "Bag")
            local kind = Bags.Kind(self.bag)
            local tint = W.KINDS[kind] or { 0.85, 0.85, 0.85 }
            local free = 0
            for _, slot in ipairs(slots) do
                if slot.bag == self.bag and not slot.item then free = free + 1 end
            end
            GameTooltip:AddLine(("%s, %d slots, %d free"):format(Bags.KindName(kind), self.size, free), tint[1], tint[2], tint[3])
            GameTooltip:AddLine(Data.BagHidden(self.bag) and "Hidden from the window: click to show it"
                or "Click to hide it from the window", accent[1], accent[2], accent[3], true)
            if not Data.BagHidden(self.bag) then
                focusBag = self.bag
                Dim()
            end
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
        if focusBag ~= nil then
            focusBag = nil
            Dim()
        end
    end)
    bagButtons[index] = button
    return button
end

-- The guild bank's tabs on its bag bar (0.10.0): the one shown underlined, the ones this
-- character can't view greyed; the guild leader can buy the next (the game's question)
local function RefreshTabBar()
    local tabs = Bags.GuildTabs()
    local list = {}
    for tab = 1, #tabs do list[#list + 1] = tab end
    local most = MAX_BUY_GUILDBANK_TABS or MAX_GUILDBANK_TABS or 8
    if Bags.AtGuild() and IsGuildLeader and IsGuildLeader() and #tabs < most then list[#list + 1] = #tabs + 1 end
    local current = Bags.GuildTab()
    if tabEditor and (tabEditor.tab ~= current or not Bags.AtGuild()) then CloseTabEditor() end
    for index, tab in ipairs(list) do
        local button = BagButton(index)
        local info = tabs[tab]
        button.bag, button.size, button.inventorySlot, button.bankTab = nil, 0, nil, nil
        button.guildTab, button.guildInfo = tab, info
        button.forSale = info == nil
        button.icon:SetTexture(info and info.icon or EMPTY_BAG_ICON)
        local usable = info and info.viewable
        button.icon:SetDesaturated(not usable)
        button.icon:SetAlpha(usable and 1 or 0.4)
        if button.forSale then button.icon:SetVertexColor(1, 0.25, 0.25) else button.icon:SetVertexColor(1, 1, 1) end
        button.line:SetShown(tab == current)
        button:SetBackdropBorderColor(W.BorderColor())
        button:Show()
    end
    for index = #list + 1, #bagButtons do bagButtons[index]:Hide() end
    bagBar:SetWidth(math.max(1, #list) * (BAG_SIZE + 4))
    -- (the game's own Purchase button over the tab for sale, or back in the game's frame)
    local sale = Bags.AtGuild() and bagButtons[#list]
    if sale and sale.forSale then LendGuildBuy(sale) else ReturnGuildBuy() end
end

GuildTabTooltip = function(self)
    local accent = W.COLORS.accent
    local tab, info = self.guildTab, self.guildInfo
    if self.forSale then
        GameTooltip:AddLine("Buy a new guild bank tab")
        local cost = GetGuildBankTabCost and GetGuildBankTabCost()
        if cost then GameTooltip:AddLine(Window.MoneyText(cost), 1, 1, 1) end
        GameTooltip:AddLine("Click to buy it.", accent[1], accent[2], accent[3], true)
        return
    end
    GameTooltip:AddLine(info and info.name and info.name ~= "" and info.name or ("Tab " .. tab))
    if Bags.AtGuild() then
        local text
        if not info.viewable then
            text = "You can't view this tab"
        elseif info.deposit and info.withdraw and info.withdraw ~= 0 then
            text = "Deposit and withdraw"
        elseif info.deposit then
            text = "Deposit only"
        elseif info.withdraw and info.withdraw ~= 0 then
            text = "Withdraw only"
        else
            text = "View only"
        end
        GameTooltip:AddLine(text, 0.85, 0.85, 0.85)
        if info.withdraw and info.withdraw > 0 and info.remaining and info.remaining >= 0 then
            GameTooltip:AddLine(("%d withdrawals left today"):format(info.remaining), 0.85, 0.85, 0.85)
        end
    elseif not info.seen then
        GameTooltip:AddLine("Not seen yet: open it at the guild bank to keep a copy.", 0.62, 0.62, 0.62, true)
    end
    if tab ~= Bags.GuildTab() and info.viewable then
        GameTooltip:AddLine("Click to show it", accent[1], accent[2], accent[3])
    end
    if info.viewable and CanEditTab(tab) then
        GameTooltip:AddLine("Right-click to change its name and icon", accent[1], accent[2], accent[3])
    end
end

GuildTabClick = function(self, mouse)
    local right = mouse == "RightButton"
    if self.forSale then
        if right then return end
        -- (reached only where the game's own button could not be borrowed: LendGuildBuy)
        if Bags.AtGuild() and StaticPopup_Show then StaticPopup_Show("CONFIRM_BUY_GUILDBANK_TAB") end
    elseif self.guildInfo and self.guildInfo.viewable then
        local tab = self.guildTab
        if right and not CanEditTab(tab) then return end
        if tab ~= Bags.GuildTab() then
            CloseTabEditor()
            Bags.SetGuildTab(tab)
        end
        if right then OpenTabEditor(tab) end
    end
end

function Window.RefreshBagBar()
    if not bagBar then return end
    bagBar:SetShown(ns.settings[spec.bar] and true or false)
    if not ns.settings[spec.bar] then return ReturnGuildBuy() end
    if spec.where == "guild" then return RefreshTabBar() end
    local list = Bags.List(spec.where)
    for index, bag in ipairs(list) do
        local button = BagButton(index)
        button.guildTab, button.guildInfo = nil, nil
        button.bag = bag
        button.size = C_Container.GetContainerNumSlots(bag) or 0
        -- (the bank: its own slots and bags as last seen when away; bag slots not bought)
        button.forSale = nil
        if Bags.IsBank(bag) then
            local copy = Bags.BankCopy()
            if not Bags.BankLive() then
                local seen = copy and copy.bags and copy.bags[bag]
                button.size = seen and seen.size or 0
            end
            if Bags.BankTab(bag) > Bags.BankBought() then button.forSale = true end
        end
        -- (the game's button to buy it, over the slot while it can be bought: at the bank)
        local buy = button.forSale and Bags.BankLive() and BuyButton(button)
        if button.buy then button.buy:SetShown(buy and true or false) end
        -- A bank bag slot bought (not the bank's own slots): bags go in and out of it, at the bank
        button.bankTab = nil
        if Bags.IsBank(bag) and bag ~= Bags.BANK and not button.forSale and Bags.BankLive() then
            button.bankTab = Bags.BankTab(bag)
        end
        -- The bag's place on the character, for putting bags on and taking them off (not the
        -- backpack, which can't be changed, nor the keyring)
        button.inventorySlot = nil
        if bag ~= 0 and bag ~= Bags.KEYRING and not Bags.IsBank(bag) and C_Container.ContainerIDToInventoryID then
            local ok, slot = pcall(C_Container.ContainerIDToInventoryID, bag)
            if ok then button.inventorySlot = slot end
        end
        button.icon:SetTexture(BagIcon(bag))
        local hidden = Data.BagHidden(bag)
        local empty = button.size == 0
        button.icon:SetDesaturated((hidden or empty) and true or false)
        button.icon:SetAlpha((hidden or empty) and 0.4 or 1)
        -- A slot for sale in the game's red, as its bank shows them
        if button.forSale then button.icon:SetVertexColor(1, 0.25, 0.25) else button.icon:SetVertexColor(1, 1, 1) end
        button.line:SetShown(not hidden and not empty)
        -- A special bag is edged in its kind's colour; the others keep the look's own border
        local tint = not empty and W.KINDS[Bags.Kind(bag)]
        if tint then
            button:SetBackdropBorderColor(tint[1], tint[2], tint[3], 1)
        else
            button:SetBackdropBorderColor(W.BorderColor())
        end
        button:Show()
    end
    for index = #list + 1, #bagButtons do bagButtons[index]:Hide() end
    bagBar:SetWidth(#list * (BAG_SIZE + 4))
end

-- (for the tests) the guild bank's tab button
function Window.TabButton(tab)
    for _, button in ipairs(bagButtons) do
        if button.guildTab == tab and button:IsShown() then return button end
    end
end

-- (for the tests) the bag bar's button of a bag
function Window.BagButton(bag)
    for _, button in ipairs(bagButtons) do
        if button.bag == bag and button:IsShown() then return button end
    end
end

-- ---------------------------------------------------------------------------------------------
-- The window itself
-- ---------------------------------------------------------------------------------------------
local function Create()
    -- A "window" for the look: its background follows the options' window opacity (or the
    -- Glass tint), and in the Forever look it is the game's own framed window
    frame = W.Panel(spec.name, UIParent, 400, 300, "window")
    -- The game's own layer for bags and panels (ContainerFrameCombinedBags is MEDIUM and
    -- toplevel), so the window clicked last is the one in front, a game window or this one
    -- (0.10.22, the owner: "I like how the game does it, so which ever window has 'focus'
    -- comes to the front"). It was HIGH until then: always over the game's windows.
    frame:SetFrameStrata(W.WINDOW_STRATA)
    W.Toplevel(frame) -- (the window, its slots and its buttons as one among other windows)
    W.Movable(frame, HoldTopLeft)
    -- Its size by the mouse too (0.12.4): the right button held on the window's own background
    -- and dragged. The same setting as the slider in Options, within the same limits.
    W.Scalable(frame, {
        get = function() return tonumber(ns.settings[spec.scale]) or 1 end,
        set = function(size, done)
            ns.settings[spec.scale] = size
            Window.ApplyScale()
            if done then ns.Fire("SETTINGS") end
        end,
    })
    frame:Hide()
    if UISpecialFrames then table.insert(UISpecialFrames, spec.name) end
    local position = ns.char[spec.position]
    if type(position) == "table" and position[1] then
        frame:SetPoint(position[1], UIParent, position[2], position[3], position[4])
    elseif spec.where == "bank" or spec.where == "guild" then
        -- (where the game's own bank opens: the left of the screen)
        frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 60, -110)
    else
        frame:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -80, 120)
    end

    -- Everything from the title down hangs from the header, which moves down when the bag bar
    -- is shown above it
    header = CreateFrame("Frame", nil, frame)
    header:SetHeight(TOP)
    bagBar = CreateFrame("Frame", nil, frame)
    -- (under the look's own title bar, in the looks that have one)
    bagBar:SetPoint("TOPLEFT", PAD, -8 - W.ChromeTop(frame))
    bagBar:SetSize(200, BAR - 8)

    -- The title: on the header in Keepbag's own looks, in the look's own title bar in Forever
    -- and Windows 95 (the search box then lines up with the header's right edge)
    local _, close = W.TitleBar(frame, spec.title, function() frame:Hide() end, header)
    -- A line under the title and version, three quarters of the window wide, centred, in the
    -- look's faint shade, as on the gold window (0.7.7, the owner). Only where the title is on
    -- the header (Keepbag's own looks); its width follows the window (Size)
    titleRule = header:CreateTexture(nil, "ARTWORK")
    titleRule:SetHeight(1)
    titleRule:SetPoint("TOP", header, "TOP", 0, -31)
    W.Faint(titleRule, 0.3)
    Window.titleRule = titleRule -- (for the tests)
    search = W.EditBox(header, 130, "Search", function(text) Window.SetSearch(text) end)
    search:SetPoint("RIGHT", close, "LEFT", -6, 0)
    search.tooltip = "Type part of a name: everything else in the "
        .. (spec.where == "guild" and "guild bank" or spec.where == "bank" and "bank" or "bags") .. " dims."

    -- A picture in the middle of a header button, in place of its word
    -- (mark: a mark's own picture, "pinned", "protected" or "junk", in place of texture)
    local function Glyph(button, texture, mark)
        button.glyph = button:CreateTexture(nil, "OVERLAY")
        button.glyph:SetSize(GLYPH, GLYPH)
        button.glyph:SetPoint("CENTER")
        if mark then
            DressGlyph(button.glyph, mark)
        else
            button.glyph:SetTexture(texture)
        end
    end
    local sort = W.Button(header, "", 30, 22, function() Window.Sort() end)
    sort:SetPoint("TOPLEFT", PAD, -36)
    Glyph(sort, MEDIA .. "Sort")
    if spec.where == "guild" then
        sort:Hide() -- (the game has no clean up for the guild bank)
    elseif not Window.CanSort() then
        sort:Hide() -- (0.13.0: the Classic clients have no clean up of their own)
    elseif spec.where == "bank" then
        sort.tooltip = "Clean up the bank\nThe game's own sort: moves the items in your bank (at a banker only). Pinned items stay in their cells."
    else
        sort.tooltip = "Clean up bags\nThe game's own sort: moves the items in your bags. Pinned items stay in their cells."
    end
    modeButtons = {}
    local previous = sort:IsShown() and sort or nil
    -- The junk sort (0.10.9; the bags only): JunkSort.lua. Its picture is two: the sort's bars
    -- (Media\SortJunk, drawn with room at the lower right) and, small in that corner, the junk
    -- mark's own picture, the one on junk items and on the Junk button (0.10.11; the owner
    -- wanted "the icon we use for junk" in the button's picture, not in place of it: 0.10.10
    -- showed the coin alone and the two buttons looked the same). Since 0.11.2 that picture is
    -- the junk corner, as the junk mark is.
    if spec.where ~= "bank" and spec.where ~= "guild" and ns.JunkSort then
        local junkSort
        local function Tip()
            local up = ns.JunkSort.Next() == "up"
            junkSort.tooltip = "Sort junk by value\nMoves only the junk in your bags, into the slots junk already holds, by what a vendor pays for each stack. This click: "
                .. (up and "cheapest first" or "most valuable first") .. ". The next: "
                .. (up and "most valuable first" or "cheapest first") .. "."
        end
        junkSort = W.Button(header, "", 30, 22, function(self)
            ns.JunkSort.Click()
            Tip()
            -- (the tooltip on show names the next click)
            local enter = self:IsMouseOver() and self:GetScript("OnEnter")
            if enter then enter(self) end
        end)
        if sort:IsShown() then
            junkSort:SetPoint("LEFT", sort, "RIGHT", 4, 0)
        else
            junkSort:SetPoint("TOPLEFT", PAD, -36)
        end
        Glyph(junkSort, MEDIA .. "SortJunk")
        junkSort.glyph:ClearAllPoints()
        junkSort.glyph:SetPoint("CENTER", -2, 1)
        junkSort.coin = junkSort:CreateTexture(nil, "OVERLAY", nil, 1)
        junkSort.coin:SetSize(JUNK_SORT_COIN, JUNK_SORT_COIN)
        junkSort.coin:SetPoint("BOTTOMRIGHT", junkSort.glyph, "BOTTOMRIGHT", 4, -3)
        DressGlyph(junkSort.coin, "junk")
        Tip()
        Window.junkSortButton = junkSort -- (for the tests)
        previous = junkSort
    end
    for _, entry in ipairs({ { "pin", "Pin", "pinned" }, { "protect", "Protect", "protected" }, { "junk", "Junk", "junk" } }) do
        local key, name, mark = entry[1], entry[2], entry[3]
        local button = W.Toggle(header, "", 30, function() Window.SetMode(key) end)
        if previous then
            button:SetPoint("LEFT", previous, "RIGHT", 4, 0)
        else
            button:SetPoint("TOPLEFT", PAD, -36)
        end
        Glyph(button, nil, mark)
        button.mark = mark
        button.tooltip = name .. "\n" .. MODE_HINTS[key] .. " Click the button again when done."
        modeButtons[key] = button
        previous = button
    end
    Window.rowEnd = previous -- (the buttons of Keepbag's extra parts go on from here)
    -- The bank, from the bags' window: the bank as last seen, anywhere (0.9.0). In a row of
    -- their own under the first since 0.10.12, with the list of whose bank between them.
    if spec.bankButton then
        local bankButton = W.Button(header, "", 30, 22, function()
            if ns.BankWindow then ns.BankWindow.Toggle() end
        end)
        bankButton:SetPoint("TOPLEFT", PAD, -36 - ROW)
        Glyph(bankButton, BANK_ICON)
        bankButton.tooltip = "Bank\nYour bank: at a banker the bank itself, anywhere else as you last saw it. The list beside this button shows another character's bank."
        Window.bankButton = bankButton -- (for the tests)
        -- Whose bank the bank window shows: this character's, or another's as that character
        -- last saw it (Bags.BankCharacters; the copies are the account's since 0.10.12).
        -- Picking one opens the bank window on it.
        local myRealm = GetRealmName and GetRealmName() or ""
        local function Label(entry)
            if entry.realm and entry.realm ~= "" and entry.realm ~= myRealm then return entry.name .. " - " .. entry.realm end
            return entry.name
        end
        local who = W.Dropdown(header, 132, function()
            local options = {}
            for _, entry in ipairs(Bags.BankCharacters()) do
                options[#options + 1] = { value = entry.key, text = Label(entry) }
            end
            return options
        end, function(value)
            Bags.ViewBank(value)
            if ns.BankWindow then ns.BankWindow.Show() end
        end)
        who:SetPoint("LEFT", bankButton, "RIGHT", 4, 0)
        who.tooltip = "Whose bank\nYour other characters' banks, each as that character last saw it. A character is listed once it has logged in with Keepbag after a visit to a banker."
        local function Whose()
            local shown = Bags.Viewing() or Bags.Me()
            for _, entry in ipairs(Bags.BankCharacters()) do
                if entry.key == shown then
                    who:Set(entry.key, Label(entry))
                    return
                end
            end
            who:Set(shown or "", "This character")
        end
        Whose()
        ns.On("BANK", Whose)
        ns.On("WORLD", Whose)
        Window.whoseBank = who -- (for the tests)
        local guildButton = W.Button(header, "", 30, 22, function()
            if ns.GuildWindow then ns.GuildWindow.Toggle() end
        end)
        guildButton:SetPoint("LEFT", who, "RIGHT", 4, 0)
        Glyph(guildButton, GUILD_ICON)
        guildButton.tooltip = "Guild bank\nYour guild's bank: at the guild vault the bank itself, anywhere else as you last saw it."
        Window.guildButton = guildButton -- (for the tests)
    end
    local options = W.Button(header, "", 30, 22, function() ns.Options.Toggle() end)
    options:SetPoint("TOPRIGHT", -PAD, -36)
    Glyph(options, COG)
    options.tooltip = "Options"


    -- The bag bar's fold arrow: down folds it away, up brings it back
    fold = W.IconButton(header, MEDIA .. "Arrow", 14, function()
        ns.settings[spec.bar] = not ns.settings[spec.bar]
        ns.Fire("SETTINGS")
    end)
    fold:SetPoint("RIGHT", search, "LEFT", -6, 0)

    view = CreateFrame("ScrollFrame", nil, frame)
    view:SetPoint("TOP", header, "BOTTOM", 0, 0)
    grid = CreateFrame("Frame", nil, view)
    grid:SetSize(1, 1)
    view:SetScrollChild(grid)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel", function(_, delta) Window.Scroll(delta) end)
    -- The scroll bar, in the margin on the right
    track = CreateFrame("Frame", nil, frame)
    track:SetWidth(3)
    track:SetPoint("TOPLEFT", view, "TOPRIGHT", 3, 0)
    track:SetPoint("BOTTOMLEFT", view, "BOTTOMRIGHT", 3, 0)
    local line = track:CreateTexture(nil, "BACKGROUND")
    line:SetAllPoints()
    W.Faint(line, 0.08)
    thumb = track:CreateTexture(nil, "ARTWORK")
    thumb:SetWidth(3)
    W.Accent(thumb, 0.8)
    track:Hide()

    -- The free count; its tooltip has the special bags' too
    footer = CreateFrame("Frame", nil, frame)
    footer:SetSize(60, 14)
    -- (the bottom line stands clear of the look's own bottom edge: W.ChromeBottom)
    local lift = W.ChromeBottom(frame)
    footer:SetPoint("BOTTOMLEFT", PAD, 13 + lift)
    footer.label = W.Text(footer, "GameFontHighlightSmall")
    footer.label:SetPoint("LEFT")
    footer:EnableMouse(true)
    footer:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine("Free slots")
        for _, kind in ipairs(Bags.KINDS) do
            local free, all = Bags.Space(slots, kind.key)
            if all > 0 then
                local tint = W.KINDS[kind.key] or { 1, 1, 1 }
                GameTooltip:AddDoubleLine(kind.name, ("%d/%d"):format(free, all), tint[1], tint[2], tint[3], 1, 1, 1)
            end
        end
        GameTooltip:Show()
    end)
    footer:SetScript("OnLeave", function() GameTooltip:Hide() end)
    money = W.Text(frame, "GameFontHighlightSmall")
    money:SetPoint("BOTTOMRIGHT", -PAD - 10, 15 + lift)
    if spec.where == "guild" then
        local moneyClick = CreateFrame("Button", nil, frame)
        moneyClick:SetPoint("TOPLEFT", money, "TOPLEFT", -4, 4)
        moneyClick:SetPoint("BOTTOMRIGHT", money, "BOTTOMRIGHT", 4, -4)
        moneyClick:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        moneyClick:SetScript("OnClick", function(_, mouse)
            Window.AskGuildMoney(mouse == "RightButton" and "GUILDBANK_WITHDRAW" or "GUILDBANK_DEPOSIT")
        end)
        moneyClick:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine("Guild bank money")
            local accent = W.COLORS.accent
            if Bags.AtGuild() then
                GameTooltip:AddLine("Left-click to deposit money", accent[1], accent[2], accent[3])
                if Window.CanWithdraw() then
                    GameTooltip:AddLine("Right-click to withdraw" .. Window.WithdrawNote(),
                        accent[1], accent[2], accent[3])
                end
            else
                GameTooltip:AddLine("As last seen", 0.62, 0.62, 0.62)
            end
            GameTooltip:Show()
        end)
        moneyClick:SetScript("OnLeave", function() GameTooltip:Hide() end)
        Window.moneyClick = moneyClick -- (for the tests)
        -- The same as two buttons left of the money: an arrow up puts money in, an arrow down
        -- takes it out. The owner, at the guild bank on 0.10.15: "i do not see the withdraw
        -- gold button" (there was none: only the clicks above, told by the tooltip alone).
        -- 0.10.16 had the words Deposit and Withdraw beside the cog. 0.10.17, on "place the
        -- buttons below the gold counter ... up and down arrows", had two bare arrows under
        -- the money, each with its word as the tooltip; the owner: not "a clear enough
        -- indication ... place them next to the gold (to the left) and make them look like
        -- buttons as well", the arrow's shaft trailing away in thinner lines (0.10.18,
        -- Media\MoneyArrow, tools\make_art.py). Window.MoneyButtons shows them at the guild
        -- bank and dims Withdraw.
        local function MoneyButton(which, word)
            local button = W.Button(frame, "", 24, 20, function() Window.AskGuildMoney(which) end)
            button.glyph = button:CreateTexture(nil, "OVERLAY")
            button.glyph:SetSize(MONEY_ARROW, MONEY_ARROW)
            button.glyph:SetPoint("CENTER")
            button.glyph:SetTexture(MEDIA .. "MoneyArrow")
            button.tooltip = word
            return button
        end
        local withdraw = MoneyButton("GUILDBANK_WITHDRAW", "Withdraw")
        withdraw:SetPoint("RIGHT", money, "LEFT", -8, 0)
        withdraw.glyph:SetTexCoord(0, 1, 1, 0) -- upside down: pointing down
        local deposit = MoneyButton("GUILDBANK_DEPOSIT", "Deposit")
        deposit:SetPoint("RIGHT", withdraw, "LEFT", -4, 0)
        withdraw:Hide()
        deposit:Hide()
        Window.depositButton, Window.withdrawButton = deposit, withdraw
    end
    if not spec.money then
        -- The bank's: "At the bank", or when the copy was made
        hint = W.Text(frame, "GameFontDisableSmall")
        hint:SetPoint("LEFT", footer, "RIGHT", 12, 0)
        hint:SetPoint("RIGHT", money, "LEFT", -8, 0)
        hint:SetJustifyH("CENTER")
        hint:SetWordWrap(false)
        hint:SetTextColor(unpack(W.COLORS.accent)) -- (again on "THEME")
    end
    if spec.money then
    -- Hovering over the money shows the loot tracking (Gold.lua); a right click starts it again.
    -- Two small lines say so, above and below it (0.7.6, the owner's words). A left click shows
    -- the gold-per-hour window, or hides it (0.10.8, the owner: "appear and disappear when the
    -- gold line in the bag window is clicked"); the tooltip says so.
    moneyAbove = W.Text(frame, "GameFontDisableSmall", "Hover for tracking")
    moneyAbove:SetPoint("BOTTOMRIGHT", money, "TOPRIGHT", 0, 2)
    moneyBelow = W.Text(frame, "GameFontDisableSmall", "Right Click to reset")
    moneyBelow:SetPoint("TOPRIGHT", money, "BOTTOMRIGHT", 0, -1)
    -- (the hover covers all three: as wide as the widest, MoneyHoverWidth)
    moneyHover = CreateFrame("Button", nil, frame)
    moneyHover:SetPoint("TOPRIGHT", moneyAbove, "TOPRIGHT", 4, 2)
    moneyHover:SetPoint("BOTTOMRIGHT", moneyBelow, "BOTTOMRIGHT", 4, -2)
    MoneyHoverWidth()
    moneyHover:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function MoneyTip(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        ns.Gold.FillTooltip(GameTooltip)
        GameTooltip:Show()
    end
    moneyHover:SetScript("OnEnter", MoneyTip)
    moneyHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    moneyHover:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then
            ns.Gold.Reset()
            MoneyTip(self)
        else
            ns.GoldWindow.Toggle()
        end
    end)
    Window.moneyHover = moneyHover -- (for the tests)
    Window.moneyAbove, Window.moneyBelow = moneyAbove, moneyBelow
    hint = W.Text(frame, "GameFontDisableSmall")
    hint:SetPoint("LEFT", footer, "RIGHT", 12, 0)
    hint:SetPoint("RIGHT", moneyHover, "LEFT", -8, 0)
    hint:SetJustifyH("CENTER")
    hint:SetWordWrap(false)
    hint:SetTextColor(unpack(W.COLORS.accent)) -- (again on "THEME")
    end

    grip = W.Grip(frame)
    grip:SetScript("OnEnter", function(self)
        self:Paint(0.9)
        if sizing then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText("Drag to size the window: sideways for the cells across, up and down for the rows shown before it scrolls.", 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function(self)
        self:Paint(0.4)
        GameTooltip:Hide()
    end)
    grip:SetScript("OnMouseDown", function(_, mouse)
        if mouse == "LeftButton" then Window.StartSizing() end
    end)
    grip:SetScript("OnMouseUp", Window.StopSizing)
    grip:SetScript("OnHide", Window.StopSizing)
    grip:SetScript("OnUpdate", FollowCorner)

    frame:SetScript("OnShow", function() Window.Refresh() end)
    frame:SetScript("OnHide", function()
        mode, picked, sizing = nil, nil, nil
        -- A search lasts while the window is open
        search:SetText("")
        search:ClearFocus()
        -- The "new item" glow ends when the bags are closed, as with the game's own bags
        -- (ContainerFrame.lua, UpdateNewItemList on a bag frame's OnHide); until 0.10.3 it
        -- stayed until the mouse went over the item
        if spec.where == "bags" and C_NewItems and C_NewItems.RemoveNewItem then
            for _, slot in ipairs(slots) do
                if slot.item and type(slot.bag) == "number" then pcall(C_NewItems.RemoveNewItem, slot.bag, slot.slot) end
            end
        end
        if spec.where == "bank" then
            if ns.Takeover and ns.Takeover.BankClosed then ns.Takeover.BankClosed() end
        elseif spec.where == "guild" then
            CloseTabEditor()
            ReturnGuildBuy() -- (the game's Purchase button, back in the game's frame)
            if ns.Takeover and ns.Takeover.GuildClosed then ns.Takeover.GuildClosed() end
        elseif ns.Takeover then
            ns.Takeover.Closed()
        end
    end)
end

-- The window's size. Its top left corner stays where it is on screen (0.10.3): a place is kept
-- in the window's own scale, so until then a new size also moved the window, away from the
-- bottom left of the screen when it grew and towards it when it shrank.
local scaled -- the size last given
function Window.ApplyScale()
    if not frame then return end
    local scale = math.max(0.6, math.min(1.6, tonumber(ns.settings[spec.scale]) or 1))
    if scale == scaled then return end
    local left, top = frame:GetLeft(), frame:GetTop()
    frame:SetScale(scale)
    -- (not the first time: the saved place is already in the saved size. Not in combat: the
    -- window holds the game's item buttons, and is only moved when the game allows it.)
    if scaled and left and top and not InCombatLockdown() then
        left, top = left * scaled / scale, top * scaled / scale
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
        ns.char[spec.position] = { "TOPLEFT", "BOTTOMLEFT", left, top }
    end
    scaled = scale
end

function Window.Show()
    if not frame then Create() end
    if frame:IsShown() then return end
    Window.ApplyScale()
    frame:Show()
    W.ToFront(frame) -- (opened last, in front: whole, not its slots alone)
end

function Window.Hide()
    if frame then frame:Hide() end
end

function Window.Toggle()
    if frame and frame:IsShown() then Window.Hide() else Window.Show() end
end

function Window.IsShown()
    return frame ~= nil and frame:IsShown()
end

-- For the tests: the cells as drawn, a slot's cover and button, the search box, the size
function Window.Cells() return cells end
function Window.Cover(slotKey) return covers[slotKey] end
function Window.Heads() return heads, headTexts end
function Window.Grid() return grid end
function Window.ButtonOf(slotKey) return buttons[slotKey] end
function Window.SearchBox() return search end
function Window.Frame() return frame end
-- (for the tests) the free count at the bottom left
function Window.Footer() return footer end
function Window.FirstRow() return firstRow end
function Window.BackOf(cell) return backs[cell] end
function Window.View() return view end
function Window.Fold() return fold end
function Window.ModeButton(key) return modeButtons[key] end

-- Every slot's button is made before it is needed, out of combat: the game may refuse to make
-- or move them in combat (Bagnon's lesson, CREDITS.md). Each button stays its own slot's for
-- good: buttons are never handed from one slot to another.
function Window.Prepare()
    if InCombatLockdown() then
        if frame then relayout = true end -- (owed: COMBAT_OVER)
        return
    end
    if not frame then Create() end
    if spec.where ~= "bank" or Bags.BankLive() then
        for _, slot in ipairs(Bags.Read(spec.where)) do Button(slot) end
    end
    Window.Layout()
end

ns.On("INIT", Window.Prepare)
-- A change of the bags: the bags' window always (kept ready while closed), the bank's at the
-- bank (its bags are bags), and otherwise only a window that is open (the bank's copy and the
-- guild bank's don't change with the bags; an open one may be waiting for an item's details).
ns.On("BAGS", function()
    if spec.where == "bags" or (spec.where == "bank" and Bags.BankLive()) or (frame and frame:IsShown()) then
        Window.Soon()
    end
end)
-- Only a cooldown started or ended (BAG_UPDATE_COOLDOWN): the buttons' cooldowns, nothing else
ns.On("COOLDOWNS", function()
    if not frame or not frame:IsShown() then return end
    for _, slot in ipairs(slots) do
        local button = buttons[slot.key]
        if button and not button.plain then
            Call(button, "UpdateCooldown", slot.item and slot.item.icon or nil)
            OldCooldown(button, slot)
        end
    end
end)
if spec.where == "bank" then
    -- Opened, closed, or the bank's slots or money changed: live buttons are made at the bank,
    -- and the window shows the bank itself or the copy
    ns.On("BANK", function()
        Window.Prepare()
        Window.Soon()
    end)
end
if spec.where == "guild" then
    -- Opened, closed, a tab's items arrived or changed, another tab shown, the money
    ns.On("GUILD", function()
        Window.Prepare()
        Window.Soon()
    end)
end
if spec.where == "bags" then
    -- A visit to a bank or guild bank is over: the bags are drawn again, so every button asks
    -- the game afresh whether its item is shaded (0.10.7). The game's guild bank frame says so
    -- itself when it hides (GuildBankFrameMixin:OnHide), but that OnHide is off while Keepbag
    -- stands in for it (UI\Takeover.lua), so the items the guild bank won't take stayed dark
    -- after walking away until the bags were closed and opened. (Window.Soon draws a frame
    -- later: the game has hidden its own frame by then, which is what the check reads.)
    local function VisitOver(what)
        if what == "closed" then Window.Soon() end
    end
    ns.On("BANK", VisitOver)
    ns.On("GUILD", VisitOver)
end
-- What the game shades in the bags may have changed (a bank's or guild bank's own frame was
-- hidden: UI\Takeover.lua): every button shown asks the game again. Only the shade: nothing
-- else is drawn, so this can come at any time, in combat too.
ns.On("CONTEXT", function()
    if not frame or not frame:IsShown() then return end
    for _, slot in ipairs(slots) do
        local button = buttons[slot.key]
        if button and not button.plain then Call(button, "UpdateItemContextMatching") end
    end
end)
ns.On("LOCKS", Window.Soon)
ns.On("MARKS", Window.Soon)
-- (a mark or a button of one of Keepbag's extra parts changed: Plugins.lua)
ns.On("PLUGIN", Window.Soon)
ns.On("SETTINGS", function()
    Window.ApplyScale()
    Window.Soon()
end)
-- (the game opens the bags at a vendor itself: UI\Takeover.lua follows that)
ns.On("MERCHANT", function() Window.Soon() end)
ns.On("COMBAT_OVER", function()
    if relayout then Window.Prepare() end
end)

-- The colours of the look changed (Options > Appearance). The frames skinned by the look are
-- painted again by it (cells, bag bar, buttons, the window); this paints what the window
-- coloured itself: the pinned marks and the picked item's edge in the accent, the hint under the
-- grid, and the bag bar's edges (the look's repaint put back its plain border).
function Window.Repaint()
    if not frame then return end
    local accent = W.COLORS.accent
    hint:SetTextColor(accent[1], accent[2], accent[3])
    for _, cover in pairs(covers) do
        Recolour(cover.pin, "pinned")
        cover.edge:SetBackdropBorderColor(accent[1], accent[2], accent[3], 1)
    end
    for _, ghost in pairs(ghosts) do Recolour(ghost.pin, "pinned") end
    for _, button in pairs(modeButtons) do Recolour(button.glyph, button.mark) end
    Window.RefreshBagBar()
end

ns.On("THEME", Window.Repaint)

-- What the bottom line says now: the free count and the money (for the tests)
function Window.FooterTexts()
    if not footer then return nil, nil end
    return footer.label:GetText(), money:GetText(), hint and hint:GetText()
end

-- Money comes and goes without the bags changing (loot, a vendor, the mail): the line follows
local moneyWatch = CreateFrame("Frame")
moneyWatch:RegisterEvent("PLAYER_MONEY")
moneyWatch:SetScript("OnEvent", function()
    if frame and frame:IsShown() then Footer() end
end)

return Window
end -- Make

ns.Window = Make({
    where = "bags", name = "KeepbagWindow", title = "Keepbag", position = "position",
    columns = "columns", rows = "rows", defaultColumns = 10, defaultRows = 12, bar = "bagBar",
    scale = "scale", iconSize = "iconSize", iconPadding = "iconPadding",
    money = true, bankButton = true,
})
ns.BankWindow = Make({
    where = "bank", name = "KeepbagBankWindow", title = "Bank", position = "bankPosition",
    columns = "bankColumns", rows = "bankRows", defaultColumns = 14, defaultRows = 8, bar = "bankBagBar",
    scale = "bankScale", iconSize = "bankIconSize", iconPadding = "bankIconPadding",
    pins = "bank",
})
ns.GuildWindow = Make({
    where = "guild", name = "KeepbagGuildWindow", title = "Guild Bank", position = "guildPosition",
    columns = "guildColumns", rows = "guildRows", defaultColumns = 14, defaultRows = 7, bar = "guildBagBar",
    scale = "guildScale", iconSize = "guildIconSize", iconPadding = "guildIconPadding",
    pins = "guild",
})
