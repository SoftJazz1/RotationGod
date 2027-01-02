-- Rogue. The priority list, costs, cooldowns and talent effects follow WoWSims Forever
-- (https://github.com/wowsims/forever, MIT license, see LICENSE-WoWSims.txt),
-- ui/specs/rogue/dps/apls/default.apl.json and sim/rogue, commit 98b4a38, 2026-12-27.
-- One list serves all three specs: a line only counts when you know the ability.
-- Differences from the simulator are marked "Ours".
local _, RG = ...
local E = RG.Engine
local Buff, Debuff, Wait, Ready = E.Buff, E.Debuff, E.Wait, E.Ready

local function opener(s) return s.stealth or Buff(s, "ghostly") > 0 end
local function T(s, name) return s.talent[name] or 0 end
local function shankEnergy(s) return (s.rank.shank == 1 and 15 or 25) + 3 * T(s, "flashOfSteel") end
local BIG = 60 * 10

local spells = {
    stealth = { ids = { 1784, 1785, 1786, 1787 }, offGCD = true, cooldown = 10, needs = function(s) return not s.combat and not s.stealth end, effect = function(s) s.stealth = true end },
    garrote = { ids = { 703, 8631, 8632, 8633, 11289, 11290 }, cost = 50, breaksStealth = true, needs = opener,
        points = function(s) return 1 + (T(s, "initiative") >= 3 and 1 or 0) end,
        effect = function(s) s.debuff.garrote = s.t + 18 + 9 * T(s, "bloodSplatter") s.buff.ghostly = nil end },
    vanish = { ids = { 1856, 1857 }, offGCD = true, cooldown = function(s) return 300 - 45 * T(s, "elusiveness") end, effect = function(s) s.stealth = true end },
    preparation = { ids = { 14185 }, cooldown = 600, effect = function(s)
        for _, key in ipairs({ "coldBlood", "premeditation", "vanish", "ghostlyStrike", "bladeFlurry", "adrenalineRush", "shank" }) do s.cd[key] = nil end
    end },
    shank = { ids = { 1329283, 1329549 }, cost = 5, breaksStealth = true,
        cooldown = function(s) return 10 - 0.4 * T(s, "flashOfSteel") end,
        points = function(s) return T(s, "bootKnife") >= 5 and 2 or 0 end,
        effect = function(s)
            s.energy = s.energy + shankEnergy(s)
            if T(s, "bootKnife") >= 5 then s.buff.bootKnife = s.t + 10 end
        end },
    premeditation = { ids = { 14183 }, offGCD = true, cooldown = 120, points = 2 },
    deathMark = { ids = { 1316709, 1325756, 1325757, 1325758 }, cost = 25, cooldown = 10, finisher = true, breaksStealth = true, effect = function(s) s.debuff.deathMark = s.t + 6 end },
    rupture = { ids = { 1943, 8639, 8640, 11273, 11274, 11275 }, cost = 25, finisher = true, breaksStealth = true,
        effect = function(s, points) s.debuff.rupture = s.t + 6 + 2 * points + 6 * T(s, "bloodSplatter") end },
    sliceAndDice = { ids = { 5171, 6774 }, cost = 25, finisher = true, breaksStealth = true,
        effect = function(s, points) s.buff.sliceAndDice = s.t + (6 + 3 * points) * (1 + 0.05 * T(s, "improvedSliceAndDice")) end },
    eviscerate = { ids = { 2098, 6760, 6761, 6762, 8623, 8624, 11299, 11300, 31016 }, cost = 35, finisher = true, breaksStealth = true, effect = function(s) s.buff.coldBlood = nil end },
    ghostlyStrike = { ids = { 14278 }, cost = 40, cooldown = 20, points = 1, breaksStealth = true, effect = function(s) s.buff.ghostly = s.t + 7 end },
    hemorrhage = { ids = { 16511 }, cost = 35, points = 1, breaksStealth = true, effect = function(s) s.debuff.hemorrhage = s.t + 15 end },
    mutilate = { ids = { 399956, 1241582, 1241584 }, cost = 60, points = 2, breaksStealth = true, needs = function(s) return s.mainDagger and s.offDagger end, effect = function(s) s.buff.coldBlood = nil end },
    backstab = { ids = { 53, 2589, 2590, 2591, 8721, 11279, 11280, 11281, 25300 }, cost = 60, points = 1, breaksStealth = true, needs = function(s) return s.mainDagger end, effect = function(s) s.buff.coldBlood = nil end },
    sinisterStrike = { ids = { 1752, 1757, 1758, 1759, 1760, 8621, 11293, 11294 }, cost = 45, points = 1, breaksStealth = true, effect = function(s) s.buff.coldBlood = nil end },
    coldBlood = { ids = { 14177 }, offGCD = true, cooldown = 180, effect = function(s) s.buff.coldBlood = s.t + BIG end },
    bladeFlurry = { ids = { 13877 }, cost = 25, cooldown = 120, effect = function(s) s.buff.bladeFlurry = s.t + 15 end },
    adrenalineRush = { ids = { 13750 }, cooldown = 300, effect = function(s) s.buff.adrenalineRush = s.t + 15 end },
    -- Racial abilities, as the simulator has them.
    eluneLight = { ids = { 1259799 }, offGCD = true, cooldown = 180, effect = function(s) s.buff.eluneLight = s.t + 15 end },
    bloodFury = { ids = { 20572 }, offGCD = true, cooldown = 120, effect = function(s) s.buff.bloodFury = s.t + 15 end },
    eureka = { ids = { 1259812 }, offGCD = true, cooldown = 120, effect = function(s) s.buff.eureka = s.t + 8 end },
    thistleTea = { ids = { 9512 }, item = 7676, offGCD = true, cooldown = 60, effect = function(s) s.energy = s.energy + 100 end },
}

-- Boot Knife takes 10 off the next finisher.
local function Discount(s, key, cost)
    if spells[key].finisher and Buff(s, "bootKnife") > 0 then return math.max(0, cost - 10) end
    return cost
end

local function useSlice(s) return T(s, "improvedSliceAndDice") >= 3 end
-- s.noBleed: the enemy is immune to bleeds. Then Garrote, Rupture and what only serves them are out.
local function openWounds(s) return not s.noBleed and (T(s, "bloodSplatter") > 0 or T(s, "hemorrhage") > 0) end
-- Ours: Ghostly Strike with the big cooldowns, so on bosses only unless set otherwise. If you use it yourself, Garrote follows.
-- s.bleedDoubt: others like this one were immune. Rupture is the cheap test. Ghostly Strike for a Garrote waits until a bleed held.
local function noSetup(s)
    return s.known.hemorrhage and (not s.big or s.noBleed or s.bleedDoubt and Debuff(s, "garrote") == 0 and Debuff(s, "rupture") == 0)
end
local function marks(s) return s.known.deathMark or false end
-- Ours: a pull of three or more, no boss (s.pack). Death Mark pays out after six seconds and is lost when the enemy dies first,
-- so there Rupture goes first, at three points, and the dying get Eviscerate (docs/NOTES.md, "Several enemies").
-- s.low: little health left, where the game tells. In dungeons it doesn't, and the bar lets the game draw it (Bar.lua).
local function dying(s) return s.pack and s.low and marks(s) and s.known.eviscerate or false end
local function spread(s) return s.pack and marks(s) and openWounds(s) end
-- Ours: Death Mark builds on a boss that bleeds (docs/NOTES.md, "Small timings on bosses"). Without Slice and Dice: only that was simulated.
local function bossMarks(s) return s.big and marks(s) and not s.noBleed and not useSlice(s) end
local function eurekaNow(s)
    return s.big and Ready(s, "eureka") and (not s.known.adrenalineRush or Buff(s, "adrenalineRush") > 0 or Wait(s, "adrenalineRush") > 120)
end
-- The simulator saves energy for Ghostly Strike and a second Garrote when Garrote is about to end.
-- Ours: up to 65 energy, not 75, for shorter pauses (docs/NOTES.md), and only while Ghostly Strike will be ready in time. There, it always is. On a fresh enemy it may not be.
local function saving(s)
    return not s.noBleed and not noSetup(s) and s.known.ghostlyStrike and s.known.garrote and Debuff(s, "garrote") < 6 and Wait(s, "ghostlyStrike") <= math.max(6, Debuff(s, "garrote")) and s.energy < 65
end

local list = {
    -- Ours: open from Stealth. Sites that show the simulator's result do the same.
    { "stealth", when = function(s) return s.openStealth and not s.combat end },
    { "premeditation", big = true, early = true, when = function(s) return s.stealth and not s.combat and s.cp <= 3 end },
    -- Ours: right after Ghostly Strike, whatever else there is. Its seven seconds ran out on other things in real fights (docs/NOTES.md).
    { "garrote", when = function(s) return not s.noBleed and (Buff(s, "ghostly") > 0 or s.cp < 5 and Debuff(s, "garrote") == 0) end },
    -- Ours: in a group only. Alone, Vanish ends the fight.
    { "vanish", big = true, when = function(s)
        if s.noBleed or noSetup(s) or not s.useVanish or not s.combat or s.stealth or not s.known.garrote or Debuff(s, "garrote") > 0 or s.t - (s.fought or s.t) < 1 then return false end
        -- Ours: Ghostly Strike sets up Garrote as well, so Vanish is kept for when it's not ready. The same damage in the simulator (docs/NOTES.md).
        if s.known.ghostlyStrike then return Wait(s, "ghostlyStrike") > 0 and Buff(s, "ghostly") == 0 end
        return s.cp < 5 and s.energy >= E.Cost(RG.classes.ROGUE, s, "garrote")
    end },
    { "preparation", big = true, when = function(s)
        for _, key in ipairs({ "ghostlyStrike", "premeditation", "coldBlood", "bladeFlurry" }) do if Ready(s, key) then return false end end
        return s.combat and s.energy <= 75 and not Ready(s, "shank") and (not marks(s) or s.noBleed or Debuff(s, "rupture") > 0)
    end },
    { "bloodFury", big = true, when = function(s) return s.combat and (not s.known.bladeFlurry or Buff(s, "bladeFlurry") > 0 or Ready(s, "bladeFlurry")) end },
    -- Ours: also away from bosses, with two or more close (s.sweep). Adrenaline Rush stays with the big cooldowns.
    { "bladeFlurry", when = function(s) return (s.big or s.sweep) and s.combat and (Buff(s, "sliceAndDice") > 0 or Debuff(s, "deathMark") > 0 or Buff(s, "bloodFury") > 0) end },
    -- Ours: with the other cooldowns when you have no Adrenaline Rush. The simulator only times it for those who do.
    { "eluneLight", big = true, when = function(s) return s.combat and not s.known.adrenalineRush and (Buff(s, "sliceAndDice") > 0 or Debuff(s, "deathMark") > 0) end },
    { hold = true, when = function(s) return s.combat and eurekaNow(s) and s.energy < 90 end },
    -- Ours: only while none of its energy is lost. The simulator says 80 or less, which is the same without Flash of Steel.
    -- With it, both cutoffs do the same damage there (docs/NOTES.md).
    { "shank", when = function(s) return s.energy - E.Cost(RG.classes.ROGUE, s, "shank") + shankEnergy(s) <= s.maxEnergy and (T(s, "bootKnife") == 0 or s.cp <= (bossMarks(s) and Debuff(s, "rupture") > 0 and 4 or 3)) end },
    -- Ours: nothing but Shank, which gives energy, comes between Ghostly Strike and its Garrote.
    { hold = true, when = function(s) return Buff(s, "ghostly") > 0 and s.known.garrote and not s.noBleed end },
    { "eluneLight", big = true, when = function(s) return s.known.adrenalineRush and (Ready(s, "adrenalineRush") and Buff(s, "sliceAndDice") > 0 or Wait(s, "adrenalineRush") >= 114) end },
    { "adrenalineRush", big = true, when = function(s) return Buff(s, "sliceAndDice") > 0 and (s.energy <= 50 or Buff(s, "eluneLight") > 0) end },
    { "eureka", big = true, when = function(s) return s.combat and eurekaNow(s) end },
    { "thistleTea", big = true, when = function(s)
        if not s.combat then return false end
        if bossMarks(s) then return s.energy <= 25 end
        if marks(s) then return s.energy <= 25 and Debuff(s, "garrote") <= 5 and Debuff(s, "rupture") <= 5 end
        return s.energy <= (s.known.eureka and 25 or 15) and (s.cp < 5 or Buff(s, "eureka") > 0)
    end },
    { "premeditation", big = true, when = function(s) return s.combat and s.cp <= 3 and (not bossMarks(s) or Wait(s, "deathMark") <= 3) end },
    { "eviscerate", when = function(s) return dying(s) and s.cp >= 3 end },
    { "rupture", when = function(s) return spread(s) and not dying(s) and s.cp >= 3 and Debuff(s, "rupture") == 0 and T(s, "flawlessExecution") == 0 end },
    { "deathMark", when = function(s) return s.cp >= 4 and not dying(s) end },
    { "rupture", when = function(s) return not dying(s) and openWounds(s) and (s.cp >= 4 or not marks(s) and s.cp >= 3) and Debuff(s, "rupture") == 0 and T(s, "flawlessExecution") == 0 end },
    { "sliceAndDice", when = function(s) return useSlice(s) and Buff(s, "sliceAndDice") == 0 and (s.cp <= 3 or not marks(s)) end },
    { "coldBlood", big = true, when = function(s) return (s.cp == 5 or s.known.mutilate and s.cp >= 4) and s.known.eviscerate and s.energy >= E.Cost(RG.classes.ROGUE, s, "eviscerate") and Buff(s, "eluneLight") == 0 end },
    { "eviscerate", when = function(s)
        if not (s.cp >= 5 or s.cp >= 4 and s.useBackstab or s.cp >= 3 and s.known.mutilate or Buff(s, "coldBlood") > 0) then return false end
        if T(s, "flawlessExecution") > 0 then return true end
        -- Ours: without Rupture there are points to spare between Death Marks (docs/NOTES.md),
        -- but not when the next one is close: then they are kept for it.
        if marks(s) then return s.noBleed and s.cp >= 5 and Wait(s, "deathMark") >= 5 end
        -- Ours: Serrated Blades only waits for Rupture when this list would use Rupture.
        return T(s, "serratedBlades") == 0 or not (s.known.rupture and openWounds(s)) or Debuff(s, "rupture") >= 3
    end },
    -- Ours: in the last second of Garrote, so the next one cuts nothing off. The simulator says four.
    { "ghostlyStrike", when = function(s) return not noSetup(s) and s.cp < 5 and Debuff(s, "garrote") <= 1 end },
    { "hemorrhage", when = function(s) return s.useBackstab and Debuff(s, "hemorrhage") == 0 and s.cp < 5 end },
    { "backstab", when = function(s) return s.useBackstab and s.cp < 5 and Buff(s, "ghostly") == 0 end },
    { "mutilate", when = function(s) return s.cp < 5 end },
    { "hemorrhage", when = function(s) return not s.useBackstab and (s.cp < 5 or s.energy >= 75) and not saving(s) end },
    { "sinisterStrike", when = function(s) return not (s.known.mutilate and s.mainDagger and s.offDagger) and not s.known.hemorrhage and not s.useBackstab and s.cp < 5 end },
}

RG.classes.ROGUE = {
    name = "Rogue", reminders = "rogue", points = true, energy = 3, spells = spells, list = list, Discount = Discount, AfterCast = function(s, spell) if spell.finisher then s.buff.bootKnife = nil end end, rush = "adrenalineRush",
    trees = { "Assassination", "Combat", "Subtlety" }, short = { "Assassin" },
    -- Talents by spell: name, tree.
    talents = {
        [13741] = { "improvedGouge", 1 }, [14144] = { "remorselessAttacks", 1 }, [14138] = { "malice", 1 }, [14156] = { "ruthlessness", 1 }, [14168] = { "improvedExposeArmor", 1 },
        [14165] = { "improvedSliceAndDice", 1 }, [14983] = { "vigor", 1 }, [1329256] = { "bloodSplatter", 1 }, [14128] = { "lethality", 1 }, [16513] = { "vilePoisons", 1 }, [14177] = { "coldBlood", 1 },
        [14113] = { "improvedPoisons", 1 }, [14179] = { "relentlessStrikes", 1 }, [1329328] = { "venom", 1 }, [14174] = { "improvedKidneyShot", 1 }, [14186] = { "sealFate", 1 }, [399956] = { "mutilate", 1 },
        [14162] = { "coupDeGrace", 2 }, [13732] = { "efficientStrikes", 2 }, [13712] = { "lightningReflexes", 2 }, [1224716] = { "puncturingWounds", 2 }, [13713] = { "deflection", 2 }, [13705] = { "precision", 2 },
        [13743] = { "improvedSprint", 2 }, [13742] = { "endurance", 2 }, [14251] = { "riposte", 2 }, [1329265] = { "composure", 2 }, [13754] = { "improvedKick", 2 }, [1310711] = { "flawlessExecution", 2 },
        [30919] = { "weaponExpertise", 2 }, [18427] = { "aggression", 2 }, [13715] = { "dualWieldSpecialization", 2 }, [13877] = { "bladeFlurry", 2 }, [13960] = { "hackAndSlash", 2 }, [1329284] = { "flashOfSteel", 2 }, [13750] = { "adrenalineRush", 2 },
        [13983] = { "setup", 3 }, [13958] = { "masterOfDeception", 3 }, [14057] = { "opportunity", 3 }, [14082] = { "dirtyDeeds", 3 }, [13975] = { "camouflage", 3 }, [14079] = { "improvedAmbush", 3 },
        [1224782] = { "dirtyTricks", 3 }, [13976] = { "initiative", 3 }, [14183] = { "premeditation", 3 }, [14171] = { "serratedBlades", 3 }, [13981] = { "elusiveness", 3 }, [14278] = { "ghostlyStrike", 3 },
        [1310728] = { "quickGetaway", 3 }, [30894] = { "heightenedSenses", 3 }, [14185] = { "preparation", 3 }, [16511] = { "hemorrhage", 3 }, [1329286] = { "bootKnife", 3 }, [1316709] = { "deathMark", 3 },
    },
    choice = "backstab",
    -- Whose reach counts enemies, and what goes on the dying: from so many points, below so much health.
    touch = { "sinisterStrike", "eviscerate" }, reach = {}, crowd = 3,
    Dying = function(s) if s.pack and marks(s) and s.known.eviscerate and s.cp >= 3 then return "eviscerate" end end, dyingAt = 0.6,
    buffs = { sliceAndDice = true, coldBlood = true, bladeFlurry = true, adrenalineRush = true, eluneLight = true, bloodFury = true, eureka = true },
    debuffs = { garrote = true, rupture = true, hemorrhage = true, deathMark = true },
    bleeds = { garrote = true, rupture = true }, mechanical = true, immuneKey = "noBleed", sortsKey = "sorts",
    -- What the game calls the effects on you, when that isn't the ability itself.
    buffIDs = { ghostly = 1329326, bootKnife = 1329285 }, opens = { buff = "ghostly", key = "garrote" },
    -- Weapon-and-talent choices the simulator leaves to its user.
    Prepare = function(s, choice)
        s.sweep = RG.db.cooldowns ~= "never" and RG.db.count and s.nearby >= 2 or false
        if choice == "on" then s.useBackstab = true
        elseif choice == "off" then s.useBackstab = false
        else s.useBackstab = s.mainDagger and T(s, "puncturingWounds") > 0 and not s.known.mutilate and not s.known.hemorrhage end
        s.useBackstab = s.useBackstab and s.known.backstab and s.mainDagger or false
    end,
}
