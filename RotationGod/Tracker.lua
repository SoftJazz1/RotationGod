-- Turns the game into the picture the engine works on.
-- In a fight this client hides some values from addons. Whatever can be read is read. The rest is worked out from
-- your own casts: energy comes back at a known rate, and what a cast costs, gives and puts on the enemy is known.
local _, RG = ...
local Engine, Ask, Plain = RG.Engine, RG.Ask, RG.Plain
local Tracker = {}
RG.Tracker = Tracker

local POINTS = 4                                    -- Enum.PowerType
local model = { t = 0, energy = 100, maxEnergy = 100, regen = 10, cp = 0, gcd = 0, cd = {}, buff = {}, debuff = {}, talent = {}, known = {}, rank = {}, cost = {}, spell = {}, usable = {}, queued = {}, castTime = {}, stack = {}, auraRead = {}, live = {}, castLive = {}, enemies = 1, nearby = 1 }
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

local function wand()
    local item = Ask("GetInventoryItemID", "player", 18)
    if not item or not C_Item or not C_Item.GetItemInfoInstant then return false end
    local _, _, _, _, _, kind, sub = C_Item.GetItemInfoInstant(item)
    return kind == 2 and sub == 19
end

local function shield()
    local item = Ask("GetInventoryItemID", "player", 17)
    if not item or not C_Item or not C_Item.GetItemInfoInstant then return false end
    local _, _, _, _, _, kind, sub = C_Item.GetItemInfoInstant(item)
    return kind == 4 and sub == 6
end

local function readCost(id)
    local costs = Ask("C_Spell.GetSpellPowerCost", id)
    for _, row in ipairs(costs or {}) do
        if Plain(row.type) == RG.class.energy and Plain(row.cost) then return row.cost end
    end
end

function Tracker.Learn()
    local class = RG.class
    if not class then return end
    model.talent, Tracker.trees = readTalents(class)
    -- With the same talents and rank the full price stays: right now a discount may be up.
    local build, had = table.concat(Tracker.trees or {}, "/"), {}
    if build == Tracker.build then for key, id in pairs(model.spell) do had[key] = { id, model.cost[key] } end end
    Tracker.build = build
    for key, spell in pairs(class.spells) do
        model.known[key], model.spell[key] = false, nil
        for rank = #spell.ids, 1, -1 do
            local id = spell.ids[rank]
            byID[id] = key
            if not model.known[key] and not spell.item and knows(id) then model.known[key], model.rank[key], model.spell[key] = true, rank, id end
        end
        model.cost[key] = model.spell[key] and readCost(model.spell[key]) or nil
        local was = had[key]
        if was and was[1] == model.spell[key] and was[2] then
            -- One whose price climbs with each use: there the lowest is the full price.
            if spell.stacking then model.cost[key] = math.min(model.cost[key] or was[2], was[2]) else model.cost[key] = math.max(model.cost[key] or 0, was[2]) end
        end
    end
    model.mainDagger, model.offDagger = dagger(16), dagger(17)
    model.wand, model.shield = wand(), shield()
    model.trees = Tracker.trees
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
-- An effect that lets another ability go, such as Garrote after Ghostly Strike. When the game allowed it and then
-- says no for another reason than energy, the effect is used up, for instance by a Garrote that missed.
local allowed                                       -- the one the game said yes to, by when it ends
local function checkOpen()
    local opens = RG.class.opens
    local ends = opens and model.spell[opens.key] and model.buff[opens.buff] or 0
    if ends <= model.t then return end
    local usable, short = Ask("C_Spell.IsSpellUsable", model.spell[opens.key])
    if usable or short then allowed = ends
    elseif usable == false and short == false and allowed == ends then model.buff[opens.buff] = nil end
end

