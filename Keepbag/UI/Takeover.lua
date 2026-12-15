-- Keepbag: opening Keepbag in place of the game's own bags (the bag key, the bag buttons, a
-- vendor or the mailbox opening the bags).
--
-- The way Bagnon does it (Jaliborc, core\features\uiOverrides.lua; see CREDITS.md): the game's
-- bag functions are left as they are and only followed (hooksecurefunc), so nothing of the
-- game's is replaced and no taint spreads from them; the game's bag frames are moved under a
-- hidden frame, so when the game opens them nobody sees them. The game moves them back when a
-- full-screen window comes or goes (ContainerFrame_SetFullScreenFrame and _Clear, in the
-- client's ContainerFrame.lua): they are hidden again after it.
--
-- One key press runs several of these functions (ToggleAllBags closes or opens each bag on the
-- way): what they ask for is gathered and done once, a moment later, and a toggle outweighs
-- the opens and closes it made. So Keepbag follows its own window, never the game's idea of
-- whether its bags are open.
--
-- A vendor, the mailbox and the like open the bags with OpenAllBags(theirFrame) and close them
-- with CloseAllBags(theirFrame); as in the game, closing only closes what that frame opened:
-- bags the player had opened stay open.
--
-- Switched off in Options, Keepbag stops following them at once; the game's bags come back
-- after a /reload.
--
-- The bag keys (since 0.4.0) are Keepbag's own: each key bound to a bag command (open all bags,
-- the backpack, a bag, the keyring) gets an override binding that clicks Keepbag's key button,
-- so a key press opens or closes Keepbag without running the game's bag functions at all. Why:
-- every addon hook on those functions runs on each key press, and QuestJunkSweeper's (0.5.2)
-- walks every frame of the interface twice for each opening while the game's bag frames are
-- hidden: two stalls of about 0.8 s each (measured with /kb hitch, see DEVLOG). The player's
-- own key choice is kept: the override follows whatever key is bound to the command, and is
-- set again when bindings change. Vendors, the mailbox and the like still call the game's
-- functions, which Keepbag still follows below.
--
-- The game's bag bar (BagsBar: the backpack and bag slots at the bottom right) is hidden the
-- same way, under its own setting; Keepbag's bag bar does its work (equipping bags, dropping
-- items on a bag). Turned off, it comes back at once. The game moves it with the bag frames
-- (ReparentContainerFrames), so it is hidden again after that too.
local _, ns = ...

local Takeover = {}
ns.Takeover = Takeover

local hidden = CreateFrame("Frame")
hidden:Hide()

local wanted     -- "toggle", "open" or "close": asked for in this moment
local openedBy   -- the name of the frame that opened Keepbag (a vendor ...), or nil

local function On()
    return ns.settings and ns.settings.takeOver
end

local function Do()
    local what = wanted
    wanted = nil
    if not On() then return end
    if what == "open" then
        ns.Window.Show()
    elseif what == "close" then
        ns.Window.Hide()
    else
        ns.Window.Toggle()
    end
end

-- The last thing asked in a moment wins (0.10.0). The hooks run after the game's function
-- returns, so the innermost call is heard first and the call that was really made (a key, a
-- vendor or bank opening the bags) last. The game's OpenAllBags calls OpenBackpack, which calls
-- ToggleBackpack when the game's own backpack frame isn't open (and under Keepbag it never is):
-- when a toggle outranked the rest, opening the bank with the bags open toggled them shut.
local function Want(what)
    local first = wanted == nil
    wanted = what
    if first then C_Timer.After(0, Do) end
end

local function Toggle()
    if not On() then return end
    openedBy = nil
    Want("toggle")
end

local function Open(frame)
    if not On() then return end
    -- A frame opening the bags that were closed closes them again when it goes (the bags that
    -- were open stay open)
    local name = type(frame) == "table" and frame.GetName and frame:GetName() or nil
    if name and not ns.Window.IsShown() then openedBy = name end
    Want("open")
end

local function Close(frame)
    if not On() then return end
    local name = type(frame) == "table" and frame.GetName and frame:GetName() or nil
    -- A frame that didn't open Keepbag closes nothing
    if name and name ~= openedBy then return end
    openedBy = nil
    Want("close")
end

local FOLLOW = {
    ToggleAllBags = Toggle, ToggleBackpack = Toggle, ToggleBag = Toggle,
    ToggleBackpack_Combined = Toggle,
    OpenAllBags = Open, OpenBackpack = Open, OpenBag = Open,
    CloseAllBags = Close,
}

