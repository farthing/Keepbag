-- 0.2.0: search, sizing by the corner, scrolling, the bag bar, kinds of bag, item borders, the
-- options window, Options > AddOns, the minimap button and the game's bag bar.
local T = {}

function T.before()
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5
    NUM_REAGENTBAG_SLOTS = 1
    Stub.keyring = true
    Stub.item(2001, { name = "Peacebloom", quality = 1, class = 7 })
    Stub.item(2002, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(2003, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.item(2004, { name = "Torn Letter", quality = 1, class = 12, quest = true })
    Stub.item(2005, { name = "Rough Arrow", quality = 1, class = 6 })
    Stub.item(2006, { name = "Skeleton Key", quality = 1, class = 13 })
    Stub.bags[0] = { size = 8 }
    Stub.bags[1] = { size = 4 }
    Stub.bags[2] = { size = 4, family = 32 }  -- a herb bag
    Stub.bags[3] = { size = 6, family = 1 }   -- a quiver
    Stub.bags[5] = { size = 4 }               -- the reagent bag
    Stub.bags[-1] = { size = 4 }              -- the keyring (Forever: -1)
    Stub.put(0, 1, 2001, 5)
    Stub.put(0, 2, 2002, 10)
    Stub.put(0, 3, 2003)
    Stub.put(0, 4, 2004)
    Stub.put(3, 1, 2005, 200)
    Stub.put(-1, 1, 2006)
    -- Two greys: one sells, one can't be sold
    Stub.item(2007, { name = "Cracked Pottery", quality = 0, class = 15 })
    Stub.item(2008, { name = "Faded Note", quality = 0, class = 15, noValue = true })
    Stub.put(1, 1, 2007, 3)
    Stub.put(1, 2, 2008)
end

local function Find(frame, test)
    if test(frame) then return frame end
    for _, child in ipairs(frame.children or {}) do
        local found = Find(child, test)
        if found then return found end
    end
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    local Window, Data, W = ns.Window, ns.Data, ns.Look

    -- The minimap button (no LibDBIcon here: Keepbag's own), the entry under Options > AddOns,
    -- and the game's bag bar hidden
    check(ns.MinimapButton.Kind() == "own", "own minimap button")
    check(KeepbagMinimapButton ~= nil and KeepbagMinimapButton:IsShown(), "minimap button shown")
    check(#Stub.categories == 1 and Stub.categories[1].name == "Keepbag", "listed under Options > AddOns")
    check(BagsBar:GetParent() ~= UIParent, "the game's bag bar is hidden")
    ns.settings.hideGameBagBar = false
    ns.Fire("SETTINGS")
    check(BagsBar:GetParent() == UIParent, "and comes back when the option is off")
    ns.settings.hideGameBagBar = true
    ns.Fire("SETTINGS")
    check(BagsBar:GetParent() ~= UIParent, "hidden again")

    -- The minimap button: left click the bags, right click the options
    KeepbagMinimapButton:Click("LeftButton")
    check(Window.IsShown(), "left click opens the bags")
    KeepbagMinimapButton:Click("RightButton")
    check(ns.Options.IsShown(), "right click opens the options")
    KeepbagMinimapButton:Click("RightButton")
    check(not ns.Options.IsShown(), "and closes them")
    ns.settings.minimapButton = false
    ns.Fire("SETTINGS")
    check(not KeepbagMinimapButton:IsShown(), "minimap button can be hidden")

    -- The page under Options > AddOns opens the options window
    local page = Stub.categories[1].frame
    local open = Find(page, function(frame) return frame.kind == "Button" end)
    check(open ~= nil, "the page has a button")
    if open then open:Click("LeftButton") end
    check(ns.Options.IsShown(), "which opens the options window")
    ns.Options.Hide()

    -- Junk, with nothing marked by hand: the greys the game calls junk (they sell); a grey
    -- that can't be sold is not
    check(Window.Cover("1:1").junk:IsShown(), "a sellable grey gets the junk mark by itself")
    -- The junk mark: the orange corner (0.11.1; the game's coin icon from 0.7.5 until 0.11.3)
    check(Window.Cover("1:1").junk.texture == "Interface\\AddOns\\Keepbag\\Media\\CornerJunk", "the junk corner")
    check(Window.ModeButton("junk").glyph.texture == "Interface\\AddOns\\Keepbag\\Media\\CornerJunk", "on the Junk button too")
    -- A line under the title, three quarters of the window wide (0.7.7)
    local frameWidth = KeepbagWindow:GetWidth()
    check(Window.titleRule:IsShown(), "the line under the title shows")
    check(Window.titleRule:GetWidth() == math.floor(frameWidth * 0.75 + 0.5), "three quarters of the window")

    -- The money says what it does (0.7.6): "Hover for tracking" above, "Right Click to reset"
    -- below, and the hover reaches over all three
    check(Window.moneyAbove:GetText() == "Hover for tracking", "the hint above the money")
    check(Window.moneyBelow:GetText() == "Right Click to reset", "the hint below it")
    check(Window.moneyHover:GetWidth() >= math.ceil(Window.moneyBelow:GetStringWidth()) + 8,
        "the hover is as wide as the widest line")

    -- The pin and protect marks are corners too (the game's padlock and shield from 0.7.5
    -- until 0.11.3), and no picture of the game's is asked for
    local cover = Window.Cover("1:1")
    check(cover.pin.texture == "Interface\\AddOns\\Keepbag\\Media\\CornerPin", "pinned: the pinned corner")
    check(cover.protected.texture == "Interface\\AddOns\\Keepbag\\Media\\CornerProtect", "protected: the protected corner")
    check(Window.ModeButton("pin").glyph.texture == "Interface\\AddOns\\Keepbag\\Media\\CornerPin", "on the Pin button too")
    check(Window.ModeButton("protect").glyph.texture == "Interface\\AddOns\\Keepbag\\Media\\CornerProtect", "and the Protect button")
    check(cover.pin.atlas == nil and cover.protected.atlas == nil, "none of the game's pictures")
    check(not Window.Cover("1:2").junk:IsShown(), "a grey with no sell price doesn't")
    check(not Window.Cover("0:1").junk:IsShown(), "a white item doesn't")
    -- The unsellable grey can still be marked by hand, and the sellable one kept
    Window.SetMode("junk")
    Window.Cover("1:2"):Click("LeftButton")
    Window.Cover("1:1"):Click("LeftButton")
    Window.SetMode(nil)
    Stub.advance(0)
    check(Window.Cover("1:2").junk:IsShown() and not Window.Cover("1:1").junk:IsShown(), "both can be changed by hand")
    Window.SetMode("junk")
    Window.Cover("1:2"):Click("LeftButton")
    Window.Cover("1:1"):Click("LeftButton")
    Window.SetMode(nil)
    Stub.advance(0)
    check(Window.Cover("1:1").junk:IsShown() and not Window.Cover("1:2").junk:IsShown(), "and back")

    -- The bag keys are Keepbag's: a press toggles Keepbag once and runs none of the game's
    -- bag functions (whose hooks, QuestJunkSweeper's, stalled the game)
    check(ns.Takeover.TakenKeys() == "B F12 SHIFT-B", "every bag key taken: " .. tostring(ns.Takeover.TakenKeys()))
    local callsBefore = 0
    for _, count in pairs(Stub.calls) do callsBefore = callsBefore + count end
    local shownBefore = Window.IsShown()
    Stub.press("B")
    check(Window.IsShown() ~= shownBefore, "B toggles Keepbag (down and up: once)")
    Stub.press("F12")
    check(Window.IsShown() == shownBefore, "the backpack key too")
    local callsAfter = 0
    for _, count in pairs(Stub.calls) do callsAfter = callsAfter + count end
    check(callsAfter == callsBefore, "no game bag function ran")
    -- Opening by key in combat: nothing the game forbids there (SetPassThroughButtons was)
    local wasOpen = Window.IsShown()
    Window.Hide()
    Stub.blocked = 0
    Stub.lockdown = true
    Stub.press("B")
    check(Window.IsShown(), "B opens Keepbag in combat")
    check(Stub.blocked == 0, "and nothing is blocked")
    Stub.lockdown = false
    ns.Fire("COMBAT_OVER")
    if not wasOpen then Window.Hide() end
    -- (the vendor guard's pass-through is still set out of combat: test_window.lua)

    -- A key bound anew is taken too; taking over turned off gives the keys back
    Stub.bindings.TOGGLEBAG1 = { "N" }
    Stub.fire("UPDATE_BINDINGS")
    check(Stub.overrides.N ~= nil, "a newly bound bag key is taken")
    ns.settings.takeOver = false
    ns.Fire("SETTINGS")
    check(next(Stub.overrides) == nil, "turned off: the keys are the game's again")
    ns.settings.takeOver = true
    Stub.lockdown = true
    ns.Fire("SETTINGS")
    check(next(Stub.overrides) == nil, "not in combat")
    Stub.lockdown = false
    ns.Fire("COMBAT_OVER")
    check(Stub.overrides.B ~= nil, "taken once combat is over")
    Stub.bindings.TOGGLEBAG1 = {}
    Stub.fire("UPDATE_BINDINGS")

    -- Every bag, the keyring too: 8 + 4 + 4 + 6 + 4 + 4 slots
    local shownSlots = 0
    for _, cell in ipairs(Window.Cells()) do if cell and cell.slot then shownSlots = shownSlots + 1 end end
    check(shownSlots == 30, "all bags and the keyring: " .. shownSlots)
    check(Window.BagButton(-1) ~= nil, "the keyring has a button on the bag bar")
    check(ns.Bags.Kind(2) == "profession" and ns.Bags.Kind(3) == "quiver" and ns.Bags.Kind(5) == "reagent"
        and ns.Bags.Kind(-1) == "keyring" and ns.Bags.Kind(1) == "normal", "kinds of bag")

    -- Special bags have rows of their own at the bottom, each starting a new row: normal bags
    -- first (8 + 4 = 12 cells, in bag order), then reagent, profession, quiver, keyring
    local columns = ns.settings.columns
    local function Section(kind)
        local first, last
        for index, cell in ipairs(Window.Cells()) do
            if cell and cell.slot and cell.slot.kind == kind then
                first = first or index
                last = index
            end
        end
        return first, last
    end
    local normalLast = select(2, Section("normal"))
    local reagentFirst = Section("reagent")
    local professionFirst = Section("profession")
    local quiverFirst, quiverLast = Section("quiver")
    local keyFirst = Section("keyring")
    check(normalLast == 12, "normal bags first: " .. tostring(normalLast))
    check((reagentFirst - 1) % columns == 0 and reagentFirst > normalLast, "reagent bag starts a new row")
    check((professionFirst - 1) % columns == 0 and professionFirst > reagentFirst, "then the herb bag, on a new row")
    check((quiverFirst - 1) % columns == 0 and quiverFirst > professionFirst, "then the quiver")
    check((keyFirst - 1) % columns == 0 and keyFirst > quiverLast, "the keyring last")
    -- The arrows stay in the quiver's rows, the key in the keyring's, sorted or not
    local arrows = Window.Cells()[quiverFirst]
    check(arrows.slot.item and arrows.slot.item.id == 2005, "arrows first in the quiver's rows")
    check(Window.Cells()[keyFirst].slot.item.id == 2006, "the key in the keyring's rows")
    local inOrder = true
    for index, key in ipairs({ "0:1", "0:2", "0:3", "0:4", "0:5", "0:6", "0:7", "0:8", "1:1", "1:2", "1:3", "1:4" }) do
        local cell = Window.Cells()[index]
        if not (cell and cell.slot and cell.slot.key == key) then inOrder = false end
    end
    check(inOrder, "the normal part is in bag order")
    -- Each special bag's slot is outlined in its kind's colour, full or empty; normal ones aren't
    local edge = Window.Cover("3:1").kindEdge
    check(edge:IsShown() and edge.borderColor and edge.borderColor[1] == W.KINDS.quiver[1], "quiver slots outlined in the quiver's colour")
    check(Window.Cover("-1:1").kindEdge:IsShown() and Window.Cover("-1:1").kindEdge.borderColor[1] == W.KINDS.keyring[1], "keyring slots in the keyring's")
    check(not Window.Cover("0:1").kindEdge:IsShown(), "normal slots have no outline")
    -- Pins stay in the normal part
    Window.SetMode("pin")
    Window.Cover("0:1"):Click("LeftButton")
    Window.ClickCell(quiverFirst, "3:2", "LeftButton")
    check(Data.Pins()["2001"] == nil, "can't pin into a special bag's rows")
    Window.SetMode(nil)
    Window.Sort()
    -- A special bag's slots show that bag's icon, faded; a normal bag's slots show none
    local quiverCell, normalCell
    for index, cell in ipairs(Window.Cells()) do
        if cell and cell.slot and cell.slot.kind == "quiver" and not cell.slot.item then quiverCell = index end
        if cell and cell.slot and cell.slot.kind == "normal" and not cell.slot.item then normalCell = index end
    end
    local icon = Window.BackOf(quiverCell).bagIcon
    check(icon:IsShown() and icon.bag == 3, "quiver slot shows the quiver's icon")
    check(not Window.BackOf(normalCell).bagIcon:IsShown(), "normal slot shows no bag icon")

    -- Search: live, any part of the name, either case
    local box = Window.SearchBox()
    box:Type("pea")
    check(Window.ButtonOf("0:1"):GetAlpha() == 1, "Peacebloom matches 'pea'")
    check(Window.ButtonOf("0:2"):GetAlpha() < 1, "Linen Cloth dims")
    check(Window.ButtonOf("0:8"):GetAlpha() < 1, "empty slots dim")
    box:Type("PEACEB")
    check(Window.ButtonOf("0:1"):GetAlpha() == 1, "case doesn't matter")
    box:Type("e")
    check(Window.ButtonOf("0:1"):GetAlpha() == 1 and Window.ButtonOf("0:2"):GetAlpha() == 1, "one letter is enough")
    box:Type("")
    check(Window.ButtonOf("0:2"):GetAlpha() == 1 and Window.ButtonOf("0:8"):GetAlpha() == 1, "empty box: nothing dims")

    -- The bag bar: a click hides the quiver's slots, another shows them
    local quiver = Window.BagButton(3)
    quiver:Click("LeftButton")
    Stub.advance(0)
    check(Data.BagHidden(3), "quiver hidden")
    check(not Window.Cells()[select(1, Section("quiver")) or 999] or Section("quiver") == nil, "its six cells gone")
    check(not Window.ButtonOf("3:1"):IsShown(), "its buttons hidden")
    quiver:Click("LeftButton")
    Stub.advance(0)
    check(not Data.BagHidden(3) and Section("quiver") ~= nil, "shown again")
    -- With the mouse on a bag, the other bags' slots dim
    local first = Window.BagButton(1)
    first.scripts.OnEnter(first)
    check(Window.ButtonOf("0:1"):GetAlpha() < 1 and Window.ButtonOf("1:1"):GetAlpha() == 1, "other bags dim")
    first.scripts.OnLeave(first)
    check(Window.ButtonOf("0:1"):GetAlpha() == 1, "back when the mouse leaves")
    -- A bag held on the cursor and dropped on a slot of the bar goes on there
    Stub.cursorItem = 99
    first:Click("LeftButton")
    check(Stub.putInBag == 31, "bag put on")
    check(not Data.BagHidden(1), "a drop doesn't hide the bag")
    Stub.cursorItem = nil
    -- The bag bar can be turned off: the title moves up
    local height = Window.Frame():GetHeight()
    ns.settings.bagBar = false
    ns.Fire("SETTINGS")
    Stub.advance(0)
    check(Window.Frame():GetHeight() < height, "without the bag bar the window is shorter")
    ns.settings.bagBar = true
    ns.Fire("SETTINGS")
    Stub.advance(0)

    -- The header: pictures, not words; the arrow folds the bag bar away and back
    for _, key in ipairs({ "pin", "protect", "junk" }) do
        local button = Window.ModeButton(key)
        check(button.glyph ~= nil and (button.label:GetText() or "") == "", key .. " button is a picture")
    end
    local fold = Window.Fold()
    check(ns.settings.bagBar and fold.icon.texCoord[3] == 0, "bag bar shown: the arrow points down")
    fold:Click("LeftButton")
    Stub.advance(0)
    check(not ns.settings.bagBar, "the arrow folds the bag bar away")
    check(fold.icon.texCoord[3] == 1, "and then points up")
    fold:Click("LeftButton")
    Stub.advance(0)
    check(ns.settings.bagBar and fold.icon.texCoord[3] == 0, "and brings it back")

    -- Item borders: thick in the quality colour for green and up, gold for quest items
    ns.settings.itemBorders = "thick"
    ns.Fire("SETTINGS")
    Stub.advance(0)
    local sword = Window.Cover("0:3")
    check(sword.edges[1]:IsShown(), "the rare sword has a thick border")
    check(not sword.glow:IsShown(), "no glow with 'thick'")
    check(Window.Cover("0:4").edges[1]:IsShown(), "the quest item has one")
    local color = Window.BorderColor({ quest = true })
    check(color[1] == 1 and color[2] > 0.8, "in the quest colour")
    check(not Window.Cover("0:2").edges[1]:IsShown(), "a common item has none")
    ns.settings.itemBorders = "glow"
    ns.Fire("SETTINGS")
    Stub.advance(0)
    check(sword.glow:IsShown(), "'glow' adds the glow")
    ns.settings.itemBorders = "game"
    ns.Fire("SETTINGS")
    Stub.advance(0)
    check(not sword.edges[1]:IsShown() and not sword.glow:IsShown(), "'game' leaves the game's own")

    -- Sizing by the corner: two cells wider and two rows taller
    ns.settings.columns, ns.settings.rows = 10, 2
    Window.Refresh()
    local width = Window.Frame():GetWidth()
    Stub.cursor = { 100, 100 }
    Window.StartSizing()
    Stub.cursor = { 100 + 82, 100 - 82 }
    Window.FollowCorner()
    Window.StopSizing()
    check(ns.settings.columns == 12 and ns.settings.rows == 4, "corner: columns and rows follow the mouse ("
        .. tostring(ns.settings.columns) .. ", " .. tostring(ns.settings.rows) .. ")")
    check(Window.Frame():GetWidth() > width, "the window got wider")
    -- Fewer rows shown than there are: the mouse wheel scrolls
    Window.SetColumns(10)
    Window.SetRows(2)
    Window.Scroll(-1)
    check(Window.FirstRow() == 1 and Window.View():GetVerticalScroll() == 41, "scrolled one row")
    local rows = math.ceil(#Window.Cells() / 10)
    Window.Scroll(-50)
    check(Window.FirstRow() == rows - 2, "never past the last row (" .. rows .. " rows, 2 shown): " .. Window.FirstRow())
    Window.Scroll(50)
    check(Window.FirstRow() == 0, "back up to the top")

    -- The options window: every setting's control shows it without errors, and Size scales
    SlashCmdList.KEEPBAG("options")
    check(ns.Options.IsShown(), "/kb options")
    local before = #Stub.chat
    ns.Options.Sync()
    check(#Stub.chat == before, "nothing went wrong showing the settings")
    ns.settings.scale = 1.2
    ns.Fire("SETTINGS")
    check(Window.Frame():GetScale() == 1.2, "Size scales the window")

    -- /kb hitch: an opening, a slow frame after it, what the profiler said, and a stop
    SlashCmdList.KEEPBAG("hitch")
    local probe = ns.Hitch.Probe()
    check(probe and probe.scripts.OnUpdate, "/kb hitch watches the frames")
    local function Frame(ms)
        Stub.now = Stub.now + ms / 1000
        probe.scripts.OnUpdate(probe, ms / 1000)
    end
    Frame(16)
    Frame(16)
    ToggleAllBags()
    Stub.profile = { addons = 61, game = 140, top = { { "SlowAddon", 55 }, { "Tiny", 0.2 } } }
    Frame(150)
    Stub.profile = { addons = 1, game = 16, top = {} }
    Frame(16)
    Frame(16)
    SlashCmdList.KEEPBAG("hitch")
    local saved = ns.db.hitch
    check(saved and #saved.opens == 1, "one opening recorded")
    local worst = saved and saved.opens[1].worst
    check(worst and worst.ms == 150 and worst.addons == 61 and worst.game == 140, "its slowest frame, with the times")
    check(worst and #worst.top == 1 and worst.top[1]:find("SlowAddon"), "the slow addon named, the tiny one left out")
    check(saved and saved.medianMs == 16, "a normal frame's time")
    check(probe.scripts.OnUpdate == nil, "watching stops")
    local said = table.concat(Stub.chat, "\n", math.max(1, #Stub.chat - 4))
    check(said:find("150 ms") and said:find("SlowAddon"), "and chat says so")

    -- /kb hitch test: six openings and closings by Keepbag itself, each call timed, the slow
    -- frames after it noted with how long after
    SlashCmdList.KEEPBAG("hitch test")
    local tester = ns.Hitch.Tester()
    Stub.callCost = 3
    for step = 1, 6 do
        -- the step's call (2.5 s apart; 1.6 s of frames below)
        Stub.advance(step == 1 and 0.5 or 1.0)
        Stub.now = Stub.now + 0.8
        tester.scripts.OnUpdate(tester, 0.8)  -- a stall right after
        Stub.now = Stub.now + 0.2
        tester.scripts.OnUpdate(tester, 0.016)
        Stub.now = Stub.now + 0.6
        tester.scripts.OnUpdate(tester, 0.016) -- past the watch: memory noted
    end
    Stub.advance(3)
    local result = ns.db.hitchTest

    check(result and #result.steps == 6, "six steps")
    check(result and result.steps[1].callMs == 3 and result.steps[1].allocMB == 1, "each call timed")
    check(result and #result.steps[1].slow == 1 and result.steps[1].slow[1].ms == 800
        and math.abs(result.steps[1].slow[1].at - 800) <= 1, "the stall after it, and when")
    check(result and result.steps[1].opened ~= result.steps[2].opened, "open and close take turns")
    check(result and result.steps[3].opened == result.steps[1].opened and result.steps[6].opened == result.steps[2].opened,
        "every call turns the bags round")
    check(tester.scripts.OnUpdate == nil, "the test stops watching")

    -- /kb hitch parts: every piece timed on its own, named
    SlashCmdList.KEEPBAG("hitch parts")
    for _ = 1, 40 do
        Stub.advance(1)
    end
    Stub.advance(3)
    local parts = ns.db.hitchTest
    local names = {}
    for _, step in ipairs(parts and parts.steps or {}) do names[#names + 1] = step.name end
    local joined = table.concat(names, "|")
    check(joined:find("Keepbag window open", 1, true) and joined:find("backpack close", 1, true)
        and joined:find("bag 3 open", 1, true) and joined:find("bag -1 close", 1, true)
        and joined:find("message: all bags opened", 1, true), "the pieces, each named: " .. joined)
    check(not joined:find("bag 4 open", 1, true), "an empty bag slot is skipped")

    -- /kb hitch backpack: the backpack's frame found, each step timed twice, saved
    local backpackFrame = CreateFrame("Frame", "ContainerFrame1", UIParent)
    backpackFrame.GetBagID = function() return 0 end
    backpackFrame.updates = 0
    backpackFrame.Update = function(self) self.updates = self.updates + 1 end
    backpackFrame.CheckUpdateDynamicContents = function() end
    local realOpen = OpenBackpack
    OpenBackpack = function() realOpen(); backpackFrame:Show() end
    SlashCmdList.KEEPBAG("hitch backpack")
    Stub.advance(20)
    OpenBackpack = realOpen
    local bp = ns.db.hitchBackpack
    local names2 = {}
    for _, step in ipairs(bp and bp.steps or {}) do names2[#names2 + 1] = step.name end
    local list = table.concat(names2, "|")
    check(bp and bp.found == "ContainerFrame1", "the backpack's frame found: " .. tostring(bp and bp.found))
    check(list:find("open the backpack", 1, true) and list:find("IsAccountSecured", 1, true)
        and list:find("|Update|Update|", 1, true), "each step timed twice: " .. list)
    check(backpackFrame.updates == 2, "the frame's own Update run twice")
    ContainerFrame1 = nil

    -- /kb hitch gamepad: the question timed alone, the backpack both ways, the settings noted
    SlashCmdList.KEEPBAG("hitch gamepad")
    Stub.advance(20)
    local gp = ns.db.hitchGamepad
    check(gp and #gp.steps == 11 and gp.steps[1].name:find("CanAutoSet", 1, true), "gamepad steps timed: " .. tostring(gp and #gp.steps))
    check(gp and gp.cvars and gp.cvars.GamePadEnable ~= nil, "the gamepad settings noted")
end

return T