local function readPower(now)
    if now > model.t then Engine.Pass(model, now - model.t) end
    model.t = now
    local kind = RG.class.energy
    local most = Ask("UnitPowerMax", "player", kind)
    if most and most > 0 then model.maxEnergy = most end
    local energy = Ask("UnitPower", "player", kind)
    note(kind == 0 and "mana" or "energy", energy ~= nil)
    if kind == 0 then
        -- Mana comes back at a rate the game tells. While it's hidden, the last one stands.
        model.regen = select(2, Ask("GetManaRegen")) or model.regen
        if not Tracker.manaSeen and not energy then model.energy = model.maxEnergy end
        Tracker.manaSeen = Tracker.manaSeen or energy ~= nil
        model.powerRead = energy ~= nil
    end
    Tracker.guessedEnergy = model.energy
    if energy then
        if not stale(now, "energy", energy) then model.energy = energy end
        Tracker.energyRead = energy
    else
        Tracker.energyRead = nil
        -- Which abilities light up as affordable still brackets the energy.
        for key, id in pairs(model.spell) do
            local spell = RG.class.spells[key]
            if (spell.cost or kind == 0) and not spell.finisher then
                local usable, short = Ask("C_Spell.IsSpellUsable", id)
                local cost = readCost(id) or model.cost[key]
                note("affordable check", usable ~= nil)
                if usable and cost then model.energy = math.max(model.energy, cost)
                elseif short and cost then model.energy = math.min(model.energy, cost - 1) end
            end
        end
    end
    checkOpen()
    if not RG.class.points then return end
    local cp = Ask("GetComboPoints", "player", "target")
    if cp == nil then cp = Ask("UnitPower", "player", POINTS) end
    note("combo points", cp ~= nil)
    Tracker.pointsRead = cp
    if cp and not (owner == current and stale(now, "points", cp)) then points, owner = cp, current end
    model.cp = owner == current and points or 0
end

-- A price that stays lower this long, and through an ability of yours, is no discount, but the full price:
-- talents can count late after a login, or change. (Poised lasts as long as you stand there, but one ability uses it up.)
local STAYS = 15
local lower = {}
local function readCosts()
    model.live = model.live or {}
    for key, id in pairs(model.spell) do
        local cost = readCost(id)
        model.live[key] = cost
        -- Seen once below the full price: then this client's prices follow discounts, and can be trusted both ways.
        if cost and model.cost[key] and cost < model.cost[key] then RG.db.livePrices = true end
        -- Short discounts come and go. The full price is the highest one seen.
        if RG.class.spells[key].stacking then
            if cost and cost > 0 and cost < (model.cost[key] or math.huge) then model.cost[key] = cost end
        elseif cost and cost > (model.cost[key] or 0) then model.cost[key] = cost end
        local low = lower[key]
        if not cost or cost == model.cost[key] or RG.class.spells[key].finisher and model.buff.bootKnife then lower[key] = nil
        elseif not low or low.cost ~= cost or low.id ~= id then lower[key] = { cost = cost, id = id, since = model.t }
        elseif model.t - low.since >= STAYS and (last.paid or 0) > low.since and model.t - last.paid > 0.5 then model.cost[key], lower[key] = cost, nil end
        if RG.class.spells[key].cast then
            local info = Ask("C_Spell.GetSpellInfo", id)
            local ms = type(info) == "table" and Plain(info.castTime)
            if ms and ms > 0 then model.castTime[key] = ms / 1000 end
            model.castLive[key] = ms and ms / 1000 or nil
        end
    end
    -- A Shank that missed leaves no discount. A finisher at its full price says so.
    if RG.db.livePrices and model.buff.bootKnife and model.t - last.t > 0.4 then
        for key in pairs(model.spell) do
            local live = RG.class.spells[key].finisher and model.live[key]
            if live and live > 0 and live == model.cost[key] then model.buff.bootKnife = nil break end
        end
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

