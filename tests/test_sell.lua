-- 0.10.12: selling the junk (Sell.lua). Everything with Keepbag's junk coin and a price is sold
-- at a vendor: on /kb selljunk, or by itself when a vendor opens with the option on. Protected
-- items, greys the player keeps and greys nobody buys stay.
local T = {}

function T.before()
    Stub.item(9101, { name = "Broken Fang", quality = 0, sell = 10 })
    Stub.item(9102, { name = "Cracked Shell", quality = 0, sell = 300 })
    Stub.item(9103, { name = "Worthless Dust", quality = 0, sell = 0, noValue = true })
    Stub.item(9104, { name = "Lucky Pebble", quality = 0, sell = 7 })       -- a grey the player keeps
    Stub.item(9105, { name = "Spare Buckler", quality = 2, sell = 900, class = 4 }) -- marked as junk
    Stub.item(9106, { name = "Old Token", quality = 0, sell = 4 })          -- grey, but protected
    Stub.item(9110, { name = "Linen Cloth", quality = 1, sell = 13, class = 7 })
    Stub.item(9111, { name = "Fine Ring", quality = 2, sell = 5000, class = 4 })
    Stub.bags[0] = { size = 10 }
    Stub.bags[1] = { size = 4 }
end

local function Fill()
    for bag = 0, 1 do
        for slot = 1, Stub.bags[bag].size do Stub.bags[bag][slot] = nil end
    end
    Stub.put(0, 1, 9110, 20)
    Stub.put(0, 2, 9101, 3)  -- junk, 30
    Stub.put(0, 3, 9102, 1)  -- junk, 300
    Stub.put(0, 4, 9103, 1)  -- grey nobody buys
    Stub.put(0, 5, 9104, 1)  -- kept grey
    Stub.put(0, 6, 9105, 1)  -- marked junk, 900
    Stub.put(0, 7, 9106, 1)  -- protected grey
    Stub.put(0, 8, 9111, 1)
    Stub.put(1, 2, 9101, 5)  -- junk, 50
    Stub.fire("BAG_UPDATE", 0)
    Stub.fire("BAG_UPDATE", 1)
    Stub.fire("BAG_UPDATE_DELAYED")
    Stub.advance(1)
end

local function Has(bag, slot) return Stub.bags[bag][slot] ~= nil end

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
    local Sell = Stub.parts.Keepbag_JunkSeller.Sell
    check(Sell ~= nil, "the seller is there")
    eq(ns.settings.sellJunk, false, "selling by itself is off until switched on")

    Fill()
    local function Key(slot) return ns.Util.ItemKey(Stub.bags[0][slot].link) end
    ns.Data.ToggleJunk(Key(5), 0, nil)      -- the pebble: a grey that is kept
    ns.Data.ToggleJunk(Key(6), 2, nil)      -- the buckler: marked as junk
    ns.Data.SetProtected(Key(7), true)      -- the token: protected
    Stub.advance(1)

    -- What would be sold
    local list, total = Sell.List()
    eq(#list, 4, "four junk stacks to sell")
    eq(total, 30 + 300 + 900 + 50, "what they come to")

    -- No vendor: nothing happens, and it says why
    Stub.chat = {}
    check(Sell.Run() == false, "no sale away from a vendor")
    check(Said("Open a vendor first"), "and it says so")
    check(Has(0, 2), "nothing sold")

    -- A vendor with the option off: nothing is sold by itself
    Stub.sold = {}
    Stub.openMerchant()
    Stub.advance(3)
    eq(#Stub.sold, 0, "the option off: a vendor opening sells nothing")

    -- /kb selljunk at the vendor
    Stub.chat = {}
    SlashCmdList.KEEPBAG("selljunk")
    Stub.advance(3)
    eq(#Stub.sold, 4, "/kb selljunk sells the four stacks")
    check(not Has(0, 2) and not Has(0, 3) and not Has(0, 6) and not Has(1, 2), "the junk is gone")
    check(Has(0, 1) and Has(0, 8), "what isn't junk stays")
    check(Has(0, 4), "a grey nobody buys stays")
    check(Has(0, 5), "a grey the player keeps stays")
    check(Has(0, 7), "a protected grey stays")
    check(Said("Sold 4 junk stacks for"), "chat says what was sold")
    check(not Sell.Running(), "the sale is over")
    Stub.chat = {}
    check(Sell.Run() == false, "nothing left to sell")
    check(Said("no junk in your bags to sell"), "and it says so")
    Stub.closeMerchant()
    Stub.advance(1)

    -- The option on: a vendor opening sells the junk
    ns.settings.sellJunk = true
    Fill()
    Stub.sold = {}
    Stub.chat = {}
    Stub.openMerchant()
    Stub.advance(3)
    eq(#Stub.sold, 4, "the option on: the vendor opening sells the junk")
    check(Has(0, 5) and Has(0, 7) and Has(0, 4), "and only the junk")
    check(Said("Sold 4 junk stacks for"), "chat says so")
    Stub.closeMerchant()
    Stub.advance(1)

    -- A vendor with nothing to sell says nothing
    Stub.chat = {}
    Stub.openMerchant()
    Stub.advance(3)
    eq(#Stub.chat, 0, "nothing to sell: nothing said")
    Stub.closeMerchant()
    Stub.advance(1)

    -- A vendor that takes nothing: it gives up and says so
    Fill()
    local use = C_Container.UseContainerItem
    C_Container.UseContainerItem = function() end
    Stub.chat = {}
    Stub.openMerchant()
    Stub.advance(10)
    check(not Sell.Running(), "it gives up on a vendor that takes nothing")
    check(Said("not sold"), "and says what is left")
    C_Container.UseContainerItem = use
    Stub.closeMerchant()
    Stub.advance(1)

    -- The vendor closed mid-sale: it stops
    Fill()
    C_Container.UseContainerItem = function() end
    Stub.openMerchant()
    Stub.advance(1)
    check(Sell.Running(), "(a sale under way)")
    Stub.closeMerchant()
    Stub.advance(1)
    check(not Sell.Running(), "closing the vendor ends the sale")
    C_Container.UseContainerItem = use
    ns.settings.sellJunk = false

    -- The option is on the options' General page
    ns.Options.Show()
    Stub.advance(1)
    local found = false
    for _, frame in ipairs(Stub.frames) do
        if frame.text == "Sell junk when a vendor opens" or (frame.label and frame.label.text == "Sell junk when a vendor opens") then found = true end
    end
    check(found, "the tick box is on the options")
end

return T
