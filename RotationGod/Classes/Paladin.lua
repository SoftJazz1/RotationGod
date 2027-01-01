-- Paladin. The priority lists, cooldowns and talent effects follow WoWSims Forever
-- (https://github.com/wowsims/forever, MIT license, see LICENSE-WoWSims.txt),
-- ui/specs/paladin/retribution/apls, ui/specs/paladin/protection/apls and sim/paladin, commit 98b4a38, 2027-01-01.
-- One list serves both ways to fight and all levels: a line only counts when you know the ability.
-- Differences from the simulator are marked "Ours", with the numbers in docs/NOTES.md. Mana costs come from the game.
-- Heals, Lay on Hands and defensive cooldowns are not suggested: the game hides how much health anyone has.
local _, RG = ...
local E = RG.Engine
local Buff, Debuff, Wait, Stack = E.Buff, E.Debuff, E.Wait, E.Stack
local function T(s, name) return s.talent[name] or 0 end

-- Unsealed Wrath: each melee attack stores an Echo of your seal, three at most. An attack under another seal uses them up.
local ECHO = { sealOfCommand = "echoCommand", sealOfRighteousness = "echoRighteousness", sealOfFury = "echoFury", sealOfWisdom = "echoWisdom", sealOfLight = "echoLight", sealOfJustice = "echoJustice" }
local SEALS = { "sealOfCommand", "sealOfRighteousness", "sealOfFury", "sealOfTheCrusader", "sealOfWisdom", "sealOfLight", "sealOfJustice" }
local function sealed(s) for _, key in ipairs(SEALS) do if Buff(s, key) > 0 then return key end end end
local function seal(key)
    return function(s)
        for _, other in ipairs(SEALS) do s.buff[other] = nil end
        s.buff[key] = s.t + 30
    end
end
-- A melee attack of yours that lands.
local function strike(s)
    -- It keeps your judgement on the enemy.
    if Debuff(s, "crusader") > 0 then s.debuff.crusader = s.t + 40 end
    local key = T(s, "unsealedWrath") > 0 and sealed(s)
    if not key then return end
    local mine = ECHO[key]
    for _, echo in pairs(ECHO) do
        if echo == mine then s.stack[echo] = math.min(3, Stack(s, echo) + 1) s.buff[echo] = s.t + 15
        else s.buff[echo], s.stack[echo] = nil, nil end
    end
end
local function unleash(s) if Buff(s, "sealOfTheCrusader") > 0 then s.debuff.crusader = s.t + 40 end end
local PURIFY = { [0] = 1, 0.83, 0.67 }
local function purify(seconds) return function(s) return seconds * (PURIFY[T(s, "purifyingPower")] or 1) end end
local function under(s) return sealed(s) ~= nil end

-- school: 2 holy. proc: the game says when it can be used.
local spells = {
    sealOfRighteousness = { ids = { 20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293 }, effect = seal("sealOfRighteousness") },
    sealOfCommand = { ids = { 20375, 20915, 20918, 20919, 20920 }, effect = seal("sealOfCommand") },
    sealOfFury = { ids = { 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 }, effect = seal("sealOfFury") },
    sealOfTheCrusader = { ids = { 21082, 20162, 20305, 20306, 20307, 20308 }, effect = seal("sealOfTheCrusader") },
    sealOfWisdom = { ids = { 20166, 20356, 20357 }, effect = seal("sealOfWisdom") },
    sealOfLight = { ids = { 20165, 20347, 20348, 20349 }, effect = seal("sealOfLight") },
    sealOfJustice = { ids = { 20164 }, effect = seal("sealOfJustice") },
    -- The seal stays on when it's judged.
    judgement = { ids = { 20271 }, shot = true, offGCD = true, needs = under, cooldown = function(s) return 10 - T(s, "improvedJudgement") end, effect = unleash },
    swiftJudgement = { ids = { 1310994 }, shot = true, offGCD = true, needs = under, cooldown = 60, effect = unleash },
    holyStrike = { ids = { 679, 678, 1866, 680, 2495, 5569, 10332, 10333 }, melee = true, cooldown = function(s) return 10 - 4 * T(s, "shieldsworn") end, effect = strike },
    consecration = { ids = { 26573, 20116, 20922, 20923, 20924 }, cooldown = 8 },
    exorcism = { ids = { 879, 5614, 5615, 10312, 10313, 10314 }, shot = true, school = 2, cooldown = purify(15) },
    holyWrath = { ids = { 2812, 10318 }, cast = 2, cooldown = purify(60) },
    hammerOfWrath = { ids = { 24275, 24274, 24239 }, shot = true, school = 2, proc = true, gcd = 1, cast = 1, cooldown = 6 },
    holyShock = { ids = { 1311606, 20473, 20929, 20930 }, shot = true, school = 2, cooldown = 10, effect = function(s) s.buff.divineFavor = nil end },
    divineFavor = { ids = { 20216 }, offGCD = true, cooldown = 120, effect = function(s) s.buff.divineFavor = s.t + 3600 end },
    holyShield = { ids = { 20925, 20927, 20928, 1239570 }, cooldown = 10, needs = function(s) return s.shield end },
    righteousFury = { ids = { 25780 }, effect = function(s) s.buff.righteousFury = s.t + 1800 end },
}

local function share(s) return s.energy / math.max(1, s.maxEnergy) end
local function prot(s) return s.style == "prot" end
local function ret(s) return s.style == "ret" end
local function holy(s) return not (s.no and s.no[2]) end
local function worthy(s) return s.group or s.elite or s.boss or false end
-- Ours: alone against ordinary creatures more mana stays for heals.
local function spare(s, alone, together) return share(s) >= (worthy(s) and together or alone) end
-- Seconds until your next swing. 0 when it isn't known.
local function swing(s) return s.combat and math.max(0, (s.swing or 0) - s.t) or 0 end
-- Runs out before your next swing.
local function low(s, key) return Buff(s, key) <= math.min(3, swing(s)) end
-- Undead 6, demon 3: what Exorcism and Holy Wrath work on.
local function unholy(s) return s.kind == 6 or s.kind == 3 end
local function crowd(s) return s.combat and s.nearby >= 2 end
-- Judgement of the Crusader: 40 seconds of more holy damage for everybody, kept up by your swings. For Protection it's how a fight
-- begins. Ours: for Retribution on bosses only. It pays from about 40 seconds on.
local function crusade(s)
    return s.useCrusader and s.known.judgement and Debuff(s, "crusader") == 0 and Wait(s, "judgement") <= 1.5 and (s.boss or s.maybeBoss or prot(s) and not s.combat and worthy(s)) or false
end
local function plain(s, key) return s.known[key] and key or "sealOfRighteousness" end
local function main(s) return prot(s) and plain(s, "sealOfFury") or plain(s, "sealOfCommand") end
local function damage(s) return Buff(s, "sealOfCommand") > 0 or Buff(s, "sealOfRighteousness") > 0 or Buff(s, "sealOfFury") > 0 end
local function twisting(s) return ret(s) and T(s, "unsealedWrath") > 0 and s.known.sealOfCommand and s.known.sealOfRighteousness end
-- The seal you fight with: none up, or the one that's up runs out.
local function keep(key)
    return function(s)
        if main(s) ~= key or crusade(s) then return false end
        if twisting(s) and Buff(s, "sealOfRighteousness") > swing(s) then return false end
        return low(s, key)
    end
end
-- Ours: for one ordinary creature, alone, only while mana is plenty.
local function consecrate(s) return s.near and s.combat and holy(s) and (crowd(s) and spare(s, 0.4, prot(s) and 0.1 or 0.3) or spare(s, 0.8, prot(s) and 0.1 or 0.3)) end

local list = {
    { "righteousFury", when = function(s) return prot(s) and s.buffsRead and not s.combat and Buff(s, "righteousFury") == 0 and (s.group or T(s, "improvedRighteousFury") > 0) end },
    { "sealOfTheCrusader", when = function(s) return crusade(s) and Buff(s, "sealOfTheCrusader") == 0 end },
    { "judgement", when = function(s) return not (ret(s) and Buff(s, "sealOfFury") > 0) end },  -- with Seal of Fury it taunts
    { "sealOfFury", when = keep("sealOfFury") },
    { "sealOfCommand", when = keep("sealOfCommand") },
    { "sealOfRighteousness", when = keep("sealOfRighteousness") },
    { "swiftJudgement", when = function(s) return damage(s) and s.combat and Wait(s, "judgement") > 0 and not (ret(s) and Buff(s, "sealOfFury") > 0) end },

    -- Protection.
    { "consecration", when = function(s) return prot(s) and crowd(s) and consecrate(s) end },
    { "holyShield", when = function(s) return prot(s) and s.near end },
    { "holyStrike", when = function(s) return prot(s) and s.near end },
    { "consecration", when = function(s) return prot(s) and consecrate(s) end },

    -- Retribution.
    { "hammerOfWrath", when = function(s) return ret(s) and s.combat and holy(s) end },
    { "holyStrike", when = function(s) return ret(s) and s.near end },
    { "sealOfCommand", when = function(s) return twisting(s) and Buff(s, "sealOfCommand") == 0 and Stack(s, "echoRighteousness") >= 1 end },
    { "sealOfRighteousness", when = function(s) return twisting(s) and Buff(s, "sealOfRighteousness") == 0 and Stack(s, "echoCommand") >= 3 and Wait(s, "judgement") >= swing(s) + 1.5 end },
    { "consecration", when = function(s) return ret(s) and consecrate(s) end },
    { "divineFavor", big = true, when = function(s) return s.combat and s.known.holyShock and Wait(s, "holyShock") <= 0.5 and holy(s) and Buff(s, "divineFavor") == 0 end },
    { "holyShock", when = function(s) return s.combat and holy(s) and spare(s, 0.5, 0.1) end },

    { "exorcism", when = function(s) return unholy(s) and holy(s) and spare(s, 0.3, 0.1) end },
    { "holyWrath", when = function(s) return ret(s) and unholy(s) and s.near and crowd(s) and holy(s) and share(s) >= 0.5 end },
    { "hammerOfWrath", when = function(s) return prot(s) and s.combat and holy(s) end },
    -- Walk in: shown red until you're there.
    { "holyStrike", when = function(s) return not s.near end },
}

-- Whether Exorcism's range check says which creatures it works on. Learned where the game does name the kind of creature.
local function kindByRange(s)
    local id = s.spell.exorcism
    if not id or not RG.Ask("UnitExists", "target") then return end
    local yes = RG.Ask("C_Spell.IsSpellInRange", id, "target") ~= nil
    if s.type then
        if s.type ~= 6 and s.type ~= 3 then RG.db.exorcismTells = not yes end
    elseif RG.db.exorcismTells and yes then return 6 end
end
RG.classes.PALADIN = {
    name = "Paladin", reminders = "paladin", energy = 0, gcd = 1.5, casts = true, spells = spells, list = list, counts = true, assumeNear = true, brawler = true,
    AfterCast = function(s, spell)
        if spell.shot or spell.melee then s.combat = true end
        if spell.melee then s.near = true end
    end,
    CastTime = function(s, key, takes) if key == "hammerOfWrath" then return math.max(0, 1 - 0.2 * T(s, "championOfTheLight")) end return takes end,
    trees = { "Holy", "Protection", "Retribution" }, short = { "Holy", "Prot", "Ret" },
    choice = "duty", touch = { "holyStrike" }, reach = { "judgement" },
    buffs = { sealOfRighteousness = true, sealOfCommand = true, sealOfFury = true, sealOfTheCrusader = true, sealOfWisdom = true, sealOfLight = true, sealOfJustice = true, righteousFury = true, divineFavor = true },
    buffIDs = { echoCommand = 1311703, echoRighteousness = 1311704, echoFury = 1311701, echoJustice = 1311705, echoLight = 1328198, echoWisdom = 1328206 },
    stacks = { echoCommand = true, echoRighteousness = true, echoFury = true, echoJustice = true, echoLight = true, echoWisdom = true },
    debuffs = { crusader = true }, shared = { crusader = true },
    debuffIDs = { [21183] = "crusader", [20188] = "crusader", [20300] = "crusader", [20301] = "crusader", [20302] = "crusader", [20303] = "crusader" },
    bleeds = {}, immuneKey = "noSchool", schools = { 2 },
    Swung = strike,
    Look = function(s, ask)
        local guess = kindByRange(s)
        s.kind = s.type or guess
        ask.seen("kind of creature", s.type ~= nil)
        -- The game announces each swing. If it never does, they're guessed from your attack speed.
        if not s.combat or not s.near then s.swingless = nil
        elseif not s.swingSeen then
            s.swingless = s.swingless or s.t
            if s.t - s.swingless > 6 and not s.swingGuess then s.swingGuess, s.swing = true, s.t end
        end
        local speed = RG.Ask("UnitAttackSpeed", "player")
        if speed and speed > 0 then s.swingTime = speed end
    end,
    -- Auto: Protection with the most points there and a shield in hand, otherwise Retribution.
    Prepare = function(s, choice)
        local trees = s.trees or { 0, 0, 0 }
        s.useCrusader, s.onSwing = RG.db.crusader, strike
        if choice == "ret" or choice == "prot" then s.style = choice
        else s.style = s.shield and trees[2] > trees[1] and trees[2] > trees[3] and "prot" or "ret" end
    end,
}
