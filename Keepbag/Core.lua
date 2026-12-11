-- Keepbag: start-up, the vendor window, and the slash commands (/keepbag, /kb).
local _, ns = ...

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")

ns.atMerchant = false

events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        ns.Data.Load()
        ns.Fire("INIT")
    elseif event == "PLAYER_ENTERING_WORLD" then
        ns.Fire("WORLD")
    elseif event == "MERCHANT_SHOW" then
        ns.atMerchant = true
        ns.Fire("MERCHANT", true)
    elseif event == "MERCHANT_CLOSED" then
        -- (the game can send this twice)
        if ns.atMerchant then
            ns.atMerchant = false
            ns.Fire("MERCHANT", false)
        end
    elseif event == "PLAYER_REGEN_ENABLED" then
        ns.Fire("COMBAT_OVER")
    end
end)

local HELP = {
    "/kb  opens or closes the bag window",
    "/kb sort  cleans up the bags (the game's own sort)",
    "/kb sortjunk  sorts only the junk, by what a vendor pays (cheapest first, then most valuable first)",
    "/kb gold  shows or hides the gold-per-hour window (/kb gold reset starts it again)",
    "/kb bank  shows or hides your bank (anywhere: as you last saw it)",
    "/kb forgetbank NAME  takes another character's bank off the list beside the Bank button (one you deleted)",
    "/kb guild  shows or hides your guild bank (anywhere: each tab as you last saw it)",
    "/kb options  opens the options",
    "/kb minimap  shows or hides the minimap button",
    "/kb columns N  sets how many cells across (6 to 24)",
    "/kb marks  changes the marks on items between the corners and the pictures (coin, shield, padlock)",
    "/kb hitch  records a minute of bag openings, for reporting a stall when bags open",
}
-- (/kb hitch test, parts, backpack and gamepad still work: they were made to find one stall,
-- found in 0.3.8, and are left out of the help since 0.10.3)

