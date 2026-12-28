-- Turns the game into the picture the engine works on.
-- In a fight this client hides some values from addons. Whatever can be read is read. The rest is worked out from
-- your own casts: energy comes back at a known rate, and what a cast costs, gives and puts on the enemy is known.
local _, RG = ...
local Engine, Ask, Plain = RG.Engine, RG.Ask, RG.Plain
local Tracker = {}
RG.Tracker = Tracker

local ENERGY, POINTS = 3, 4  -- Enum.PowerType
local model = { t = 0, energy = 100, maxEnergy = 100, regen = 10, cp = 0, gcd = 0, cd = {}, buff = {}, debuff = {}, talent = {}, known = {}, rank = {}, cost = {}, spell = {} }
local memory, current = {}, nil       -- what we put on each enemy
local plates, plateCount = setmetatable({}, { __mode = "k" }), 0
local byID, pending, owner, points, fought = {}, nil, nil, 0, nil
local last = { t = -10, at = {} }                   -- your latest cast, and what the game said just before it
-- The game can take a moment to show what a cast did. Until then the worked-out value stands.
local function stale(now, what, value) return now - last.t < 0.4 and last[what] == value end
Tracker.model, Tracker.trees = model, { 0, 0, 0 }
Tracker.seen = {}                                   -- how often each value could be read in a fight

local function note(what, readable)
    if not model.combat then return end
    local row = Tracker.seen[what] or { 0, 0 }
    Tracker.seen[what] = row
    row[readable and 1 or 2] = row[readable and 1 or 2] + 1
end

---------------------------------------------------------------------------------- what you know
local function knows(id)
    return Ask("C_SpellBook.IsSpellKnown", id) or Ask("IsPlayerSpell", id) or false
end

local function readTalents(class)
    local ranks, trees, found = {}, { 0, 0, 0 }, false
    local config = Ask("C_SpecializationInfo.GetCombatConfigIDForSpecGroup", Ask("C_SpecializationInfo.GetActiveSpecGroup") or 1) or Ask("C_ClassTalents.GetActiveConfigID")
    local info = config and Ask("C_Traits.GetConfigInfo", config)
    for _, tree in ipairs(info and info.treeIDs or {}) do
        for _, id in ipairs(Ask("C_Traits.GetTreeNodes", tree) or {}) do
            local node = Ask("C_Traits.GetNodeInfo", config, id)
            local entry = node and node.activeEntry and node.activeEntry.entryID
            local about = entry and Ask("C_Traits.GetEntryInfo", config, entry)
            local what = about and about.definitionID and Ask("C_Traits.GetDefinitionInfo", about.definitionID)
            local talent = what and class.talents[what.spellID]
            if talent then
                found = true
                local rank = node.activeRank or 0
                ranks[talent[1]] = rank
                trees[talent[2]] = trees[talent[2]] + rank
            end
        end
    end
    -- Without the talent list, at least the talents that teach an ability show up as known spells.
    if not found then
        for id, talent in pairs(class.talents) do if knows(id) then ranks[talent[1]] = 1 end end
    end
    Tracker.talentsRead = found
    return ranks, trees
end

local function dagger(slot)
    local item = Ask("GetInventoryItemID", "player", slot)
    if not item or not C_Item or not C_Item.GetItemInfoInstant then return false end
    local _, _, _, _, _, kind, sub = C_Item.GetItemInfoInstant(item)
    return kind == 2 and sub == 15
end

local function readCost(id)
    local costs = Ask("C_Spell.GetSpellPowerCost", id)
    for _, row in ipairs(costs or {}) do
        if Plain(row.type) == ENERGY and Plain(row.cost) then return row.cost end
    end
end

function Tracker.Learn()
    local class = RG.class
    if not class then return end
    model.talent, Tracker.trees = readTalents(class)
    for key, spell in pairs(class.spells) do
        model.known[key], model.spell[key] = false, nil
        for rank = #spell.ids, 1, -1 do
            local id = spell.ids[rank]
            byID[id] = key
            if not model.known[key] and not spell.item and knows(id) then model.known[key], model.rank[key], model.spell[key] = true, rank, id end
        end
        model.cost[key] = model.spell[key] and readCost(model.spell[key]) or nil
    end
    model.mainDagger, model.offDagger = dagger(16), dagger(17)
    Tracker.Items()
