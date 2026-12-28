-- Hunter. The priority lists, cooldowns and talent effects follow WoWSims Forever
-- (https://github.com/wowsims/forever, MIT license, see LICENSE-WoWSims.txt),
-- ui/specs/hunter/dps/apls (turret, turret_hawk, normal_weave, melee) and sim/hunter, commit 98b4a38, 2026-12-27.
-- One list serves all specs and all levels: a line only counts when you know the ability.
-- Differences from the simulator are marked "Ours". Mana costs come from the game.
local _, RG = ...
local E = RG.Engine
local Buff, Debuff, Wait, Ready = E.Buff, E.Debuff, E.Wait, E.Ready
local function T(s, name) return s.talent[name] or 0 end
local LONG = 60 * 60

local ASPECTS = { "aspectOfTheHawk", "aspectOfTheMonkey", "aspectOfTheCheetah", "aspectOfThePack", "aspectOfTheWild", "aspectOfTheBeast", "aspectOfTheViper", "aspectOfTheFalcon" }
local function aspect(key)
    return function(s)
        for _, other in ipairs(ASPECTS) do s.buff[other] = nil end
        s.buff[key] = s.t + LONG
    end
end
local function up(key, seconds) return function(s) s.buff[key] = s.t + seconds end end
local function on(key, seconds) return function(s) s.debuff[key] = s.t + seconds end end
local function track(key) return function(s) s.tracked = key end end

-- shot: from range. melee: up close. group: abilities on one cooldown. nextSwing: goes with your next swing.
-- proc: only after something in the fight allows it, which the game tells.
local spells = {
    aimedShot = { ids = { 19434, 20900, 20901, 20902, 20903, 20904 }, shot = true, cast = 2, cooldown = 6, group = "aimed" },
    multiShot = { ids = { 2643 }, shot = true, cast = 0.5, cooldown = 6, group = "aimed" },
    striderKick = { ids = { 1317257 }, melee = true, cooldown = 8, group = "aimed" },
    arcaneShot = { ids = { 3044, 14281, 14282, 14283, 14284, 14285, 14286, 14287 }, shot = true, cooldown = 6, group = "arcane", effect = function(s) s.hawks = 0 end },
    summonHawk = { ids = { 1293241, 1293525, 1293526, 1293527 }, shot = true, anywhere = true, cooldown = 6, group = "arcane",
        effect = function(s) s.hawks = (s.t - (s.hawkAt or -100) < 18 and s.hawks or 0) + 1 s.hawkAt = s.t end },
    serpentSting = { ids = { 1978, 13549, 13550, 13551, 13552, 13553, 13554, 13555, 25295 }, shot = true, effect = on("serpentSting", 15) },
    sniperShot = { ids = { 1310687, 1310785, 1310786 }, shot = true, cast = 4, cooldown = 15 },
    volley = { ids = { 1510, 14294, 14295 }, shot = true, channel = 6, cooldown = 30 },
    huntersMark = { ids = { 1130, 14323, 14324, 14325 }, effect = on("huntersMark", 120) },
    raptorStrike = { ids = { 2973, 14260, 14261, 14262, 14263, 14264, 14265, 14266 }, melee = true, offGCD = true, nextSwing = true, cooldown = 6 },
    mongooseBite = { ids = { 1495, 14269, 14270, 14271 }, melee = true, proc = true, cooldown = 5 },
    counterattack = { ids = { 19306, 1242634, 20909, 20910 }, melee = true, proc = true, cooldown = 5 },
    wingClip = { ids = { 2974, 14267, 14268 }, melee = true, effect = on("wingClip", 10) },
    immolationTrap = { ids = { 13795, 14302, 14303, 14304, 14305 }, cooldown = 30, group = "trap" },
    explosiveTrap = { ids = { 13813, 14316, 14317 }, cooldown = 30, group = "trap" },
    rapidFire = { ids = { 3045 }, offGCD = true, cooldown = 300, effect = up("rapidFire", 15) },
    bestialWrath = { ids = { 19574 }, offGCD = true, cooldown = 120, needs = function(s) return s.pet end, effect = up("bestialWrath", 18) },
    trueshotAura = { ids = { 1299346, 1299348, 19506, 20905, 20906 }, effect = up("trueshotAura", 1800) },
    aspectOfTheHawk = { ids = { 13165, 14318, 14319, 14320, 14321, 14322, 25296 }, effect = aspect("aspectOfTheHawk") },
    aspectOfTheMonkey = { ids = { 13163 }, effect = aspect("aspectOfTheMonkey") },
    aspectOfTheCheetah = { ids = { 5118 }, effect = aspect("aspectOfTheCheetah") },
    aspectOfTheBeast = { ids = { 13161, 1299445, 1299446, 1299447 }, effect = aspect("aspectOfTheBeast") },
    aspectOfTheFalcon = { ids = { 469145 }, effect = aspect("aspectOfTheFalcon") },
    aspectOfTheViper = { ids = { 415423 }, effect = aspect("aspectOfTheViper") },
    trackBeasts = { ids = { 1494 }, effect = track("trackBeasts") },
    trackDemons = { ids = { 19878 }, effect = track("trackDemons") },
    trackDragonkin = { ids = { 19879 }, effect = track("trackDragonkin") },
    trackElementals = { ids = { 19880 }, effect = track("trackElementals") },
    trackGiants = { ids = { 19882 }, effect = track("trackGiants") },
    trackHumanoids = { ids = { 19883 }, effect = track("trackHumanoids") },
    trackUndead = { ids = { 19884 }, effect = track("trackUndead") },
    -- Racial abilities, as the simulator has them.
    eluneLight = { ids = { 1259799 }, offGCD = true, cooldown = 180, effect = up("eluneLight", 15) },
    bloodFury = { ids = { 20572 }, offGCD = true, cooldown = 120, effect = up("bloodFury", 15) },
    berserking = { ids = { 20554 }, offGCD = true, cooldown = 180, effect = up("berserking", 15) },
}

local function share(s) return s.energy / math.max(1, s.maxEnergy) end
local function dry(s, part) return s.powerRead and share(s) < part end
local function off(s, key, seconds) return not s.known[key] or Wait(s, key) > seconds end
-- Something that lives long enough for the slow openers. Ours: alone against an ordinary creature they cost more time than they save.
local function worthy(s) return s.group or s.elite or s.boss or false end
-- Five seconds in, as in the simulator.
local function underway(s) return s.combat and s.t - (s.fought or s.t) >= 5 end
-- Abilities for up close that are ready or about to be.
local function meleeSoon(s)
    return not off(s, "raptorStrike", 1) and not (s.queued and s.queued.raptorStrike)
        or not off(s, "striderKick", 1) or not off(s, "immolationTrap", 1) and s.style ~= "ranged"
        or s.usable and s.usable.mongooseBite and not off(s, "mongooseBite", 1) or false
end
local function shotsCooling(s) return off(s, "aimedShot", 1) and off(s, "multiShot", 1) and off(s, "arcaneShot", 1) end
-- Where shots make sense. In the melee build they are only for the way in.
local function shooting(s) return s.style ~= "melee" or not s.near end
local function sting(s) return shooting(s) and not s.noBleed and Debuff(s, "serpentSting") == 0 end
local function flock(s) return s.t - (s.hawkAt or -100) < 18 and s.hawks or 0 end

local list = {}
-- Improved Tracking raises damage against the kind you track. Before the fight only.
for _, key in ipairs({ "trackBeasts", "trackDemons", "trackDragonkin", "trackElementals", "trackGiants", "trackHumanoids", "trackUndead" }) do
    list[#list + 1] = { key, when = function(s) return not s.combat and T(s, "improvedTracking") > 0 and s.wantTrack == key and s.tracked ~= key end }
end
for _, line in ipairs({
    -- Ours: the simulator leaves this aspect out. It gives mana back and lowers damage a little. Only when the game shows your mana.
    { "aspectOfTheViper", when = function(s) return s.buffsRead and s.combat and dry(s, 0.15) and Buff(s, "aspectOfTheViper") == 0 end },
    { "aspectOfTheHawk", when = function(s)
        return s.buffsRead and s.style ~= "melee" and Buff(s, "aspectOfTheHawk") == 0 and (Buff(s, "aspectOfTheViper") == 0 or s.powerRead and share(s) >= 0.6)
    end },
    { "aspectOfTheBeast", when = function(s) return s.buffsRead and s.style == "melee" and Buff(s, "aspectOfTheBeast") == 0 and (Buff(s, "aspectOfTheViper") == 0 or s.powerRead and share(s) >= 0.6) end },
    { "trueshotAura", when = function(s) return s.buffsRead and not s.combat and Buff(s, "trueshotAura") == 0 end },
    -- Before the pull it's free. In a fight it costs a shot, so only on what lives long (docs/NOTES.md).
    { "huntersMark", when = function(s)
        if not s.useMark or Debuff(s, "huntersMark") > 0 or dry(s, 0.2) then return false end
        if not s.combat then return worthy(s) end
        return s.boss or s.elite and (not s.group or T(s, "exposePrey") > 0) or false
    end },

    { "rapidFire", big = true, when = function(s) return underway(s) and (s.style ~= "weave" or not s.near) end },
    { "bestialWrath", big = true, when = underway },
    { "eluneLight", big = true, when = underway },
    { "bloodFury", big = true, when = underway },
    { "berserking", big = true, when = underway },

    -- The opening shot, while the enemy is still at range.
    { "sniperShot", when = function(s) return not s.combat and not s.near and s.style ~= "melee" and worthy(s) end },
    { "aimedShot", when = function(s) return not s.combat and not s.near and s.style ~= "melee" end },

    -- Up close: by choice when weaving or in melee, or because it caught you.
    { "explosiveTrap", when = function(s) return s.near and s.style ~= "ranged" and s.nearby >= 2 end },
    { "volley", when = function(s) return s.combat and not s.near and s.enemies >= (s.style == "ranged" and 4 or 5) end },
    { "raptorStrike", when = function(s) return s.near end },
    { "immolationTrap", when = function(s) return s.near and s.style == "melee" end },
    { "mongooseBite", when = function(s) return s.near end },
    { "counterattack", when = function(s) return s.near end },
    { "striderKick", when = function(s) return s.near end },
    { "immolationTrap", when = function(s) return s.near and s.style == "weave" end },
    { "summonHawk", when = function(s) return s.near and s.style == "melee" end },
    { "wingClip", when = function(s)
        if not s.near then return false end
        if s.style == "melee" then return true end
        if meleeSoon(s) then return false end
        -- Weaving, it fills the time until a shot is ready. Otherwise once, to get away.
        if s.style == "weave" then return shotsCooling(s) end
        return Debuff(s, "wingClip") == 0 and not s.boss
    end },

    -- Shots.
    { "multiShot", when = function(s) return shooting(s) and s.enemies >= 2 end },
    { "aimedShot", when = function(s) return s.style == "weave" end },
    { "serpentSting", when = sting },
    { "summonHawk", when = function(s) return shooting(s) and flock(s) < 2 end },
    { "arcaneShot", when = function(s) return shooting(s) and (not s.known.summonHawk or flock(s) >= 2) and (s.style ~= "weave" or off(s, "aimedShot", 0.5)) end },
    { "aimedShot", when = function(s) return s.style == "ranged" end },
    { "multiShot", when = function(s) return shooting(s) and (s.style == "melee" or not s.known.aimedShot) end },
    -- Walk in: shown red until you're there.
    { "raptorStrike", when = function(s) return not s.near and (s.style == "melee" or s.style == "weave" and s.combat and shotsCooling(s)) end },
    { "sniperShot", when = function(s) return s.style == "ranged" and worthy(s) end },
    -- The first levels have nothing else.
    { "raptorStrike", when = function(s) return not s.known.serpentSting end },
}) do list[#list + 1] = line end

RG.classes.HUNTER = {
    name = "Hunter", reminders = "hunter", energy = 0, gcd = 1.5, casts = true, spells = spells, list = list,
    AfterCast = function(s, spell)
        if spell.shot or spell.melee then s.combat = true end
        -- Where the ability leaves you, for the ones after it.
        if spell.melee then s.near = true elseif spell.shot and not spell.anywhere then s.near = false end
    end,
    trees = { "Beast Mastery", "Marksmanship", "Survival" }, short = { "Beasts", "Marks", "Survival" },
    choice = "style", touch = { "wingClip", "raptorStrike" }, reach = { "arcaneShot", "serpentSting" },
    tracks = { [1] = "trackBeasts", [2] = "trackDragonkin", [3] = "trackDemons", [4] = "trackElementals", [5] = "trackGiants", [6] = "trackUndead", [7] = "trackHumanoids" },
    buffs = { rapidFire = true, bestialWrath = true, trueshotAura = true, eluneLight = true, bloodFury = true, berserking = true, aspectOfTheHawk = true, aspectOfTheMonkey = true,
        aspectOfTheCheetah = true, aspectOfTheBeast = true, aspectOfTheFalcon = true, aspectOfTheViper = true },
    debuffs = { serpentSting = true, huntersMark = true, wingClip = true }, shared = { huntersMark = true },
    -- Serpent Sting is poison. Which creatures are immune isn't known beforehand: the first one that shrugs it off tells.
    bleeds = { serpentSting = true }, school = 8, window = 1.6, settle = 1.6, immuneKey = "noSting", sortsKey = "stingSorts",
    buffIDs = {},
    -- Talents by spell: name, tree.
    talents = {
        [19552] = { "deadlyAspects", 1 }, [19583] = { "enduranceTraining", 1 }, [1223755] = { "focusedFire", 1 }, [19549] = { "improvedAspectOfTheMonkey", 1 }, [24443] = { "improvedRevivePet", 1 }, [19559] = { "pathfinding", 1 },
        [19596] = { "bestialSwiftness", 1 }, [19616] = { "unleashedFury", 1 }, [19572] = { "improvedMendPet", 1 }, [19598] = { "ferocity", 1 }, [1293241] = { "summonHawk", 1 }, [19578] = { "spiritBond", 1 },
        [19577] = { "intimidation", 1 }, [19590] = { "bestialDiscipline", 1 }, [19621] = { "frenzy", 1 }, [19574] = { "bestialWrath", 1 },
        [19498] = { "hawkEye", 2 }, [19407] = { "improvedConcussiveShot", 2 }, [19426] = { "lethalAttacks", 2 }, [1310661] = { "improvedStings", 2 }, [19416] = { "efficiency", 2 }, [1223984] = { "carefulAim", 2 },
        [415405] = { "rapidKilling", 2 }, [19454] = { "improvedArcaneShot", 2 }, [415370] = { "loneWolf", 2 }, [1299346] = { "trueshotAura", 2 }, [19485] = { "mortalShots", 2 }, [1223987] = { "rapidRecuperation", 2 },
        [19461] = { "barrage", 2 }, [19503] = { "scatterShot", 2 }, [19507] = { "rangedWeaponSpecialization", 2 }, [1310687] = { "sniperShot", 2 },
        [24293] = { "improvedTracking", 3 }, [19295] = { "deflection", 3 }, [19184] = { "entrapment", 3 }, [19159] = { "savageStrikes", 3 }, [19255] = { "survivalist", 3 }, [19228] = { "improvedWingClip", 3 },
        [19239] = { "cleverTraps", 3 }, [19290] = { "surefooted", 3 }, [19263] = { "deterrence", 3 }, [19376] = { "survivalTactics", 3 }, [1310627] = { "predatorsEdge", 3 }, [19306] = { "counterattack", 3 },
        [440529] = { "resourcefulness", 3 }, [1310532] = { "exposePrey", 3 }, [1310496] = { "survivalistsDiscipline", 3 }, [1317257] = { "striderKick", 3 }, [19168] = { "lightningReflexes", 3 }, [1310533] = { "laceratingStrikes", 3 },
    },
    -- How you fight. Auto goes by the talents that pay for it. Ours: the simulator's user picks this by hand.
    Prepare = function(s, choice)
        s.useMark = RG.db.mark
        if choice == "ranged" or choice == "weave" or choice == "melee" then s.style = choice
        elseif T(s, "striderKick") > 0 then s.style = "melee"
        elseif T(s, "laceratingStrikes") > 0 or T(s, "savageStrikes") > 0 and T(s, "predatorsEdge") > 0 then s.style = "weave"
        else s.style = "ranged" end
    end,
}
