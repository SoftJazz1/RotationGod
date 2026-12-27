-- Rogue talents: the trees and the builds. Both follow WoWSims Forever (MIT, see LICENSE-WoWSims.txt), commit 98b4a38.
-- A talent: spell, row, most points, the talent it needs. A build: a digit for each talent, in this order.
local _, RG = ...
local class = RG.classes.ROGUE
class.talentTrees = {
    {
        { id = 13741, row = 0, max = 3 }, -- Improved Gouge
        { id = 14144, row = 0, max = 2 }, -- Remorseless Attacks
        { id = 14138, row = 0, max = 5 }, -- Malice
        { id = 14156, row = 1, max = 3 }, -- Ruthlessness
        { id = 14168, row = 1, max = 2 }, -- Improved Expose Armor
        { id = 14165, row = 1, max = 3 }, -- Improved Slice and Dice
        { id = 14983, row = 2, max = 2 }, -- Vigor
        { id = 1329256, row = 2, max = 1 }, -- Blood Splatter
        { id = 14128, row = 2, max = 2, needs = 14138 }, -- Lethality
        { id = 16513, row = 3, max = 5 }, -- Vile Poisons
        { id = 14177, row = 3, max = 1 }, -- Cold Blood
        { id = 14113, row = 3, max = 5 }, -- Improved Poisons
        { id = 14179, row = 4, max = 5 }, -- Relentless Strikes
        { id = 1329328, row = 4, max = 1 }, -- Venom
        { id = 14174, row = 4, max = 2 }, -- Improved Kidney Shot
        { id = 14186, row = 5, max = 3 }, -- Seal Fate
        { id = 399956, row = 6, max = 1, needs = 1329328 }, -- Mutilate
    },
    {
        { id = 14162, row = 0, max = 3 }, -- Coup de Grace
        { id = 13732, row = 0, max = 2 }, -- Efficient Strikes
        { id = 13712, row = 0, max = 5 }, -- Lightning Reflexes
        { id = 1224716, row = 1, max = 3 }, -- Puncturing Wounds
        { id = 13713, row = 1, max = 3 }, -- Deflection
        { id = 13705, row = 1, max = 3 }, -- Precision
        { id = 13743, row = 1, max = 2 }, -- Improved Sprint
        { id = 13742, row = 2, max = 2 }, -- Endurance
        { id = 14251, row = 2, max = 1, needs = 13713 }, -- Riposte
        { id = 1329265, row = 2, max = 2 }, -- Composure
        { id = 13754, row = 3, max = 2 }, -- Improved Kick
        { id = 1310711, row = 3, max = 1 }, -- Flawless Execution
        { id = 30919, row = 3, max = 2, needs = 13705 }, -- Weapon Expertise
        { id = 18427, row = 3, max = 3 }, -- Aggression
        { id = 13715, row = 4, max = 2 }, -- Dual Wield Specialization
        { id = 13877, row = 4, max = 1 }, -- Blade Flurry
        { id = 13960, row = 4, max = 5 }, -- Hack and Slash
        { id = 1329284, row = 5, max = 5 }, -- Flash of Steel
        { id = 13750, row = 6, max = 1, needs = 13877 }, -- Adrenaline Rush
    },
    {
        { id = 13983, row = 0, max = 3 }, -- Setup
        { id = 13958, row = 0, max = 3 }, -- Master of Deception
        { id = 14057, row = 0, max = 5 }, -- Opportunity
        { id = 14082, row = 1, max = 2 }, -- Dirty Deeds
        { id = 13975, row = 1, max = 3 }, -- Camouflage
        { id = 14079, row = 1, max = 3 }, -- Improved Ambush
        { id = 1224782, row = 1, max = 2 }, -- Dirty Tricks
        { id = 13976, row = 2, max = 3 }, -- Initiative
        { id = 14183, row = 2, max = 1 }, -- Premeditation
        { id = 14171, row = 2, max = 3 }, -- Serrated Blades
        { id = 13981, row = 3, max = 2 }, -- Elusiveness
        { id = 14278, row = 3, max = 1 }, -- Ghostly Strike
        { id = 1310728, row = 3, max = 2, needs = 1224782 }, -- Quick Getaway
        { id = 30894, row = 4, max = 2 }, -- Heightened Senses
        { id = 14185, row = 4, max = 1 }, -- Preparation
        { id = 16511, row = 4, max = 1, needs = 14171 }, -- Hemorrhage
        { id = 1329286, row = 5, max = 5 }, -- Boot Knife
        { id = 1316709, row = 6, max = 1, needs = 14185 }, -- Death Mark
    },
}
class.builds = {
    { id = "mutilate", tree = 1, name = "Mutilate", points = "00530311231251031-32030302020103-001" },
    { id = "hemosealfate", tree = 1, name = "Hemorrhage", points = "0053031121135102-02-0052030313210001" },
    { id = "sinister", tree = 2, name = "Sinister Strike", points = "00530320201-3200132202012321551" },
    { id = "backstab", tree = 2, name = "Backstab", points = "005303002-3203030202012321351-005" },
    { id = "venom", tree = 2, name = "Venom", points = "00530320241001-320013220201232115" },
    { id = "deathmark", tree = 3, name = "Death Mark", points = "005320012-320002-025210231321101151" },
    { id = "deathmarkslice", tree = 3, name = "Slice and Dice", points = "005303012-320001-025210231321101151" },
}
