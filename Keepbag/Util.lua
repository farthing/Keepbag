-- Keepbag: helpers shared by every file. Nothing here creates frames, so the logic can run
-- outside the game (tests\run_tests.py).
local ADDON, ns = ...
ns.ADDON = ADDON or "Keepbag"
ns.VERSION = "0.10.20"

local Util = {}
ns.Util = Util

-- ---------------------------------------------------------------------------------------------
-- Messages between files: ns.On("NAME", fn) listens, ns.Fire("NAME", ...) tells every listener.
-- A listener that fails is reported and the others still run.
--   INIT     the saved data is ready (PLAYER_LOGIN)
--   BAGS     what is in the bags changed
--   MARKS    an item was protected, unprotected, marked as junk or not, pinned or unpinned
--   MERCHANT a vendor window opened or closed (argument: true when open)
--   SETTINGS an option changed
--   WORLD    the character entered the world (PLAYER_ENTERING_WORLD)
--   THEME    the colours changed
--   GOLD     the loot tracking changed (something looted, or started again)
-- ---------------------------------------------------------------------------------------------
local listeners = {}

function ns.On(name, fn)
    listeners[name] = listeners[name] or {}
    table.insert(listeners[name], fn)
end

function ns.Fire(name, ...)
    for _, fn in ipairs(listeners[name] or {}) do
        local ok, err = pcall(fn, ...)
        if not ok then
            ns.Print("|cffff5555error|r in " .. name .. ": " .. tostring(err))
            if geterrorhandler then geterrorhandler()(err) end
        end
    end
end

function ns.Print(text)
    local frame = DEFAULT_CHAT_FRAME
    if frame then frame:AddMessage("|cff4fc2f7Keepbag|r: " .. tostring(text)) end
end

-- ---------------------------------------------------------------------------------------------
-- Items
-- ---------------------------------------------------------------------------------------------
-- The item's number from a link ("|Hitem:12345:..."), or nil
function Util.LinkID(link)
    if type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%-?%d+)"))
end

-- The name a mark is kept under. A mark is for a kind of item, not one copy: every copy of
-- it carries the mark. Items with a random "of the ..." ending are told apart by that
-- ending (the link's seventh number), so protecting one "of the Bear" leaves the "of the
-- Eagle" of the same item free to sell. The other numbers of a link (enchant, gems, the
-- character's level when it dropped ...) are left out on purpose: enchanting a protected
-- piece, or levelling up, must not lose its mark.
function Util.ItemKey(link, itemID)
    itemID = itemID or Util.LinkID(link)
    if not itemID then return nil end
    local suffix
    if type(link) == "string" then
        local body = link:match("item:([%-%d:]*)")
        if body then
            local fields, i = {}, 0
            for value in (body .. ":"):gmatch("([^:]*):") do
                i = i + 1
                fields[i] = value
            end
            suffix = tonumber(fields[7])
        end
    end
    if suffix and suffix ~= 0 then
        return itemID .. ":" .. suffix
    end
    return tostring(itemID)
end

-- A copy of a list
function Util.Copy(list)
    local out = {}
    for i, value in ipairs(list) do out[i] = value end
    return out
end
