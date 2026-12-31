-- A short report to copy: what this client lets addons read, and how the suggestions compared with what was cast.
-- No names, no realm.
local _, RG = ...
local Report = { casts = {}, hits = 0, total = 0 }
RG.Report = Report

function Report.Cast(key)
    local plan = RG.plan
    local first = plan and plan[1]
    if not first or not RG.Tracker.model.combat then return end
    Report.total = Report.total + 1
    if first.key == key then Report.hits = Report.hits + 1 end
    local m = RG.Tracker.model
    local blizzard = RG.Ask("C_AssistedCombat.GetNextCastSpell", false)
    table.insert(Report.casts, ("%s cast %s, suggested %s (%s%s)%s"):format(date and date("%H:%M:%S") or "", key, first.key,
        RG.class.points and ("%de %dcp%s"):format(m.energy, m.cp, m.pack and (", %d near, pull of several"):format(m.nearby) or "") or ("%d mana, %s, %d near of %d"):format(m.energy, m.near and "close" or "at range", m.nearby, m.enemies),
        first.wait > 0.05 and (", in %.1fs"):format(first.wait) or "", blizzard and (", game's own help: %s"):format(tostring(RG.Ask("C_Spell.GetSpellName", blizzard) or blizzard)) or ""))
    if #Report.casts > 60 then table.remove(Report.casts, 1) end
end

local LEVELS = { [0] = "never hidden", [1] = "always hidden", [2] = "hidden at times" }
function Report.Text()
    local T, out = RG.Tracker, {}
    local function add(...) out[#out + 1] = string.format(...) end
    local version, build = GetBuildInfo()
    add("RotationGod %s, game %s (%s)", RG.VERSION, version, build)
    if not RG.class then add("No rotation for %s yet.", tostring(RG.className)) return table.concat(out, "\n") end
    local spec, points = T.Spec()
    add("%s, level %d, %s %s%s", RG.class.name, UnitLevel("player"), spec or "no spec", points, T.talentsRead and "" or " (talent list not readable)")
    if RG.class.points then add("Settings: cooldowns %s, stealth %s, vanish %s, backstab %s, several enemies %s, icon for the dying %s", RG.db.cooldowns, tostring(RG.db.stealth), tostring(RG.db.vanish), RG.db.backstab, tostring(RG.db.count), T.drawsDying == nil and "not needed yet" or T.drawsDying and "drawn" or "refused")
    elseif RG.className ~= "HUNTER" then
        add("Settings: cooldowns %s, plays %s (now %s), count enemies %s, totems %s, step in %s, items %s", RG.db.cooldowns, tostring(RG.db[RG.class.choice]), tostring(T.model.style), tostring(RG.db.count), tostring(RG.db.totems), tostring(RG.db.cone), tostring(RG.db.items))
    else add("Settings: cooldowns %s, fight %s (now %s), mark %s, count enemies %s. Pet %s, tracking %s", RG.db.cooldowns, RG.db.style, tostring(T.model.style), tostring(RG.db.mark), tostring(RG.db.count), T.model.pet and "out" or "none", tostring(T.model.tracked or "unknown")) end
    add("")
    add("Known:")
    local keys = {}
    for key in pairs(RG.class.spells) do keys[#keys + 1] = key end
    table.sort(keys)
    for _, key in ipairs(keys) do
        local id = T.model.spell[key]
        if id then
            local cd, aura = RG.Ask("C_Secrets.GetSpellCooldownSecrecy", id), RG.Ask("C_Secrets.GetSpellAuraSecrecy", id)
            add("  %s %d, cost %s, cooldown %s, effect %s", key, id, tostring(T.model.cost[key] or "-"), LEVELS[cd] or tostring(cd), LEVELS[aura] or tostring(aura))
        end
    end
    if RG.class.points then add("Energy %s, combo points %s", tostring(LEVELS[RG.Ask("C_Secrets.GetPowerTypeSecrecy", 3)]), tostring(LEVELS[RG.Ask("C_Secrets.GetPowerTypeSecrecy", 4)]))
    else add("Mana %s", tostring(LEVELS[RG.Ask("C_Secrets.GetPowerTypeSecrecy", RG.class.energy)])) end
    add("")
    add("In fights, readable / hidden:")
    local rows = {}
    for what, n in pairs(T.seen) do rows[#rows + 1] = ("  %s: %d / %d"):format(what, n[1], n[2]) end
    table.sort(rows)
    for _, row in ipairs(rows) do add("%s", row) end
    if #rows == 0 then add("  no fight yet") end
    local bosses = {}
    for by, n in pairs(T.bosses) do bosses[#bosses + 1] = by .. " " .. n end
    table.sort(bosses)
    local immune = 0
    for _ in pairs(RG.db[RG.class.immuneKey]) do immune = immune + 1 end
    add((RG.class.points and "Immune to bleeds" or RG.class.schools and "Immune to a school" or "Immune to Serpent Sting") .. ": noticed %d times, %d creatures remembered", T.immunes or 0, immune)
    local sorts = RG.class.sortsKey and RG.db[RG.class.sortsKey]
    for sort, levels in pairs(sorts and sorts.seen or {}) do
        for level, s in pairs(levels) do add("  sort %s level %s: immune %d, bled %d, last %s", sort, tostring(level), s.immune, s.bled, tostring(s.last)) end
    end
    for _, row in ipairs(T.words) do add((RG.class.points and "  bleed" or "  sting") .. " on %s creature: %s", row.id and "a known" or "a hidden", #row > 0 and table.concat(row, ", ") or "nothing said") end
    for key, seconds in pairs(T.longer or {}) do add("Cooldown longer than expected: %s, still running %.1fs after its cast", key, seconds) end
    add("Bosses noticed, and by what: %s", #bosses > 0 and table.concat(bosses, ", ") or "none")
    add("Boss fights the game announced: %d, still announced long after: %d", T.fights, T.stuck)
    for _, row in ipairs(T.elites) do add("  %s", row) end
    for where, yes in pairs(RG.db.bosses) do add(yes and "  boss remembered: %s" or "  looked like a boss, was not: %s", where) end
    add("")
    add("Casts that matched the big icon: %d of %d. Misses noticed: %d", Report.hits, Report.total, T.misses or 0)
    for _, row in ipairs(Report.casts) do add("  %s", row) end
    return table.concat(out, "\n")
end
