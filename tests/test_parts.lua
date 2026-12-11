-- 0.11.0: Keepbag with its extra parts switched off in the game's AddOns list (none loaded
-- here). Nothing of them is left in Keepbag itself: no selling, no tick boxes for it, no button,
-- and the old command says where the feature went.
local T = { parts = {} }

function T.before()
    Stub.item(9201, { name = "Broken Fang", quality = 0, sell = 10 })
    Stub.bags[0] = { size = 4 }
end

local function Said(text)
    for _, line in ipairs(Stub.chat) do
        if tostring(line):find(text, 1, true) then return true end
    end
    return false
end

function T.run(ns)
    local check = Stub.check
    local function eq(a, b, what) check(a == b, what .. ": " .. tostring(a) .. " ~= " .. tostring(b)) end
    Stub.fire("PLAYER_LOGIN")
    Stub.fire("PLAYER_ENTERING_WORLD")
    Stub.advance(2)
    check(Stub.parts.Keepbag_JunkSeller == nil and Stub.parts.Keepbag_QuestJunk == nil, "(no part is loaded)")
    check(ns.Sell == nil, "Keepbag itself holds no seller")
    eq(#ns.Plugins.options + #ns.Plugins.buttons + #ns.Plugins.marks, 0, "nothing is added to it")

    -- A vendor opens with the old setting on: nothing is sold
    ns.settings.sellJunk = true
    Stub.put(0, 1, 9201, 3)
    Stub.fire("BAG_UPDATE", 0)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    Stub.openMerchant()
    Stub.advance(3)
    eq(#Stub.sold, 0, "with the seller off nothing is sold, whatever the setting says")
    Stub.chat = {}
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(1)
    eq(#Stub.sold, 0, "/kb selljunk sells nothing")
    check(Said("Keepbag: Junk Seller"), "and says which part to switch on")
    Stub.closeMerchant()
    Stub.advance(2) -- (the bags a vendor opened close a moment after it)

    -- The options show no tick box for it, and the junk rules have moved up
    ns.Options.Show("general")
    local found = {}
    for _, frame in ipairs(Stub.frames) do
        local text = frame.text or (frame.label and frame.label.text)
        if text then found[text] = true end
    end
    check(not found["Sell junk when a vendor opens"] and not found["Sell 12 stacks at a time"], "no tick boxes for selling")
    check(found["Gear I can't use is junk"], "(the junk rules are still there)")

    -- The bag window has no button of a part
    ns.Window.Show()
    Stub.advance(1)
    check(next(ns.Window.pluginButtons) == nil, "no part's button in the bag window")

    -- A part that fails doesn't break the bags
    Stub.chat = {}
    KeepbagAPI.AddMark({ key = "broken", test = function() error("oops") end })
    KeepbagAPI.AddButton({ key = "broken", texture = "x", click = function() error("bang") end, state = function() return true, true end })
    Stub.advance(1)
    check(ns.Window.IsShown(), "a part whose mark fails leaves the window standing")
    check(Said("error") and Said("oops"), "the failure is said once in chat")
    local button = ns.Window.pluginButtons.broken
    check(button ~= nil, "(its button is there)")
    button.scripts.OnClick(button, "LeftButton")
    check(Said("bang"), "a failing click is reported, not thrown")
    check(not KeepbagAPI.AddMark({ key = "broken", test = function() end }), "a second mark of the same name is refused")
end

return T
