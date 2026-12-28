-- Works out what to press next. Given a picture of the fight, it plays the class's priority list forward:
-- the first line whose conditions hold and that can be cast right now goes, as in the simulator the lists come from.
-- It reads nothing from the game itself, so it can be tested on its own.
local _, RG = ...
local Engine = {}
RG.Engine = Engine

local STEP = 0.1   -- energy arrives ten times a second
local AHEAD = 12   -- seconds looked ahead before giving up
local GCD = 1

local function copy(from)
    local to = {}
    for key, value in pairs(from) do to[key] = value end
    return to
end
function Engine.Copy(s)
    local new = copy(s)
    new.cd, new.buff, new.debuff = copy(s.cd), copy(s.buff), copy(s.debuff)
    return new
end

-- Seconds left, 0 when it isn't up or has run out.
function Engine.Buff(s, key) return math.max(0, (s.buff[key] or 0) - s.t) end
function Engine.Debuff(s, key) return math.max(0, (s.debuff[key] or 0) - s.t) end
function Engine.Wait(s, key) return math.max(0, (s.cd[key] or 0) - s.t) end
function Engine.Ready(s, key) return s.known[key] and Engine.Wait(s, key) <= 0.001 or false end

function Engine.Cost(class, s, key)
    local cost = s.cost[key] or class.spells[key].cost or 0
    return class.Discount and class.Discount(s, key, cost) or cost
end

function Engine.CanCast(class, s, key)
    local spell = class.spells[key]
    if not s.known[key] or Engine.Wait(s, key) > 0.001 or (s.gcd or 0) > s.t + 0.001 then return false end
    if spell.finisher and s.cp < 1 then return false end
    if spell.needs and not spell.needs(s) then return false end
    return s.energy + 0.001 >= Engine.Cost(class, s, key)
end

function Engine.Pass(s, seconds)
    s.t = s.t + seconds
    local rate = s.regen or 10
    if s.rush and (s.buff[s.rush] or 0) > s.t then rate = rate * 2 end
    s.energy = math.min(s.maxEnergy, s.energy + rate * seconds)
end

-- What a cast does to the fight.
function Engine.Cast(class, s, key)
    local spell = class.spells[key]
    s.energy = math.max(0, s.energy - Engine.Cost(class, s, key))
    local points = s.cp
    if spell.cooldown then s.cd[key] = s.t + (type(spell.cooldown) == "function" and spell.cooldown(s) or spell.cooldown) end
    if not spell.offGCD then s.gcd = s.t + GCD end
    if spell.finisher then s.cp = 0 end
    if spell.breaksStealth then s.stealth, s.combat = false, true end
    if class.AfterCast then class.AfterCast(s, spell) end
    if spell.effect then spell.effect(s, points) end
    s.cp = math.min(5, s.cp + (type(spell.points) == "function" and spell.points(s) or spell.points or 0))
    s.energy = math.min(s.maxEnergy, s.energy)
    s.fought = s.fought or (s.combat and s.t or nil)
end

-- The line of the list that goes right now, or nil. The second answer is true when the list says to hold everything back.
function Engine.Now(class, s)
    for _, line in ipairs(class.list) do
        if line.hold then
            if line.when(s) then return nil, true end
        elseif s.known[line[1]] and (not line.big or s.big or line.early and s.maybeBoss) and line.when(s) and Engine.CanCast(class, s, line[1]) then
            return line[1]
        end
    end
end

-- The next `count` abilities, each with the seconds until it goes.
function Engine.Plan(class, state, count)
    local s, plan, start = Engine.Copy(state), {}, state.t
    local guard = 0
    while #plan < count and s.t - start < AHEAD and guard < 400 do
        guard = guard + 1
        if (s.gcd or 0) > s.t then Engine.Pass(s, s.gcd - s.t) end
        local key = Engine.Now(class, s)
        if key then
            -- ready: how long its cooldown still runs from now, counting an earlier use in this plan.
            plan[#plan + 1] = { key = key, cost = Engine.Cost(class, s, key), wait = s.t - start, ready = math.max(0, (s.cd[key] or 0) - start) }
            Engine.Cast(class, s, key)
        else
            Engine.Pass(s, STEP)
        end
    end
    return plan
end
