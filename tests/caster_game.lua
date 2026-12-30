-- The client for a mage or shaman in the stand-in game: mana, cast times, shared cooldowns, schools, stacking effects, totems, hidden values.
-- What the abilities do is in mage_game.lua and shaman_game.lua, written from the simulator's spell table, apart from the addon's own data.
Game.mana, Game.maxMana, Game.manaRegen, Game.distance, Game.adds, Game.level = 6000, 6000, 20, 25, 0, 60
Game.gear, Game.stacks, Game.totems, Game.immuneTo, Game.lit = { [16] = 60, [18] = 61 }, {}, {}, {}, {}
Game.log = {}
Spells, KEYS, byID = {}, {}, {}
local seed = 7
function Chance(p) seed = (seed * 1103515245 + 12345) % 2147483648 return seed / 2147483648 < p end
local function top(s) for i = #s.ids, 1, -1 do if Game.known[s.ids[i]] then return s.ids[i], i end end end
function Rank(name) return select(2, top(Spells[name])) or 0 end
function Points(id) return Game.talents[id] or 0 end
-- Everything a trainer teaches by that level.
function Level(n)
    Game.level, Game.known = n, { [6603] = "Attack" }
    for name, s in pairs(Spells) do for i, at in ipairs(s.levels or {}) do if n >= at then Game.known[s.ids[i]] = name end end end
end
-- The talents as the simulator writes them.
function Build(text)
    Game.talents = {} local tree = 0
    for part in (text .. "-"):gmatch("(%d*)%-") do
        tree = tree + 1
        for i = 1, #part do
            local id, rank = Game.trees[tree][i], tonumber(part:sub(i, i))
            if rank > 0 then
                Game.talents[id] = rank
                if byID[id] then local s = Spells[byID[id]] for r, one in ipairs(s.ids) do if not s.ranks or Game.level >= s.ranks[r] then Game.known[one] = byID[id] end end end
            end
        end
    end
