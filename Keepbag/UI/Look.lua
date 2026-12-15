-- Keepbag: how it looks. The building blocks of the screens (panels, buttons, toggles, tabs, a
-- tick box, a slider, a drop-down list, a text box, the sizing corner, a title bar) and the
-- looks and colours they are drawn in.
--
-- This is Keepnet's look engine (Keepnet\UI\Widgets.lua: the same author's fishing addon, MIT),
-- taken over whole so that Keepbag offers the same looks, colours, accents, fonts and
-- settings, under the same names and with the same defaults: a player who knows Keepnet's
-- Appearance tab finds the same choices here. The pieces Keepnet has and Keepbag doesn't use
-- (the sortable table and its column headings, the item button, the pop-up menu, bar
-- fillings) were left out. The extra pieces Keepbag needs are at the end: the
-- toggle, the text box with a placeholder, the sizing corner, the title bar and moving a
-- window. The comments are Keepnet's, with Keepbag's name where it fits.
-- Built from plain frames so they don't depend on game templates that differ between client
-- versions.
--   "THEME"  the colours changed; screens redraw what they coloured themselves
local addonName, ns = ...

local W = {}
ns.Look = W

local FLAT = "Interface\\Buttons\\WHITE8x8"
local MEDIA = "Interface\\AddOns\\" .. addonName .. "\\Media\\"

-- ---------------------------------------------------------------------------------------------
-- Looks and colours. The player chooses a look (W.THEMES; the setting is still called
-- "theme") and, for the looks that have more than one, a set of colours (the look's
-- "schemes"). The first of each is the default.
--
-- A look is drawn in one of four ways:
--   flat    (the default) plain coloured frames with thin borders, all drawn by Keepbag;
--   round   (round = true) the same with round corners (UI\Round.lua);
--   glass   (glass = true) round panes you can see through, with a rim of light (the same
--           file); a colour of its schemes may carry a fourth number, how solid it is;
--   retro   (retro = true) grey bevelled windows with dark text (UI\Retro.lua);
--   native  (native = true) everything made from the game's own templates and art.
-- Going from one way of drawing to another rebuilds every frame, which needs the interface
-- reloaded; the player is asked. Colours change at once.
-- A set of colours is six of them: background, header, button, buttonHover, border, accent.
-- Looks that share a "family" share the player's choice of colours. A look without schemes
-- carries its own six colours.
-- A native look names the game art for the pieces that have no template: "art" for the big
-- frames, "smallArt" for item slots; its colours only tint that art.
-- ---------------------------------------------------------------------------------------------
-- The game's tooltip frame, for the pieces of a native theme that have no template of their own
local NATIVE_ART = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
}
local NATIVE_SMALL_ART = {
    bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 10,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
}

-- "Matrix": black, with everything written in the green of the falling code in those films.
-- A set of colours may name an "ink": a function that every text colour goes through, the
-- colours written inside a text too (see "Text in the colours' own hue" further down). This
-- one puts each colour on the code's own run of greens by how bright it is: white is the
-- full green, greys and other colours darker greens, and the game's gold (headings, and the
-- yellow of a caution) the palest, almost white, as the leading sign of each falling line
-- was. Red stays red, so that a warning still reads as one.
local function MatrixInk(r, g, b)
    local high, low = math.max(r, g, b), math.min(r, g, b)
    if high <= 0 then return r, g, b end
    if r >= 0.8 and g <= 0.5 and b <= 0.5 then return r, g, b end        -- a warning
    if g >= 0.8 and g - math.max(r, b) >= 0.3 then return r, g, b end    -- green already
    local spread = (high - low) / high
    if spread >= 0.25 and r >= 0.8 and g >= 0.5 and b <= 0.5 then
        return 0.80, 1.00, 0.84                                          -- gold, yellow, orange
    end
    local light = 0.299 * r + 0.587 * g + 0.114 * b
    if spread < 0.25 and light >= 0.9 then return 0, 1, 0.25 end         -- white
    local t = math.min(1, math.max(light, high * 0.75) / 0.9) ^ 1.6
    return 0, 0.25 + 0.75 * t, 0.06 + 0.19 * t
end

-- Keepnet's own colours (the look keeps Keepnet's name). All dark, since the text is the
-- game's own light fonts.
W.SCHEMES = {
    {
        -- blue-black, a cyan accent
        key = "keepnet", name = "Keepnet",
        background = { 0.06, 0.07, 0.09 }, header = { 0.13, 0.15, 0.19 }, button = { 0.17, 0.20, 0.25 },
        buttonHover = { 0.24, 0.29, 0.36 }, border = { 0, 0, 0 }, accent = { 0.31, 0.76, 0.97 },
    },
    {
        key = "slate", name = "Slate",
        background = { 0.10, 0.10, 0.11 }, header = { 0.17, 0.17, 0.19 }, button = { 0.23, 0.23, 0.26 },
        buttonHover = { 0.32, 0.32, 0.36 }, border = { 0, 0, 0 }, accent = { 1.00, 0.82, 0.00 },
    },
    {
        key = "forest", name = "Forest",
        background = { 0.05, 0.08, 0.06 }, header = { 0.10, 0.17, 0.12 }, button = { 0.14, 0.23, 0.16 },
        buttonHover = { 0.20, 0.33, 0.23 }, border = { 0, 0, 0 }, accent = { 0.52, 0.88, 0.45 },
    },
    {
        key = "ember", name = "Ember",
        background = { 0.10, 0.06, 0.05 }, header = { 0.20, 0.12, 0.09 }, button = { 0.27, 0.16, 0.12 },
        buttonHover = { 0.38, 0.23, 0.16 }, border = { 0, 0, 0 }, accent = { 1.00, 0.58, 0.22 },
    },
    {
        key = "dusk", name = "Dusk",
        background = { 0.06, 0.05, 0.10 }, header = { 0.13, 0.11, 0.21 }, button = { 0.18, 0.15, 0.29 },
        buttonHover = { 0.26, 0.22, 0.41 }, border = { 0, 0, 0 }, accent = { 0.74, 0.58, 1.00 },
    },
    {
        key = "black", name = "Plain black",
        background = { 0, 0, 0 }, header = { 0.10, 0.10, 0.10 }, button = { 0.17, 0.17, 0.17 },
        buttonHover = { 0.28, 0.28, 0.28 }, border = { 0.30, 0.30, 0.30 }, accent = { 1, 1, 1 },
    },
    {
        -- black, green borders, everything written in green
        key = "matrix", name = "Matrix", ink = MatrixInk,
        background = { 0.01, 0.03, 0.01 }, header = { 0.00, 0.11, 0.02 }, button = { 0.00, 0.16, 0.03 },
        buttonHover = { 0.00, 0.28, 0.06 }, border = { 0.00, 0.56, 0.07 }, accent = { 0.00, 1.00, 0.25 },
    },
}

-- The colours of the Glass look. The background is the tint of the panes (how dense it is
-- the player sets); the others say how solid they are themselves: what is set into a pane
-- darkens it, a button lightens it. The border is the colour of the rim of light.
-- other: anything a set of colours has that differs from the rest
local function Glass(key, name, tint, accent, other)
    local scheme = {
        key = key, name = name, background = tint, accent = accent,
        header = { 0, 0, 0, 0.32 }, button = { 1, 1, 1, 0.09 }, buttonHover = { 1, 1, 1, 0.20 },
        border = { 1, 1, 1 },
    }
    for part, value in pairs(other or {}) do scheme[part] = value end
    return scheme
