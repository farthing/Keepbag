-- Keepbag: what its own extra parts build on (0.11.0).
--
-- A part of Keepbag that not everyone wants is an addon of its own beside this one (the owner:
-- "build it as an entire sub section of the bag addon, separate and below the main keepbag
-- addon. so it can fully be disabled instead of only relying on the settings", as SilverDragon
-- has History and Map Overlays). The parts are the folders beside this one: Keepbag_JunkSeller
-- (selling the junk at a vendor; it was Keepbag's own Sell.lua until 0.11.0) and
-- Keepbag_QuestJunk (leftover quest items). The rule for what becomes a part: anything that
-- takes items out of the bags for good. Such a part can't see this addon's own tables, so
-- what it needs is here, in the one global table KeepbagAPI:
--
--   KeepbagAPI.On(name, fn)        listen to Keepbag's messages (Util.lua has the list)
--   KeepbagAPI.Ready()             whether the saved data is loaded (after "INIT")
--   KeepbagAPI.Slots()             the bags' slots as the window reads them: { key, bag, slot,
--                                  kind, item = { id, link, key, count, quality, class, quest,
--                                  protected, junk, noValue, locked, name } or nil }
--   KeepbagAPI.Bags()              the numbers of the bags the bag window shows
--   KeepbagAPI.KEYRING             the keyring's number among them
--   KeepbagAPI.ItemKey(link, id)   the key Keepbag files an item's marks under
--   KeepbagAPI.IsProtected(key)    whether an item (its key) carries the shield
--   KeepbagAPI.AtMerchant()        whether a vendor is open
--   KeepbagAPI.Setting(name)       one of Keepbag's own settings, as saved
--   KeepbagAPI.MoneyText(copper)   an amount as Keepbag writes it
--   KeepbagAPI.Print(text)         a line in chat, under Keepbag's name
--   KeepbagAPI.AddCommand(word, fn, help)
--                                  "/kb word rest" runs fn(rest); help is its line in /kb help
--   KeepbagAPI.AddOption(spec)     a tick box under Options > General > Junk, shown only while
--                                  the part is loaded: setting (one of Keepbag's settings, so a
--                                  choice made before the part was split off is kept), label,
--                                  tooltip
--   KeepbagAPI.AddMark(spec)       a mark of the part's own on the items:
--                                    key    a name for it
--                                    point  where on the cell ("TOP", "RIGHT" ...; "TOP")
--                                    size   in the cell's units (14)
--                                    test   function(slot, where) -> a picture's path to show
--                                           it on this slot (and r, g, b to colour it), nil
--                                           to show none; where is "bags", "bank" or "guild".
--                                           Or the name of one of Keepbag's corner marks,
--                                           "quest" or "check": drawn as its own are
--   KeepbagAPI.CornerMarks()       whether the marks are the corners (not the pictures)
--   KeepbagAPI.AddButton(spec)     a button in the bag window's first row, after Junk:
--                                    key      a name for it
--                                    texture  its picture
--                                    mark     the name of one of Keepbag's corner marks
--                                             ("quest"): shown in place of texture while the
--                                             corners are the marks
--                                    corner   a small second picture at its lower right, or nil
--                                    state    function() -> shown, enabled
--                                    tooltip  function(tooltip): adds its lines
--                                    click    function(mouse): runs inside the click itself
--                                             (what the game allows only on a click works)
--   KeepbagAPI.Redraw()            marks or a button's state changed: draw the windows again
--
-- A part's function that fails is reported once in chat and otherwise ignored: a broken part
-- must not break the bags.
local _, ns = ...

local Plugins = { marks = {}, buttons = {}, commands = {}, help = {}, options = {} }
ns.Plugins = Plugins

local API = {}
KeepbagAPI = API
API.VERSION = 1 -- goes up when something here changes what it means

function API.Version() return ns.VERSION end
function API.On(name, fn)
    if type(name) == "string" and type(fn) == "function" then ns.On(name, fn) end
end
function API.Ready() return ns.db ~= nil end
function API.Print(text) ns.Print(text) end
function API.Slots()
    if not ns.db or not ns.Bags then return {} end
    return ns.Bags.Read("bags")
end
function API.Bags()
    return ns.Bags and ns.Bags.List("bags") or {}
end
API.KEYRING = ns.Bags and ns.Bags.KEYRING
function API.ItemKey(link, id) return ns.Util.ItemKey(link, id) end
function API.IsProtected(itemKey)
    return ns.db ~= nil and itemKey ~= nil and ns.Data.IsProtected(itemKey) and true or false
end
function API.CornerMarks() return ns.Look.CornerMarks() end
function API.AtMerchant() return ns.atMerchant and true or false end
function API.Setting(name)
    return ns.settings and ns.settings[name]
end
function API.MoneyText(copper)
    return ns.Window and ns.Window.MoneyText and ns.Window.MoneyText(copper) or (tostring(copper) .. "c")
end
function API.Redraw() ns.Fire("PLUGIN") end

local function Named(list, key)
    for _, spec in ipairs(list) do
        if spec.key == key then return true end
    end
    return false
end

function API.AddMark(spec)
    if type(spec) ~= "table" or type(spec.key) ~= "string" or type(spec.test) ~= "function" then return false end
    if Named(Plugins.marks, spec.key) then return false end
    table.insert(Plugins.marks, spec)
    ns.Fire("PLUGIN")
    return true
end

function API.AddButton(spec)
    if type(spec) ~= "table" or type(spec.key) ~= "string" or type(spec.click) ~= "function" then return false end
    if Named(Plugins.buttons, spec.key) then return false end
    table.insert(Plugins.buttons, spec)
    ns.Fire("PLUGIN")
    return true
end

function API.AddCommand(word, fn, help)
    if type(word) ~= "string" or type(fn) ~= "function" or Plugins.commands[word] then return false end
    Plugins.commands[word] = fn
    if type(help) == "string" then table.insert(Plugins.help, help) end
    return true
end

function API.AddOption(spec)
    if type(spec) ~= "table" or type(spec.setting) ~= "string" or type(spec.label) ~= "string" then return false end
    for _, other in ipairs(Plugins.options) do
        if other.setting == spec.setting then return false end
    end
    table.insert(Plugins.options, spec)
    return true
end

-- Runs a part's function. Returns ok and what it returned; a failure is said once per message.
local said = {}
function Plugins.Call(fn, ...)
    if type(fn) ~= "function" then return false end
    local results = { pcall(fn, ...) }
    if not results[1] then
        local message = tostring(results[2])
        if not said[message] then
            said[message] = true
            ns.Print("|cffff5555error|r in a part of Keepbag: " .. message)
        end
        return false
    end
    return unpack(results)
end
