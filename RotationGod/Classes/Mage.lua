-- Mage. The priority lists, cooldowns and talent effects follow WoWSims Forever
-- (https://github.com/wowsims/forever, MIT license, see LICENSE-WoWSims.txt),
-- ui/specs/mage/dps/apls (arcane, arcaneFireFill, deepFire, ffb, frost) and sim/mage, commit 98b4a38, 2026-12-27.
-- One list serves all specs and all levels: a line only counts when you know the ability.
-- Differences from the simulator are marked "Ours", with the numbers in docs/NOTES.md. Mana costs come from the game.
local _, RG = ...
local E = RG.Engine
local Buff, Debuff, Wait, Stack = E.Buff, E.Debuff, E.Wait, E.Stack
local function T(s, name) return s.talent[name] or 0 end
local LONG = 60 * 60
local FIRE, FROST, ARCANE = 4, 16, 64

local function up(key, seconds) return function(s) s.buff[key] = s.t + seconds end end
local function armor(key)
    return function(s)
        s.buff.frostArmor, s.buff.iceArmor, s.buff.mageArmor = nil, nil, nil
        s.buff[key] = s.t + 1800
    end
end
-- Heating Up: a quarter off the next Pyroblast each, three at most. Only Fire Blast is sure to give one.
local function heat(s) s.stack.heat = math.min(3, Stack(s, "heat") + 1) s.buff.heat = s.t + 20 end
local function gem(least, most) return function(s) s.energy = s.energy + (least + most) / 2 end end
-- How often Winter's Chill lands: the talent's chance, lower for the short early ranks of Frostbolt.
local RANKCAST = { 1.5, 1.8, 2.2, 2.6 }
local function chill(s, chance)
    if chance <= 0 then return end
    s.debuff.chillN = math.min(5, (Debuff(s, "chill") > 0 and s.debuff.chillN or 0) + chance)
    s.debuff.chill = s.t + 15
end

-- school: 4 fire, 16 frost, 64 arcane. group: abilities on one cooldown. stacking: its price rises with each use.
-- varies: its cast time depends on the fight, worked out in CastTime below.
local spells = {
    fireball = { ids = { 133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306 }, shot = true, school = FIRE, cast = 3 },
    frostbolt = { ids = { 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 }, shot = true, school = FROST, cast = 2.5,
        effect = function(s)
            local full, less = RANKCAST[s.rank.frostbolt] or 3, 0.1 * T(s, "improvedFrostbolt")
            chill(s, T(s, "wintersChill") / 5 * (full - less) / (3 - less))
        end },
    frostfireBolt = { ids = { 401502, 1237312, 1237313 }, shot = true, school = FIRE + FROST, cast = 3 },
    scorch = { ids = { 2948, 8444, 8445, 8446, 10205, 10206, 10207 }, shot = true, school = FIRE, cast = 1.5,
        effect = function(s)
            local chance = T(s, "improvedScorch") / 3
            if chance <= 0 then return end
            s.debuff.scorchedN = math.min(5, (Debuff(s, "scorched") > 0 and s.debuff.scorchedN or 0) + chance)
            s.debuff.scorched = s.t + 30
        end },
    pyroblast = { ids = { 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 }, shot = true, school = FIRE, cast = 6, varies = true,
        effect = function(s) if not s.instant then s.buff.heat, s.stack.heat = nil, nil end end },
    fireBlast = { ids = { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }, shot = true, school = FIRE, group = "blast",
        cooldown = function(s) return 8 - T(s, "improvedFireBlast") end, effect = function(s) if T(s, "heatingUp") > 0 then heat(s) end end },
    iceLance = { ids = { 1312002, 400640, 1240044, 1240045, 1240046, 1240047 }, shot = true, school = FROST, cooldown = 8, group = "blast",
        effect = function(s) if Buff(s, "fingers") > 0 then chill(s, T(s, "wintersChill") / 5) end end },
    coneOfCold = { ids = { 120, 8492, 10159, 10160, 10161 }, shot = true, school = FROST, cooldown = 10, effect = function(s) s.debuff.chill, s.debuff.chillN = nil, nil end },
    arcaneBlast = { ids = { 400574, 1239696, 1239697, 1239699, 1239700 }, shot = true, school = ARCANE, cast = 1.5, stacking = true,
        effect = function(s)
            local n = Stack(s, "charges")
            if n == 0 then s.buff.charges = s.t + 18 end
            s.stack.charges = math.min(4, n + 1)
        end },
    arcaneWrath = { ids = { 1326079, 1326080, 1326081, 1326082 }, shot = true, school = ARCANE, cast = 3, cooldown = 6 },
    arcaneMissiles = { ids = { 5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345 }, shot = true, school = ARCANE,
        channel = function(s) return (s.rank.arcaneMissiles == 1 and 3 or s.rank.arcaneMissiles == 2 and 4 or 5) * (Buff(s, "barrage") > 0 and 0.5 or 1) end,
        effect = function(s) s.buff.barrage = nil end },
    blizzard = { ids = { 10, 6141, 8427, 10185, 10186, 10187 }, shot = true, school = FROST, channel = 8 },
    flamestrike = { ids = { 2120, 2121, 8422, 8423, 10215, 10216 }, shot = true, school = FIRE, cast = 3 },
    iceBarrier = { ids = { 11426, 13031, 13032, 13033 }, cooldown = 30, effect = up("barrier", 60) },
    coldSnap = { ids = { 12472 }, offGCD = true, cooldown = 600, effect = function(s) s.cd.coneOfCold, s.cd.iceBarrier = nil, nil end },
    evocation = { ids = { 12051 }, cooldown = 480, channel = 8, effect = function(s) s.energy = s.maxEnergy end },
    combustion = { ids = { 11129 }, offGCD = true, cooldown = 180, group = "burst", effect = up("combustion", LONG) },
    presenceOfMind = { ids = { 12043 }, offGCD = true, cooldown = 180, group = "burst", effect = up("presence", LONG) },
    arcanePower = { ids = { 12042 }, offGCD = true, cooldown = 180, effect = up("arcanePower", 15) },
    arcaneIntellect = { ids = { 1459, 1460, 1461, 10156, 10157 }, effect = up("arcaneIntellect", LONG) },
    frostArmor = { ids = { 168, 7300, 7301 }, effect = armor("frostArmor") },
    iceArmor = { ids = { 7302, 7320, 10219, 10220 }, effect = armor("iceArmor") },
    mageArmor = { ids = { 6117, 22782, 22783 }, effect = armor("mageArmor") },
    shoot = { ids = { 5019 }, shot = true, needs = function(s) return s.wand end },
    -- One a kind in your bags, all on one cooldown.
    manaRuby = { ids = { 10058 }, item = 8008, offGCD = true, cooldown = 120, group = "gem", effect = gem(1000, 1200) },
    manaCitrine = { ids = { 10057 }, item = 8007, offGCD = true, cooldown = 120, group = "gem", effect = gem(775, 925) },
    manaJade = { ids = { 10052 }, item = 5513, offGCD = true, cooldown = 120, group = "gem", effect = gem(550, 650) },
    manaAgate = { ids = { 5405 }, item = 5514, offGCD = true, cooldown = 120, group = "gem", effect = gem(375, 425) },
    -- Racial abilities, as the simulator has them.
    readLeyline = { ids = { 1259705 }, cast = 0.5, cooldown = 120, effect = up("energized", 15) },
    eluneLight = { ids = { 1259799 }, offGCD = true, cooldown = 180, effect = up("eluneLight", 15) },
    berserking = { ids = { 20554 }, offGCD = true, cooldown = 180, effect = up("berserking", 15) },
}

local function share(s) return s.energy / math.max(1, s.maxEnergy) end
local function can(s, school) return not (s.no and s.no[school]) end
local function fills(school) return function(s) return s.main == school end end
-- Out of mana: less than a tenth, or not enough for what you'd cast next.
local function dry(s)
    local key = s.main == "frost" and "frostbolt" or s.main == "arcane" and "arcaneWrath" or "fireball"
    return s.combat and (share(s) <= (s.main == "frost" and 0.05 or 0.1) or s.known[key] and s.energy < E.Cost(RG.classes.MAGE, s, key)) or false
end
local function scorched(s) return Debuff(s, "scorched") > 0 and s.debuff.scorchedN or 0 end
local function chilled(s) return Debuff(s, "chill") > 0 and s.debuff.chillN or 0 end
-- Ours: five Scorches pay off after half a minute. Ordinary enemies are dead by then (docs/NOTES.md).
local function scorching(s) return s.main == "fire" and s.boss and T(s, "improvedScorch") > 0 end
-- When the big cooldowns go: with the Scorches up, or with Arcane Wrath.
local function burst(s)
    if not s.combat then return false end
    if scorching(s) then return scorched(s) >= 4.9 end
    if s.main == "arcane" and s.known.arcaneWrath then return Buff(s, "barrage") > 0 or Wait(s, "arcaneWrath") <= 0.001 end
    return true
end
local function crowd(s, count) return s.combat and s.enemies >= count end
local function bare(s) return s.buffsRead and not s.combat end
local function room(s, most) return s.combat and s.energy + most <= s.maxEnergy end

local list = {
    -- Before the fight.
    { "arcaneIntellect", when = function(s) return bare(s) and Buff(s, "arcaneIntellect") == 0 end },
    { "mageArmor", when = function(s) return bare(s) and Buff(s, "mageArmor") + Buff(s, "iceArmor") + Buff(s, "frostArmor") == 0 end },
    { "iceArmor", when = function(s) return bare(s) and not s.known.mageArmor and Buff(s, "iceArmor") + Buff(s, "frostArmor") == 0 end },
    { "frostArmor", when = function(s) return bare(s) and not s.known.iceArmor and not s.known.mageArmor and Buff(s, "frostArmor") == 0 end },
    -- What you open with, while the enemy is still far.
    { "pyroblast", when = function(s) return not s.combat and s.main == "fire" and can(s, FIRE) end },
    { "arcaneWrath", when = function(s) return not s.combat and s.main == "arcane" and can(s, ARCANE) end },

    -- Mana.
    { "manaRuby", when = function(s) return room(s, 1200) end },
    { "manaCitrine", when = function(s) return room(s, 925) end },
    { "manaJade", when = function(s) return room(s, 650) end },
    { "manaAgate", when = function(s) return room(s, 425) end },
    { "readLeyline", when = function(s) return dry(s) and E.Ready(s, "evocation") end },
    { "evocation", when = dry },

    -- Three quarters off: always worth it.
    { "pyroblast", when = function(s) return can(s, FIRE) and Stack(s, "heat") >= 3 end },

    -- Several enemies.
    { "coneOfCold", when = function(s) return s.main == "frost" and s.cone and crowd(s, 3) and Buff(s, "fingers") > 0 and can(s, FROST) end },
    { "iceLance", when = function(s) return s.main == "frost" and crowd(s, 3) and Buff(s, "fingers") > 0 and can(s, FROST) end },
    { "blizzard", when = function(s) return s.main == "frost" and crowd(s, 3) and can(s, FROST) end },
    { "flamestrike", when = function(s) return s.main ~= "frost" and crowd(s, 4) and can(s, FIRE) end },

    { "fireBlast", when = function(s) return s.main == "fire" and can(s, FIRE) and not (s.frostfire and Stack(s, "fingers") >= 2) end },
    { "scorch", when = function(s) return scorching(s) and can(s, FIRE) and (scorched(s) < 4.9 or Debuff(s, "scorched") < 5) end },

    { "combustion", big = true, when = burst },
    { "arcanePower", big = true, when = burst },
    { "eluneLight", big = true, when = burst },
    { "berserking", big = true, when = burst },

    -- Fire: one Arcane Charge for the spell damage. Long fights only.
    { "arcaneBlast", when = function(s) return s.main == "fire" and s.boss and can(s, ARCANE) and Buff(s, "charges") < 1.5 end },
    { "arcaneMissiles", when = function(s) return Buff(s, "barrage") > 0 and can(s, ARCANE) end },

    -- Arcane.
    { "presenceOfMind", big = true, when = function(s) return s.main == "arcane" and s.combat and Wait(s, "arcaneWrath") <= 0.001 end },
    { "arcaneWrath", when = function(s) return can(s, ARCANE) and s.main == "arcane" end },
    { "fireBlast", when = function(s) return s.main == "arcane" and can(s, FIRE) end },
    { "arcaneBlast", when = function(s) return s.main == "arcane" and can(s, ARCANE) and (Stack(s, "charges") < 3 or Buff(s, "charges") < 1.5 or share(s) >= 0.6) end },
    { "scorch", when = function(s) return s.main == "arcane" and can(s, FIRE) end },
    { "arcaneBlast", when = function(s) return s.main == "arcane" and can(s, ARCANE) and share(s) >= 0.3 end },

    -- Frost. The last charge of Fingers of Frost still counts for an Ice Lance right behind the Frostbolt that used it.
    { "coldSnap", big = true, when = function(s) return s.main == "frost" and s.cone and Wait(s, "coneOfCold") >= 7 end },
    { "coneOfCold", when = function(s) return s.main == "frost" and s.cone and can(s, FROST) and chilled(s) >= 4.9 end },
    { "iceLance", when = function(s) return s.main == "frost" and can(s, FROST) and s.t - (s.lastFinger or -10) < 0.2 end },
    { "iceBarrier", when = function(s) return s.main == "frost" and Buff(s, "barrier") <= 3 and (s.combat or s.maybeBoss or false) end },
    -- Ours: until you learn Ice Lance, which shares its cooldown.
    { "fireBlast", when = function(s) return s.main == "frost" and s.combat and not s.known.iceLance and can(s, FIRE) and share(s) >= 0.4 end },

    -- What fills the time. Scorch when a Fireball would make Fire Blast wait, in long fights.
    { "frostfireBolt", when = function(s) return s.main == "fire" and s.frostfire end },
    { "scorch", when = function(s) return scorching(s) and can(s, FIRE) and not s.frostfire and s.known.fireBlast and Wait(s, "fireBlast") < E.CastTime(RG.classes.MAGE, s, "fireball") end },
    { "fireball", when = function(s) return s.main == "fire" and can(s, FIRE) end },
    { "frostbolt", when = function(s) return s.main == "frost" and can(s, FROST) end },
    -- Whoever meets something immune to theirs.
    { "arcaneMissiles", when = function(s) return s.combat and can(s, ARCANE) and not can(s, FIRE) and not can(s, FROST) end },
    { "frostbolt", when = function(s) return can(s, FROST) and not (s.main == "arcane" and s.known.arcaneBlast and can(s, ARCANE)) end },
    { "fireball", when = function(s) return can(s, FIRE) and not (s.main == "arcane" and s.known.arcaneBlast and can(s, ARCANE)) end },
    -- Ours: no mana left. The wand costs nothing.
    { "shoot", when = function(s) return s.combat end },
}

RG.classes.MAGE = {
    name = "Mage", reminders = "mage", energy = 0, gcd = 1.5, casts = true, spells = spells, list = list, counts = true,
    AfterCast = function(s, spell)
        if spell.shot then s.combat = true end
        -- Presence of Mind goes with the next spell that has a cast time, Fingers of Frost with the next two of any kind.
        -- A Pyroblast made instant that way leaves Heating Up alone.
        if (spell.cast or 0) > 0 then s.instant = Buff(s, "presence") > 0 s.buff.presence = nil end
    end,
    Settle = function(s, spell)
        if not spell.shot or spell.ids[1] == 5019 or Buff(s, "fingers") == 0 then return end
        s.stack.fingers = Stack(s, "fingers") - 1
        if s.stack.fingers <= 0 then
            s.buff.fingers, s.stack.fingers = nil, nil
            if spell == spells.frostbolt then s.lastFinger = s.t end
        end
    end,
    Discount = function(s, key, cost)
        if key == "arcaneBlast" then return cost * (1 + Stack(s, "charges")) end
        if key == "arcaneMissiles" and Buff(s, "barrage") > 0 then return 0 end
        return cost
    end,
    CastTime = function(s, key, takes)
        if (spells[key].cast or 0) > 0 and Buff(s, "presence") > 0 then return 0 end
        if key == "pyroblast" then return 6 * (1 - 0.25 * Stack(s, "heat")) end
        return takes
    end,
    trees = { "Arcane", "Fire", "Frost" },
    choice = "school", touch = {}, reach = { "frostbolt", "fireball" },
    buffs = { mageArmor = true, iceArmor = true, frostArmor = true, arcanePower = true, eluneLight = true, berserking = true },
    -- By the effect's own number. Several: any of them, also from another mage.
    buffIDs = { arcaneIntellect = { 1459, 1460, 1461, 10156, 10157, 23028 }, heat = 400625, barrage = 400589, fingers = 400669, charges = 400573, barrier = 1326891, combustion = 11129, presence = 12043 },
    stacks = { heat = true, fingers = true, charges = true },
    debuffs = { scorched = true, chill = true }, debuffIDs = { [22959] = "scorched", [12579] = "chill" }, settle = 1.6,
    marks = { scorch = "scorched", frostbolt = "chill", iceLance = "chill", coneOfCold = "chill" },
    bleeds = {}, immuneKey = "noSchool", schools = { FIRE, FROST, ARCANE },
    -- What the game goes on telling in a fight when it hides your effects: prices, cast times, and which buttons light up.
    Signals = function(s, ask)
        local filler = ask.price("fireball") or ask.price("frostbolt")
        if ask.hidden("charges") and Buff(s, "arcanePower") == 0 then
            local now, one = ask.price("arcaneBlast"), s.cost.arcaneBlast
            if now and one and now > 0 and one > 0 then
                local n = math.max(0, math.min(4, math.floor(now / one + 0.5) - 1))
                ask.note("Arcane Charges by price")
                if n == 0 then s.buff.charges, s.stack.charges = nil, nil
                else s.stack.charges = n if Buff(s, "charges") == 0 then s.buff.charges = s.t + 18 end end
            end
        end
        if ask.hidden("barrage") then
            local missiles = ask.price("arcaneMissiles")
            local lit = ask.lit("arcaneMissiles", 400589)
            -- Free while the others are not: Missile Barrage. All free: Clearcasting, which says nothing about it.
            if lit or missiles == 0 and filler and filler > 0 then
                ask.note(lit and "Missile Barrage by its glow" or "Missile Barrage by price")
                if Buff(s, "barrage") == 0 then s.buff.barrage = s.t + 15 end
            elseif missiles and missiles > 0 then s.buff.barrage = nil end
        end
        if ask.hidden("heat") then
            local cast = ask.cast("pyroblast")
            if cast and Buff(s, "presence") == 0 then
                local n = math.max(0, math.min(3, math.floor((1 - cast / 6) * 4 + 0.5)))
                if n > 0 then ask.note("Heating Up by cast time") end
                if n == 0 then s.buff.heat, s.stack.heat = nil, nil
                else if Buff(s, "heat") == 0 or n > Stack(s, "heat") then s.buff.heat = s.t + 20 end s.stack.heat = n end
            end
        end
        if ask.hidden("fingers") then
            local lit = ask.lit("iceLance", 400669)
            if lit then
                ask.note("Fingers of Frost by its glow")
                if Buff(s, "fingers") == 0 then s.buff.fingers, s.stack.fingers = s.t + 15, 2 end
            elseif lit == false then s.buff.fingers, s.stack.fingers = nil, nil end
        end
    end,
    -- Which school you play. Auto goes by the tree with the most points.
    Prepare = function(s, choice)
        local trees, main = s.trees or { 0, 0, 0 }, choice
        s.cone = RG.db.cone
        if main ~= "arcane" and main ~= "fire" and main ~= "frost" then
            main = "frost"
            if trees[1] > trees[3] and trees[1] >= trees[2] then main = "arcane" elseif trees[2] > trees[3] then main = "fire" end
        end
        s.frostfire = s.known.frostfireBolt and main == "fire" and trees[3] >= 15 and (can(s, FIRE) or can(s, FROST)) or false
        -- Ours: Arcane has no filler of its own before Arcane Blast. Until then Frostbolt: it slows, and costs less than the Missiles.
        if main == "arcane" and not s.known.arcaneBlast then main = "frost" end
        if main == "frost" and not s.known.frostbolt then main = "fire" end
        if main == "frost" and not can(s, FROST) and s.known.fireball then main = "fire"
        -- Frostfire Bolt hits as whichever of the two hurts more.
        elseif main == "fire" and not can(s, FIRE) and not s.frostfire and s.known.frostbolt then main = "frost" end
        s.main = main
        s.style = main
    end,
}