-- ---------------------------------------------------------------------------------------------
-- /kb hitch: what makes the game stall when bags are opened (any bags, not only Keepbag's).
-- For a minute it watches every frame. Each time bags are opened (the game's bag functions,
-- whoever calls them) it notes the slowest frame in the second after, with what the game's
-- addon profiler (C_AddOnProfiler) says about that frame: the time all addons took, the time
-- the game's whole tick took, and the addons that took the most. A slow frame with little
-- addon time is the game itself (loading icons, drawing); a slow frame with a lot is addons,
-- and the list says which. The result goes to chat and to KeepbagDB.hitch (read after /reload).
-- ---------------------------------------------------------------------------------------------
local Hitch = {}
local RECORD_SECONDS = 60
local WATCH_MS = 1000  -- how long after an opening its frames belong to it
local SLOW_MS = 100    -- a frame this slow is kept even with no opening near it
local probe, run
local hooked = false

local function Profiler()
    return C_AddOnProfiler and C_AddOnProfiler.IsEnabled and C_AddOnProfiler.IsEnabled() or false
end

local LAST = Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.LastTime or 3

-- What the profiler says about the latest tick: all addons, the whole game, the top addons
local function Measure()
    if not Profiler() then return nil end
    local P = C_AddOnProfiler
    local out = { addons = P.GetOverallMetric(LAST), game = P.GetApplicationMetric(LAST), top = {} }
    local ok, top = pcall(P.GetTopKAddOnsForMetric, LAST, 6)
    if ok and type(top) == "table" then
        for _, entry in ipairs(top) do
            if entry.metricValue and entry.metricValue >= 0.5 then
                out.top[#out.top + 1] = string.format("%s %.1f", tostring(entry.addOnName), entry.metricValue)
            end
        end
    end
    return out
end

local function Opened(how)
    if not run then return end
    local now = debugprofilestop()
    -- (one key press runs several bag functions: they are one opening)
    if run.openAt and now - run.openAt < 200 then return end
    run.openAt = now
    local entry = { at = math.floor(now - run.start), how = how, worst = nil }
    run.opens[#run.opens + 1] = entry
    -- Opened or closed: whether any bags show once the game has done the rest
    C_Timer.After(0, function()
        local shown = ns.Window.IsShown()
        if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsVisible() then shown = true end
        for i = 1, NUM_CONTAINER_FRAMES or 13 do
            local container = _G["ContainerFrame" .. i]
            if container and container:IsVisible() then shown = true end
        end
        entry.opened = shown
    end)
end

local function Finish()
    if not run then return end
    probe:SetScript("OnUpdate", nil)
    local frames = run.frameTimes
    table.sort(frames)
    run.medianMs = frames[math.ceil(#frames / 2)] or 0
    run.frameTimes = nil
    run.openAt, run.start, run.pending = nil, nil, nil
    ns.db.hitch = run
    ns.Print(string.format("Hitch record done: %d openings, a normal frame took %.0f ms.%s",
        #run.opens, run.medianMs, run.profiler and "" or " (the game's addon profiler is off: no addon times)"))
    for index, open in ipairs(run.opens) do
        local worst = open.worst
        if worst then
            local where = worst.addons and string.format(" | addons %.1f ms, game tick %.1f ms | %s",
                worst.addons, worst.game or 0, #worst.top > 0 and table.concat(worst.top, ", ") or "no addon over 0.5 ms") or ""
            local what = open.opened == true and "open" or open.opened == false and "close" or "?"
            ns.Print(string.format("%d. %s (%s): slowest frame %.0f ms%s", index, what, open.how, worst.ms, where))
            if worst.next and #worst.next.top > 0 then
                ns.Print("    frame after: " .. table.concat(worst.next.top, ", "))
            end
        end
    end
    ns.Print("Saved; /reload so Keepbag's saved file has it.")
    run = nil
end

local function OnUpdate(_, elapsed)
    local now = debugprofilestop()
    local ms = elapsed * 1000
    run.frameTimes[#run.frameTimes + 1] = ms
    -- The frame after a slow one, too: the profiler's "latest tick" may be either
    if run.pending then
        run.pending.next = Measure()
        run.pending = nil
    end
    local open = run.opens[#run.opens]
    local fresh = open and run.openAt and now - run.openAt <= WATCH_MS
    if fresh and (not open.worst or ms > open.worst.ms) then
        local m = Measure() or {}
        open.worst = { ms = ms, addons = m.addons, game = m.game, top = m.top or {} }
        run.pending = open.worst
    elseif ms >= SLOW_MS and not fresh and #run.slow < 20 then
        local m = Measure() or {}
        local entry = { at = math.floor(now - run.start), ms = ms, addons = m.addons, game = m.game, top = m.top or {} }
        run.slow[#run.slow + 1] = entry
        run.pending = entry
    end
    if now - run.start > RECORD_SECONDS * 1000 then Finish() end
end

function Hitch.Toggle()
    if run then
        Finish()
        return
    end
    if not hooked then
        hooked = true
        for _, name in ipairs({ "ToggleAllBags", "ToggleBackpack", "ToggleBag", "OpenAllBags", "OpenBackpack", "OpenBag" }) do
            if type(_G[name]) == "function" then
                hooksecurefunc(name, function() Opened(name) end)
            end
        end
    end
    probe = probe or CreateFrame("Frame")
    run = {
        date = date and date("%Y-%m-%d %H:%M") or "", version = ns.VERSION, profiler = Profiler(),
        start = debugprofilestop(), opens = {}, slow = {}, frameTimes = {},
    }
    probe:SetScript("OnUpdate", OnUpdate)
    ns.Print(string.format("Recording for %d seconds: open and close your bags about ten times, "
        .. "a few seconds apart (/kb hitch again stops early).", RECORD_SECONDS))
end

-- ---------------------------------------------------------------------------------------------
-- /kb hitch test: Keepbag opens and closes the bags itself, six times, 2.5 seconds apart, and
-- times the call (ToggleAllBags, through the profiler's MeasureCall where there is one). That
-- call runs everything Lua does for an opening: the game's own bag code and every addon's
-- hooks. Then it notes every frame of 100 ms or more in the next 1.5 seconds and how far after
-- the call it came, and Lua's memory before and after.
--   a slow call            -> the time is in Lua (the game's bag code or a hook)
--   a quick call, slow frame -> the time is outside Lua: drawing, loading, the engine
--   memory dropping a lot  -> a garbage collection ran in that frame
--
-- /kb hitch parts does the same with the pieces of an opening, one at a time: Keepbag's own
-- window, the backpack, each bag on its own, the game's "all bags opened/closed" message to
-- whoever listens (EventRegistry), and the game placing its bag frames. The slow piece is the
-- one to read in the game's code.
-- ---------------------------------------------------------------------------------------------
local TEST_STEPS, TEST_GAP, TEST_WATCH = 6, 2.5, 1500
local test, tester

local function MB() return collectgarbage("count") / 1024 end

local function TestFinish()
    tester:SetScript("OnUpdate", nil)
    for _, step in ipairs(test.steps) do step.calledAt, step.watching = nil, nil end
    ns.db.hitchTest = test
    ns.Print(string.format("Hitch test done. Lua memory now %.0f MB.", MB()))
    for index, step in ipairs(test.steps) do
        local frames = {}
        for _, slow in ipairs(step.slow) do frames[#frames + 1] = string.format("%.0f ms at +%d", slow.ms, slow.at) end
        ns.Print(string.format("%d. %s: call %.1f ms%s | slow frames: %s | memory %.0f -> %.0f MB", index,
            step.name or (step.opened and "open" or "close"), step.callMs,
            step.allocMB and string.format(" (made %.1f MB)", step.allocMB) or "",
            #frames > 0 and table.concat(frames, ", ") or "none", step.memBefore, step.memAfter or MB()))
    end
    ns.Print("Saved; /reload so Keepbag's saved file has it.")
    test = nil
end

local function TestStep(number)
    if not test then return end
    if number > #test.plan then
        C_Timer.After(0, TestFinish)
        return
    end
    local part = test.plan[number]
    if InCombatLockdown() then
        ns.Print("Hitch test stopped: combat.")
        TestFinish()
        return
    end
    local step = { memBefore = MB(), slow = {}, name = part.name }
    local P = C_AddOnProfiler
    local started = debugprofilestop()
    local results
    local call = part.call
    if Profiler() and P.MeasureCall then
        local ok, measured = pcall(P.MeasureCall, call)
        if ok then results = measured else pcall(call) end
    else
        pcall(call)
    end
    local wall = debugprofilestop() - started
    step.callMs = results and tonumber(results.elapsedMilliseconds) or wall
    step.allocMB = results and tonumber(results.allocatedBytes) and tonumber(results.allocatedBytes) / 1048576 or nil
    step.calledAt = debugprofilestop()
    step.watching = true
    test.steps[#test.steps + 1] = step
    -- Opened or closed: read once Keepbag and the game have handled the call (next frame)
    C_Timer.After(0, function()
        step.opened = ns.Window.IsShown()
        if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsVisible() then step.opened = true end
    end)
    C_Timer.After(TEST_GAP, function() TestStep(number + 1) end)
end

local function TestFrame(_, elapsed)
    local step = test and test.steps[#test.steps]
    if not (step and step.watching) then return end
    local since = debugprofilestop() - step.calledAt
    if since > TEST_WATCH then
        step.watching = false
        step.memAfter = MB()
        return
    end
    local ms = elapsed * 1000
    if ms >= SLOW_MS then
        step.slow[#step.slow + 1] = { ms = ms, at = math.floor(since), mem = MB() }
    end
end

local function Start(plan, what)
    if test then
        ns.Print("A hitch test is already running.")
        return
    end
    if InCombatLockdown() then
        ns.Print("Not in combat.")
        return
    end
    if run then Finish() end
    -- Every bag closed first, so each piece starts from the same place
    if CloseAllBags then pcall(CloseAllBags) end
    tester = tester or CreateFrame("Frame")
    test = { date = date and date("%Y-%m-%d %H:%M") or "", version = ns.VERSION, profiler = Profiler(),
        keepbag = ns.settings.takeOver and true or false, theme = ns.settings.theme, steps = {}, plan = plan }
    tester:SetScript("OnUpdate", TestFrame)
    ns.Print(string.format("Hitch test: %s. Hands off for %d seconds.", what, math.ceil(#plan * TEST_GAP + 2)))
    C_Timer.After(0.5, function() TestStep(1) end)
end

function Hitch.Test()
    local plan = {}
    for index = 1, TEST_STEPS do plan[index] = { call = ToggleAllBags } end
    Start(plan, string.format("Keepbag opens and closes the bags %d times by itself", TEST_STEPS))
end

-- The pieces of an opening, each opened and then closed again
function Hitch.Parts()
    local plan = {}
    local function Add(name, call) plan[#plan + 1] = { name = name, call = call } end
    Add("Keepbag window open", function() ns.Window.Show() end)
    Add("Keepbag window close", function() ns.Window.Hide() end)
    if OpenBackpack and CloseBackpack then
        Add("backpack open", OpenBackpack)
        Add("backpack close", CloseBackpack)
    end
    local bags = {}
    for bag = 1, (NUM_TOTAL_BAG_FRAMES or NUM_BAG_FRAMES or 4) do bags[#bags + 1] = bag end
    if ns.Bags.KEYRING then bags[#bags + 1] = ns.Bags.KEYRING end
    for _, bag in ipairs(bags) do
        if OpenBag and CloseBag and (C_Container.GetContainerNumSlots(bag) or 0) > 0 then
            Add("bag " .. bag .. " open", function() OpenBag(bag) end)
            Add("bag " .. bag .. " close", function() CloseBag(bag) end)
        end
    end
    if EventRegistry and EventRegistry.TriggerEvent then
        Add("message: all bags opened", function() EventRegistry:TriggerEvent("ContainerFrame.OpenAllBags") end)
        Add("message: all bags closed", function() EventRegistry:TriggerEvent("ContainerFrame.CloseAllBags") end)
    end
    if UpdateContainerFrameAnchors then Add("placing the game's bag frames", UpdateContainerFrameAnchors) end
    if OpenAllBags and CloseAllBags then
        Add("all bags open", OpenAllBags)
        Add("all bags close", CloseAllBags)
    end
    Start(plan, string.format("Keepbag times %d pieces of opening and closing the bags", #plan))
end

-- ---------------------------------------------------------------------------------------------
-- /kb hitch backpack: the parts showed that only the backpack is slow to open (about 800 ms;
-- every other bag 2-5 ms). This opens it once, then times, twice each, the steps the game runs
-- to build and show a bag frame (ContainerFrame_GenerateFrame, Forever's ContainerFrame.lua)
-- on the backpack's own frame, and the few things only the backpack has: the account check
-- behind its size (IsAccountSecured), the currency tracker, the search box. Calling the game's
-- bag code from an addon may leave the game's own (hidden) bags blocked in combat until the
-- next /reload; Keepbag's buttons are not touched.
-- ---------------------------------------------------------------------------------------------
local function Timed(name, call, out)
    local P = C_AddOnProfiler
    local started = debugprofilestop()
    local ms, made
    local wrapped = function() return pcall(call) end
    if Profiler() and P.MeasureCall then
        local ok, results = pcall(P.MeasureCall, wrapped)
        if ok and results then
            ms = tonumber(results.elapsedMilliseconds)
            made = tonumber(results.allocatedBytes) and tonumber(results.allocatedBytes) / 1048576
        end
    else
        wrapped()
    end
    out[#out + 1] = { name = name, ms = ms or (debugprofilestop() - started), madeMB = made }
end

local function BackpackFrame()
    if ContainerFrameCombinedBags and ContainerFrameCombinedBags:IsShown() then return ContainerFrameCombinedBags end
    for i = 1, NUM_CONTAINER_FRAMES or 13 do
        local frame = _G["ContainerFrame" .. i]
        if frame and frame:IsShown() and frame.GetBagID and frame:GetBagID() == 0 then return frame end
    end
end

function Hitch.Backpack()
    if InCombatLockdown() then
        ns.Print("Not in combat.")
        return
    end
    if CloseAllBags then pcall(CloseAllBags) end
    local out = {}
    ns.Print("Timing the backpack's opening, step by step. Hands off for a few seconds.")
    C_Timer.After(0.5, function()
        Timed("open the backpack", OpenBackpack, out)
        C_Timer.After(0.5, function()
            local frame = BackpackFrame()
            local steps = {}
            local function Add(name, call) steps[#steps + 1] = { name, call } end
            Add("IsAccountSecured", function() return IsAccountSecured and IsAccountSecured() end)
            Add("GetContainerNumSlots(0)", function() return C_Container.GetContainerNumSlots(0) end)
            if frame then
                local function Method(name)
                    if frame[name] then Add(name, function() frame[name](frame) end) end
                end
                Method("UpdateItemSlots")
                Add("hide and show the frame", function() frame:Hide(); frame:Show() end)
                Method("UpdateName")
                Method("UpdateBackground")
                Method("UpdateMiscellaneousFrames")
                Method("UpdateFrameSize")
                Method("UpdateItemLayout")
                Method("Update")
                Method("UpdateItems")
                Method("UpdateSearchBox")
                Method("UpdateMoneyFrame")
                Method("UpdateCooldowns")
                Add("CheckUpdateDynamicContents (tracker marked)", function()
                    if BackpackTokenFrame and BackpackTokenFrame.MarkDirty then BackpackTokenFrame:MarkDirty() end
                    frame:CheckUpdateDynamicContents()
                end)
            end
            if UpdateContainerFrameAnchors then Add("UpdateContainerFrameAnchors", UpdateContainerFrameAnchors) end
            if BackpackTokenFrame and BackpackTokenFrame.Update then
                Add("currency tracker Update", function() BackpackTokenFrame:Update() end)
            end
            if BagItemSearchBox then
                Add("search box hide and show", function() BagItemSearchBox:Hide(); BagItemSearchBox:Show() end)
            end
            if ContainerFrameSettingsManager and ContainerFrameSettingsManager.CheckBagSetup then
                Add("bag setup check", function()
                    ContainerFrameSettingsManager:MarkBagsShownDirty()
                    ContainerFrameSettingsManager:CheckBagSetup()
                end)
            end
            local index = 0
            local function Next()
                index = index + 1
                local step = steps[math.floor((index + 1) / 2)]
                if not step or InCombatLockdown() then
                    if CloseAllBags then pcall(CloseAllBags) end
                    ns.db.hitchBackpack = { date = date and date("%Y-%m-%d %H:%M") or "", version = ns.VERSION,
                        found = frame and (frame:GetName() or "?") or "none", steps = out }
                    ns.Print("Backpack timing done (" .. #out .. " timings). /reload so it is saved.")
                    for _, entry in ipairs(out) do
                        if entry.ms >= 20 then ns.Print(string.format("  %s: %.0f ms", entry.name, entry.ms)) end
                    end
                    return
                end
                Timed(step[1], step[2], out)
                C_Timer.After(0.3, Next)
            end
            Next()
        end)
    end)
end

-- ---------------------------------------------------------------------------------------------
-- /kb hitch gamepad: every step of building the backpack was fast (0.3.8), so the time is in
-- the way it is opened: OpenBackpack -> ToggleBag(0) -> ToggleBag_Individual, which (unlike
-- OpenBag, the other bags' way, 2-5 ms) asks CanAutoSetGamePadCursorControl(true) and may call
-- SetGamePadCursorControl(true). This times that question alone, the backpack opened both
-- ways, and notes the gamepad settings.
-- ---------------------------------------------------------------------------------------------
function Hitch.Gamepad()
    if InCombatLockdown() then
        ns.Print("Not in combat.")
        return
    end
    if CloseAllBags then pcall(CloseAllBags) end
    local out = {}
    local cvars = {}
    for _, name in ipairs({ "GamePadEnable", "GamePadCursorAutoEnable", "GamePadCursorAutoDisableJump",
        "GamePadCursorAutoDisableSticks", "GamePadCursorForTargeting" }) do
        local ok, value = pcall(GetCVar, name)
        cvars[name] = ok and value or "?"
    end
    local steps = {
        { "CanAutoSetGamePadCursorControl(true)", function() return CanAutoSetGamePadCursorControl(true) end },
        { "CanAutoSetGamePadCursorControl(true)", function() return CanAutoSetGamePadCursorControl(true) end },
        { "CanAutoSetGamePadCursorControl(true)", function() return CanAutoSetGamePadCursorControl(true) end },
        { "OpenBag(0): backpack, the other bags' way", function() OpenBag(0) end },
        { "CloseAllBags", function() CloseAllBags() end },
        { "ToggleBag(0): backpack, the slow way", function() ToggleBag(0) end },
        { "CloseAllBags", function() CloseAllBags() end },
        { "OpenBag(0) again", function() OpenBag(0) end },
        { "CloseAllBags", function() CloseAllBags() end },
        { "ToggleBag(0) again", function() ToggleBag(0) end },
        { "CloseAllBags", function() CloseAllBags() end },
    }
    ns.Print("Timing the gamepad question and the two ways the backpack opens. Hands off for a few seconds.")
    local index = 0
    local function Next()
        index = index + 1
        local step = steps[index]
        if not step or InCombatLockdown() then
            if CloseAllBags then pcall(CloseAllBags) end
            ns.db.hitchGamepad = { date = date and date("%Y-%m-%d %H:%M") or "", version = ns.VERSION,
                cvars = cvars, steps = out }
            ns.Print("Gamepad timing done. /reload so it is saved.")
            for _, entry in ipairs(out) do ns.Print(string.format("  %s: %.1f ms", entry.name, entry.ms)) end
            return
        end
        Timed(step[1], step[2], out)
        C_Timer.After(1.5, Next)
    end
    C_Timer.After(0.5, Next)
end

-- (for the tests) the frames that watch
function Hitch.Probe() return probe end
function Hitch.Tester() return tester end

ns.Hitch = Hitch

SLASH_KEEPBAG1 = "/keepbag"
SLASH_KEEPBAG2 = "/kb"
SlashCmdList.KEEPBAG = function(message)
    local command, rest = (message or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if command == "" then
        ns.Window.Toggle()
    elseif command == "sort" then
        ns.Window.Sort()
        ns.Window.Show()
    elseif command == "sortjunk" then
        ns.JunkSort.Click()
        ns.Window.Show()
    elseif command == "bank" then
        ns.BankWindow.Toggle()
    elseif command == "forgetbank" then
        -- Another character's bank copy, by name (with " - realm" when two share a name)
        local found, several
        for _, entry in ipairs(ns.Bags.BankCharacters()) do
            if not entry.me and (entry.key:lower() == rest or entry.name:lower() == rest) then
                several = found ~= nil
                found = entry
            end
        end
        if rest == "" then
            ns.Print("Say whose: /kb forgetbank NAME (a character on the list beside the Bank button).")
        elseif several then
            ns.Print("More than one character is called that: add the realm, /kb forgetbank NAME - REALM.")
        elseif found and ns.Bags.ForgetBank(found.key) then
            ns.Print(found.name .. "'s bank is off the list. It comes back when that character visits a banker.")
        else
            ns.Print("No other character's bank is kept under that name.")
        end
    elseif command == "guild" then
        ns.GuildWindow.Toggle()
    elseif command == "gold" then
        if rest == "reset" then ns.Gold.Reset() else ns.GoldWindow.Toggle() end
    elseif command == "options" or command == "config" then
        ns.Options.Toggle()
    elseif command == "minimap" then
        ns.settings.minimapButton = not ns.settings.minimapButton
        ns.Fire("SETTINGS")
    elseif command == "hitch" and rest == "test" then
        Hitch.Test()
    elseif command == "hitch" and rest == "parts" then
        Hitch.Parts()
    elseif command == "hitch" and rest == "backpack" then
        Hitch.Backpack()
    elseif command == "hitch" and rest == "gamepad" then
        Hitch.Gamepad()
    elseif command == "hitch" then
        Hitch.Toggle()
    elseif command == "marks" then
        ns.settings.marks = ns.settings.marks == "pictures" and "corners" or "pictures"
        ns.Fire("SETTINGS")
        ns.Print(ns.settings.marks == "corners"
            and "Marks: the corners. Orange is junk, green protected, blue pinned, yellow a quest leftover. /kb marks brings the pictures back."
            or "Marks: the pictures (coin, shield, padlock). /kb marks brings the corners back.")
    elseif command == "columns" and tonumber(rest) then
        ns.Window.SetColumns(tonumber(rest))
    elseif ns.Plugins.commands[command] then
        -- (a command of one of Keepbag's extra parts: Plugins.lua)
        ns.Plugins.Call(ns.Plugins.commands[command], rest)
    elseif command == "selljunk" then
        ns.Print("Selling junk is a part of its own now: tick \"Keepbag: Junk Seller\" in the game's AddOns list to have it back.")
    else
        for _, line in ipairs(HELP) do ns.Print(line) end
        for _, line in ipairs(ns.Plugins.help) do ns.Print(line) end
    end
end
