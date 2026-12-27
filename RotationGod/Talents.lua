-- Compares your talents with a build and says where the next points go. It never spends or resets a point.
local _, RG = ...
local Ask = RG.Ask
local Talents = {}
RG.Talents = Talents
local PER_ROW = 5 -- points a tree needs for each row further down

---------------------------------------------------------------------------------- the build
local function ranksOf(build)
    if build.ranks then return build.ranks end
    local ranks, tree = {}, 0
    for part in (build.points .. "-"):gmatch("(%d*)%-") do
        tree = tree + 1
        for i = 1, #part do ranks[RG.class.talentTrees[tree][i].id] = tonumber(part:sub(i, i)) end
    end
    build.ranks = ranks
    return ranks
end
function Talents.Builds(tree)
    local list = {}
    for _, build in ipairs(RG.class and RG.class.builds or {}) do if build.tree == tree then list[#list + 1] = build end end
    return list
end
-- The build you picked. Without a pick, the one closest to the points you have, and nil without any points.
function Talents.Build(have)
    if not RG.class or not RG.class.builds then return end
    if RG.db.spec > 0 then
        local list = Talents.Builds(RG.db.spec)
        for _, build in ipairs(list) do if build.id == RG.db.build then return build, true end end
        return list[1], true
    end
    local best, most
    for _, build in ipairs(RG.class.builds) do
        local same = 0
        for id, rank in pairs(ranksOf(build)) do same = same + math.min(rank, have[id] or 0) end
        if same > (most or 0) then best, most = build, same end
    end
    return best, false
end

-- Where the next points go: the build's main tree first, as deep as it already reaches, so its key talents come early.
-- The builds only say how the points end up. The order is ours.
function Talents.Next(have, build, points)
    local want, ranks, add, first = ranksOf(build), {}, {}, nil
    for id, rank in pairs(have) do ranks[id] = rank end
    local order = { build.tree }
    for tree = 1, #RG.class.talentTrees do if tree ~= build.tree then order[#order + 1] = tree end end
    for _ = 1, points do
        local pick
        for _, tree in ipairs(order) do
            local list = RG.class.talentTrees[tree]
            for _, talent in ipairs(list) do
                if (ranks[talent.id] or 0) < (want[talent.id] or 0) then
                    local above, open = 0, true
                    for _, other in ipairs(list) do
                        if other.row < talent.row then above = above + (ranks[other.id] or 0) end
                        if other.id == talent.needs and (ranks[other.id] or 0) < other.max then open = false end
                    end
                    if open and above >= PER_ROW * talent.row and (not pick or talent.row > pick.row) then pick = talent end
                end
            end
            if pick then break end
        end
        if not pick then break end
        ranks[pick.id] = (ranks[pick.id] or 0) + 1
        add[pick.id] = (add[pick.id] or 0) + 1
        first = first or pick.id
    end
    return add, first
end

---------------------------------------------------------------------------------- reading
local spellOf = {} -- talent spell by node, which never changes
function Talents.ActiveConfig()
    return Ask("C_SpecializationInfo.GetCombatConfigIDForSpecGroup", Ask("C_SpecializationInfo.GetActiveSpecGroup") or 1) or Ask("C_ClassTalents.GetActiveConfigID")
end
-- Points by talent, the node of each talent, and the points left to spend. Points you placed but didn't apply count as spent.
function Talents.Read(config)
    config = config or Talents.ActiveConfig()
    if not config or not RG.class or not RG.class.talentTrees then return end
    local known = {}
    for _, tree in ipairs(RG.class.talentTrees) do for _, talent in ipairs(tree) do known[talent.id] = true end end
    local have, nodes, free, any = {}, {}, 0, false
    local info = Ask("C_Traits.GetConfigInfo", config)
    for _, tree in ipairs(info and info.treeIDs or {}) do
        for _, id in ipairs(Ask("C_Traits.GetTreeNodes", tree) or {}) do
            local node = Ask("C_Traits.GetNodeInfo", config, id)
            if node and not spellOf[id] then
                local entry = node.entryIDs and node.entryIDs[1] or node.activeEntry and node.activeEntry.entryID
                local about = entry and Ask("C_Traits.GetEntryInfo", config, entry)
                local what = about and about.definitionID and Ask("C_Traits.GetDefinitionInfo", about.definitionID)
                spellOf[id] = what and what.spellID
            end
            local spell = spellOf[id]
            if node and known[spell] then
                any = true
                have[spell], nodes[spell] = RG.Plain(node.ranksPurchased) or 0, id
            end
        end
        local left = Ask("C_Traits.GetTreeCurrencyInfo", config, tree, false)
        free = free + (left and left[1] and RG.Plain(left[1].quantity) or 0)
    end
    if any then return have, nodes, free end
end

-- Everything the settings and the talents page show. nil when the talents can't be read.
function Talents.Advice(config)
    local have, nodes, free = Talents.Read(config)
    if not have then return end
    local spent, wrong, over, missing = 0, 0, {}, 0
    for _, rank in pairs(have) do spent = spent + rank end
    local build, picked = Talents.Build(have)
    local a = { have = have, nodes = nodes, free = free, spent = spent, build = build, picked = picked, over = over, add = {} }
    if not build then return a end
    local want = ranksOf(build)
    for id, rank in pairs(have) do
        if rank > (want[id] or 0) then over[id] = rank - (want[id] or 0) wrong = wrong + over[id] end
    end
    for id, rank in pairs(want) do missing = missing + math.max(0, rank - (have[id] or 0)) end
    a.wrong, a.missing = wrong, missing
    a.add, a.first = Talents.Next(have, build, free)
    a.next = a.first or select(2, Talents.Next(have, build, 1))
    a.respec = picked and wrong > 0
    return a
end

local function count(n) return n == 1 and "1 point" or n .. " points" end
local function name(id) return id and Ask("C_Spell.GetSpellName", id) or nil end
-- One line, and what kind of news it is: "bad", "todo", "good" or "none".
function Talents.Say(a)
    if not a then return "Your talents can't be read right now.", "none" end
    if not a.build then return a.free > 0 and "Pick a spec to see where your points go." or "Pick a spec to get advice.", "none" end
    local spend = a.first and ("%s to spend, next: %s."):format(count(a.free), name(a.first) or "see the talents page") or nil
    if a.respec then
        return ("Respec suggested: %s outside this build."):format(count(a.wrong)) .. (spend and " " .. count(a.free) .. " to spend." or ""), "bad"
    end
    if spend then return spend, "todo" end
    if a.missing == 0 and a.wrong == 0 then return "Your talents match this build.", "good" end
    if a.wrong > 0 then return ("%s different from this build."):format(count(a.wrong)), "none" end
    local later = name(a.next)
    return later and ("On track. Next point: %s."):format(later) or "On track.", "good"
end
function Talents.Title(build) return RG.class.trees[build.tree] .. ", " .. build.name end
