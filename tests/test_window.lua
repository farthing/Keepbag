-- The whole addon in the stand-in game: the window, the modes, the marks, the vendor guards
-- and opening with the bag key.
local T = {}

function T.before()
    Stub.item(1001, { name = "Sword of Testing", quality = 3, class = 2, level = 30 })
    Stub.item(1002, { name = "Linen Cloth", quality = 1, class = 7 })
    Stub.item(1003, { name = "Broken Tooth", quality = 0, class = 15 })
    Stub.item(1004, { name = "Boots", quality = 2, class = 4, level = 20 })
    Stub.item(1005, { name = "Bread", quality = 1, class = 0 })
    Stub.bags[0] = { size = 8 }
    Stub.bags[1] = { size = 4 }
    Stub.put(0, 1, 1002, 20)
    Stub.put(0, 3, 1003, 2)
    Stub.put(0, 4, 1001)
    Stub.put(1, 2, 1004)
    Stub.put(0, 6, 1005, 5)
end

local function IdAt(Window, cell)
    local entry = Window.Cells()[cell]
    return entry and entry.slot and entry.slot.item and entry.slot.item.id
end

function T.run(ns)
    local check = Stub.check
    Stub.fire("PLAYER_LOGIN")
    Stub.advance(0)
    local Window, Data = ns.Window, ns.Data

    -- Every slot has its button before the window ever opens
    check(Window.ButtonOf("0:1") ~= nil and Window.ButtonOf("1:4") ~= nil, "buttons made at login")
    check(Window.ButtonOf("0:1"):GetParent():GetID() == 0, "a button's parent carries its bag")
    check(Window.ButtonOf("1:2"):GetID() == 2, "a button carries its slot")

    -- The bag key opens Keepbag (the game's toggle is followed, not replaced)
    ToggleAllBags()
    Stub.advance(0)
    check(Window.IsShown(), "bag key opens the window")
    check(Stub.calls.ToggleAllBags == 1, "the game's own function still ran")
    check(#Window.Cells() == 12, "one cell per slot: " .. #Window.Cells())
    -- A toggle that opens the game's bags on the way is still one toggle
    ToggleAllBags()
    Stub.advance(0)
    check(not Window.IsShown(), "second press closes it")
    ToggleAllBags()
    Stub.advance(0)

    -- Bag order, as the game shows its bags: the backpack's 8 slots, then bag 1's 4
    check(IdAt(Window, 1) == 1002 and IdAt(Window, 2) == nil and IdAt(Window, 3) == 1003
        and IdAt(Window, 4) == 1001 and IdAt(Window, 6) == 1005 and IdAt(Window, 10) == 1004, "bag order")
    check(Window.Cells()[9].slot.key == "1:1", "bag 1 follows the backpack")
    -- Sort is the game's own Clean Up Bags
    Window.Sort()
    check(Stub.calls.SortBags == 1, "Sort calls the game's Clean Up Bags")
    check(IdAt(Window, 4) == 1001, "and the window itself doesn't reorder")
    -- The tooth is grey: junk, marked with the coin
    check(Window.Cover("0:3").junk:IsShown(), "grey item shows the junk coin")
    check(not Window.Cover("0:1").junk:IsShown(), "cloth is not junk")
    -- Without a mode the covers let the clicks through to the game's buttons
    check(not Window.Cover("0:4").mouse, "covers don't take clicks without a mode")

    -- Protect mode: click the sword
    Window.SetMode("protect")
    local cover = Window.Cover("0:4")
    cover:Click("LeftButton")
    Stub.advance(0)
    check(Data.IsProtected("1001"), "sword protected")
    check(cover.protected:IsShown(), "shield shown")
    Window.SetMode("protect") -- off again
    check(Window.Mode() == nil, "pressing the mode again turns it off")

    -- Junk mode: mark the cloth as junk, keep the tooth
    Window.SetMode("junk")
    Window.Cover("0:1"):Click("LeftButton")
    Window.Cover("0:3"):Click("LeftButton")
    Stub.advance(0)
    check(Data.IsJunk("1002", 1), "cloth marked as junk")
    check(not Data.IsJunk("1003", 0), "tooth kept")
    check(Window.Cover("0:1").junk:IsShown() and not Window.Cover("0:3").junk:IsShown(), "coins follow")
    -- A protected item can't be junk
    Window.Cover("0:4"):Click("LeftButton")
    check(not Data.IsJunk("1001", 3), "protected sword can't be junk")
    check(Stub.chat[#Stub.chat]:find("protected"), "says why")
    Window.SetMode(nil)

    -- Pin mode: the bread to cell 1
    Window.SetMode("pin")
    Window.Cover("0:6"):Click("LeftButton")
    check(select(2, Window.Mode()) == "1005", "bread picked")
    Window.Cover("0:1"):Click("LeftButton") -- the cloth's cell, cell 1
    Stub.advance(0)
    check(Data.Pins()["1005"] == 1, "bread pinned to cell 1")
    check(IdAt(Window, 1) == 1005, "bread in cell 1")
    check(Window.Cover("0:6").pin:IsShown(), "pin mark shown")
    check(IdAt(Window, 2) == 1002 and IdAt(Window, 5) == 1001, "the rest flows round the pin in bag order")
    Window.SetMode(nil)

    -- The bread is eaten: its cell stays kept for it
    Stub.bags[0][6] = nil
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(0)
    local cells = Window.Cells()
    check(cells[1] and cells[1].ghost == "1005", "kept cell for the bread")
    -- Right-clicking a kept cell unpins it, without a mode
    Window.ClickCell(1, nil, "RightButton")
    Stub.advance(0)
    check(Data.Pins()["1005"] == nil, "kept cell right-clicked: unpinned")
    check(not (Window.Cells()[1] and Window.Cells()[1].ghost), "kept cell gone")
    Data.Pin("1005", 1)
    Stub.advance(0)

    -- At a vendor: a right click on the protected sword is stopped by its cover
    Stub.openMerchant()
    Stub.advance(0)
    cover = Window.Cover("0:4")
    check(cover.mouse, "the protected item's cover takes clicks at a vendor")
    check(not Window.Cover("1:2").mouse, "an unprotected item's doesn't")
    check(cover.passThroughButtons == "LeftButton", "left clicks pass through the guard")
    cover:Click("RightButton")
    check(#Stub.sold == 0, "nothing sold")
    check(Stub.chat[#Stub.chat]:find("protected"), "says it is protected")

    -- Sold some other way (the game's bags, another addon): bought back at once
    C_Container.UseContainerItem(0, 4)
    Stub.advance(0)
    check(#Stub.sold == 1 and #Stub.boughtBack == 1, "sold, then bought back")
    check(Stub.chat[#Stub.chat]:find("bought it back"), "chat says so")
    -- An unprotected item sells as normal and stays sold
    C_Container.UseContainerItem(0, 1)
    Stub.advance(0)
    check(#Stub.sold == 2 and #Stub.boughtBack == 1, "cloth sold, not bought back")
    -- Protecting something already sold before doesn't buy it back
    Data.SetProtected("1002", true)
    Stub.fire("MERCHANT_UPDATE")
    check(#Stub.boughtBack == 1, "earlier sale left alone")
    Stub.closeMerchant()
    Stub.advance(0)
    check(not Window.Cover("0:4").mouse, "guard off away from the vendor")
    check(Window.Cover("0:4").passThroughButtons == "", "and the pass-through is taken off")
    check(Window.IsShown(), "opened by the player before the vendor: stays open after it")
    -- Opened by the vendor: closes with it
    Window.Hide()
    Stub.openMerchant()
    Stub.advance(0)
    check(Window.IsShown(), "a vendor opens the window")
    Stub.closeMerchant()
    Stub.advance(0)
    check(not Window.IsShown(), "and closes it again")
    ToggleAllBags()
    Stub.advance(0)

    -- In combat the cells are not moved; after combat they are
    Stub.lockdown = true
    Stub.put(1, 4, 1002, 3)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(0)
    Stub.lockdown = false
    Stub.fire("PLAYER_REGEN_ENABLED")
    Stub.advance(0)
    check(Window.IsShown(), "still open after combat")

    -- Columns
    ns.Window.SetColumns(30)
    check(ns.settings.columns == 24, "columns kept to 24 at most")
    SlashCmdList.KEEPBAG("columns 8")
    check(ns.settings.columns == 8, "slash command sets columns")

    -- Switched off: the bag key no longer opens it
    ns.settings.takeOver = false
    Window.Hide()
    ToggleAllBags()
    Stub.advance(0)
    check(not Window.IsShown(), "take-over off: bag key leaves Keepbag alone")
end

return T