end
function Up(id) return (Game.buffs[id] or 0) > Sim.now end
function Stacks(id) return Up(id) and (Game.stacks[id] or 1) or 0 end
function Gain(id, seconds, most, keep) Game.stacks[id] = math.min(most or 1, Stacks(id) + 1) if not (keep and Up(id)) or not Game.buffs[id] then Game.buffs[id] = Sim.now + seconds end end
function Lose(id) Game.buffs[id], Game.stacks[id] = nil, nil end
function Price(s) local id, r = top(s) local c = type(s.cost) == "table" and (s.cost[r] or s.cost[#s.cost]) or s.cost or 0 return math.floor(s.price and s.price(c) or c) end
function Takes(s) local _, r = top(s) local c = type(s.cast) == "table" and (s.cast[r] or s.cast[#s.cast]) or s.cast or 0 return math.max(0, (s.time and s.time(c) or c) * (Game.haste or 1)) end
local function cool(s) return type(s.cd) == "function" and s.cd() or s.cd end

local function fight(k) return Game.hide[k] and (Game.combat or Game.dungeon and k == "guid") end
local function hide(v, yes) if yes then return Hidden(v) end return v end
UnitPowerMax = function() return Game.maxMana end
UnitPower = function() return hide(math.floor(Game.mana), fight("power")) end
GetComboPoints = nil
GetManaRegen = function() return hide(Game.manaRegen, fight("power")), hide(Game.manaRegen, fight("power")) end
UnitLevel = function(u) return u == "target" and Game.target and Game.target.level or Game.level end
UnitExists = function(u) if u == "pet" then return false end local n = u:match("^nameplate(%d+)") if n then return Game.target ~= nil and tonumber(n) <= 1 + Game.adds end return u == "target" and Game.target ~= nil end
UnitClassification = function() local k = Game.target and Game.target.kind or "normal" return k == "boss" and "elite" or k end
C_Item.GetItemInfoInstant = function(id) return id, "", "", "", 1, (id == 60 or id == 61) and 2 or 0, id == 61 and 19 or id == 60 and 7 or 0 end
C_Item.GetItemCooldown = function(id) local e = Game.cd["item"] if e and e[1] + e[2] > Sim.now then return e[1], e[2], true end return 0, 0, true end
C_Item.GetWeaponEnchantInfo = function(slot) local left = Game.imbue and Game.imbue[slot] return hide({ { hasEnchant = left ~= nil, timeLeft = left and left * 1000 or 0 } }, false) end
C_Spell.GetSpellName = function(id) return byID[id] or tostring(id) end
C_Spell.GetSpellPowerCost = function(id) local s = Spells[byID[id]] return s and s.cost and { { type = 0, cost = Price(s) } } or nil end
C_Spell.GetSpellInfo = function(id) local s = Spells[byID[id]] return s and { castTime = Takes(s) * 1000, minRange = 0, maxRange = 35 } end
C_Spell.IsCurrentSpell = function() return false end
C_Spell.IsSpellUsable = function(id) local s = Spells[byID[id]] if not s then return false, false end return Game.mana >= Price(s), Game.mana < Price(s) end
C_Spell.IsSpellInRange = function(id, u)
    if id == 6603 then if Game.noAttack then return nil end return (u == "target" and Game.distance or Game.distance) <= 5 end
    local s = Spells[byID[id]] or {}
    if s.melee then return Game.distance <= 5 elseif s.shot then return Game.distance <= (s.range or 30) end
end
C_Spell.GetSpellCooldown = function(id)
    local s = Spells[byID[id]] or {} local e = s.cat and Game.cd[s.cat]
    local on, gcd = e and e[1] + e[2] > Sim.now, Game.gcd > Sim.now and not s.free
    local waiting = s.held and Up(s.held)
    return { startTime = hide(on and e[1] or gcd and Game.gcd - 1.5 or 0, fight("cooldowns")), duration = hide(on and e[2] or gcd and 1.5 or 0, fight("cooldowns")), isActive = not waiting and (on or gcd) or false, isEnabled = not waiting }
end
C_UnitAuras.GetPlayerAuraBySpellID = function(id) if fight("auras") then return end if Up(id) then return { spellId = id, expirationTime = Game.buffs[id], applications = Game.stacks[id] or 0 } end end
C_UnitAuras.GetAuraDataByIndex = function(_, i, filter)
    assert(not fight("auras")) local n = 0
    for id, e in pairs(Game.target and Game.target.auras or {}) do if e > Sim.now then n = n + 1 if n == i then return { spellId = id, expirationTime = e, applications = Game.target.stacks[id] or 0 } end end end
end
C_SpellActivationOverlay = { IsSpellOverlayed = function(id) return Game.glow and Game.lit[byID[id]] and Game.lit[byID[id]]() or false end }
GetTotemInfo = function(slot) local t = Game.totems[slot] if fight("totems") then return Hidden(true), Hidden(""), Hidden(1), Hidden(1) end if t and t[1] + t[2] > Sim.now then return true, t[3], t[1], t[2] end return false, "", 0, 0 end
local n = 0
function Enemy(kind) n = n + 1 return { guid = "Creature-0-1-2-3-" .. 900 + n .. "-0A", kind = kind or "normal", auras = {}, stacks = {}, plate = {} } end
function Target(e) Game.target = e Sim.Fire("PLAYER_TARGET_CHANGED") end
function Mark(id, seconds, most) local e = Game.target e.stacks[id] = math.min(most or 1, ((e.auras[id] or 0) > Sim.now and e.stacks[id] or 0) + 1) e.auras[id] = Sim.now + seconds end

local flying = {}
local function fire(e, ...) Sim.Fire(e, "player", ...) end
local wait = Sim.Wait
function Sim.Wait(seconds)
    local stop = Sim.now + seconds
    while Sim.now < stop - 0.0001 do
        Game.mana = math.min(Game.maxMana, Game.mana + Game.manaRegen * 0.05)
        if Game.Beat then Game.Beat() end
        wait(0.05)
        for i = #flying, 1, -1 do local f = flying[i] if f.at <= Sim.now then table.remove(flying, i) f.run() end end
    end
end
-- The moment an ability goes off.
function Land(name)
    local s = Spells[name] local id = top(s) or s.ids[1] local e = Game.target
    Game.log[#Game.log + 1] = { name, Sim.now, Price(s), Stacks(400573), Stacks(400625), Stacks(400669), Stacks(408505) }
    Game.mana = Game.mana - Price(s)
    if s.cd then Game.cd[s.cat] = { Sim.now, cool(s) } end
    if s.shot or s.melee then Game.combat = true end
    if s.buff then Gain(id, s.buff) end
    if s.go then s.go(id) end
    if s.shot then
        flying[#flying + 1] = { at = Sim.now + Game.distance / 40, run = function()
            if Game.target ~= e then return end
            if Game.immuneTo[s.school] then Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, s.school) return end
            Sim.Fire("UNIT_COMBAT", "target", "WOUND", "", 100, s.school)
            if s.hit then s.hit(id) end
        end }
    end
    fire("UNIT_SPELLCAST_SUCCEEDED", "cast" .. name, id)
end
-- Press an ability. Fails the test when the game would refuse it.
function Press(name, stop)
    local s = Spells[name] local id = top(s)
    if s.item then id = s.ids[1] assert((Game.items[s.item] or 0) > 0, "no " .. name) Game.items[s.item] = Game.items[s.item] - 1 end
    assert(id, "don't know " .. name)
    local e = s.cat and Game.cd[s.cat]
    assert(not (e and e[1] + e[2] > Sim.now + 0.001), name .. " is on cooldown")
    assert(s.free or Game.gcd <= Sim.now + 0.001, name .. " during the global cooldown")
    assert(Game.mana + 0.001 >= Price(s), name .. " without mana")
    assert(not s.need or s.need(), name .. " not allowed now")
    assert(not s.melee or Game.distance <= 5, name .. " from too far")
    assert(not s.held or not Up(s.held), name .. " is already waiting to be used")
    if not s.free then Game.gcd = Sim.now + (s.gcd or 1.5) end
    local takes = Takes(s)
    if takes > 0 then
        fire("UNIT_SPELLCAST_START", "cast" .. name, id)
        Sim.Wait(stop or takes)
        if stop then fire("UNIT_SPELLCAST_INTERRUPTED", "cast" .. name, id) fire("UNIT_SPELLCAST_STOP", "cast" .. name, id) return end
        Land(name) fire("UNIT_SPELLCAST_STOP", "cast" .. name, id)
        return
    end
    local lasts = s.channel and s.channel()
    Land(name)
    if lasts then Game.gcd = Sim.now + lasts Sim.Wait(lasts) if s.after then s.after() end fire("UNIT_SPELLCAST_CHANNEL_STOP", "cast" .. name, id) end
end
function Shown() local t = {} for i, step in ipairs(RG.plan or {}) do t[i] = KEYS[step.key] or step.key end return table.concat(t, " ") end
-- Someone who always presses the big icon, and walks when it's out of reach.
function Follow(seconds, walks)
    local stop, log = Sim.now + seconds, {}
    while Sim.now < stop do
        Sim.Wait(0.1)
        local first = RG.plan and RG.plan[1]
        local name = first and KEYS[first.key]
        local s = name and Spells[name]
        if first and first.wait < 0.05 and not first.poor and (s.free or Game.gcd <= Sim.now) and Game.mana >= Price(s) then
            if (s.melee and Game.distance > 5) or (s.shot and Game.distance > (s.range or 30)) then if walks ~= false then Sim.Wait(1.2) Game.distance = s.melee and 4 or math.min(18, (s.range or 30) - 2) end
            else local t = Sim.now Press(name) log[#log + 1] = { name, t } end
        end
    end
    return log
end
function Learned() for name, s in pairs(Spells) do for _, id in ipairs(s.ids) do byID[id] = name end end end
