-- 0.6.3: the bag window opened for the first time in combat. The buttons are only moved out of
-- combat, so before this they had never been put in their cells and the window showed its frame
-- with no slots (the owner: "the outer frame loads but no slots or items"). Now they are laid out
-- at login and after every change, with the window closed.
local T = {}

function T.before()
    Stub.item(1001, { name = "Sword of Testing", quality = 3, class = 2 })
    Stub.bags[0] = { size = 8 }
    Stub.bags[1] = { size = 4 }
    Stub.put(0, 2, 1001)
end

local function Placed(button)
    return button and #button.points > 0 and button:IsShown()
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.advance(0)
    local Window = ns.Window

    -- Combat starts before the bags were ever opened this session
    Stub.lockdown = true
    ToggleAllBags()
    Stub.advance(0)
    check(Window.IsShown(), "the window opens in combat")
    check(Placed(Window.ButtonOf("0:1")) and Placed(Window.ButtonOf("1:4")), "every slot is already in its cell")
    check(Window.BackOf(12) and Window.BackOf(12):IsShown(), "and the cells behind them are drawn")
    Window.Hide()
    Stub.lockdown = false
    Stub.fire("PLAYER_REGEN_ENABLED")
    Stub.advance(0)

    -- A bag put on out of combat, with the window closed: laid out before the next opening
    Stub.bags[2] = { size = 6 }
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
    Window.Prepare() -- (the game's bag-change event does this; called here in case the stand-in doesn't)
    Stub.lockdown = true
    ToggleAllBags()
    Stub.advance(0)
    check(Placed(Window.ButtonOf("2:6")), "a new bag's slots are in place for an opening in combat")
    Stub.lockdown = false
end

return T
