-- What hunter abilities do in the stand-in game: mana, cast times, shared cooldowns, range. Written from the simulator's spell table, apart from the addon's own data.
Game.class = { "Hunter", "HUNTER", 3 }
Game.mana, Game.maxMana, Game.manaRegen, Game.distance, Game.pet, Game.adds, Game.ammo, Game.tracking, Game.level = 4000, 4000, 20, 25, true, 0, 1000, nil, 60
Game.gear = { [18] = 60, [0] = 2515 }
Spells = {
    AimedShot = { ids = { 19434, 20900, 20901, 20902, 20903, 20904 }, levels = { 20, 28, 36, 44, 52, 60 }, cost = 310, cast = 2, cat = "a", cd = 6, shot = true },
    MultiShot = { ids = { 2643 }, levels = { 18 }, cost = 300, cast = 0.5, cat = "a", cd = 6, shot = true },
    StriderKick = { ids = { 1317257 }, cost = 100, cat = "a", cd = 8, melee = true, talent = true },
    ArcaneShot = { ids = { 3044, 14281, 14282, 14283, 14284, 14285, 14286, 14287 }, levels = { 6, 12, 20, 28, 36, 44, 52, 60 }, cost = 230, cat = "h", cd = 6, shot = true },
    SummonHawk = { ids = { 1293241, 1293525, 1293526, 1293527 }, cost = 230, cat = "h", cd = 6, shot = true, any = true, talent = true },
    SerpentSting = { ids = { 1978, 13549, 13550, 13551, 13552, 13553, 13554, 13555, 25295 }, levels = { 4, 10, 18, 26, 34, 42, 50, 58, 99 }, cost = 230, dot = 15, shot = true },
    SniperShot = { ids = { 1310687, 1310785, 1310786 }, cost = 365, cast = 4, cat = "s", cd = 15, shot = true, talent = true },
    Volley = { ids = { 1510, 14294, 14295 }, levels = { 40, 50, 58 }, cost = 490, channel = 6, cat = "v", cd = 30, shot = true },
    HuntersMark = { ids = { 1130, 14323, 14324, 14325 }, levels = { 6, 22, 40, 58 }, cost = 60, dot = 120, quiet = true },
    RaptorStrike = { ids = { 2973, 14260, 14261, 14262, 14263, 14264, 14265, 14266 }, levels = { 1, 8, 16, 24, 32, 40, 48, 56 }, cost = 100, free = true, cat = "r", cd = 6, melee = true, swing = true },
    MongooseBite = { ids = { 1495, 14269, 14270, 14271 }, levels = { 16, 30, 44, 58 }, cost = 65, cat = "m", cd = 5, melee = true, proc = true },
    WingClip = { ids = { 2974, 14267, 14268 }, levels = { 12, 38, 60 }, cost = 80, dot = 10, melee = true },
    ImmolationTrap = { ids = { 13795, 14302, 14303, 14304, 14305 }, levels = { 16, 26, 36, 46, 56 }, cost = 245, cat = "t", cd = 30 },
    ExplosiveTrap = { ids = { 13813, 14316, 14317 }, levels = { 34, 44, 54 }, cost = 520, cat = "t", cd = 30 },
    RapidFire = { ids = { 3045 }, levels = { 26 }, cost = 100, free = true, cat = "rf", cd = 300, buff = 15 },
    BestialWrath = { ids = { 19574 }, cost = 300, free = true, cat = "bw", cd = 120, buff = 18, talent = true, need = function() return Game.pet end },
    TrueshotAura = { ids = { 1299346, 1299348, 19506, 20905, 20906 }, cost = 525, buff = 1800, talent = true },
    Hawk = { ids = { 13165, 14318, 14319, 14320, 14321, 14322, 25296 }, levels = { 10, 18, 28, 38, 48, 58, 99 }, cost = 110, aspect = true },
    Beast = { ids = { 13161, 1299445, 1299446, 1299447 }, levels = { 30, 40, 50, 60 }, cost = 110, aspect = true },
    Viper = { ids = { 415423 }, aspect = true },
    TrackBeasts = { ids = { 1494 }, levels = { 1 }, track = true }, TrackHumanoids = { ids = { 19883 }, levels = { 10 }, track = true }, TrackUndead = { ids = { 19884 }, levels = { 18 }, track = true },
    EluneLight = { ids = { 1259799 }, levels = { 1 }, free = true, cat = "e", cd = 180, buff = 15 },
}
local byID, KEYS = {}, {}
for name, s in pairs(Spells) do for _, id in ipairs(s.ids) do byID[id] = name end end
for k, v in pairs({ aimedShot = "AimedShot", multiShot = "MultiShot", striderKick = "StriderKick", arcaneShot = "ArcaneShot", summonHawk = "SummonHawk", serpentSting = "SerpentSting", sniperShot = "SniperShot", volley = "Volley", huntersMark = "HuntersMark",
    raptorStrike = "RaptorStrike", mongooseBite = "MongooseBite", wingClip = "WingClip", immolationTrap = "ImmolationTrap", explosiveTrap = "ExplosiveTrap", rapidFire = "RapidFire", bestialWrath = "BestialWrath", trueshotAura = "TrueshotAura",
    aspectOfTheHawk = "Hawk", aspectOfTheBeast = "Beast", aspectOfTheViper = "Viper", trackBeasts = "TrackBeasts", trackHumanoids = "TrackHumanoids", trackUndead = "TrackUndead", eluneLight = "EluneLight" }) do KEYS[k] = v end