end

W.GLASS_SCHEMES = {
    Glass("smoked", "Smoked", { 0.085, 0.095, 0.115 }, { 0.31, 0.76, 0.97 }),
    Glass("water", "Deep water", { 0.03, 0.11, 0.14 }, { 0.35, 0.90, 0.80 }),
    Glass("midnight", "Midnight", { 0.05, 0.06, 0.16 }, { 0.62, 0.70, 1.00 }),
    Glass("moss", "Moss", { 0.05, 0.11, 0.06 }, { 0.60, 0.90, 0.45 }),
    Glass("amber", "Amber", { 0.14, 0.09, 0.04 }, { 1.00, 0.70, 0.30 }),
    -- black glass with a green rim, green buttons, everything written in green
    Glass("matrix", "Matrix", { 0.00, 0.04, 0.01 }, { 0.00, 1.00, 0.25 }, {
        ink = MatrixInk, border = { 0.30, 1.00, 0.45 },
        header = { 0, 0.07, 0.01, 0.45 }, button = { 0, 1, 0.25, 0.08 }, buttonHover = { 0, 1, 0.25, 0.18 },
    }),
}

W.THEMES = {
    -- Keepnet's own look: flat
    { key = "keepnet", name = "Keepnet", family = "keepnet", schemes = W.SCHEMES },
    -- The same with round corners (UI\Round.lua)
    { key = "rounded", name = "Keepnet rounded", round = true, family = "keepnet", schemes = W.SCHEMES },
    -- Round panes of dark glass (UI\Round.lua)
    { key = "glass", name = "Glass", glass = true, family = "glass", schemes = W.GLASS_SCHEMES },
    {
        -- Grey bevelled windows, a title bar, dark text (UI\Retro.lua, which adds its colour
        -- schemes to this entry; the colours here are only what stands in before it has)
        key = "win95", name = "Windows 95", retro = true, family = "win95",
        background = { 0.75, 0.75, 0.75 }, header = { 0.75, 0.75, 0.75 }, button = { 0.75, 0.75, 0.75 },
        buttonHover = { 0.75, 0.75, 0.75 }, border = { 0, 0, 0 }, accent = { 0, 0, 0.5 },
    },
    {
        -- The game's own look. native = true: every window, button, tick box, slider, text box,
        -- drop-down and tab is made from the client's own templates (UI\Native.lua), so it
        -- looks like whatever this client ships. The colours below only tint the few pieces
        -- that have no template of their own (in Keepbag: the cells and the bag bar), which
        -- are drawn with the game's tooltip frame.
        key = "forever", name = "Forever", native = true,
        background = { 0.05, 0.05, 0.08 }, header = { 0.10, 0.09, 0.08 }, button = { 0.08, 0.08, 0.08 },
        buttonHover = { 0.20, 0.20, 0.20 }, border = { 0, 0, 0 }, accent = { 1.00, 0.82, 0.00 },
        art = NATIVE_ART, smallArt = NATIVE_SMALL_ART,
        artBorder = { 0.8, 0.8, 0.8 },
    },
}

-- The colours in use. These tables are filled by W.ApplyTheme and never replaced, so anything
-- holding one of them sees a new theme at once.
W.COLORS = {
    background = { 0.06, 0.07, 0.09, 1 },
    border = { 0, 0, 0, 1 },
    header = { 0.13, 0.15, 0.19, 1 },
    button = { 0.17, 0.20, 0.25, 1 },
    buttonHover = { 0.24, 0.29, 0.36, 1 },
    accent = { 0.31, 0.76, 0.97 },
}

-- Keepbag's own: the colours of the marks. The pinned one is the accent's own table, so it
-- follows the look; the others keep their meaning in every look (W.CORNERS has the rest).
W.MARKS = {
    protected = { 0.35, 0.85, 0.45 }, -- green: safe
    pinned = W.COLORS.accent,
}