end

function Tracker.Items()
    for key, spell in pairs(RG.class.spells) do
        if spell.item then
            local count = Ask("C_Item.GetItemCount", spell.item)
            if count then Tracker.carry = Tracker.carry or {} Tracker.carry[key] = count > 0 end
            model.known[key] = RG.db.items and Tracker.carry and Tracker.carry[key] or false
        end
    end
end

-- The points in each tree, and the tree with the most.
function Tracker.Spec()
    local best, sum = nil, 0
    for i, n in ipairs(Tracker.trees) do
        sum = sum + n
        if n > 0 and (not best or n > Tracker.trees[best]) then best = i end
    end
    return best and RG.class.trees[best], table.concat(Tracker.trees, "/"), sum
end

---------------------------------------------------------------------------------- which enemy
local function targetKey()
    local guid = Ask("UnitGUID", "target")
    note("enemy identity", guid ~= nil)
    if guid then return "g" .. guid end
    local plate = Ask("C_NamePlate.GetNamePlateForUnit", "target")
    note("enemy nameplate", plate ~= nil)
    if plate then
        if not plates[plate] then plateCount = plateCount + 1 plates[plate] = plateCount end
        return "p" .. plates[plate]
    end
end

-- The creature's number is in its identity too.
local function creatureID()
    local guid = Ask("UnitGUID", "target")
    local kind, id = (guid or ""):match("^(%a+)%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(id) end
end

-- In places where the game hides which creature it is, what it does tell is the next best thing: rank, class, power, and the level.
local function sort()
    local level = Ask("UnitLevel", "target")
    if not level or Ask("UnitIsPlayer", "target") then return end
    local map = Plain(GetInstanceInfo and select(8, GetInstanceInfo()) or 0) or 0
    local rank, power = Ask("UnitClassification", "target"), Ask("UnitPowerType", "target")
    local _, class = Ask("UnitClass", "target")
    return ("%s:%s:%s:%s"):format(tostring(map), tostring(rank), tostring(class), tostring(power)), level
end

local function pickTarget(now)
    if not Ask("UnitExists", "target") then current = nil return end
    local key = targetKey()
    local known = key and memory[key]
    if Tracker.changed or not current then current = known or { debuff = {} } end
    -- The same enemy can be recognised in more than one way as a fight goes on.
    if key then memory[key] = current end
    current.seen = now
    Tracker.changed = false
    if not current.id then current.id = Ask("UnitCreatureID", "target") or creatureID() end
    if not current.id and not current.sort then current.sort, current.level = sort() end
    if not current.type then current.type = select(2, Ask("UnitCreatureType", "target")) end
end

---------------------------------------------------------------------------------- reading
local function readPower(now)
    if now > model.t then Engine.Pass(model, now - model.t) end
    model.t = now
    local most = Ask("UnitPowerMax", "player", ENERGY)
    if most and most > 0 then model.maxEnergy = most end
    local energy = Ask("UnitPower", "player", ENERGY)
    note("energy", energy ~= nil)
    Tracker.guessedEnergy = model.energy
    if energy then
        if not stale(now, "energy", energy) then model.energy = energy end
        Tracker.energyRead = energy
    else
        Tracker.energyRead = nil
        -- Which abilities light up as affordable still brackets the energy.
        for key, id in pairs(model.spell) do
            local spell = RG.class.spells[key]
            if spell.cost and not spell.finisher then
                local usable, short = Ask("C_Spell.IsSpellUsable", id)
                local cost = readCost(id) or model.cost[key]
                note("affordable check", usable ~= nil)
                if usable and cost then model.energy = math.max(model.energy, cost)
                elseif short and cost then model.energy = math.min(model.energy, cost - 1) end
            end
        end
    end
    local cp = Ask("GetComboPoints", "player", "target")
    if cp == nil then cp = Ask("UnitPower", "player", POINTS) end
    note("combo points", cp ~= nil)
    Tracker.pointsRead = cp
    if cp and not (owner == current and stale(now, "points", cp)) then points, owner = cp, current end
    model.cp = owner == current and points or 0
end

local function readCosts()
    for key, id in pairs(model.spell) do
        local cost = readCost(id)
        -- Short discounts come and go. The full price is the highest one seen.
        if cost and cost > (model.cost[key] or 0) then model.cost[key] = cost end
    end
end

-- Whether a cooldown runs is never hidden, but the global cooldown counts as one. An ability with no cooldown of its own tells.
local function onGlobal()
    for key, id in pairs(model.spell) do
        local spell = RG.class.spells[key]
        if not spell.cooldown and not spell.offGCD and not spell.item then
            local info = Ask("C_Spell.GetSpellCooldown", id)
            if type(info) == "table" and RG.Readable(info.isActive) then return info.isActive end
        end
    end
end

local held = {}                                     -- used, but the cooldown only starts when the effect is gone
local function readCooldowns(now)
    local global = onGlobal()
    for key, id in pairs(model.spell) do
        local spell = RG.class.spells[key]
        if spell.cooldown then
            local info = Ask("C_Spell.GetSpellCooldown", id)
            if type(info) == "table" then
                local start, length, active = Plain(info.startTime), Plain(info.duration), Plain(info.isActive)
                note("cooldowns", start ~= nil and length ~= nil)
                local whole = type(spell.cooldown) == "function" and spell.cooldown(model) or spell.cooldown
                if Plain(info.isEnabled) == false then
                    held[key], model.cd[key] = true, now + whole
                elseif held[key] and active and not start and (spell.offGCD or global == false) then
                    -- Whatever used it up, its effect is gone.
                    held[key], model.cd[key], model.buff[key] = nil, now + whole, nil
                elseif start and length then
                    held[key] = nil
                    -- Anything this short is the global cooldown.
                    if length > 1.6 then model.cd[key] = start + length elseif now - (last.at[key] or -10) > 0.5 then model.cd[key] = nil end
                elseif active == false and now - (last.at[key] or -10) > 0.5 then model.cd[key], held[key] = nil, nil
                -- Still running, though it should be over by now: not ready, however long it takes.
                elseif active and (spell.offGCD or global == false) and (model.cd[key] or 0) <= now then
                    model.cd[key] = now + 0.2
                    Tracker.longer = Tracker.longer or {}
                    Tracker.longer[key] = math.max(Tracker.longer[key] or 0, now - (last.at[key] or now))
                end
            end
        end
    end
    for key, spell in pairs(RG.class.spells) do
        if spell.item then
            local start, length = Ask("C_Item.GetItemCooldown", spell.item)
            if start and length and length > 1.6 then model.cd[key] = start + length elseif length == 0 then model.cd[key] = nil end
        end
    end
end

local function auraHidden(id)
    if not C_Secrets or not C_Secrets.ShouldSpellAuraBeSecret then return Ask("UnitAffectingCombat", "player") ~= false end
    return Ask("C_Secrets.ShouldSpellAuraBeSecret", id) ~= false
end

local FAR = 3600
local BUFFS = { sliceAndDice = true, coldBlood = true, bladeFlurry = true, adrenalineRush = true, eluneLight = true, bloodFury = true, eureka = true }
local DEBUFFS = { garrote = true, rupture = true, hemorrhage = true, deathMark = true }

local function readBuffs()
    local ids = {}
    for key in pairs(BUFFS) do ids[key] = model.spell[key] end
    for key, id in pairs(RG.class.buffIDs) do ids[key] = id end
    for key, id in pairs(ids) do
        local hidden = auraHidden(id)
        note("your buffs", not hidden)
        if not hidden then
            local aura = Ask("C_UnitAuras.GetPlayerAuraBySpellID", id)
            local ends = type(aura) == "table" and Plain(aura.expirationTime)
            if ends then model.buff[key] = ends > 0 and ends or model.t + FAR
            elseif model.t - last.t > 0.4 then model.buff[key] = nil end
        end
    end
end

local function readDebuffs()
    if not current then model.debuff = {} return end
    model.debuff = current.debuff
    local allHidden = C_Secrets and Ask("C_Secrets.ShouldAurasBeSecret")
    if allHidden == nil then allHidden = Ask("UnitAffectingCombat", "player") ~= false end
    note("debuffs on the enemy", not allHidden)
    if allHidden then return end
    local up = {}
    for i = 1, 40 do
        local aura = Ask("C_UnitAuras.GetAuraDataByIndex", "target", i, "HARMFUL|PLAYER")
        if type(aura) ~= "table" then break end
        local id, ends = Plain(aura.spellId), Plain(aura.expirationTime)
        -- One hidden entry means the list can't be trusted to say what is missing.
        if not id or not ends then return end
        if byID[id] and DEBUFFS[byID[id]] then up[byID[id]] = ends end
    end
    for key in pairs(DEBUFFS) do
        if up[key] or model.t - last.t > 0.4 then current.debuff[key] = up[key] end
    end
end

-- Bleeds. Every mechanical is immune to them. Others say so when a bleed hits them, and are remembered.
local MECHANICAL = 9
local BLEEDS = { garrote = true, rupture = true }
Tracker.words = {}                                  -- what the game said right after each bleed, for the report
local bleed, shrug                                  -- your latest bleed, and the latest "immune" without one
local isBoss, likelyBoss
-- For enemies the game won't name: how many of a sort were immune and how many bled, by level, and which came last (n). Kept for the day.
local function sorts()
    local today = date("%Y-%m-%d")
    if type(RG.db.sorts) ~= "table" or RG.db.sorts.day ~= today or not RG.db.sorts.n then RG.db.sorts = { day = today, n = 0, seen = {} } end
    return RG.db.sorts.seen, RG.db.sorts
end
local function noBleed(now)
    local e = current
    if not e then return false end
    if e.type == MECHANICAL or e.id and RG.db.noBleed[e.id] or (e.immune or 0) > now then return true end
    -- The last one of the same sort was immune: not worth trying the next. A kind of creature spans a few levels.
    -- Your own bleed that works turns them back on. A boss is always worth one try.
    local seen = not e.id and e.sort and sorts()[e.sort]
    if not seen or isBoss() or likelyBoss() then return false end
    local latest
    for level = e.level - 1, e.level + 1 do
        local s = seen[level]
        if s and (not latest or s.n > latest.n) then latest = s end
    end
    return latest ~= nil and latest.last == "immune"
end
local function count(e, what)
    if e.id or not e.sort or e.counted then return end
    e.counted = true
    local all, saved = sorts()
    local seen = all[e.sort] or {}
    all[e.sort] = seen
    seen[e.level] = seen[e.level] or { immune = 0, bled = 0 }
    saved.n = saved.n + 1
    local s = seen[e.level]
    s[what], s.last, s.n = s[what] + 1, what, saved.n
end
local heard                                         -- the game does report hits on your target
local AVOIDED = { MISS = true, DODGE = true, PARRY = true, BLOCK = true, EVADE = true, DEFLECT = true }
local function immune(now)
    -- It may only be shielded for a moment, so it's remembered once something else does hurt it.
    current.immune, current.unsure = now + 15, now + 6
    current.debuff.garrote, current.debuff.rupture = nil, nil
    bleed, shrug = nil, nil
    Tracker.immunes = (Tracker.immunes or 0) + 1
end
local function sure(e, now)
    if now <= e.unsure then
        e.immune = math.huge
        count(e, "immune")
        if e.id then RG.db.noBleed[e.id] = true end
    end
    e.unsure = nil
end
-- The word can come just before the game reports your cast, or just after.
local function onBleed(now)
    if shrug and shrug.enemy == current and now - shrug.t < 0.3 then
        Tracker.words[#Tracker.words + 1] = { "IMMUNE just before", id = current.id ~= nil }
        immune(now)
    else
        bleed = { t = now, enemy = current, row = { id = current.id ~= nil } }
        Tracker.words[#Tracker.words + 1] = bleed.row
    end
    if #Tracker.words > 12 then table.remove(Tracker.words, 1) end
end
local function onHit(what, school)
    local now = GetTime()
    if not current then return end
    heard = true
    local row = bleed and bleed.enemy == current and now - bleed.t < 0.8 and bleed.row
    if row and #row < 6 then row[#row + 1] = ("%s %s after %.2fs"):format(what, tostring(school), now - bleed.t) end
    if AVOIDED[what] and bleed and now - bleed.t < 0.8 then bleed.avoided = true end
    -- No school at all is taken for a strike. Someone else's fire isn't.
    if school and school ~= 1 and school ~= 0 then return end
    if what == "IMMUNE" then
        if bleed and bleed.enemy == current and now - bleed.t < 0.8 then immune(now) else shrug = { t = now, enemy = current } end
    elseif what == "WOUND" and current.unsure then
        sure(current, now)
    end
end

-- A strike that missed leaves the combo points as they were.
local function checkMiss(now)
    if not pending or now < pending.t + 0.4 then return end
    local p = pending
    pending = nil
    local cp = Tracker.pointsRead
    if not cp or p.enemy ~= current then return end
    local missed
    if p.finisher then missed = p.before >= 2 and cp >= p.before else missed = p.builder and p.before < 5 and cp <= p.before end
    if missed then
        p.enemy.debuff = p.debuff
        model.buff.sliceAndDice, model.buff.ghostly = p.slice, p.ghostly
        Tracker.misses = (Tracker.misses or 0) + 1
    end
    -- A strike of yours that gave its points hurt it too.
    if p.builder and p.before < 5 and not missed and not BLEEDS[p.key] and p.enemy.unsure then sure(p.enemy, now) end
    -- In case the game never says "immune": bleeds in a row that did nothing. Two are enough when nothing was said about a dodge.
    if BLEEDS[p.key] then
        local avoided = bleed and bleed.enemy == p.enemy and bleed.avoided
        if not missed then p.enemy.failed = 0 if (p.enemy.immune or 0) < now then count(p.enemy, "bled") end
        elseif not avoided then
            p.enemy.failed = (p.enemy.failed or 0) + 1
            if p.enemy.failed >= (heard and 2 or 3) and (p.enemy.immune or 0) < now then p.enemy.immune = math.huge count(p.enemy, "immune") end
        end
    end
end

-- Most dungeon bosses are plain elites to UnitClassification. UnitIsBossMob is what the game's own target frame asks.
-- It doesn't know all of them, so an elite also counts in a boss fight the game announced. Of the elites in that fight,
-- only the highest level counts: the others are helpers.
local encounter = false
local stale, joined, idle, top = false, false, nil, nil -- the game can go on saying so long after the fight
local bossSpot, killed = nil, {}
Tracker.bosses, Tracker.elites, Tracker.fights, Tracker.stuck = {}, {}, 0, 0
-- Only the start signal counts. Asked directly, the game says yes on ordinary dungeon pulls too (seen in Stratholme), so that's for the report only.
local function claimed() return Ask("C_InstanceEncounter.IsEncounterInProgress") or Ask("IsEncounterInProgress") or false end
local function newFight() stale, joined, idle, top, bossSpot = false, false, nil, nil, nil end
local function fightingBoss() return encounter and not stale end
local function groupFights()
    local raid = Ask("IsInRaid")
    for i = 1, raid and 40 or 4 do if Ask("UnitAffectingCombat", (raid and "raid" or "party") .. i) then return true end end
    return false
end
-- Six seconds with nobody fighting: it's over, whatever the game says. Vanish is shorter than that.
local function watchFight(now)
    if not encounter then newFight() return end
    if stale then return end
    if model.combat then joined, idle = true, nil
    elseif joined and groupFights() then idle = nil
    elseif joined then
        idle = idle or now
        if now - idle >= 6 then stale, Tracker.stuck = true, Tracker.stuck + 1 end
    end
end
local function bossBy()
    if Ask("UnitIsBossMob", "target") then return "boss mob" end
    local kind = Ask("UnitClassification", "target")
    if kind == "worldboss" then return "world boss" end
    local frames, hidden = 0, false
    for i = 1, 5 do
        if Ask("UnitExists", "boss" .. i) then
            local same = Ask("UnitIsUnit", "target", "boss" .. i)
            if same then return "boss frame" end
            frames = frames + 1
            hidden = hidden or same == nil
        end
    end
    -- With boss frames that can be compared, an enemy in none of them is one of the boss's helpers.
    if (kind == "elite" or kind == "rareelite") and (frames == 0 or hidden) and fightingBoss() then
        local level = Ask("UnitLevel", "target") or 0
        if level < 0 then level = 1000 end
        if not top or level > top then top = level end
        if level >= top then return "encounter" end
    end
end
-- For the report: what the game says about each elite you fight.
local function noteElite(by)
    if not current or not model.combat then return end
    if current.noted ~= nil and current.noted == (by or false) then return end
    local kind = Ask("UnitClassification", "target")
    if not kind or kind == "normal" or kind == "minus" or kind == "trivial" then return end
    current.noted = by or false
    local frame = Ask("UnitExists", "boss1")
    table.insert(Tracker.elites, ("%s level %s, boss check %s, boss fight %s, game claims one %s, boss frame %s: %s"):format(kind, tostring(Ask("UnitLevel", "target") or "?"),
        tostring(Ask("UnitIsBossMob", "target") or false), tostring(fightingBoss()), tostring(claimed()), tostring(frame or false), by or "not a boss"))
    if #Tracker.elites > 15 then table.remove(Tracker.elites, 1) end
end
-- Where a boss stood and what the game tells about it, so it's known before the pull next time.
local learn = 0                                     -- until when your target is taken for the boss of a fight that just began
local function spot()
    local kind, level = sort()
    return kind and ("%s:%s:%s"):format(kind, tostring(level), Ask("GetSubZoneText") or "")
end
function isBoss()
    local by = bossBy()
    if by and GetTime() < learn then
        local here = spot()
        if here then
            -- Once shown to be ordinary, it stays that way: the boss can't be told from the others there.
            if RG.db.bosses[here] == nil then RG.db.bosses[here] = true end
            learn, bossSpot = 0, here
        end
    end
    if by and current and not current.boss then
        current.boss = by
        Tracker.bosses[by] = (Tracker.bosses[by] or 0) + 1
    end
    noteElite(by)
    return by ~= nil
end
-- Before the pull the game doesn't say who is a boss. In a dungeon or raid, an elite two levels above you is likely one,
-- and so is one like the boss you fought in that room before, until that boss is dead.
function likelyBoss()
    local _, place = Ask("IsInInstance")
    if model.combat or place ~= "party" and place ~= "raid" then return false end
    local kind, level, mine = Ask("UnitClassification", "target"), Ask("UnitLevel", "target"), Ask("UnitLevel", "player")
    if kind ~= "elite" and kind ~= "rareelite" or not level or not mine then return false end
    local here = spot() or ""
    return not killed[here] and RG.db.bosses[here] ~= false and (level < 0 or level >= mine + 2 or RG.db.bosses[here] or false)
end
-- You struck something that passes for a boss before the pull. No boss fight announced within five seconds: it isn't one, nor are others like it there.
local doubts, peace = {}, false                     -- peace: you were seen out of combat, so a start signal can't have been missed by a reload
local function doubt()
    if not peace or fightingBoss() or bossBy() then return end
    local _, place = Ask("IsInInstance")
    if place ~= "party" and place ~= "raid" then return end
    local kind, level, mine = Ask("UnitClassification", "target"), Ask("UnitLevel", "target"), Ask("UnitLevel", "player")
    local here = (kind == "elite" or kind == "rareelite") and level and mine and spot()
    if here and not doubts[here] and RG.db.bosses[here] ~= false and (RG.db.bosses[here] or level < 0 or level >= mine + 2) then doubts[here] = GetTime() + 5 end
end
local function settle(now)
    if not model.combat then peace = true end
    for here, at in pairs(doubts) do if now >= at then RG.db.bosses[here], doubts[here] = false, nil end end
end

function Tracker.Read()
    local class, now = RG.class, GetTime()
    model.combat = Ask("UnitAffectingCombat", "player") or false
    if model.combat then fought = fought or now else fought = nil end
    model.fought = fought
    model.stealth = Ask("IsStealthed") or false
    pickTarget(now)
    readPower(now)
    checkMiss(now)
    if now - (Tracker.priced or 0) >= 1 then Tracker.priced = now readCosts() end
    readCooldowns(now)
    readBuffs()
    readDebuffs()
    watchFight(now)
    settle(now)
    local want = RG.db.cooldowns
    model.big = want == "always" or want == "boss" and isBoss()
    model.maybeBoss = want == "boss" and likelyBoss()
    model.noBleed = noBleed(now)
    model.openStealth = RG.db.stealth
    -- Vanish takes a Flash Powder.
    model.useVanish = RG.db.vanish and Ask("C_Item.GetItemCount", 5140) ~= 0 and (Ask("IsInGroup") or false)
    class.Prepare(model, RG.db.backstab)
    for key, enemy in pairs(memory) do if now - (enemy.seen or now) > 60 then memory[key] = nil end end
    return model
end

---------------------------------------------------------------------------------- your own casts
local function onCast(id)
    local key = Plain(id) and byID[id]
    note("your casts", RG.Readable(id))
    if not key then return end
    local class, now = RG.class, GetTime()
    local spell = class.spells[key]
    if RG.Report then RG.Report.Cast(key) end
    if Tracker.changed then pickTarget(now) end
    if now > model.t then Engine.Pass(model, now - model.t) model.t = now end
    model.cp = owner == current and points or 0
    if current then model.debuff = current.debuff end
    if current and spell.cost then doubt() end
    pending = current and spell.cost and { key = key, t = now, enemy = current, before = model.cp, finisher = spell.finisher, builder = spell.points and not spell.finisher and key ~= "shank",
        debuff = {}, slice = model.buff.sliceAndDice, ghostly = model.buff.ghostly } or nil
    if pending then for k, v in pairs(current.debuff) do pending.debuff[k] = v end end
    last.t, last.energy, last.points, last.at[key] = now, Tracker.energyRead, Tracker.pointsRead, now
    Engine.Cast(class, model, key)
    points, owner = model.cp, current
    if BLEEDS[key] and current then onBleed(now) end
    -- Relentless Strikes is certain at five points with all its ranks.
    if spell.finisher and pending and pending.before >= 5 and (model.talent.relentlessStrikes or 0) >= 5 then model.energy = math.min(model.maxEnergy, model.energy + 25) end
end

local events = CreateFrame("Frame")
Tracker.events = events
events:SetScript("OnEvent", function(_, event, unit, what, spell, _, school)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        onCast(spell)
        if RG.Update then RG.Update(true) end
    elseif event == "UNIT_COMBAT" then
        if RG.Readable(what) then onHit(what, RG.Plain(school)) end
    elseif event == "PLAYER_TARGET_CHANGED" then
        Tracker.changed = true
        if RG.Update then RG.Update(true) end
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        local plate = Ask("C_NamePlate.GetNamePlateForUnit", unit)
        if plate then plateCount = plateCount + 1 plates[plate] = plateCount end
    elseif event == "ENCOUNTER_START" then newFight() doubts = {} encounter, learn = true, GetTime() + 5 Tracker.fights = Tracker.fights + 1
    elseif event == "ENCOUNTER_END" then
        -- The last value says whether you won.
        if RG.Plain(school) == 1 and bossSpot then killed[bossSpot] = true end
        encounter, learn = false, 0
    elseif event == "PLAYER_ENTERING_WORLD" then encounter, killed, doubts, peace = false, {}, {}, false
    elseif event == "BAG_UPDATE_DELAYED" then Tracker.Items()
    else Tracker.Learn() if RG.RefreshSettings then RG.RefreshSettings() end end
end)

RG.OnStart(function()
    if not RG.class then return end
    for _, event in ipairs({ "PLAYER_TARGET_CHANGED", "NAME_PLATE_UNIT_ADDED", "BAG_UPDATE_DELAYED", "ENCOUNTER_START", "ENCOUNTER_END", "PLAYER_ENTERING_WORLD", "SPELLS_CHANGED", "TRAIT_CONFIG_UPDATED", "ACTIVE_COMBAT_CONFIG_CHANGED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP" }) do
        pcall(events.RegisterEvent, events, event)
    end
    events:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
    pcall(events.RegisterUnitEvent, events, "UNIT_COMBAT", "target")
    Tracker.changed = true
    Tracker.Learn()
end)