local function top(s) for i = #s.ids, 1, -1 do if Game.known[s.ids[i]] then return s.ids[i] end end end
-- Everything a trainer teaches by that level.
function Level(n)
    Game.level, Game.known = n, {}
    for name, s in pairs(Spells) do for i, at in ipairs(s.levels or {}) do if n >= at then Game.known[s.ids[i]] = name end end end
    if n >= 10 then Game.known[883] = "Call Pet" end
end
Level(60)
local ORDER = {
    { 19552, 19583, 1223755, 19549, 24443, 19559, 19596, 19616, 19572, 19598, 1293241, 19578, 19577, 19590, 19621, 19574 },
    { 19498, 19407, 19426, 1310661, 19416, 1223984, 415405, 19454, 415370, 1299346, 19485, 1223987, 19461, 19503, 19507, 1310687 },
    { 24293, 19295, 19184, 19159, 19255, 19228, 19239, 19290, 19263, 19376, 1310627, 19306, 440529, 1310532, 1310496, 1317257, 19168, 1310533 },
}
Game.trees = ORDER
function Build(text)
    Game.talents = {} local tree = 0
    for part in (text .. "-"):gmatch("(%d*)%-") do
        tree = tree + 1
        for i = 1, #part do
            local id, rank = ORDER[tree][i], tonumber(part:sub(i, i))
            if rank > 0 then Game.talents[id] = rank if byID[id] then for _, one in ipairs(Spells[byID[id]].ids) do Game.known[one] = byID[id] end end end
        end
    end
    if Game.talents[415370] then Game.pet = false end
