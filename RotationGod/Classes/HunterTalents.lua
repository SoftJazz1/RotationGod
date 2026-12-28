-- Hunter talents: the trees and the builds. Both follow WoWSims Forever (MIT, see LICENSE-WoWSims.txt), commit 98b4a38.
-- A talent: spell, row, most points, the talent it needs. A build: a digit for each talent, in this order.
local _, RG = ...
local class = RG.classes.HUNTER
class.talentTrees = {
    {
        { id = 19552, row = 0, max = 5 }, -- Deadly Aspects
        { id = 19583, row = 0, max = 5 }, -- Endurance Training
        { id = 1223755, row = 1, max = 2 }, -- Focused Fire
        { id = 19549, row = 1, max = 3 }, -- Improved Aspect of the Monkey
        { id = 24443, row = 1, max = 2 }, -- Improved Revive Pet
        { id = 19559, row = 2, max = 2 }, -- Pathfinding
        { id = 19596, row = 2, max = 1 }, -- Bestial Swiftness
        { id = 19616, row = 2, max = 5 }, -- Unleashed Fury
        { id = 19572, row = 3, max = 2 }, -- Improved Mend Pet
        { id = 19598, row = 3, max = 5 }, -- Ferocity
        { id = 1293241, row = 3, max = 1 }, -- Summon Hawk
        { id = 19578, row = 4, max = 2 }, -- Spirit Bond
        { id = 19577, row = 4, max = 1, needs = 19596 }, -- Intimidation
        { id = 19590, row = 4, max = 2 }, -- Bestial Discipline
        { id = 19621, row = 5, max = 5, needs = 19598 }, -- Frenzy
        { id = 19574, row = 6, max = 1, needs = 19577 }, -- Bestial Wrath
    },
    {
        { id = 19498, row = 0, max = 3 }, -- Hawk Eye
        { id = 19407, row = 0, max = 5 }, -- Improved Concussive Shot
        { id = 19426, row = 0, max = 5 }, -- Lethal Attacks
        { id = 1310661, row = 1, max = 3 }, -- Improved Stings
        { id = 19416, row = 1, max = 5 }, -- Efficiency
        { id = 1223984, row = 1, max = 5 }, -- Careful Aim
        { id = 415405, row = 2, max = 2 }, -- Rapid Killing
        { id = 19454, row = 2, max = 5 }, -- Improved Arcane Shot
        { id = 415370, row = 2, max = 1 }, -- Lone Wolf
        { id = 1299346, row = 3, max = 1 }, -- Trueshot Aura
        { id = 19485, row = 3, max = 5, needs = 1223984 }, -- Mortal Shots
        { id = 1223987, row = 4, max = 2, needs = 415405 }, -- Rapid Recuperation
        { id = 19461, row = 4, max = 3 }, -- Barrage
        { id = 19503, row = 4, max = 1 }, -- Scatter Shot
        { id = 19507, row = 5, max = 5 }, -- Ranged Weapon Specialization
        { id = 1310687, row = 6, max = 1, needs = 1299346 }, -- Sniper Shot
    },
    {
        { id = 24293, row = 0, max = 5 }, -- Improved Tracking
        { id = 19295, row = 0, max = 5 }, -- Deflection
        { id = 19184, row = 1, max = 5 }, -- Entrapment
        { id = 19159, row = 1, max = 2 }, -- Savage Strikes
        { id = 19255, row = 1, max = 5 }, -- Survivalist
        { id = 19228, row = 1, max = 3 }, -- Improved Wing Clip
        { id = 19239, row = 2, max = 2 }, -- Clever Traps
        { id = 19290, row = 2, max = 3 }, -- Surefooted
        { id = 19263, row = 2, max = 1 }, -- Deterrence
        { id = 19376, row = 3, max = 2 }, -- Survival Tactics
        { id = 1310627, row = 3, max = 5 }, -- Predator's Edge
        { id = 19306, row = 3, max = 1, needs = 19263 }, -- Counterattack
        { id = 440529, row = 4, max = 2 }, -- Resourcefulness
        { id = 1310532, row = 4, max = 2 }, -- Expose Prey
        { id = 1310496, row = 4, max = 2 }, -- Survivalist's Discipline
        { id = 1317257, row = 4, max = 1 }, -- Strider Kick
        { id = 19168, row = 5, max = 5 }, -- Lightning Reflexes
        { id = 1310533, row = 6, max = 1, needs = 1310532 }, -- Lacerating Strikes
    },
}
class.builds = {
    { id = "beasts", tree = 1, name = "Beasts and hawks", points = "5320001505101251-00530502014" },
    { id = "marks", tree = 2, name = "Sniper", points = "502-0053552501520051-5" },
    { id = "svranged", tree = 3, name = "Ranged", points = "3-00510503113-52225303000021004" },
    { id = "svweave", tree = 3, name = "Weave", points = "-00530501114-500230230050221051" },
    { id = "svmelee", tree = 3, name = "Melee", points = "53200005001-005005-5002302300500221" },
}