local function readBuffs()
    local ids = {}
    for key in pairs(RG.class.buffs) do ids[key] = model.spell[key] end
    for key, id in pairs(RG.class.buffIDs) do ids[key] = id end
    local stacks = RG.class.stacks or {}
    for key, id in pairs(ids) do
        -- Some effects have several numbers, one a rank. Any of them will do.
        local many = type(id) == "table" and id or { id }
        local hidden = auraHidden(many[#many])
        note("your buffs", not hidden)
        model.auraRead[key] = not hidden
        if not hidden then
            model.buffsRead = true
            local ends, times
            for _, one in ipairs(many) do
                local aura = Ask("C_UnitAuras.GetPlayerAuraBySpellID", one)
                ends = type(aura) == "table" and Plain(aura.expirationTime)
                if ends then times = Plain(aura.applications) break end
            end
            if ends then
                model.buff[key] = ends > 0 and ends or model.t + FAR
                if stacks[key] then model.stack[key] = math.max(1, times or model.stack[key] or 1) end
            elseif model.t - last.t > 0.4 then model.buff[key], model.stack[key] = nil, nil end
        end
    end
end

-- What an effect of yours does to prices, cast times and buttons can still be seen when the effect itself is hidden.
-- Each class knows its own (Signals, Look).
local glowing = {}                                  -- effects the game put on the screen, by their number
local ask = {
    hidden = function(key) return model.auraRead[key] == false end,
    price = function(key) return model.live[key] end,
    cast = function(key) return model.castLive[key] end,
    last = function(key) return last.at[key] or -100 end,
    seen = function(what, yes) note(what, yes) end,
    note = function(what) note(what, true) end,
    any = function(list)
        for _, id in ipairs(list) do
            if auraHidden(id) then return nil end
            if type(Ask("C_UnitAuras.GetPlayerAuraBySpellID", id)) == "table" then return true end
        end
        return false
    end,
}
Tracker.Has = ask.any                              -- one of these effects on you. nil: the game won't say
-- true: lit up. false: not, on a client that has lit up for it before. nil: can't say.
function ask.lit(key, effect)
    local id = model.spell[key]
    if glowing[effect] or id and Ask("C_SpellActivationOverlay.IsSpellOverlayed", id) then
        if type(RG.db.glows) ~= "table" then RG.db.glows = {} end
        RG.db.glows[key] = true
        return true
    end
    if type(RG.db.glows) == "table" and RG.db.glows[key] then return false end
end
local function readSignals()
    if RG.class.Signals and model.t - last.t > 0.4 then RG.class.Signals(model, ask) end
    model.type = current and current.type or nil
    if RG.class.Look then RG.class.Look(model, ask) end
end

local settled, landedDot
local function readDebuffs()
    local DEBUFFS = RG.class.debuffs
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
        local key = RG.class.debuffIDs and RG.class.debuffIDs[id] or byID[id]
        if key and DEBUFFS[key] then
            up[key] = ends
            local times = RG.class.debuffIDs and Plain(aura.applications)
            if times then up[key .. "N"] = math.max(1, times) end
        end
    end
    -- One of its kind an enemy: somebody else's counts too.
    for key in pairs(RG.class.shared or {}) do
        for i = 1, up[key] and 0 or 40 do
            local aura = Ask("C_UnitAuras.GetAuraDataByIndex", "target", i, "HARMFUL")
            if type(aura) ~= "table" then break end
            local id = Plain(aura.spellId)
            if id and (RG.class.debuffIDs and RG.class.debuffIDs[id] or byID[id]) == key then up[key] = Plain(aura.expirationTime) or model.t + 5 break end
        end
    end
    for key in pairs(DEBUFFS) do
        if up[key] or settled(key) then
            local times = up[key .. "N"]
            -- A stack still on its way counts until it can have landed.
            if settled(key) or not current.debuff[key] then current.debuff[key .. "N"] = times end
            current.debuff[key] = up[key]
        end
    end
    if RG.class.settle then landedDot(up) end
end

-- Bleeds. Every mechanical is immune to them. Others say so when a bleed hits them, and are remembered.
-- For a hunter the same goes for Serpent Sting.
local MECHANICAL = 9
local function bleeds() return RG.class.bleeds end
local function memo() return RG.db[RG.class.immuneKey] end
Tracker.words = {}                                  -- what the game said right after each bleed, for the report
local bleed, shrug                                  -- your latest bleed, and the latest "immune" without one
local isBoss, likelyBoss
-- For enemies the game won't name: how many of a sort were immune and how many bled, by level, and which came last (n). Kept for the day.
local function sorts()
    local today = date("%Y-%m-%d")
    local at = RG.class.sortsKey
    if type(RG.db[at]) ~= "table" or RG.db[at].day ~= today or RG.db[at].v ~= 2 then RG.db[at] = { day = today, v = 2, n = 0, seen = {} } end
    return RG.db[at].seen, RG.db[at]
end
local function noBleed(now)
    local e = current
    if not e or RG.class.schools then return false end
    if RG.class.mechanical and e.type == MECHANICAL or e.id and memo()[e.id] or (e.immune or 0) > now then return true end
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
-- Not proven on this one, and others of its sort were immune today.
local function doubtful()
    local e = current
    if RG.class.schools then return false end
    local seen = e and not e.id and not e.bled and e.sort and not isBoss() and sorts()[e.sort]
    if not seen then return false end
    for level = e.level - 1, e.level + 1 do if seen[level] and seen[level].immune > 0 then return true end end
    return false
end
local function count(e, what)
    if what == "bled" then e.bled = true end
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
-- The game reports everybody's hits on your target. The word for your own bleed comes along with the cast (0.00s in reports),
-- anything later is someone else's. A shot has to fly there first.
local function soon() return RG.class.window or 0.15 end
local function immune(now)
    Tracker.immunes = (Tracker.immunes or 0) + 1
    current.said = now
    bleed, shrug = nil, nil
    -- One of yours held on this enemy before: shielded for a moment, or not about you at all. Never for good.
    if current.bled then current.immune, current.unsure = now + 6, nil return end
    -- It may only be shielded for a moment, so it's remembered once something else does hurt it.
    current.immune, current.unsure, current.bled = now + 15, now + 6, nil
    for key in pairs(bleeds()) do current.debuff[key] = nil end
end
local function sure(e, now)
    if now <= e.unsure then
        e.immune = math.huge
        count(e, "immune")
        if e.id then memo()[e.id] = true end
    end
    e.unsure = nil
end
-- The word can come just before the game reports your cast, or just after.
local function onBleed(now)
    if shrug and shrug.enemy == current and now - shrug.t < (RG.class.window and 0.3 or 0.15) then
        Tracker.words[#Tracker.words + 1] = { "IMMUNE just before", id = current.id ~= nil }
        immune(now)
    else
        bleed = { t = now, enemy = current, row = { id = current.id ~= nil } }
        Tracker.words[#Tracker.words + 1] = bleed.row
    end
    if #Tracker.words > 12 then table.remove(Tracker.words, 1) end
end
-- Schools of magic: what an enemy shrugged off right after a spell of yours of that school. For a moment it may only be shielded.
-- Once something else hurts it, it's remembered for its kind.
local sent                                          -- your latest spell with a school
local WINDOW = 1.7                                  -- it has to fly there first
local function parts(school)
    local list = {}
    for _, one in ipairs(RG.class.schools) do if math.floor(school / one) % 2 == 1 then list[#list + 1] = one end end
    return list
end
local function onSchool(what, school, now)
    local e = current
    e.off = e.off or {}
    if what == "IMMUNE" and sent and sent.enemy == e and now - sent.t < WINDOW and (not school or school == 0 or school == sent.school) then
        for _, one in ipairs(parts(sent.school)) do e.off[one] = { till = now + 15, unsure = now + 6 } end
        Tracker.immunes = (Tracker.immunes or 0) + 1
        sent = nil
    elseif what == "WOUND" and school and school > 0 then
        local hurt = {}
        for _, one in ipairs(parts(school)) do hurt[one] = true end
        for one, off in pairs(e.off) do
            if hurt[one] and school == one then
                e.off[one] = nil
                if e.id and memo()[e.id] then memo()[e.id][one] = nil if not next(memo()[e.id]) then memo()[e.id] = nil end end
            elseif not hurt[one] and off.unsure and now <= off.unsure then
                off.till, off.unsure = math.huge, nil
                if e.id then memo()[e.id] = memo()[e.id] or {} memo()[e.id][one] = true end
            end
        end
    end
end
local function noSchool(now)
    local no, e = {}, current
    if not e then return no end
    for one in pairs(e.id and memo()[e.id] or {}) do no[one] = true end
    for one, off in pairs(e.off or {}) do if off.till > now then no[one] = true end end
    return no
end
local function onHit(what, school)
    local now = GetTime()
    if not current then return end
    heard = true
    if RG.class.schools then return onSchool(what, school, now) end
    local window = RG.class.window or 0.8           -- a shot has to fly there first
    local row = bleed and bleed.enemy == current and now - bleed.t < window and bleed.row
    if row and #row < 6 then row[#row + 1] = ("%s %s after %.2fs"):format(what, tostring(school), now - bleed.t) end
    if AVOIDED[what] and bleed and now - bleed.t < window then bleed.avoided = true end
    -- No school at all is taken for a strike. Someone else's fire isn't.
    -- Whatever hurts it for real shows it isn't shielded. For poison that counts from any school.
    local mine = not school or school == 0 or school == (RG.class.school or 1)
    if not mine and not (RG.class.school and what == "WOUND") then return end
    if what == "IMMUNE" then
        if bleed and bleed.enemy == current and now - bleed.t < soon() then immune(now) else shrug = { t = now, enemy = current } end
    elseif what == "WOUND" and current.unsure then
        sure(current, now)
    end
end

-- When the game may show what a cast did. A shot takes a while to get there.
function settled(key)
    if RG.class.settle then return model.t - (last.at[key] or -10) > RG.class.settle end
    return model.t - last.t > 0.4
end
-- A sting that never showed up on the enemy, twice in a row: this one is immune, or as good as.
function landedDot(up)
    local e = current
    if not e.tried or model.t - e.tried <= RG.class.settle then return end
    e.tried = nil
    for key in pairs(bleeds()) do
        if up[key] then e.failed = 0 count(e, "bled")
        else
            e.failed = (e.failed or 0) + 1
            Tracker.misses = (Tracker.misses or 0) + 1
            if e.failed >= 2 and (e.immune or 0) < model.t then e.immune = math.huge count(e, "immune") end
        end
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
    if p.builder and p.before < 5 and not missed and not bleeds()[p.key] and p.enemy.unsure then sure(p.enemy, now) end
    -- In case the game never says "immune": bleeds in a row that did nothing. Two are enough when nothing was said about a dodge.
    if bleeds()[p.key] then
        local avoided = bleed and bleed.enemy == p.enemy and bleed.avoided
        if not missed then
            local e = p.enemy
            e.failed = 0
            -- Taken for immune, but this one did its work and the game said nothing: it isn't.
            if (e.immune or 0) >= now and (e.said or -100) < p.t - 0.3 then
                e.immune, e.unsure, e.counted = nil, nil, nil
                if e.id then memo()[e.id] = nil end
            end
            if (e.immune or 0) < now then count(e, "bled") end
        elseif not avoided and not p.enemy.bled then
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

---------------------------------------------------------------------------------- around you
local looked, tracked, trackAt = -1, nil, -10
local ATTACK = 6603
local function readPlace(now)
    local class = RG.class
    -- Asked of an ability with that reach. Not hidden, not even in dungeons.
    local touch = model.spell[class.touch[1]] or model.spell[class.touch[2]]
    model.near = touch and Ask("C_Spell.IsSpellInRange", touch, "target") == true or false
    if class.assumeNear and not touch then
        -- Without a strike of your own, plain Attack has the same reach. If it doesn't tell either: in a fight, those who swing a weapon are close.
        local yes = Ask("C_Spell.IsSpellInRange", ATTACK, "target")
        note("reach of Attack", yes ~= nil)
        if yes == nil then model.near = model.combat and (class.brawler or model.style == "melee") else touch, model.near = ATTACK, yes end
    end
    model.pet = Ask("UnitExists", "pet") and not Ask("UnitIsDeadOrGhost", "pet") or false
    for key, id in pairs(model.spell) do
        local spell = class.spells[key]
        if spell.proc then model.usable[key] = Ask("C_Spell.IsSpellUsable", id) or nil end
        if spell.nextSwing then model.queued[key] = Ask("C_Spell.IsCurrentSpell", id) or nil end
    end
    if model.casting and now > model.casting.ends + 0.5 then model.casting = nil end
    if now - looked < 0.3 then return end
    looked = now
    -- Enemies in the fight, by their nameplates: in reach of a shot, and close to you.
    local all, close, reach = 0, 0, nil
    for _, key in ipairs(class.reach) do reach = reach or model.spell[key] end
    if RG.db.count then
        for i = 1, 40 do
            local unit = "nameplate" .. i
            if Ask("UnitExists", unit) and Ask("UnitCanAttack", "player", unit) and Ask("UnitAffectingCombat", unit) and not Ask("UnitIsDeadOrGhost", unit) then
                local touching = touch and Ask("C_Spell.IsSpellInRange", touch, unit) == true
                if touching then close = close + 1 end
                if touching or reach and Ask("C_Spell.IsSpellInRange", reach, unit) then all = all + 1 end
            end
        end
    end
    model.enemies, model.nearby = math.max(1, all), math.max(1, close)
    -- Improved Tracking: more damage to the kind of creature you track.
    if now - trackAt < 1 or not class.tracks then return end
    trackAt, tracked = now, nil
    local any = false
    for i = 1, Ask("C_Minimap.GetNumTrackingTypes") or 0 do
        local info = Ask("C_Minimap.GetTrackingInfo", i)
        if type(info) == "table" and Plain(info.active) and Plain(info.spellID) then any, tracked = true, byID[info.spellID] or tracked end
    end
    -- Something is tracked for sure: then that is it, or nothing we know. Otherwise your last cast stands.
    if any then model.tracked = tracked end
end

function Tracker.Read()
    local class, now = RG.class, GetTime()
    model.combat = Ask("UnitAffectingCombat", "player") or false
    if model.combat then fought = fought or now else fought = nil end
    model.fought = fought
    model.stealth = Ask("IsStealthed") or false
    pickTarget(now)
    model.wantTrack = class.tracks and current and class.tracks[current.type or 0] or nil
    if class.touch then readPlace(now) end
    readPower(now)
    checkMiss(now)
    if now - (Tracker.priced or 0) >= 0.2 then Tracker.priced = now readCosts() end
    readCooldowns(now)
    readBuffs()
    readDebuffs()
    readSignals()
    watchFight(now)
    settle(now)
    local want = RG.db.cooldowns
    model.boss = isBoss()
    model.big = want == "always" or want == "boss" and model.boss
    model.maybeBoss = want == "boss" and likelyBoss()
    -- Several enemies: from the moment enough are close until the fight is over, however few are left. Never in a boss fight.
    if class.crowd then
        if not model.combat or not RG.db.count or model.boss or fightingBoss() then model.pack = false
        elseif model.nearby >= class.crowd then model.pack = true end
        local health, whole = Ask("UnitHealth", "target"), Ask("UnitHealthMax", "target")
        if model.pack then note("enemy health", health ~= nil and whole ~= nil) end
        model.low = health and whole and whole > 0 and health / whole < class.dyingAt or false
    end
    model.noBleed = noBleed(now)
    model.bleedDoubt = not model.noBleed and doubtful()
    model.no = class.schools and noSchool(now) or nil
    model.openStealth = RG.db.stealth
    model.group = Ask("IsInGroup") or false
    local kind = Ask("UnitClassification", "target")
    model.elite = kind == "elite" or kind == "rareelite" or kind == "worldboss"
    -- Vanish takes a Flash Powder.
    model.useVanish = RG.db.vanish and Ask("C_Item.GetItemCount", 5140) ~= 0 and (Ask("IsInGroup") or false)
    class.Prepare(model, class.choice and RG.db[class.choice])
    for key, enemy in pairs(memory) do if now - (enemy.seen or now) > 60 then memory[key] = nil end end
    return model
end

---------------------------------------------------------------------------------- your own casts
local started                                       -- the cast you began last
local function onCast(id)
    local key = Plain(id) and byID[id]
    note("your casts", RG.Readable(id))
    if not key then return end
    local class, now = RG.class, GetTime()
    local spell = class.spells[key]
    -- With a cast time it was noted when the cast began.
    if RG.Report and started ~= key then RG.Report.Cast(key) end
    started, model.casting = nil, nil
    if Tracker.changed then pickTarget(now) end
    if now > model.t then Engine.Pass(model, now - model.t) model.t = now end
    model.cp = owner == current and points or 0
    if current then model.debuff = current.debuff end
    if current and (spell.cost or spell.shot or spell.melee) then doubt() end
    pending = class.points and current and spell.cost and { key = key, t = now, enemy = current, before = model.cp, finisher = spell.finisher, builder = spell.points and not spell.finisher and key ~= "shank",
        debuff = {}, slice = model.buff.sliceAndDice, ghostly = model.buff.ghostly } or nil
    if pending then for k, v in pairs(current.debuff) do pending.debuff[k] = v end end
    if spell.cost then last.paid = now end
    last.t, last.energy, last.points, last.at[key] = now, Tracker.energyRead, Tracker.pointsRead, now
    -- What it leaves on the enemy, for effects with a number of their own.
    if class.marks and class.marks[key] then last.at[class.marks[key]] = now end
    if class.schools and spell.shot and spell.school and current then sent = { t = now, enemy = current, school = spell.school } end
    Engine.Cast(class, model, key, true)
    points, owner = model.cp, current
    if bleeds()[key] and current then onBleed(now) current.tried = now end
    -- Relentless Strikes is certain at five points with all its ranks.
    if spell.finisher and pending and pending.before >= 5 and (model.talent.relentlessStrikes or 0) >= 5 then model.energy = math.min(model.maxEnergy, model.energy + 25) end
end

-- Your cast bar, for classes with cast times.
local function onStart(cast, id)
    local key = Plain(id) and byID[id]
    if not key or not RG.class.spells[key].cast then return end
    if RG.Report then RG.Report.Cast(key) end
    started = key
    local now = GetTime()
    model.casting = { key = key, ends = now + Engine.CastTime(RG.class, model, key), id = Plain(cast) }
    model.gcd = now + (RG.class.spells[key].gcd or RG.class.gcd or 1)
end
local function onStop(cast)
    if model.casting and (Plain(cast) == nil or model.casting.id == nil or model.casting.id == cast) then model.casting = nil end
end

local events = CreateFrame("Frame")
Tracker.events = events
events:SetScript("OnEvent", function(_, event, unit, what, spell, _, school)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        onCast(spell)
        if RG.Update then RG.Update(true) end
    elseif event == "UNIT_SPELLCAST_START" then
        onStart(what, spell)
        if RG.Update then RG.Update(true) end
    elseif event == "UNIT_SPELLCAST_STOP" or event == "UNIT_SPELLCAST_INTERRUPTED" then onStop(what)
    elseif event == "CURRENT_SPELL_CAST_CHANGED" then if RG.Update then RG.Update(true) end
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" then model.gcd = math.min(model.gcd, GetTime())
    elseif event == "UNIT_COMBAT" then
        if RG.Readable(what) then onHit(what, RG.Plain(school)) end
    elseif event == "PLAYER_SWING" then
        -- How long until the next one, and which hand: 0 is the main hand.
        local length, hand = RG.Plain(unit), RG.Plain(what)
        note("your swings", length ~= nil and hand ~= nil)
        if length and hand == 0 then
            local now = GetTime()
            if now > model.t then Engine.Pass(model, now - model.t) model.t = now end
            model.swingSeen, model.swingGuess, model.swing, model.swingTime = true, nil, now + length, length
            if current then model.debuff = current.debuff end
            RG.class.Swung(model)
        end
    elseif event == "SPELL_ACTIVATION_OVERLAY_SHOW" then
        if RG.Plain(unit) then glowing[unit] = true end
    elseif event == "SPELL_ACTIVATION_OVERLAY_HIDE" then
        if RG.Plain(unit) then glowing[unit] = nil else glowing = {} end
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
    if RG.class.casts then
        for _, event in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_CHANNEL_STOP" }) do pcall(events.RegisterUnitEvent, events, event, "player") end
        pcall(events.RegisterEvent, events, "CURRENT_SPELL_CAST_CHANGED") -- an ability waiting for your next swing
    end
    pcall(events.RegisterUnitEvent, events, "UNIT_COMBAT", "target")
    if RG.class.Swung then pcall(events.RegisterEvent, events, "PLAYER_SWING") end
    if RG.class.Signals then
        for _, event in ipairs({ "SPELL_ACTIVATION_OVERLAY_SHOW", "SPELL_ACTIVATION_OVERLAY_HIDE" }) do pcall(events.RegisterEvent, events, event) end
    end
    Tracker.changed = true
    Tracker.Learn()
end)