-- The corner marks (0.11.1). The owner asked for the marks to be redesigned, "more clean and
-- succinct", and chose from pages of drawings: not signs ("too cartoony"), but an L in a
-- corner of the cell ("I like the concept of E"), stronger ("not visible enough"), with the
-- angle filled in ("e3 looks good"), and each mark told from the others by a small piece cut
-- out of that fill ("u3"). So: one shape for all, a thin L with a wedge in its angle, in the
-- mark's own corner and colour, and in the wedge nothing (junk), a chevron (protected), a
-- round hole (pinned) or a bar and a dot (a quest leftover); a quest item to check is the L
-- alone, dotted. The pictures are drawn for the top left corner (tools\make_art.py) and
-- turned over for the others. size: of a cell 37 across. Since 0.11.3 they are the only
-- marks: the pictures of 0.7.5 (coin, shield, padlock) and the setting and command that
-- chose between the two are gone, on the owner's word ("remove all old icons").
W.CORNER_SIZE = 16
W.CORNERS = {
    junk = { file = "Interface\\AddOns\\Keepbag\\Media\\CornerJunk", point = "TOPLEFT", color = { 1, 0.57, 0.2 } },
    protected = { file = "Interface\\AddOns\\Keepbag\\Media\\CornerProtect", point = "TOPRIGHT", color = W.MARKS.protected },
    pinned = { file = "Interface\\AddOns\\Keepbag\\Media\\CornerPin", point = "BOTTOMLEFT", color = W.MARKS.pinned },
    quest = { file = "Interface\\AddOns\\Keepbag\\Media\\CornerQuest", point = "TOPLEFT", color = { 1, 0.88, 0.29 } },
    check = { file = "Interface\\AddOns\\Keepbag\\Media\\CornerCheck", point = "TOPLEFT", color = { 1, 0.88, 0.29 } },
}
-- (how a picture drawn for the top left is shown in each corner: SetTexCoord's four numbers)
W.CORNER_TURN = {
    TOPLEFT = { 0, 1, 0, 1 }, TOPRIGHT = { 1, 0, 0, 1 }, BOTTOMLEFT = { 0, 1, 1, 0 }, BOTTOMRIGHT = { 1, 0, 1, 0 },
}
-- Makes a texture the corner mark of a kind, in its corner of the frame it is on
function W.DressCorner(texture, kind)
    local corner = W.CORNERS[kind]
    texture:ClearAllPoints()
    texture:SetTexture(corner.file)
    texture:SetTexCoord(unpack(W.CORNER_TURN[corner.point]))
    texture:SetSize(W.CORNER_SIZE, W.CORNER_SIZE)
    texture:SetPoint(corner.point, 0, 0)
    texture:SetVertexColor(corner.color[1], corner.color[2], corner.color[3])
end

-- Keepbag's own: the colour of each kind of special bag. Its button on the bag bar is edged
-- with it, and the free count's tooltip names it in it. Normal bags have none.
W.KINDS = {
    reagent = { 0.35, 0.80, 0.40 },    -- green
    profession = { 0.30, 0.78, 0.80 }, -- teal
    soul = { 0.66, 0.42, 0.95 },       -- violet
    quiver = { 0.90, 0.55, 0.22 },     -- orange-brown
    ammo = { 0.80, 0.62, 0.35 },       -- tan
    keyring = { 1.00, 0.82, 0.00 },    -- gold
}

-- How see-through the background of each kind of top-level frame is: "window" and "panel".
-- (Keepbag's windows are all "window": the bag window and the options window.)
W.opacity = { window = 0.94, panel = 0.94 }
-- How dense the Glass look's tint is until the player says otherwise
W.GLASS_TINT = 0.65

local skinned = {} -- every frame given a backdrop: { frame, color, group }
local accents = {} -- every texture drawn in the accent colour: { texture, alpha }

local FLAT_BACKDROP = { bgFile = FLAT, edgeFile = FLAT, edgeSize = 1 }
local activeTheme -- set by W.ApplyTheme

local function Paint(entry)
    local color = entry.color
    local alpha = entry.group and W.opacity[entry.group] or color[4] or 1
    -- The looks that draw a frame themselves, in place of its backdrop
    if W.retro and ns.Retro then
        ns.Retro.Paint(entry, alpha)
        return
    end
    if W.round and ns.Round and ns.Round.Wants(entry) then
        ns.Round.Paint(entry, color, alpha)
        return
    end
    -- A theme with frame art: the big frames (those with a group) take "art", the small
    -- pieces "smallArt"
    local art
    if activeTheme then
        art = entry.group and activeTheme.art or (not entry.group and activeTheme.smallArt) or nil
    end
    local backdrop = art or FLAT_BACKDROP
    if entry.backdrop ~= backdrop then
        entry.frame:SetBackdrop(backdrop)
        entry.backdrop = backdrop
    end
    entry.frame:SetBackdropColor(color[1], color[2], color[3], alpha)
    if art then
        local tint = activeTheme.artBorder or W.COLORS.border
        entry.frame:SetBackdropBorderColor(tint[1], tint[2], tint[3], W.COLORS.border[4] or 1)
    else
        local border = W.COLORS.border
        -- (in the Glass look the border colour is light: a square piece gets only a hint of it)
        entry.frame:SetBackdropBorderColor(border[1], border[2], border[3], (border[4] or 1) * (W.glass and 0.15 or 1))
    end
end

-- The border colour a frame goes back to after being highlighted
function W.BorderColor(group)
    local art = activeTheme and (group and activeTheme.art or (not group and activeTheme.smallArt))
    local tint = art and activeTheme.artBorder or W.COLORS.border
    return tint[1], tint[2], tint[3], W.COLORS.border[4] or 1
end

-- Gives a frame a background in one of the W.COLORS and a border. group is "window" or "panel"
-- for a big frame: its background follows that opacity setting and takes the theme's frame
-- art, when the theme has any. kind says what the frame is, for the looks that draw each
-- kind differently: "button", "header" (a column heading), "field" (a text box, a tick box),
-- "list", "menu", "slot" (an item), "thin" (a bar), "track" (a slider). Left out, it follows
-- from the colour.
--
-- Whatever draws the frame, the screens go on colouring it with SetBackdropColor and
-- SetBackdropBorderColor: where a look draws the frame itself, those two reach its drawing.
function W.Skin(frame, color, group, kind)
    local entry = { frame = frame, color = color or W.COLORS.background, group = group, kind = kind }
    local fill, edge = frame.SetBackdropColor, frame.SetBackdropBorderColor
    frame.SetBackdropColor = function(self, r, g, b, a)
        if entry.custom then entry.custom:Fill(r, g, b, a) else fill(self, r, g, b, a) end
    end
    frame.SetBackdropBorderColor = function(self, r, g, b, a)
        if entry.custom then entry.custom:Edge(r, g, b, a) else edge(self, r, g, b, a) end
    end
    frame.keepbagSkin = entry
    skinned[#skinned + 1] = entry
    W.built = true
    Paint(entry)
end

-- A thin dividing line
function W.Rule(texture)
    if W.retro and ns.Retro then
        ns.Retro.Rule(texture)
    else
        texture:SetColorTexture(1, 1, 1, 0.12)
    end
end

-- A faint wash over what is under it: the line the mouse is on, a scroll track. Light on the
-- dark looks, dark on a light one.
-- (Remembered, and shaded again when the colours change: until 0.10.3 a wash kept the shade of
-- the colours it was made under, light on a light scheme chosen afterwards.)
local faints = setmetatable({}, { __mode = "k" }) -- { [texture] = alpha }
function W.Faint(texture, alpha)
    local shade = (W.retro and ns.Retro) and ns.Retro.Shade() or 1
    texture:SetColorTexture(shade, shade, shade, alpha)
    faints[texture] = alpha
end

-- ---------------------------------------------------------------------------------------------
-- The font of Keepbag's own looks (the flat one and the rounded one): Overpass, unless the
-- player would rather have the game's own. The other looks have theirs: the game's, the
-- suite's, the retro look's.
--
-- Every text is made in one of the game's fonts (W.Text), which decides its size and colour.
-- For each of those Keepbag keeps a copy of its own (W.FontObject) and gives the texts that
-- copy; changing the font is changing the file the copies are drawn from, so every text
-- follows at once. A file is only used for the languages it has letters for, and a file that
-- isn't there leaves the game's font in place.
--
-- Besides its own, Keepbag offers every font another addon on this computer shares through
-- LibSharedMedia (interface suites and font packs do): W.FontChoices. Such a font stays in
-- the addon that brought it; Keepbag only asks the library where the file is. Its choice is
-- saved as "shared:" and the name it is shared under. When that addon is gone the default
-- takes its place, and when it loads after Keepbag the font is taken up as soon as it is
-- shared.
-- ---------------------------------------------------------------------------------------------
local WESTERN = {
    enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true,
    ptBR = true, ruRU = true,
}

-- The first is the default
W.FONTS = {
    {
        key = "overpass", name = "Overpass",
        regular = MEDIA .. "Overpass-Regular.ttf", bold = MEDIA .. "Overpass-SemiBold.ttf",
        locales = WESTERN,
    },
    { key = "game", name = "The game's own" },
}

function W.Font(key)
    for _, font in ipairs(W.FONTS) do
        if font.key == key then return font end
    end
    return W.FONTS[1]
end

local SHARED = "shared:"

local function SharedMedia()
    return LibStub and LibStub("LibSharedMedia-3.0", true) or nil
end

-- The file of a font another addon shares, by the name it is shared under; nil when nobody
-- shares it (now)
local function SharedFont(name)
    local media = SharedMedia()
    if not media then return nil end
    local ok, file = pcall(media.Fetch, media, "font", name, true)
    if ok and type(file) == "string" and file ~= "" then return file end
end

-- The name a saved choice was shared under, or nil for one of Keepbag's own
local function SharedName(key)
    if type(key) == "string" and key:sub(1, #SHARED) == SHARED then return key:sub(#SHARED + 1) end
end

-- Everything there is to choose from: Keepbag's own, then what other addons share, A to Z:
-- { { key, name } }
function W.FontChoices()
    local list = {}
    for _, font in ipairs(W.FONTS) do
        list[#list + 1] = { key = font.key, name = font.name }
    end
    local media = SharedMedia()
    if media then
        -- (the library lists only the fonts that have this language's letters)
        local ok, names = pcall(media.List, media, "font")
        if ok and type(names) == "table" then
            local shared = {}
            for _, name in ipairs(names) do
                if type(name) == "string" and SharedFont(name) then shared[#shared + 1] = name end
            end
            table.sort(shared, function(a, b) return a:lower() < b:lower() end)
            for _, name in ipairs(shared) do
                list[#list + 1] = { key = SHARED .. name, name = name }
            end
        end
    end
    return list
end

-- The choice in use, as the list shows it: { key, name }. A shared font that is gone is the
-- default.
function W.FontChoice(key)
    local name = SharedName(key)
    if name and SharedFont(name) then return { key = key, name = name } end
    local font = W.Font(key)
    return { key = font.key, name = font.name }
end

-- The files a choice is drawn from, for ordinary text and for headings; nothing for the
-- game's own
local function FontFiles(key)
    local name = SharedName(key)
    if name then
        local file = SharedFont(name)
        if file then return file, file end
        key = nil
    end
    local font = W.Font(key)
    if font.regular and font.locales[GetLocale and GetLocale() or "enUS"] then
        return font.regular, font.bold
    end
end

-- The game's fonts that stand for a heading: these get the heavier file
local HEADING_FONTS = { GameFontNormal = true, GameFontNormalLarge = true }

local fonts = {} -- by the game font's name: { object, file, size, flags, heading, color }, or false

local function SetFontFile(entry)
    local regular, heading = FontFiles(ns.settings and ns.settings.font)
    -- The game's own first: it stays when the file asked for next isn't there
    entry.object:SetFont(entry.file, entry.size, entry.flags)
    if regular then
        pcall(entry.object.SetFont, entry.object, entry.heading and heading or regular, entry.size, entry.flags)
    end
end

local SetInk -- further down, with the texts it goes over

local function RefreshFonts()
    for _, entry in pairs(fonts) do
        if entry then SetFontFile(entry) end
    end
end

-- A font shared by an addon that loads after Keepbag: taken up when it is shared
local watching = false
local function WatchSharedFonts()
    if watching then return end
    local media = SharedMedia()
    if not media or type(media.RegisterCallback) ~= "function" then return end
    watching = true
    pcall(media.RegisterCallback, W, "LibSharedMedia_Registered", function(_, kind, name)
        if kind == "font" and SharedName(ns.settings and ns.settings.font) == name then RefreshFonts() end
    end)
end

-- Keepbag's copy of one of the game's fonts, or nil where the game's own is to be used as it
-- is: in the other looks, for the small numbers on item pictures, and where the game has no
-- font of that name
function W.FontObject(name)
    if W.native or W.retro then return nil end -- (Keepnet, Keepnet rounded and Glass are its own)
    local entry = fonts[name]
    if entry == nil then
        entry = false
        local source = _G[name]
        if CreateFont and type(source) == "table" and source.GetFont and not name:find("^NumberFont") then
            local file, size, flags = source:GetFont()
            if file and size then
                local object = CreateFont("Keepbag" .. name)
                object:CopyFontObject(source)
                entry = { object = object, file = file, size = size, flags = flags or "", heading = HEADING_FONTS[name] }
                -- The colour the game gave this font, to come back to
                if object.GetTextColor then
                    local r, g, b, a = object:GetTextColor()
                    if r then entry.color = { r, g, b, a or 1 } end
                end
                SetFontFile(entry)
                W.InkFont(entry)
            end
        end
        fonts[name] = entry
    end
    return entry and entry.object or nil
end

-- Colours a texture in the accent colour, now and whenever the theme changes
function W.Accent(texture, alpha)
    local accent = W.COLORS.accent
    texture:SetColorTexture(accent[1], accent[2], accent[3], alpha or 1)
    accents[#accents + 1] = { texture = texture, alpha = alpha or 1 }
end

-- The accent colour as "rrggbb", for colouring text
function W.AccentHex()
    local accent = W.COLORS.accent
    return ("%02x%02x%02x"):format(accent[1] * 255, accent[2] * 255, accent[3] * 255)
end

function W.Theme(key)
    for _, theme in ipairs(W.THEMES) do
        if theme.key == key then return theme end
    end
    return W.THEMES[1]
end

-- The set of colours a look is shown in: the player's choice for its family, or its first.
-- A look without schemes is its own.
function W.Scheme(theme)
    local schemes = theme.schemes
    if not schemes then return theme end
    local chosen = ns.settings and ns.settings.schemes and ns.settings.schemes[theme.family]
    for _, scheme in ipairs(schemes) do
        if scheme.key == chosen then return scheme end
    end
    return schemes[1]
end

-- Chooses a look's colours (for every look of its family). W.ApplyTheme shows them.
function W.SetScheme(theme, key)
    if not theme.schemes or not ns.settings then return end
    ns.settings.schemes = ns.settings.schemes or {}
    ns.settings.schemes[theme.family] = key
end

-- Before looks and colours were two choices, each of Keepnet's colours was a theme. (Keepbag
-- never saved such a setting; kept so the two addons read a setting the same way.)
local OLD_COLOUR_THEMES = { slate = true, forest = true, ember = true, dusk = true, black = true }

local function Migrate(settings)
    if OLD_COLOUR_THEMES[settings.theme] then
        settings.schemes = settings.schemes or {}
        settings.schemes.keepnet = settings.theme
        settings.theme = "keepnet"
    elseif settings.theme == "elvui" or settings.theme == "ellesmereui" then
        -- Keepnet had an ElvUI look, and Keepbag 0.3.0 an EllesmereUI look (removed in 0.3.1 at
        -- the owner's word). Both were the Forever look with a suite painting over it.
        settings.theme = "forever"
    end
end

-- The character's class colour, or nil
local function ClassColor()
    local _, class = UnitClass("player")
    local color = class and ((C_ClassColor and C_ClassColor.GetClassColor and C_ClassColor.GetClassColor(class))
        or (RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]))
    if color and color.r then return { color.r, color.g, color.b } end
end

-- Takes the theme, accent and opacity from the settings and recolours everything on screen
StaticPopupDialogs["KEEPBAG_RELOAD_FOR_THEME"] = {
    text = "Keepbag has to reload the interface to change to this look.",
    button1 = "Reload now",
    button2 = "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
}

local askedFor -- the look the reload question was last asked for, while it waits for a reload

function W.ApplyTheme()
    local settings = ns.settings or {}
    Migrate(settings)
    local theme = W.Theme(settings.theme)
    -- How the look is drawn
    local look = (theme.native and "native") or (theme.retro and "retro") or (theme.glass and "glass")
        or (theme.round and "round") or "flat"
    if W.look == nil or not W.built then
        -- Nothing is on screen yet: the look is free to choose
        W.look = look
        W.native, W.retro, W.glass = look == "native", look == "retro", look == "glass"
        W.round = look == "round" or look == "glass" -- the pieces with round corners
    elseif look ~= W.look then
        -- Frames of the other look are already built. The choice is saved and takes effect
        -- at the next reload; until then the look on screen stays, and is the one painted.
        -- Asked once for each look chosen (0.10.3: after "Later" every other control of the
        -- Appearance page asked again, and changed nothing on screen).
        if askedFor ~= theme.key then
            askedFor = theme.key
            StaticPopup_Show("KEEPBAG_RELOAD_FOR_THEME")
        end
        theme = activeTheme or theme
    else
        askedFor = nil
    end
    activeTheme = theme
    local scheme = W.Scheme(theme)
    for _, name in ipairs({ "background", "header", "button", "buttonHover", "border" }) do
        local from, to = scheme[name], W.COLORS[name]
        to[1], to[2], to[3], to[4] = from[1], from[2], from[3], from[4] or 1
    end
    -- (the border's fourth number is set below: borders can be turned off)
    local accent = scheme.accent
    local own = nil -- the player's own accent, when the look's isn't wanted
    if settings.accentMode == "class" then
        own = ClassColor()
    elseif settings.accentMode == "custom" and settings.accentColor then
        own = settings.accentColor
    end
    accent = own or accent
    if W.retro and ns.Retro then ns.Retro.Apply(scheme, own) end
    RefreshFonts()
    WatchSharedFonts()
    SetInk((not W.native and not W.retro) and scheme.ink or nil)
    W.COLORS.accent[1], W.COLORS.accent[2], W.COLORS.accent[3] = accent[1], accent[2], accent[3]
    W.COLORS.border[4] = (settings.borders == false) and 0 or 1
    -- How solid the window and the live panel are. Glass has settings of its own for it (how
    -- dense its tint is), so that going to the Glass look and back leaves each as it was set.
    if W.glass then
        W.opacity.window = settings.glassWindow or W.GLASS_TINT
        W.opacity.panel = settings.glassPanel or W.GLASS_TINT
    else
        W.opacity.window = settings.windowOpacity or 0.94
        W.opacity.panel = settings.panelOpacity or 0.94
    end
    for _, entry in ipairs(skinned) do
        Paint(entry)
    end
    for _, entry in ipairs(accents) do
        if entry.vertex then
            entry.texture:SetVertexColor(accent[1], accent[2], accent[3], entry.alpha)
        else
            entry.texture:SetColorTexture(accent[1], accent[2], accent[3], entry.alpha)
        end
    end
    local shade = (W.retro and ns.Retro) and ns.Retro.Shade() or 1
    for texture, alpha in pairs(faints) do
        texture:SetColorTexture(shade, shade, shade, alpha)
    end
    ns.Fire("THEME")
end

ns.On("INIT", W.ApplyTheme)

-- Opens the game's colour picker. onChange(r, g, b) is called as the player drags, and with
-- the old colour again on Cancel: onChange(r, g, b, true), so that the caller can put back
-- what was there before and not take the old colour as one picked.
function W.PickColor(r, g, b, onChange)
    local function Picked()
        onChange(ColorPickerFrame:GetColorRGB())
    end
    local function Cancelled()
        onChange(r, g, b, true)
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false, swatchFunc = Picked, cancelFunc = Cancelled,
        })
    else
        -- Clients before the picker was reworked
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.func = Picked
        ColorPickerFrame.cancelFunc = Cancelled
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame:Hide()
        ColorPickerFrame:Show()
    end
end

function W.Panel(name, parent, width, height, group)
    local frame = CreateFrame("Frame", name, parent or UIParent, "BackdropTemplate")
    frame:SetSize(width, height)
    W.Skin(frame, W.COLORS.background, group)
    return frame
end

-- ---------------------------------------------------------------------------------------------
-- Text in the colours' own hue. Where the colours in use name an "ink", every colour a text
-- is given goes through it: the colour of the font it is made in (Keepbag's copies of the
-- game's fonts take it), a colour the screens give it afterwards, and the colours written
-- inside the text. For that, every text of Keepbag's own looks remembers what it was given
-- (its SetText and SetTextColor are stood in for), so that other colours can be chosen at
-- once and the text put back as it was.
-- ---------------------------------------------------------------------------------------------
local ink                                         -- the function of the colours in use, or nil
local written = setmetatable({}, { __mode = "k" }) -- every text that remembers

local function InkCode(alpha, red, green, blue)
    local r, g, b = ink(tonumber(red, 16) / 255, tonumber(green, 16) / 255, tonumber(blue, 16) / 255)
    local function Byte(value) return math.floor(math.max(0, math.min(1, value)) * 255 + 0.5) end
    return ("|c%s%02x%02x%02x"):format(alpha, Byte(r), Byte(g), Byte(b))
end

local function InkText(text)
    if not ink or type(text) ~= "string" or not text:find("|c", 1, true) then return text end
    return (text:gsub("|c(%x%x)(%x%x)(%x%x)(%x%x)", InkCode))
end

-- A font's own colour, through the ink or as the game gave it
function W.InkFont(entry)
    local color = entry.color
    if not color then return end
    local r, g, b = color[1], color[2], color[3]
    if ink then r, g, b = ink(r, g, b) end
    entry.object:SetTextColor(r, g, b, color[4])
end

-- Gives a text again what it was given, through the ink in use
local function Rewrite(text)
    local chosen = text.keepbagColor
    if chosen then
        local r, g, b = chosen[1], chosen[2], chosen[3]
        if ink then r, g, b = ink(r, g, b) end
        text.keepbagSetColor(text, r, g, b, chosen[4])
    end
    if text.keepbagRaw ~= nil then
        text.keepbagSetText(text, InkText(text.keepbagRaw))
    end
end

local function Remember(text)
    text.keepbagSetText, text.keepbagSetColor = text.SetText, text.SetTextColor
    text.SetText = function(self, value)
        self.keepbagRaw = value
        self.keepbagSetText(self, InkText(value))
    end
    text.SetTextColor = function(self, r, g, b, a)
        self.keepbagColor = { r, g, b, a }
        if ink then r, g, b = ink(r, g, b) end
        self.keepbagSetColor(self, r, g, b, a)
    end
    text.GetText = function(self) return self.keepbagRaw end
    written[text] = true
end

-- Takes the ink of these colours (nil for none) and goes over everything written
function SetInk(newInk)
    if newInk == ink then return end
    ink = newInk
    for _, entry in pairs(fonts) do
        if entry then W.InkFont(entry) end
    end
    for text in pairs(written) do Rewrite(text) end
end

function W.Text(parent, font, text)
    local fontString = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    if W.retro and ns.Retro then
        ns.Retro.Dress(fontString, font or "GameFontHighlightSmall")
    else
        local own = W.FontObject(font or "GameFontHighlightSmall")
        if own then fontString:SetFontObject(own) end
        -- (the game's own looks keep the game's colours, and so do the small numbers on
        -- item pictures)
        if own and not W.native then Remember(fontString) end
    end
    fontString:SetText(text or "")
    return fontString
end

-- A flat button. button.label is its text. kind: see W.Skin (a drop-down is a button that
-- looks like a text box in one of the looks).
local function MakeButton(parent, text, width, height, onClick, kind)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, height or 22)
    W.Skin(button, W.COLORS.button, nil, kind)
    button.label = W.Text(button, "GameFontHighlightSmall", text)
    button.label:SetPoint("CENTER")
    -- The words are the label's: a button of this kind has no text of its own to change
    function button:SetText(value) self.label:SetText(value) end
    function button:GetText() return self.label:GetText() end
    button:SetScript("OnEnter", function(self)
        -- (a button of the retro look doesn't light up under the mouse: it goes in when held)
        if not W.retro then self:SetBackdropColor(unpack(W.COLORS.buttonHover)) end
        if self.tooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.tooltip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", function(self)
        if not W.retro then self:SetBackdropColor(unpack(W.COLORS.button)) end
        GameTooltip:Hide()
    end)
    if W.retro and ns.Retro and kind ~= "field" then ns.Retro.Pressable(button) end
    if onClick then button:SetScript("OnClick", onClick) end
    return button
end

function W.Button(parent, text, width, height, onClick)
    return MakeButton(parent, text, width, height, onClick)
end

-- A tab of the window. tab:SetSelected(true/false) marks it as the one showing.
function W.Tab(parent, name, title, onClick)
    if W.retro and ns.Retro then return ns.Retro.Tab(parent, title, onClick) end
    local tab = W.Button(parent, title, 100, 22, onClick)
    tab.line = tab:CreateTexture(nil, "OVERLAY")
    tab.line:SetHeight(2)
    -- (clear of the round corners, where there are any)
    tab.line:SetPoint("BOTTOMLEFT", W.round and 4 or 0, 0)
    tab.line:SetPoint("BOTTOMRIGHT", W.round and -4 or 0, 0)
    W.Accent(tab.line)
    function tab:SetSelected(selected)
        if selected then
            self.label:SetTextColor(unpack(W.COLORS.accent))
        else
            self.label:SetTextColor(1, 1, 1)
        end
        self.line:SetShown(selected and true or false)
    end
    return tab
end

-- A tick box with its text to the right. onChange(checked) is called when the player clicks.
function W.Check(parent, text, onChange)
    local check = CreateFrame("CheckButton", nil, parent, "BackdropTemplate")
    check:SetSize(16, 16)
    W.Skin(check, W.COLORS.button, nil, "field")
    if W.retro and ns.Retro then
        ns.Retro.Tick(check)
    else
        local tick = check:CreateTexture(nil, "OVERLAY")
        tick:SetPoint("TOPLEFT", 3, -3)
        tick:SetPoint("BOTTOMRIGHT", -3, 3)
        W.Accent(tick)
        check:SetCheckedTexture(tick)
    end
    check.label = W.Text(check, "GameFontHighlightSmall", text)
    check.label:SetPoint("LEFT", check, "RIGHT", 6, 0)
    -- Clicking the text ticks the box too
    check:SetHitRectInsets(0, -(check.label:GetStringWidth() or 0) - 8, 0, 0)
    check:SetScript("OnClick", function(self)
        if self.keepbagSync then self:keepbagSync() end
        if onChange then onChange(self:GetChecked() and true or false) end
    end)
    return check
end

-- A horizontal slider. onChange(value) is called while the player drags.
function W.Slider(parent, width, low, high, step, onChange)
    local slider = CreateFrame("Slider", nil, parent, "BackdropTemplate")
    slider:SetSize(width, 14)
    slider:SetOrientation("HORIZONTAL")
    W.Skin(slider, W.COLORS.header, nil, "track")
    if W.retro and ns.Retro then
        ns.Retro.Thumb(slider)
    else
        local thumb = slider:CreateTexture(nil, "OVERLAY")
        thumb:SetSize(10, 14)
        W.Accent(thumb)
        slider:SetThumbTexture(thumb)
    end
    slider:SetMinMaxValues(low, high)
    slider:SetValueStep(step)
    if slider.SetObeyStepOnDrag then slider:SetObeyStepOnDrag(true) end
    slider.value = W.Text(slider, "GameFontHighlightSmall")
    slider.value:SetPoint("LEFT", slider, "RIGHT", 8, 0)
    slider:SetScript("OnValueChanged", function(self, value, userInput)
        -- Snap by hand as well: older clients don't hold to the step while dragging
        value = math.floor(value / step + 0.5) * step
        if self.silent then return end
        if onChange then onChange(value, userInput) end
    end)
    -- Sets the position without calling onChange
    function slider:Set(value)
        self.silent = true
        self:SetValue(value)
        self.silent = false
    end
    return slider
end

-- A one-line text box. onEnter(text) is called when the player presses Enter, and
-- onChange(text), when given, on every change the player types. (Keepnet's W.EditBox; Keepbag's
-- W.EditBox, further down, is this with a placeholder and a clear button.)
function W.TextBox(parent, width, onEnter, onChange)
    local box = CreateFrame("EditBox", nil, parent, "BackdropTemplate")
    box:SetSize(width, 20)
    W.Skin(box, W.COLORS.header, nil, "field")
    if W.retro and ns.Retro then
        ns.Retro.Edit(box)
    else
        box:SetFontObject(W.FontObject("GameFontHighlightSmall") or "GameFontHighlightSmall")
    end
    box:SetAutoFocus(false)
    box:SetTextInsets(6, 6, 0, 0)
    box:SetMaxLetters(64)
    box:SetScript("OnEnterPressed", function(self)
        if onEnter then onEnter(self:GetText()) end
        self:ClearFocus()
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    if onChange then
        box:SetScript("OnTextChanged", function(self) onChange(self:GetText() or "") end)
    end
    return box
end

-- ---------------------------------------------------------------------------------------------
-- Drop-down list. One list frame is shared by every drop-down.
-- ---------------------------------------------------------------------------------------------
local POPUP_ROWS = 14
local POPUP_ROW_HEIGHT = 18
local POPUP_MORE_HEIGHT = 16 -- the line under a long list that says it scrolls
local popup

local function PopupRefresh()
    local options = popup.options
    for i, row in ipairs(popup.rows) do
        local option = options[i + popup.offset]
        if option then
            row.option = option
            row.label:SetText(option.text)
            if option.value == popup.owner.value then
                row.label:SetTextColor(unpack(W.COLORS.accent))
            else
                row.label:SetTextColor(1, 1, 1)
            end
            if row.keepbagCool then row.keepbagCool() end
            row:Show()
        else
            row:Hide()
        end
    end
    -- A list longer than fits says so, and how much is out of sight each way
    local above = popup.offset
    local below = math.max(0, #options - POPUP_ROWS - popup.offset)
    if #options > POPUP_ROWS then
        local parts = {}
        if above > 0 then parts[#parts + 1] = above .. " above" end
        if below > 0 then parts[#parts + 1] = below .. " more below" end
        popup.more:SetText(table.concat(parts, ", ") .. ": mouse wheel")
        popup.more:SetTextColor(unpack(W.COLORS.accent)) -- (the accent of now, not of when the list was made)
        popup.more:Show()
    else
        popup.more:Hide()
    end
end

local function PopupCreate()
    -- Catches a click anywhere else and closes the list
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:Hide()

    popup = CreateFrame("Frame", nil, catcher, "BackdropTemplate")
    W.Skin(popup, W.COLORS.header, nil, "list")
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup.catcher = catcher
    popup.rows = {}
    popup.offset = 0
    catcher:SetScript("OnClick", function() catcher:Hide() end)
    for i = 1, POPUP_ROWS do
        local row = CreateFrame("Button", nil, popup)
        row:SetHeight(POPUP_ROW_HEIGHT)
        row:SetPoint("TOPLEFT", 1, -1 - (i - 1) * POPUP_ROW_HEIGHT)
        row:SetPoint("RIGHT", -1, 0)
        row.label = W.Text(row, "GameFontHighlightSmall")
        row.label:SetPoint("LEFT", 6, 0)
        if W.retro and ns.Retro then
            ns.Retro.Hover(row, { row.label }, "paper")
        else
            local highlight = row:CreateTexture(nil, "HIGHLIGHT")
            highlight:SetAllPoints()
            highlight:SetColorTexture(1, 1, 1, 0.12)
        end
        row:SetScript("OnClick", function(self)
            local dropdown = popup.owner
            catcher:Hide()
            dropdown:Set(self.option.value, self.option.text)
            if dropdown.onSelect then dropdown.onSelect(self.option.value) end
        end)
        popup.rows[i] = row
    end
    popup.more = W.Text(popup, "GameFontDisableSmall")
    popup.more:SetPoint("BOTTOMLEFT", 6, 3)
    popup.more:SetTextColor(unpack(W.COLORS.accent))
    popup:EnableMouseWheel(true)
    popup:SetScript("OnMouseWheel", function(_, delta)
        local most = math.max(0, #popup.options - POPUP_ROWS)
        popup.offset = math.max(0, math.min(most, popup.offset - delta))
        PopupRefresh()
    end)
end

-- getOptions() returns { { value = ..., text = "..." }, ... }; onSelect(value) is called when
-- the player picks one. dropdown:Set(value, text) shows a choice without calling onSelect.
function W.Dropdown(parent, width, getOptions, onSelect)
    local retro = W.retro and ns.Retro
    local dropdown = retro and MakeButton(parent, "", width, 20, nil, "field") or W.Button(parent, "", width, 20)
    dropdown.label:ClearAllPoints()
    dropdown.label:SetPoint("LEFT", 6, 0)
    dropdown.label:SetPoint("RIGHT", retro and -20 or -18, 0)
    dropdown.label:SetJustifyH("LEFT")
    dropdown.label:SetWordWrap(false)
    if retro then
        retro.Combo(dropdown)
    else
        local arrow = W.Text(dropdown, "GameFontHighlightSmall", "v")
        arrow:SetPoint("RIGHT", -6, 0)
        arrow:SetTextColor(unpack(W.COLORS.accent))
        ns.On("THEME", function() arrow:SetTextColor(unpack(W.COLORS.accent)) end)
    end
    dropdown.onSelect = onSelect

    function dropdown:Set(value, text)
        self.value = value
        self.label:SetText(text or tostring(value))
    end

    dropdown:SetScript("OnClick", function(self)
        if not popup then PopupCreate() end
        if popup.catcher:IsShown() and popup.owner == self then
            popup.catcher:Hide()
            return
        end
        popup.owner = self
        popup.options = getOptions()
        popup.offset = 0
        popup:ClearAllPoints()
        popup:SetPoint("TOPLEFT", self, "BOTTOMLEFT", 0, -1)
        popup:SetSize(width, math.min(#popup.options, POPUP_ROWS) * POPUP_ROW_HEIGHT + 2
            + (#popup.options > POPUP_ROWS and POPUP_MORE_HEIGHT or 0))
        PopupRefresh()
        popup.catcher:Show()
    end)
    -- Its list goes with it (0.10.3: closing the window with a list open left the list, and
    -- the frame that catches the next click anywhere, on screen)
    dropdown:HookScript("OnHide", function(self)
        if popup and popup.owner == self then popup.catcher:Hide() end
    end)
    return dropdown
end

-- ---------------------------------------------------------------------------------------------
-- A button that is only a picture (the cog on Keepnet's live panel). It has no frame of its
-- own in any look: it is dimmed until the mouse is on it. button.tooltip is shown when set.
-- ---------------------------------------------------------------------------------------------
function W.IconButton(parent, texture, size, onClick)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetAllPoints()
    button.icon:SetTexture(texture)
    button.icon:SetAlpha(0.65)
    button:SetScript("OnEnter", function(self)
        self.icon:SetAlpha(1)
        if self.tooltip then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.tooltip, 1, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    button:SetScript("OnLeave", function(self)
        self.icon:SetAlpha(0.65)
        GameTooltip:Hide()
    end)
    if onClick then button:SetScript("OnClick", onClick) end
    return button
end

-- =============================================================================================
-- Keepbag's own pieces, drawn in whichever look is in use
-- =============================================================================================

-- A button that stays in while it is on (the Pin, Protect and Junk modes, the item border
-- styles): its text in the accent colour and a line under it, as Keepnet's tabs; in the
-- Windows 95 look it stays pressed in instead, as Keepnet's lure toggle does there.
-- toggle:SetOn(true/false).
local toggles = {}

function W.Toggle(parent, text, width, onClick)
    local toggle = W.Button(parent, text, width, 22, onClick)
    local retro = W.retro and ns.Retro
    if retro then
        toggle.latch = retro.Latch(toggle)
    else
        toggle.line = toggle:CreateTexture(nil, "OVERLAY")
        toggle.line:SetHeight(2)
        -- (clear of the round corners, where there are any)
        toggle.line:SetPoint("BOTTOMLEFT", W.round and 4 or 0, 0)
        toggle.line:SetPoint("BOTTOMRIGHT", W.round and -4 or 0, 0)
        W.Accent(toggle.line)
    end
    function toggle:SetOn(on)
        self.on = on and true or false
        if self.latch then
            self.latch:SetShown(self.on)
            return
        end
        if self.on then
            self.label:SetTextColor(unpack(W.COLORS.accent))
        else
            self.label:SetTextColor(1, 1, 1)
        end
        self.line:SetShown(self.on)
    end
    toggle:SetOn(false)
    toggles[#toggles + 1] = toggle
    return toggle
end

-- Another accent: the toggles that are on take it at once
ns.On("THEME", function()
    for _, toggle in ipairs(toggles) do toggle:SetOn(toggle.on) end
end)

-- A one-line text box with a grey placeholder while it is empty and a small x that empties it.
-- onChange(text) is called on every letter typed or taken away.
function W.EditBox(parent, width, placeholder, onChange)
    local box = W.TextBox(parent, width)
    box:SetTextInsets(6, 18, 0, 0)
    box.placeholder = W.Text(box, "GameFontDisableSmall", placeholder or "")
    box.placeholder:SetPoint("LEFT", 6, 0)
    box.clear = CreateFrame("Button", nil, box)
    box.clear:SetSize(16, 16)
    box.clear:SetPoint("RIGHT", -2, 0)
    box.clear.label = W.Text(box.clear, "GameFontDisableSmall", "x")
    box.clear.label:SetPoint("CENTER")
    box.clear:SetScript("OnClick", function()
        box:SetText("")
        box:ClearFocus()
    end)
    local function Sync()
        local empty = (box:GetText() or "") == ""
        box.placeholder:SetShown(empty and not box:HasFocus())
        box.clear:SetShown(not empty)
    end
    -- (hooked, not set: the game's own text box in the Forever look has scripts of its own)
    box:HookScript("OnEditFocusGained", Sync)
    box:HookScript("OnEditFocusLost", Sync)
    box:HookScript("OnTextChanged", function(self)
        Sync()
        if onChange then onChange(self:GetText() or "") end
    end)
    Sync()
    return box
end

-- The corner a window is sized by: six dots stepping up into the bottom right corner, drawn as
-- Keepnet's live panel draws its own (light on the dark looks, dark on a light one).
-- grip:Paint(alpha) shows it fainter or stronger.
function W.Grip(parent)
    local grip = CreateFrame("Button", nil, parent)
    grip:SetSize(12, 12)
    grip:SetPoint("BOTTOMRIGHT", -2, 2)
    grip:SetFrameLevel((parent:GetFrameLevel() or 1) + 20)
    grip.dots = {}
    for _, at in ipairs({ { 2, 0 }, { 6, 0 }, { 10, 0 }, { 6, 4 }, { 10, 4 }, { 10, 8 } }) do
        local dot = grip:CreateTexture(nil, "OVERLAY")
        dot:SetSize(2, 2)
        dot:SetPoint("BOTTOMLEFT", at[1], at[2])
        grip.dots[#grip.dots + 1] = dot
    end
    function grip:Paint(alpha)
        self.alpha = alpha
        for _, dot in ipairs(self.dots) do W.Faint(dot, alpha) end
    end
    grip:Paint(0.4)
    return grip
end

-- How much room a look's own title bar takes at the top of a window: the game's window
-- (Forever) and the Windows 95 caption have one; Keepbag's own looks write the title on the
-- window itself. Whatever sits at the top of a window moves down by this much.
local CHROME_TOP = 22

function W.ChromeTop(window)
    if (window and window.nativeFrame) or (W.retro and ns.Retro) then return CHROME_TOP end
    return 0
end

-- How much room a look's own frame takes at the bottom of a window: the game's window
-- (Forever) has its border and the edge of its inset there, so whatever sits on a window's
-- bottom line moves up by this much (0.10.12: the bags' "Right Click to reset" lay on that
-- edge). Keepbag's own looks and Windows 95 have a thin edge only.
local CHROME_BOTTOM = 8

function W.ChromeBottom(window)
    if window and window.nativeFrame then return CHROME_BOTTOM end
    return 0
end

-- A bare spot at the top right of a frame, for controls to line up to the left of where the
-- look's close button is elsewhere
local function Spot(holder)
    local spot = CreateFrame("Frame", nil, holder)
    spot:SetSize(1, 20)
    spot:SetPoint("TOPRIGHT", -8, -8)
    return spot
end

-- A window's title with the version beside it, and a way to close it. holder is the frame
-- Keepbag's own looks hang the title and the x on (the window when left out). The game's window
-- (Forever) and the Windows 95 look have a title bar of their own: the title goes there (see
-- W.ChromeTop for the room it takes). Returns the title text (nil where the game's window shows
-- it) and the frame at the top right of holder that other controls line up to the left of: the
-- x, or a bare spot. noVersion leaves the version out (the gold window shows it at its foot).
function W.TitleBar(window, title, onClose, holder, noVersion)
    holder = holder or window
    local full = noVersion and title or (title .. "  v" .. ns.VERSION)
    if window.nativeFrame then
        if window.TitleText then window.TitleText:SetText(full) end
        if window.CloseButton and onClose then window.CloseButton:SetScript("OnClick", onClose) end
        return nil, Spot(holder)
    elseif W.retro and ns.Retro then
        ns.Retro.Caption(window, full, onClose)
        return window.keepbagTitle, Spot(holder)
    end
    local text = W.Text(holder, "GameFontNormalLarge", title)
    text:SetPoint("TOPLEFT", 10, -10)
    if not noVersion then
        local version = W.Text(holder, "GameFontDisableSmall", "v" .. ns.VERSION)
        version:SetPoint("BOTTOMLEFT", text, "BOTTOMRIGHT", 6, 1)
    end
    local close = W.Button(holder, "x", 22, 20, onClose)
    close:SetPoint("TOPRIGHT", -8, -8)
    return text, close
end

-- Makes a window draggable by its background; moved(frame) is called when it is let go
function W.Movable(frame, moved)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        if moved then moved(self) end
    end)
end

-- A window in one piece among other windows (0.10.21). In one strata the game stacks frames
-- by their frame level, not window by window: a window made at a low level with its slots and
-- buttons a few levels up lets another addon's window in between, its background over ours
-- and our slots over its text (the owner, with the bags dragged over another addon's panel:
-- "the layer the window and slots and buttons are drawn aren't all the same, it clashes with
-- other windows"). The game's own bags are "toplevel" for this (ContainerFrame.xml): a click
-- anywhere in such a window lifts it and everything in it above the rest of its strata, as
-- one. W.Toplevel makes a window so; W.ToFront does the same lifting when it is shown.
-- Since 0.10.22 every window is also in the game's own layer for bags and panels, so the
-- lifting works between ours and the game's: whichever was clicked last is in front.
W.WINDOW_STRATA = "MEDIUM" -- the layer of the game's own bags and panels; every window of ours is in it
function W.Toplevel(frame)
    if frame.SetToplevel then frame:SetToplevel(true) end
end

-- (Not in combat: a window holding the game's item buttons may not have its levels changed
-- then. A click still lifts it: that is the game's doing, not ours.)
function W.ToFront(frame)
    if not frame.Raise or (InCombatLockdown and InCombatLockdown()) then return end
    frame:Raise()
end

-- ---------------------------------------------------------------------------------------------
-- Sizing a window with the mouse (0.12.4). Hold the RIGHT mouse button on a window's own
-- background (its title, its edges, any bare part of it) and drag: to the right or down makes
-- it bigger, to the left or up smaller. The left button still moves it. Whatever is under the
-- pointer when the button goes down keeps its own right click (an item, a button, a list).
--
--   W.Scalable(frame, spec)   spec = { get = function() return size end,
--                                      set = function(size, done) ... end, least, most }
--   get()            the size now (1 is the size the window was made at)
--   set(size, done)  take the size; done is true once, when the button is let go
--   least, most      the limits (0.6 and 1.6 when left out)
--
-- Several frames may share one spec (a window and the bare parts inside it). Not in combat.
-- One hidden frame follows the pointer for whichever window is being sized.
-- (The same code in Keepnet, Keepbag and KeepBug: same author.)
-- ---------------------------------------------------------------------------------------------
local DRAG_FOR_ONE = 400 -- how far the pointer travels, in the interface's measure, to add 1.0
local sizer, sizing

local function Pointer()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale() or 1
    if scale == 0 then scale = 1 end
    return x / scale, y / scale
end

local function StopScaling()
    local job = sizing
    if not job then return end
    sizing = nil
    if sizer then sizer:Hide() end
    job.spec.set(job.last, true)
end

local function FollowPointer()
    local job = sizing
    if not job then return end
    if (IsMouseButtonDown and not IsMouseButtonDown("RightButton")) or (InCombatLockdown and InCombatLockdown()) then
        return StopScaling()
    end
    local x, y = Pointer()
    local size = job.start + ((x - job.x) + (job.y - y)) / DRAG_FOR_ONE
    size = math.floor(size * 100 + 0.5) / 100
    size = math.max(job.spec.least, math.min(job.spec.most, size))
    if size ~= job.last then
        job.last = size
        job.spec.set(size, false)
    end
end

function W.Scalable(frame, spec)
    spec.least, spec.most = spec.least or 0.6, spec.most or 1.6
    frame:EnableMouse(true)
    frame:HookScript("OnMouseDown", function(_, button)
        if button ~= "RightButton" or sizing then return end
        if InCombatLockdown and InCombatLockdown() then return end
        if spec.locked and spec.locked() then return end
        if not sizer then
            sizer = CreateFrame("Frame")
            sizer:SetScript("OnUpdate", FollowPointer)
        end
        local x, y = Pointer()
        local now = tonumber(spec.get()) or 1
        sizing = { spec = spec, x = x, y = y, start = now, last = now }
        sizer:Show()
    end)
    frame:HookScript("OnMouseUp", function(_, button)
        if button == "RightButton" and sizing and sizing.spec == spec then StopScaling() end
    end)
end

-- Whether a window is being sized just now, and (for the tests) one look at the pointer
function W.Scaling() return sizing ~= nil end
W.ScaleFollow = FollowPointer

-- Gives a window a size and leaves its top left corner where it is on the screen: a frame's
-- place is kept in its own measure, so a new size alone would also move it
function W.ScaleInPlace(frame, size)
    local old = frame:GetScale() or 1
    if old == size then return end
    local left, top = frame:GetLeft(), frame:GetTop()
    frame:SetScale(size)
    if left and top then
        frame:ClearAllPoints()
        frame:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left * old / size, top * old / size)
    end
end
