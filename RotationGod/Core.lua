-- RotationGod only shows icons. It never casts, targets or presses anything by itself. The Pick Lock button acts when you click it.
local NAME, RG = ...
RG.VERSION = "0.13.2"
RG.classes = {}

RG.DEFAULTS = {
    shown = true,        -- the bar
    upcoming = 3,        -- icons after the big one
    size = 56,           -- the big icon
    small = 0.62,        -- the others, as a share of the big one
    grow = "RIGHT",
    alpha = 1,
    when = "target",     -- "target": something to attack, "combat": fights only, "always"
    cooldowns = "boss",  -- "boss", "always", "never"
    stealth = true,      -- open from Stealth
    vanish = true,       -- Vanish for a second opener, in a group only
    items = true,        -- Thistle Tea, mana gems
    backstab = "auto",
    spec = 0,            -- talent advice: the tree you want, 0 for the build closest to yours
    build = "",          -- and the build in it
    style = "auto",      -- Hunter: "ranged", "weave", "melee", or "auto" by talents
    mark = true,         -- Hunter's Mark
    school = "auto",     -- Mage: "arcane", "fire", "frost", or "auto" by talents
    cone = true,         -- Mage: step in for Cone of Cold
    form = "auto",       -- Shaman: "ranged", "melee", or "auto" by talents
    totems = true,       -- Shaman: suggest totems
    duty = "auto",       -- Paladin: "ret", "prot", or "auto" by talents and shield
    crusader = true,     -- Paladin: judge Seal of the Crusader
    count = true,        -- count enemies by their nameplates, for what hits several
    poisons = true,      -- the small window for what ran out: poisons, Flash Powder, pet, ammo, mana gem, weapon buff
    flash = true,        -- the Flash Powder reminder pulses in capital cities
    locks = true,        -- the Pick Lock button for boxes in your bags
    unbox = true,        -- and its second click, which opens the box. Off: it only picks
    gold = false,        -- the strip with the gold you made this session
    skins = true,        -- with the skins you looted, at auction or vendor price
    points = true,       -- combo points around the big icon
    energy = true,       -- the energy bar under the icons
    keys = true,         -- key bindings on the icons
    updates = true,      -- tell guild and group your version, and hear of newer ones
    minimap = 215,       -- angle of the minimap button
}

-- Hidden values can be passed on but not read. Everything the game tells us goes through here.
function RG.Readable(value)
    -- Asked first: even comparing a hidden value can be an error.
    if issecretvalue and issecretvalue(value) then return false end
    return value ~= nil
end
function RG.Plain(value) if RG.Readable(value) then return value end end

-- Calls a game function if this client has it. nil when it's missing, fails or answers with a hidden value.
local found = {}
function RG.Ask(path, ...)
    local fn = found[path]
    if not fn then
        fn = _G
        for part in path:gmatch("[^.]+") do fn = type(fn) == "table" and fn[part] or nil end
        if type(fn) ~= "function" then return end
        found[path] = fn
    end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok then return end
    return RG.Plain(a), RG.Plain(b), RG.Plain(c), RG.Plain(d)
end

function RG.Set(key, value)
    RG.db[key] = value
    if RG.RefreshTalentPage then RG.RefreshTalentPage() end
    if RG.Layout then RG.Layout() end
    if RG.RefreshSettings then RG.RefreshSettings() end
    if RG.Update then RG.Update(true) end
end

local starters = {}
function RG.OnStart(fn) starters[#starters + 1] = fn end

local frame = CreateFrame("Frame")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function()
    RotationGodDB = type(RotationGodDB) == "table" and RotationGodDB or {}
    RG.db = RotationGodDB
    for key, value in pairs(RG.DEFAULTS) do
        if type(RG.db[key]) ~= type(value) then RG.db[key] = value end
    end
    -- Until 0.2.1 this was "elite". Dungeons are full of those.
    if RG.db.cooldowns == "elite" then RG.db.cooldowns = "boss" end
    -- Creatures that turned out to be immune to bleeds, by the game's number for them.
    if type(RG.db.noBleed) ~= "table" then RG.db.noBleed = {} end
    if type(RG.db.noSting) ~= "table" then RG.db.noSting = {} end
    -- And to a school of magic: which ones, by the same number.
    if type(RG.db.noSchool) ~= "table" then RG.db.noSchool = {} end
    -- Bosses you have fought: map, kind, level and room.
    if type(RG.db.bosses) ~= "table" then RG.db.bosses = {} end
    -- Before 0.5.2 ordinary elites could be remembered as bosses for good. No room has three: those start over, once.
    if not RG.db.bossesChecked then
        local rooms = {}
        for where in pairs(RG.db.bosses) do local room = where:match("([^:]*)$") rooms[room] = (rooms[room] or 0) + 1 end
        for where in pairs(RG.db.bosses) do if rooms[where:match("([^:]*)$")] > 2 then RG.db.bosses[where] = nil end end
        RG.db.bossesChecked = true
    end
    local _, class = UnitClass("player")
    RG.class = RG.classes[class]
    RG.className = class
    for _, fn in ipairs(starters) do fn() end
end)

function RotationGod_OnCompartmentClick() RG.ToggleSettings() end
SLASH_ROTATIONGOD1, SLASH_ROTATIONGOD2 = "/rotationgod", "/rg"
SlashCmdList.ROTATIONGOD = function() RG.ToggleSettings() end