local barHidden = false

-- The game's bag bar: hidden or back, as the setting says
local function GameBagBar()
    if not (BagsBar and BagsBar.SetParent) or not ns.settings then return end
    -- (its buttons may be the game's protected ones: moved out of combat only)
    if InCombatLockdown() then return end
    if ns.settings.hideGameBagBar then
        if pcall(BagsBar.SetParent, BagsBar, hidden) then barHidden = true end
    elseif barHidden then
        if pcall(BagsBar.SetParent, BagsBar, UIParent) then barHidden = false end
    end
end

-- The game's own bag frames, out of sight
local function HideGameBags()
    GameBagBar()
    if not On() then return end
    local count = NUM_CONTAINER_FRAMES or 13
    for i = 1, count do
        local container = _G["ContainerFrame" .. i]
        if container and container.SetParent then container:SetParent(hidden) end
    end
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags.SetParent then
        ContainerFrameCombinedBags:SetParent(hidden)
    end
end

-- The window's own close (its x, Escape) forgets who opened it
function Takeover.Closed()
    openedBy = nil
end

-- ---------------------------------------------------------------------------------------------
-- The bag keys
-- ---------------------------------------------------------------------------------------------
-- (Forever's own names, Blizzard_FrameXML\Bindings_Camelot.xml: the reagent bag's is
-- TOGGLEREAGENTBAG1. Until 0.10.3 it was listed under names no client has, so a key bound to
-- the reagent bag still ran the game's bag functions. The others are kept for other clients:
-- a name the client doesn't know has no key and is passed over.)
local BAG_COMMANDS = {
    "OPENALLBAGS", "TOGGLEBACKPACK", "TOGGLEBAG1", "TOGGLEBAG2", "TOGGLEBAG3", "TOGGLEBAG4",
    "TOGGLEREAGENTBAG1", "TOGGLEBAG5", "TOGGLEREAGENTBAG", "TOGGLEKEYRING",
}

-- The button the keys click. A binding may click on the key going down, up, or both (the
-- game's "cast on key down" setting): one press toggles once, whichever comes.
local keyButton = CreateFrame("Button", "KeepbagToggleButton", UIParent)
keyButton:SetSize(1, 1)
keyButton:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -10, 10)
keyButton:EnableMouse(false)
keyButton:RegisterForClicks("AnyDown", "AnyUp")
keyButton:SetScript("OnClick", function(self, _, down)
    if down == false then
        if self.pressed then
            self.pressed = false
            return
        end
    else
        self.pressed = true
    end
    openedBy = nil
    ns.Window.Toggle()
end)

local appliedKeys -- the keys last given an override, as one string ("" when none)
local keysPending = false

function Takeover.Keys()
    if InCombatLockdown() then
        keysPending = true
        return
    end
    keysPending = false
    local keys = {}
    if On() then
        for _, command in ipairs(BAG_COMMANDS) do
            for _, key in ipairs({ GetBindingKey(command) }) do
                if type(key) == "string" and key ~= "" then keys[#keys + 1] = key end
            end
        end
    end
    local signature = table.concat(keys, " ")
    -- (setting an override makes the game say bindings changed: only act on a real change)
    if signature == appliedKeys then return end
    appliedKeys = signature
    ClearOverrideBindings(keyButton)
    for _, key in ipairs(keys) do
        SetOverrideBinding(keyButton, false, key, "CLICK KeepbagToggleButton:LeftButton")
    end
end

-- (for the tests) the keys Keepbag has taken
function Takeover.TakenKeys() return appliedKeys end

local keyEvents = CreateFrame("Frame")
keyEvents:RegisterEvent("UPDATE_BINDINGS")
keyEvents:SetScript("OnEvent", function() if ns.settings then Takeover.Keys() end end)
ns.On("SETTINGS", function() Takeover.Keys() end)
ns.On("COMBAT_OVER", function() if keysPending then Takeover.Keys() end end)

ns.On("INIT", function()
    for name, fn in pairs(FOLLOW) do
        if type(_G[name]) == "function" then hooksecurefunc(name, fn) end
    end
    for _, name in ipairs({ "ContainerFrame_SetFullScreenFrame", "ContainerFrame_ClearFullScreenFrame" }) do
        if type(_G[name]) == "function" then hooksecurefunc(name, HideGameBags) end
    end
    HideGameBags()
    Takeover.Keys()
end)

-- (the game's bag frames too: "Open Keepbag with the bag key" switched on in a session that
-- began with it off left them in sight until a /reload, 0.10.3)
ns.On("SETTINGS", HideGameBags)
ns.On("COMBAT_OVER", GameBagBar)

-- ---------------------------------------------------------------------------------------------
-- The bank (0.9.0) and the guild bank (0.10.0). At a banker the game shows its BankFrame
-- (Forever: Camelot\BankFrame.lua), at a guild vault its GuildBankFrame (Blizzard_GuildBankUI,
-- loaded then), both with ShowUIPanel. As Bagnon does it (BagBrother,
-- core\features\uiOverrides.lua; CREDITS.md), the game's frame is left "shown" but put out of
-- sight: its OnHide, which would end the visit (CloseBankFrame, CloseGuildBankFrame), is taken
-- off while Keepbag stands in for it, and the frame goes under a tiny frame, then the hidden
-- one. Keepbag's window shows instead; closing it ends the visit the game's way, and the game
-- closing it (walking away) closes Keepbag's. The bags open with it and close when the visit
-- ends (the game's bank frame opens them itself, OpenAllBags(BankFrame), followed above).
-- Switched off in Options > Banks, the game's frame is used again from the next visit.
-- ---------------------------------------------------------------------------------------------
local tiny = CreateFrame("Frame", nil, UIParent)
tiny:SetScale(0.001)
local panelHook = false

local function Call(fn)
    if type(fn) == "function" then pcall(fn) end
end

local PANELS = {
    BankFrame = {
        setting = "bankTakeOver",
        window = function() return ns.BankWindow end,
        here = function() return ns.Bags.AtBank() end,
        opened = function() ns.Bags.BankOpened() end,
        close = function() Call(C_Bank and C_Bank.CloseBankFrame or CloseBankFrame) end,
        popups = { "CONFIRM_BUY_BANK_TAB", "CONFIRM_BUY_BANK_SLOT", "BANK_MONEY_DEPOSIT", "BANK_MONEY_WITHDRAW" },
    },
    GuildBankFrame = {
        setting = "guildTakeOver",
        window = function() return ns.GuildWindow end,
        here = function() return ns.Bags.AtGuild() end,
        opened = function() ns.Bags.GuildOpened() end,
        close = function() Call(CloseGuildBankFrame) end,
        popups = { "GUILDBANK_WITHDRAW", "GUILDBANK_DEPOSIT", "CONFIRM_BUY_GUILDBANK_TAB" },
        split = true, -- (a stack being split in the guild bank)
        openBags = true,
        settle = true, -- (the game shades the bags by this frame being shown: see Settle)
    },
}

local function PanelOf(panel)
    local name = type(panel) == "table" and panel.GetName and panel:GetName()
    return name and PANELS[name], name
end

local function PanelOn(entry)
    return ns.settings and ns.settings[entry.setting] and entry.window() ~= nil
end

local function PanelShown(panel)
    local entry = PanelOf(panel)
    if not entry then return end
    if panel.keepbagOnHide == nil then panel.keepbagOnHide = panel:GetScript("OnHide") or false end
    if PanelOn(entry) then
        -- (the game didn't show it, another panel being in the way: it ends the visit itself,
        -- so there is nothing to stand in for)
        if not panel:IsShown() then return end
        entry.opened()
        panel:SetScript("OnHide", nil)
        panel:SetParent(tiny)
        C_Timer.After(0, function()
            if panel:GetParent() == tiny then panel:SetParent(hidden) end
        end)
        entry.window().Show()
        if entry.openBags then Open(panel) end
    else
        panel:SetScript("OnHide", panel.keepbagOnHide or nil)
        panel:SetParent(UIParent)
    end
end

-- The game's frame goes back under the game's own parent once the game has hidden it (0.10.3).
-- Left under Keepbag's hidden frame, the next visit's ShowUIPanel only set its "shown" flag and
-- it was Keepbag's SetParent that brought it into sight: the game's OnShow then ran as addon
-- code and wrote the bank's fields (the bank type every right click on a bag item reads) as
-- Keepbag's, which the game may answer by blocking item use until a /reload. A hidden frame
-- runs no scripts when it is moved, so handed back like this every visit starts as the first
-- one did: shown by the game, under the game's parent.
local function HandBack(panel)
    if panel and panel.GetParent and panel:GetParent() ~= UIParent and not panel:IsShown() then
        pcall(panel.SetParent, panel, UIParent)
    end
end

local function PanelHidden(panel)
    local entry = PanelOf(panel)
    if not entry then return end
    if PanelOn(entry) then entry.window().Hide() end
    HandBack(panel)
    -- The game's frame is hidden now, and with it what the game shades in the bags (0.10.15)
    ns.Fire("CONTEXT")
end

-- A window's own close (its x, Escape): the visit ends, as when the game's is closed
function Takeover.BankClosed()
    local entry = PANELS.BankFrame
    if PanelOn(entry) and entry.here() then entry.close() end
end

function Takeover.GuildClosed()
    local entry = PANELS.GuildBankFrame
    if PanelOn(entry) and entry.here() then entry.close() end
end

-- After a visit the game's own frame has to be hidden for real (0.10.15). The game shades the
-- bag items a guild bank won't take for as long as `GuildBankFrame:IsShown()`
-- (ItemButtonUtil.GetItemContext), and the buttons ask only when told. 0.10.7 drew the bags
-- once, a frame after the visit ended, taking it that the game had hidden its frame by then.
-- The owner, on 0.10.14: "walked away from bank, left bags open. soulbound is still faded".
-- So the frame is watched instead: SETTLE_STEP seconds apart, up to SETTLE_TRIES times, and
-- when it is hidden the bags are told to ask again (CONTEXT). If the game never hides it,
-- Keepbag does, the game's way, so nothing is left thinking a guild bank is open.
-- What happened is noted for the next look at the saved data: KeepbagDB.lastVisitEnd.
local SETTLE_STEP, SETTLE_TRIES = 0.1, 20

local function Settle(name, tries, started)
    local panel, entry = _G[name], PANELS[name]
    if not panel or not entry or entry.here() then return end -- (gone, or a new visit is on)
    local how
    if not panel:IsShown() then
        how = "game"
    elseif tries > 0 then
        C_Timer.After(SETTLE_STEP, function() Settle(name, tries - 1, started) end)
        return
    else
        if type(HideUIPanel) == "function" and not (InCombatLockdown and InCombatLockdown()) then
            pcall(HideUIPanel, panel)
        end
        if panel:IsShown() then pcall(panel.Hide, panel) end
        how = "keepbag"
    end
    HandBack(panel)
    if ns.db then
        ns.db.lastVisitEnd = { frame = name, hiddenBy = how, looks = SETTLE_TRIES - tries,
            seconds = GetTime and started and (GetTime() - started) or nil, at = time and time() or nil }
    end
    ns.Fire("CONTEXT")
end

-- The visit is over: the bags opened with it close again, and Keepbag's window
local function VisitOver(name)
    local entry = PANELS[name]
    -- (a moment later: the game hides its frame on the same event, before or after Keepbag hears it)
    C_Timer.After(0, function() HandBack(_G[name]) end)
    if entry and entry.settle and PanelOn(entry) then
        local started = GetTime and GetTime() or nil
        C_Timer.After(0, function() Settle(name, SETTLE_TRIES, started) end)
    end
    if not PanelOn(entry) then return end
    if _G[name] then Close(_G[name]) end
    local window = entry.window()
    if window.IsShown() then window.Hide() end
    -- The questions the game's frame closes when it hides (BankPanelMixin:CloseAllBankPopups,
    -- GuildBankFrameMixin:OnHide): its OnHide is off while Keepbag stands in, so they stayed up
    -- after walking away, and a Yes then asked for a bank that was no longer open (0.10.3)
    if type(StaticPopup_Hide) == "function" then
        for _, popup in ipairs(entry.popups or {}) do pcall(StaticPopup_Hide, popup) end
    end
    if entry.split and StackSplitFrame and StackSplitFrame.Hide then pcall(StackSplitFrame.Hide, StackSplitFrame) end
end

ns.On("BANK", function(what)
    if what == "closed" then VisitOver("BankFrame") end
end)
ns.On("GUILD", function(what)
    if what == "closed" then VisitOver("GuildBankFrame") end
end)

ns.On("INIT", function()
    if panelHook then return end
    panelHook = true
    if type(ShowUIPanel) == "function" then hooksecurefunc("ShowUIPanel", PanelShown) end
    if type(HideUIPanel) == "function" then hooksecurefunc("HideUIPanel", PanelHidden) end
end)
