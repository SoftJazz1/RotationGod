-- Shaman. The priority lists, cooldowns and talent effects follow WoWSims Forever
-- (https://github.com/wowsims/forever, MIT license, see LICENSE-WoWSims.txt),
-- ui/specs/shaman/elemental/defaults.siml, ui/specs/shaman/enhancement/defaults.siml and sim/shaman, commit 98b4a38, 2026-12-27.
-- One list serves all specs and all levels: a line only counts when you know the ability.
-- Differences from the simulator are marked "Ours", with the numbers in docs/NOTES.md. Mana costs come from the game.
-- Healing is not suggested: the game hides how much health anyone has.
local _, RG = ...
local E = RG.Engine
local Buff, Debuff, Wait, Stack = E.Buff, E.Debuff, E.Wait, E.Stack
local function T(s, name) return s.talent[name] or 0 end

local function up(key, seconds) return function(s) s.buff[key] = s.t + seconds end end
local function shield(key) return function(s) s.buff.lightningShield, s.buff.waterShield = nil, nil s.buff[key] = s.t + 600 end end
local function totem(slot, seconds) return function(s) s.buff[slot] = s.t + (type(seconds) == "function" and seconds(s) or seconds) end end
local function shock(s) return 6 - 0.2 * T(s, "reverberation") end
-- What Stormstrike leaves on the enemy goes with the next lightning or Earth Shock.
local function spark(s) s.debuff.stormstrike = nil end
local BOLT = { 1.5, 2 }                             -- its first ranks are quicker

-- school: 4 fire, 8 nature. group: abilities on one cooldown. varies: its cast time is worked out in CastTime below.
local spells = {
    lightningBolt = { ids = { 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 }, shot = true, school = 8, cast = 2.5, varies = true,
        effect = function(s) s.buff.maelstrom, s.stack.maelstrom = nil, nil spark(s) end },
    chainLightning = { ids = { 421, 930, 2860, 10605 }, shot = true, school = 8, cast = 2.5, cooldown = function(s) return Buff(s, "lightningMastery") > 0 and 0 or 6 end, effect = spark },
    earthShock = { ids = { 8042, 8044, 8045, 8046, 10412, 10413, 10414 }, shot = true, school = 8, cooldown = shock, group = "shock", effect = spark },
    flameShock = { ids = { 8050, 8052, 8053, 10447, 10448, 29228 }, shot = true, school = 4, cooldown = shock, group = "shock", effect = function(s) s.debuff.flameShock = s.t + 12 end },
    stormstrike = { ids = { 17364 }, melee = true, cooldown = 8, effect = function(s) s.debuff.stormstrike = s.t + 12 end },
    fireNova = { ids = { 408341, 408342, 408343, 408344, 408345 }, shot = true, school = 4, cooldown = function(s) return 10 - T(s, "trialByFire") end, needs = function(s) return Buff(s, "fireTotem") > 0 end },
    searingTotem = { ids = { 3599, 6363, 6364, 6365, 10437, 10438 }, gcd = 1, effect = totem("fireTotem", function(s) return 25 + 5 * (s.rank.searingTotem or 1) end) },
    magmaTotem = { ids = { 8190, 10585, 10586, 10587 }, gcd = 1, effect = totem("fireTotem", function(s) return 20 + 10 * T(s, "trialByFire") end) },
    strengthOfEarthTotem = { ids = { 8075, 8160, 8161, 10442, 25361 }, gcd = 1, effect = totem("earthTotem", 300) },
    stoneskinTotem = { ids = { 8071, 8154, 8155, 10406, 10407, 10408 }, gcd = 1, effect = totem("earthTotem", 300) },
    manaSpringTotem = { ids = { 5675, 10495, 10496, 10497 }, gcd = 1, effect = totem("waterTotem", 300) },
    healingStreamTotem = { ids = { 5394, 6375, 6377, 10462, 10463 }, gcd = 1, effect = totem("waterTotem", 300) },
    manaTideTotem = { ids = { 16190, 17354, 17359, 1325256 }, gcd = 1, cooldown = 300, effect = totem("waterTotem", 13) },
    windfuryTotem = { ids = { 8512, 10613, 10614 }, gcd = 1, effect = totem("airTotem", 300) },
    graceOfAirTotem = { ids = { 8835, 10627, 25359 }, gcd = 1, effect = totem("airTotem", 300) },
    lightningShield = { ids = { 324, 325, 905, 945, 8134, 10431, 10432 }, effect = shield("lightningShield") },
    waterShield = { ids = { 408510 }, effect = shield("waterShield") },
    lightningMastery = { ids = { 16166 }, offGCD = true, cooldown = 120, effect = up("lightningMastery", 15) },
    rageOfTheFarseer = { ids = { 425336 }, offGCD = true, cooldown = 180, effect = up("rageOfTheFarseer", 25) },
    -- Racial abilities, as the simulator has them.
    bloodFury = { ids = { 20572 }, offGCD = true, cooldown = 120, effect = up("bloodFury", 15) },
    berserking = { ids = { 20554 }, offGCD = true, cooldown = 180, effect = up("berserking", 15) },
}

local function share(s) return s.energy / math.max(1, s.maxEnergy) end
-- Ours: alone against ordinary creatures some mana stays for heals. While the game hides it, nothing is held back.
local function rich(s, part) return s.boss or s.group or not s.powerRead or share(s) >= part end
local function can(s, school) return not (s.no and s.no[school]) end
local function worthy(s) return s.group or s.elite or s.boss or false end
-- Ours: a totem costs a second and its mana. On an ordinary creature that never comes back (docs/NOTES.md).
local function planting(s) return s.useTotems and (s.combat and worthy(s) or s.maybeBoss) and (s.style == "ranged" or s.near or s.maybeBoss) end
local function gone(s, slot) return Buff(s, slot) <= (s.style == "melee" and 2 or 0) end
local function crowd(s) return s.combat and s.enemies >= 2 end
local function bare(s) return s.buffsRead and not s.combat end
local function shieldless(s) return Buff(s, "waterShield") + Buff(s, "lightningShield") == 0 end
local function melee(s) return s.style == "melee" end
local function ranged(s) return s.style == "ranged" end
local function flaming(s) return can(s, 4) and Debuff(s, "flameShock") == 0 end
local function burst(s) return s.combat and (melee(s) and s.near or ranged(s) and (Debuff(s, "flameShock") > 0 or not s.known.flameShock or not can(s, 4)) or false) end

local list = {
    { "waterShield", when = function(s) return bare(s) and shieldless(s) end },
    { "lightningShield", when = function(s) return bare(s) and shieldless(s) and not s.known.waterShield end },
    { "waterShield", when = function(s) return melee(s) and s.auraRead and s.auraRead.waterShield and s.combat and Buff(s, "waterShield") == 0 end },

    -- The pull, from as far as you can.
    { "lightningBolt", when = function(s) return not s.combat and not s.near and not s.maybeBoss and can(s, 8) end },

    { "manaTideTotem", when = function(s) return s.useTotems and s.combat and worthy(s) and share(s) < 0.5 end },
    -- Totems. Strength and Windfury are for those who swing a weapon: you, or your group.
    { "windfuryTotem", when = function(s) return planting(s) and gone(s, "airTotem") and (melee(s) or s.group) end },
    { "graceOfAirTotem", when = function(s) return planting(s) and gone(s, "airTotem") and not s.known.windfuryTotem and (melee(s) or s.group) end },
    { "strengthOfEarthTotem", when = function(s) return planting(s) and gone(s, "earthTotem") and (melee(s) or s.group) end },
    { "manaSpringTotem", when = function(s) return planting(s) and gone(s, "waterTotem") and (s.group or s.boss) end },
    { "magmaTotem", when = function(s) return planting(s) and gone(s, "fireTotem") and can(s, 4) and (melee(s) or crowd(s) and s.nearby >= 2) and rich(s, 0.4) end },
    { "searingTotem", when = function(s) return planting(s) and gone(s, "fireTotem") and can(s, 4) and not (s.known.magmaTotem and rich(s, 0.4) and (melee(s) or crowd(s) and s.nearby >= 2)) end },
    -- Several at once are worth a Magma Totem even when they are ordinary.
    { "magmaTotem", when = function(s) return s.useTotems and melee(s) and s.near and s.combat and s.nearby >= 2 and gone(s, "fireTotem") and can(s, 4) and rich(s, 0.4) end },

    { "lightningMastery", big = true, when = burst },
    { "rageOfTheFarseer", big = true, when = burst },
    { "bloodFury", big = true, when = burst },
    { "berserking", big = true, when = burst },

    -- Melee.
    { "lightningBolt", when = function(s) return melee(s) and can(s, 8) and Stack(s, "maelstrom") >= 5 end },
    { "fireNova", when = function(s) return melee(s) and s.near and s.nearby >= 2 and can(s, 4) end },
    { "flameShock", when = function(s) return melee(s) and s.combat and flaming(s) and rich(s, 0.3) end },
    { "stormstrike", when = function(s) return melee(s) and s.near end },
    { "earthShock", when = function(s) return melee(s) and s.combat and can(s, 8) and rich(s, 0.3) end },
    { "fireNova", when = function(s) return melee(s) and s.near and can(s, 4) and share(s) >= 0.3 end },
    -- Walk in: shown red until you're there.
    { "stormstrike", when = melee },
    -- The first levels have nothing else.
    { "lightningBolt", when = function(s) return melee(s) and not s.known.earthShock and can(s, 8) end },

    -- Ranged. Ours: Chain Lightning for several only. On one enemy it does no more than Lightning Bolt, for twice the mana.
    { "chainLightning", when = function(s) return ranged(s) and crowd(s) and can(s, 8) end },
    { "fireNova", when = function(s) return ranged(s) and crowd(s) and s.near and can(s, 4) end },
    { "flameShock", when = function(s) return ranged(s) and flaming(s) end },
    { "lightningBolt", when = function(s) return ranged(s) and can(s, 8) end },
    -- Something immune to lightning.
    { "earthShock", when = function(s) return ranged(s) and not s.known.flameShock and can(s, 8) end },
}

-- Which totem stands in each of the game's four slots.
local SLOTS = { "fireTotem", "earthTotem", "waterTotem", "airTotem" }
local PLACED = { fireTotem = { "searingTotem", "magmaTotem" }, earthTotem = { "strengthOfEarthTotem", "stoneskinTotem" }, waterTotem = { "manaSpringTotem", "healingStreamTotem", "manaTideTotem" }, airTotem = { "windfuryTotem", "graceOfAirTotem" } }
local FELT = { { key = "strengthOfEarthTotem", slot = "earthTotem", ids = { 8076, 8162, 8163, 10441, 25362 } }, { key = "manaSpringTotem", slot = "waterTotem", ids = { 5677, 10491, 10493, 10494 } } }
RG.classes.SHAMAN = {
    name = "Shaman", reminders = "shaman", energy = 0, gcd = 1.5, casts = true, spells = spells, list = list, counts = true, assumeNear = true,
    AfterCast = function(s, spell)
        if spell.shot or spell.melee then s.combat = true end
        if spell.melee then s.near = true end
    end,
    -- Maelstrom Weapon: a fifth off the next Lightning Bolt each, price and time.
    Discount = function(s, key, cost) if key == "lightningBolt" then return cost * (1 - 0.2 * Stack(s, "maelstrom")) end return cost end,
    CastTime = function(s, key, takes)
        if key ~= "lightningBolt" then return takes end
        local full = (BOLT[s.rank.lightningBolt] or 2.5) - 0.2 * T(s, "elementalAlacrity") - (Buff(s, "lightningMastery") > 0 and 0.5 or 0)
        return math.max(0, full * (1 - 0.2 * Stack(s, "maelstrom")))
    end,
    trees = { "Elemental", "Enhancement", "Restoration" }, short = { "Elemental", "Enhance", "Resto" },
    choice = "form", touch = { "stormstrike" }, reach = { "lightningBolt" },
    buffs = { lightningShield = true, waterShield = true, lightningMastery = true, rageOfTheFarseer = true, bloodFury = true, berserking = true },
    buffIDs = { maelstrom = 408505 }, stacks = { maelstrom = true },
    debuffs = { flameShock = true, stormstrike = true },
    bleeds = {}, immuneKey = "noSchool", schools = { 4, 8 },
    -- While your effects are hidden: with five charges Lightning Bolt has no cast time.
    Signals = function(s, ask)
        if not ask.hidden("maelstrom") or T(s, "maelstromWeapon") == 0 then return end
        local cast = ask.cast("lightningBolt")
        if not cast then return end
        local full = (BOLT[s.rank.lightningBolt] or 2.5) - 0.2 * T(s, "elementalAlacrity") - (Buff(s, "lightningMastery") > 0 and 0.5 or 0)
        local n = cast <= 0.01 and 5 or math.max(0, math.min(4, math.floor((1 - cast / full) * 5 + 0.5)))
        if n > 0 then ask.note("Maelstrom Weapon by cast time") end
        if n == 0 then s.buff.maelstrom, s.stack.maelstrom = nil, nil
        else if Buff(s, "maelstrom") == 0 or n > Stack(s, "maelstrom") then s.buff.maelstrom = s.t + 30 end s.stack.maelstrom = n end
    end,
    -- Your totems, when the game tells. Otherwise your own casts stand.
    Look = function(s, ask)
        local function placed(name)
            local at = -100
            for _, key in ipairs(PLACED[name]) do at = math.max(at, ask.last(key)) end
            return at
        end
        for slot, name in ipairs(SLOTS) do
            local have, _, start, length = RG.Ask("GetTotemInfo", slot)
            ask.seen("totems", have ~= nil)
            if have == false then if s.t - placed(name) > 0.5 then s.buff[name] = nil end
            elseif have and start and length then s.buff[name] = length > 0 and start + length or nil end
        end
        -- The fire totem of the last fight stands where that fight was.
        if s.combat and not s.wasFighting and s.t - placed("fireTotem") > 10 then s.leftBehind = s.t end
        s.wasFighting = s.combat
        if s.leftBehind and placed("fireTotem") < s.leftBehind then s.buff.fireTotem = nil end
        -- Strength of Earth and Mana Spring show on you while you're in reach. Once they did and no longer do, you've walked off:
        -- whatever was put down before that is out of reach.
        for _, one in ipairs(FELT) do
            local at = ask.last(one.key)
            if at > 0 and Buff(s, one.slot) > 0 then
                local on = ask.any(one.ids)
                if on then one.on = at elseif on == false and one.on == at and s.t - at > 3 then s.walkedOff, one.on = s.t, nil end
            end
        end
        for _, name in ipairs(SLOTS) do if s.walkedOff and placed(name) < s.walkedOff then s.buff[name] = nil end end
    end,
    -- Up close or from range. Auto goes by the tree with the most points.
    Prepare = function(s, choice)
        local trees = s.trees or { 0, 0, 0 }
        s.useTotems = RG.db.totems
        if choice == "ranged" or choice == "melee" then s.style = choice
        else s.style = (trees[2] >= trees[1] and trees[2] >= trees[3]) and "melee" or "ranged" end
    end,
}