end
function Beasts() Build("5320001505101251-00530502014") end
function Marks() Build("502-0053552501520051-5") end
function Survival() Build("3-00510503113-52225303000021004") end
function Weave() Build("-00530501114-500230230050221051") end
function Melee() Build("53200005001-005005-5002302300500221") end
---------------------------------------------------------------------------------- the client, for a hunter
local function fight(k) return Game.hide[k] and (Game.combat or Game.dungeon and k == "guid") end
local function hide(v, yes) if yes then return Hidden(v) end return v end
UnitPowerMax = function() return Game.maxMana end
UnitPower = function() return hide(math.floor(Game.mana), fight("power")) end
GetComboPoints = nil
GetManaRegen = function() return hide(Game.manaRegen, fight("power")), hide(Game.manaRegen, fight("power")) end
UnitLevel = function(u) return u == "target" and Game.target and Game.target.level or Game.level end
UnitExists = function(u) if u == "pet" then return Game.pet ~= false end local n = u:match("^nameplate(%d+)") if n then return Game.target ~= nil and tonumber(n) <= 1 + Game.adds end return u == "target" and Game.target ~= nil end
local dead = UnitIsDeadOrGhost
UnitIsDeadOrGhost = function(u) if u == "pet" then return Game.pet == "dead" end return dead(u) end
UnitClassification = function() local k = Game.target and Game.target.kind or "normal" return k == "boss" and "elite" or k end
C_PetInfo = { GetPetHappiness = function() return Game.mood or 3, 125, 1 end }
GetInventoryItemCount = function() return Game.ammo > 0 and Game.ammo or 1 end
UnitUsesAmmo = function() return true end
C_Item.GetItemInfoInstant = function(id) return id, "", "", "", 1, id == 60 and 2 or 0, id == 60 and 2 or 0 end
C_Minimap = { GetNumTrackingTypes = function() return 2 end, GetTrackingInfo = function(i) if i == 1 then return { name = "Mail", texture = 1, active = false, type = "other", subType = 0 } end return { name = "x", texture = 1, active = Game.tracking ~= nil, type = "spell", subType = 0, spellID = Game.tracking } end }
local function dist(u) return u == "target" and Game.distance or 5 + Game.distance - 5 end
C_Spell.GetSpellPowerCost = function(id) local s = byID[id] and Spells[byID[id]] return s and s.cost and { { type = 0, cost = Costs[id] or s.cost } } or nil end
C_Spell.GetSpellInfo = function(id) local s = byID[id] and Spells[byID[id]] return s and { castTime = (s.cast or 0) * 1000 * (Game.haste or 1), minRange = 0, maxRange = 35 } end
C_Spell.IsCurrentSpell = function(id) return Game.waiting == byID[id] and Game.waiting ~= nil end
C_Spell.IsSpellUsable = function(id)
    local s = Spells[byID[id]] if not s then return false, false end
    if s.proc and not ((Game.window or 0) > Sim.now) then return false, false end
    return Game.mana >= (s.cost or 0), Game.mana < (s.cost or 0)
end
C_Spell.IsSpellInRange = function(id, u)
    local s = Spells[byID[id]] or {}
    local d = dist(u)
    if s.melee then return d <= 5 elseif s.any then return d <= 35 elseif s.shot then return d >= 8 and d <= 35 end return true
end
C_Spell.GetSpellCooldown = function(id)
    local s = Spells[byID[id]] or {} local e = s.cat and Game.cd[s.cat]
    local on, gcd = e and e[1] + e[2] > Sim.now, Game.gcd > Sim.now
    return { startTime = hide(on and e[1] or gcd and Game.gcd - 1.5 or 0, fight("cooldowns")), duration = hide(on and e[2] or gcd and 1.5 or 0, fight("cooldowns")), isActive = on or gcd or false, isEnabled = true }
end
local auras = C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex = function(u, i, filter)
    if not filter:find("PLAYER") and Game.target and Game.target.others and i == 1 then return { spellId = Game.target.others, expirationTime = Sim.now + 60 } end
    return auras(u, i - ((not filter:find("PLAYER") and Game.target and Game.target.others) and 1 or 0))
end
local n = 0
function Enemy(kind) n = n + 1 return { guid = "Creature-0-1-2-3-" .. 900 + n .. "-0A", kind = kind or "normal", auras = {}, plate = {} } end
function Target(e) Game.target = e Sim.Fire("PLAYER_TARGET_CHANGED") end

local flying, swing = {}, nil
local function fire(e, ...) Sim.Fire(e, "player", ...) end
local wait = Sim.Wait
function Sim.Wait(seconds)
    local stop = Sim.now + seconds
    while Sim.now < stop - 0.0001 do
        local was = Sim.now
        Game.mana = math.min(Game.maxMana, Game.mana + Game.manaRegen * 0.05)
        if (Game.buffs[415423] or 0) > Sim.now then Game.mana = math.min(Game.maxMana, Game.mana + Game.maxMana * 0.1 / 60) end
        wait(0.05)
        for i = #flying, 1, -1 do local f = flying[i] if f.at <= Sim.now then table.remove(flying, i) f.run() end end
        if Game.waiting and swing and swing <= Sim.now then local w = Game.waiting Game.waiting = nil Land(w) end
        if Game.dodge and Game.combat and math.floor(Sim.now / 9) ~= math.floor(was / 9) and Game.distance <= 5 then Game.window = Sim.now + 5 end
    end
