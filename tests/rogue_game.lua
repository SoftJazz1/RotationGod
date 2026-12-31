-- What rogue abilities do in the stand-in game. Written from the simulator's spell table, apart from the addon's own data.
Spells = {
    Stealth = { id = 1787, free = true, cd = 10, need = function() return not Game.combat end, run = function() Game.stealth = true end },
    Garrote = { id = 11290, cost = 50, cp = 1, dot = 18, need = function() return Game.stealth or (Game.buffs[1329326] or 0) > Sim.now end, run = function() Game.buffs[1329326] = nil end },
    Vanish = { id = 1857, free = true, cd = 300, run = function() Game.stealth = true end },
    Preparation = { id = 14185, cd = 600, run = function() Game.cd = { [14185] = Game.cd[14185] } end },
    Shank = { id = 1329549, cost = 5, cd = 10, run = function() Game.energy = math.min(Game.max, Game.energy + 25 + 3 * (Game.talents[1329284] or 0)) if (Game.talents[1329286] or 0) == 5 then Game.cp = math.min(5, Game.cp + 2) end end },
    Premeditation = { id = 14183, free = true, cd = 120, cp = 2 },
    DeathMark = { id = 1325758, cost = 25, cd = 10, dot = 6, finish = true },
    Rupture = { id = 11275, cost = 25, dot = function(cp) return 6 + 2 * cp + 6 * (Game.talents[1329256] or 0) end, finish = true },
    SliceAndDice = { id = 6774, cost = 25, finish = true, run = function(cp) Game.buffs[6774] = Sim.now + (6 + 3 * cp) * (1 + 0.05 * (Game.talents[14165] or 0)) end },
    Eviscerate = { id = 11300, cost = 35, finish = true, run = function() Game.buffs[14177] = nil if Game.held[14177] then Game.held[14177] = nil Game.cd[14177] = { Sim.now, 180 } end end },
    GhostlyStrike = { id = 14278, cost = 40, cp = 1, cd = 20, run = function() Game.buffs[1329326] = Sim.now + 7 end },
    Hemorrhage = { id = 16511, cost = 35, cp = 1, dot = 15 },
    Mutilate = { id = 1241584, cost = 60, cp = 2 },
    Backstab = { id = 11281, cost = 60, cp = 1 },
    SinisterStrike = { id = 11294, cost = 45, cp = 1, run = function() Spells.Eviscerate.run() end },
    ColdBlood = { id = 14177, free = true, cd = 180, run = function() Game.buffs[14177] = Sim.now + 3600 Game.held[14177] = true end },
    BladeFlurry = { id = 13877, cost = 25, cd = 120, run = function() Game.buffs[13877] = Sim.now + 15 end },
    AdrenalineRush = { id = 13750, cd = 300, run = function() Game.buffs[13750] = Sim.now + 15 end },
    EluneLight = { id = 1259799, free = true, cd = 180, run = function() Game.buffs[1259799] = Sim.now + 15 end },
}
local byID = {}
for name, s in pairs(Spells) do byID[s.id] = name Costs[s.id] = s.cost end
local COMMON = { "Stealth", "Garrote", "Vanish", "Shank", "Rupture", "SliceAndDice", "Eviscerate", "SinisterStrike", "Backstab" }
function Learn(...) for _, n in ipairs({ ... }) do Game.known[Spells[n].id] = n end end
Learn(unpack(COMMON))
-- Nameplates: your target and Game.adds others.
Game.adds = 0
local exists = UnitExists
UnitExists = function(u) local n = u:match("^nameplate(%d+)") if n then return Game.target ~= nil and tonumber(n) <= 1 + Game.adds end return exists(u) end
-- An enemy's health is always hidden, also as a share. A curve turns it into something else, just as hidden.
local function share() return Game.target and Game.target.health or 1 end
local function sealed(v) local h = Hidden(0) rawset(h, "v", v) return Game.open and v or h end
function UnitHealth() return sealed(share() * 5000) end
function UnitHealthMax() return sealed(5000) end
C_CurveUtil = { CreateCurve = function() local c = { points = {} } function c:AddPoint(x, y) self.points[#self.points + 1] = { x, y } end return c end }
function UnitHealthPercent(_, _, curve)
    if Game.refuse then error("not for addons") end
    local x, p = share(), curve.points
    for i = 2, #p do if x <= p[i][1] then local a, b = p[i - 1], p[i] return sealed(a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1])) end end
end
-- What a player sees: the ability over the big icon, or nil.
function Over() local f = RG.last if f and f:IsShown() and RG.bar:IsShown() then local a = f._alpha return (type(a) == "table" and rawget(a, "v") or a) > 0.5 end return false end
-- Talent builds as the simulator writes them: a digit a talent, tree by tree, in its own order.
local ORDER = {
    { 13741, 14144, 14138, 14156, 14168, 14165, 14983, 1329256, 14128, 16513, 14177, 14113, 14179, 1329328, 14174, 14186, 399956 },
    { 14162, 13732, 13712, 1224716, 13713, 13705, 13743, 13742, 14251, 1329265, 13754, 1310711, 30919, 18427, 13715, 13877, 13960, 1329284, 13750 },
    { 13983, 13958, 14057, 14082, 13975, 14079, 1224782, 13976, 14183, 14171, 13981, 14278, 1310728, 30894, 14185, 16511, 1329286, 1316709 },
}
Game.trees = ORDER
local TEACH = { [14177] = "ColdBlood", [399956] = "Mutilate", [13877] = "BladeFlurry", [13750] = "AdrenalineRush", [14183] = "Premeditation", [14278] = "GhostlyStrike", [14185] = "Preparation", [16511] = "Hemorrhage", [1316709] = "DeathMark" }
local function build(text)
    Game.talents = {}
    local tree = 0
    for part in (text .. "-"):gmatch("(%d*)%-") do
        tree = tree + 1
        for i = 1, #part do
            local id, rank = ORDER[tree][i], tonumber(part:sub(i, i))
            if rank > 0 then Game.talents[id] = rank if TEACH[id] then Learn(TEACH[id]) end end
        end
    end
    Game.max = 100 + 5 * (Game.talents[14983] or 0) Game.energy = Game.max
    Costs[11294] = 45 - ((Game.talents[13732] or 0) * 2.5)
    Costs[11290] = 50 - 10 * (Game.talents[14082] or 0)
end
Build = build
function Combat() build("00530320201-3200132202012321551") end
function CombatDaggers() build("005303002-3203030202012321351-005") Game.gear = { [16] = 11, [17] = 12 } end
function Subtlety() build("005320012-320002-025210231321101151") end
function SubtletySlice() build("005303012-320001-025210231321101151") end
function Assassination() build("00530311231251031-32030302020103-001") Game.gear = { [16] = 11, [17] = 12 } end
local n = 0
function Enemy(kind) n = n + 1 return { guid = "Creature-" .. n, kind = kind or "normal", auras = {}, plate = {} } end
function Target(e) Game.target = e Game.cp = 0 Sim.Fire("PLAYER_TARGET_CHANGED") end
-- Press an ability. Fails the test when the game would refuse it.
function Press(name, miss)
    local s = Spells[name]
    assert(Game.known[s.id], "don't know " .. name)
    assert(not Game.held[s.id], name .. " is already waiting to be used")
    assert(not (Game.cd[s.id] and Game.cd[s.id][1] + Game.cd[s.id][2] > Sim.now + 0.001), name .. " is on cooldown")
    assert(s.free or Game.gcd <= Sim.now + 0.001, name .. " during the global cooldown")
    assert(Game.energy + 0.001 >= (Costs[s.id] or 0), name .. " without energy")
    assert(not s.need or s.need(), name .. " not allowed now")
    assert(not s.finish or Game.cp > 0, name .. " without combo points")
    Game.energy = Game.energy - (Costs[s.id] or 0)
    if not s.free then Game.gcd = Sim.now + 1 end
    if s.cd then Game.cd[s.id] = { Sim.now, name == "Shank" and 10 - 0.4 * (Game.talents[1329284] or 0) + (Game.slow or 0) or s.cd } end
    if s.cost then Game.stealth, Game.combat = false, true end
    if not miss then
        local cp = Game.cp
        local bleeds = name == "Garrote" or name == "Rupture"
        if bleeds then Game.bleeds = (Game.bleeds or 0) + 1 end
        if bleeds and Game.target.immune then
            local function word() if not Game.silent then Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 1) end end
            if not Game.late then word() end
            Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", s.id)
            if Game.late then word() end
            return
        end
        if not Game.mute then Sim.Fire("UNIT_COMBAT", "target", "WOUND", "", 100, 1) end
        if s.finish then Game.cp = 0 end
        if s.dot then Game.target.auras[s.id] = Sim.now + (type(s.dot) == "function" and s.dot(cp) or name == "Garrote" and 18 + 9 * (Game.talents[1329256] or 0) or s.dot) end
        if s.run then s.run(cp) end
        Game.cp = math.min(5, Game.cp + (s.cp or 0) + (name == "Garrote" and (Game.talents[13976] or 0) == 3 and 1 or 0))
    end
    Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", s.id)
end
local NAMES = { stealth="Stealth", garrote="Garrote", vanish="Vanish", preparation="Preparation", shank="Shank", premeditation="Premeditation", deathMark="DeathMark", rupture="Rupture", sliceAndDice="SliceAndDice", eviscerate="Eviscerate",
    ghostlyStrike="GhostlyStrike", hemorrhage="Hemorrhage", mutilate="Mutilate", backstab="Backstab", sinisterStrike="SinisterStrike", coldBlood="ColdBlood", bladeFlurry="BladeFlurry", adrenalineRush="AdrenalineRush", eluneLight="EluneLight" }
function Shown() local t = {} for i, step in ipairs(RG.plan or {}) do t[i] = NAMES[step.key] or step.key end return table.concat(t, " ") end
-- Someone who always presses the big icon, for so many seconds. Returns what was pressed, and when.
function Follow(seconds)
    local stop, log = Sim.now + seconds, {}
    while Sim.now < stop do
        Sim.Wait(0.1)
        local first = RG.plan and RG.plan[1]
        local s = first and Spells[NAMES[first.key]]
        if first and first.wait < 0.05 and (s.free or Game.gcd <= Sim.now) and Game.energy >= (Costs[s.id] or 0) then Press(NAMES[first.key]) log[#log + 1] = { NAMES[first.key], Sim.now, Game.energy, Game.cp } end
    end
    return log
end