end
-- The moment an ability goes off.
function Land(name)
    local s = Spells[name] local id, e = top(s), Game.target
    Game.mana = Game.mana - (s.cost or 0)
    if s.cd then Game.cd[s.cat] = { Sim.now, s.cd } end
    if (s.shot or s.melee) then Game.combat = true end
    if s.proc then Game.window = 0 end
    if s.buff then Game.buffs[id] = Sim.now + s.buff end
    if s.aspect then for _, a in ipairs({ "Hawk", "Beast", "Viper" }) do for _, one in ipairs(Spells[a].ids) do Game.buffs[one] = nil end end Game.buffs[id] = Sim.now + 3600 end
    if s.track then Game.tracking = id end
    if s.dot then
        Game.stings = (Game.stings or 0) + (name == "SerpentSting" and 1 or 0)
        flying[#flying + 1] = { at = Sim.now + (s.shot and Game.distance / 40 or 0), run = function()
            if name == "SerpentSting" and e.immune then if not Game.silent then Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 8) end else e.auras[id] = Sim.now + s.dot end
        end }
    end
    if s.shot and not s.dot then flying[#flying + 1] = { at = Sim.now + Game.distance / 40, run = function() Sim.Fire("UNIT_COMBAT", "target", "WOUND", "", 100, 1) end } end
    fire("UNIT_SPELLCAST_SUCCEEDED", "cast" .. name, id)
end
-- Press an ability. Fails the test when the game would refuse it.
function Press(name, stop)
    local s = Spells[name] local id = top(s)
    assert(id, "don't know " .. name)
    local e = s.cat and Game.cd[s.cat]
    assert(not (e and e[1] + e[2] > Sim.now + 0.001), name .. " is on cooldown")
    assert(s.free or Game.gcd <= Sim.now + 0.001, name .. " during the global cooldown")
    assert(Game.mana + 0.001 >= (s.cost or 0), name .. " without mana")
    assert(not s.need or s.need(), name .. " not allowed now")
    assert(not s.proc or (Game.window or 0) > Sim.now, name .. " without its chance")
    assert(not s.melee or Game.distance <= 5, name .. " from too far")
    assert(not s.shot or s.any or Game.distance >= 8, name .. " from too close")
    assert(Game.waiting ~= name, name .. " is already waiting")
    if s.swing then Game.waiting, swing = name, Sim.now + 1 Sim.Fire("CURRENT_SPELL_CAST_CHANGED") return end
    if not s.free then Game.gcd = Sim.now + 1.5 end
    if s.cast then
        fire("UNIT_SPELLCAST_START", "cast" .. name, id)
        Sim.Wait(stop or s.cast * (Game.haste or 1))
        if stop then fire("UNIT_SPELLCAST_INTERRUPTED", "cast" .. name, id) fire("UNIT_SPELLCAST_STOP", "cast" .. name, id) return end
        if Game.late then fire("UNIT_SPELLCAST_STOP", "cast" .. name, id) Land(name) else Land(name) fire("UNIT_SPELLCAST_STOP", "cast" .. name, id) end
        return
    end
    Land(name)
    if s.channel then Game.gcd = Sim.now + s.channel Sim.Wait(s.channel) fire("UNIT_SPELLCAST_CHANNEL_STOP", "cast" .. name, id) end
end
function Shown() local t = {} for i, step in ipairs(RG.plan or {}) do t[i] = KEYS[step.key] or step.key end return table.concat(t, " ") end
-- Someone who always presses the big icon, and walks when it's out of reach. walks = false: stays where they are.
function Follow(seconds, walks)
    local stop, log = Sim.now + seconds, {}
    while Sim.now < stop do
        Sim.Wait(0.1)
        local first = RG.plan and RG.plan[1]
        local name = first and KEYS[first.key]
        local s = name and Spells[name]
        if first and first.wait < 0.05 and not first.poor and (s.free or Game.gcd <= Sim.now) and Game.mana >= (s.cost or 0) then
            local far = s.melee and Game.distance > 5 or s.shot and not s.any and Game.distance < 8
            if far and walks ~= false then Sim.Wait(1.2) Game.distance = s.melee and 4 or 12 Sim.Wait(0.1)
            elseif not far then local t = Sim.now Press(name) log[#log + 1] = { name, t, Game.mana, Game.distance } end
        end
    end
    return log
end
