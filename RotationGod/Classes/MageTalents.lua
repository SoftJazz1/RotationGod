-- Mage talents: the trees and the builds. Both follow WoWSims Forever (MIT, see LICENSE-WoWSims.txt), commit 98b4a38.
-- A talent: spell, row, most points, the talent it needs. A build: a digit for each talent, in this order.
local _, RG = ...
local class = RG.classes.MAGE
class.talentTrees = {
    {
        { id = 6057, row = 0, max = 2 }, -- Wand Specialization
        { id = 11237, row = 0, max = 5 }, -- Improved Channeling
        { id = 28574, row = 0, max = 3 }, -- Arcane Resilience
        { id = 11210, row = 1, max = 2 }, -- Arcane Subtlety
        { id = 29441, row = 1, max = 2 }, -- Magic Absorption
        { id = 11213, row = 1, max = 5 }, -- Arcane Concentration
        { id = 400588, row = 1, max = 2 }, -- Missile Barrage
        { id = 11247, row = 2, max = 2 }, -- Arcane Geometry
        { id = 11242, row = 2, max = 3 }, -- Arcane Impact
        { id = 400574, row = 2, max = 1 }, -- Arcane Blast
        { id = 11252, row = 3, max = 2 }, -- Arcane Shielding
        { id = 11255, row = 3, max = 2 }, -- Improved Counterspell
        { id = 18462, row = 3, max = 3, needs = 11213 }, -- Arcane Meditation
        { id = 1326079, row = 3, max = 1, needs = 400574 }, -- Arcane Wrath
        { id = 12043, row = 4, max = 1 }, -- Presence of Mind
        { id = 11232, row = 4, max = 5 }, -- Arcane Mind
        { id = 15058, row = 5, max = 3 }, -- Arcane Instability
        { id = 12042, row = 6, max = 1, needs = 12043 }, -- Arcane Power
    },
    {
        { id = 18459, row = 0, max = 5 }, -- Incineration
        { id = 11069, row = 0, max = 5 }, -- Accelerant
        { id = 11119, row = 1, max = 5 }, -- Ignite
        { id = 11100, row = 1, max = 2 }, -- Flame Throwing
        { id = 11103, row = 1, max = 3 }, -- Impact
        { id = 11083, row = 2, max = 3 }, -- Burning Soul
        { id = 11108, row = 2, max = 3 }, -- Improved Flamestrike
        { id = 11366, row = 2, max = 1 }, -- Pyroblast
        { id = 11078, row = 2, max = 2 }, -- Improved Fire Blast
        { id = 11095, row = 3, max = 3 }, -- Improved Scorch
        { id = 11094, row = 3, max = 2 }, -- Improved Fire Ward
        { id = 400624, row = 3, max = 1, needs = 11366 }, -- Heating Up
        { id = 29074, row = 3, max = 3 }, -- Master of Elements
        { id = 11115, row = 4, max = 3 }, -- Critical Mass
        { id = 11113, row = 4, max = 1 }, -- Blast Wave
        { id = 11124, row = 5, max = 3 }, -- Fire Power
        { id = 11129, row = 6, max = 1, needs = 11115 }, -- Combustion
    },
    {
        { id = 11189, row = 0, max = 2 }, -- Frost Warding
        { id = 11070, row = 0, max = 5 }, -- Improved Frostbolt
        { id = 29438, row = 0, max = 3 }, -- Precision
        { id = 11207, row = 1, max = 5 }, -- Ice Shards
        { id = 11071, row = 1, max = 3 }, -- Frostbite
        { id = 11165, row = 1, max = 2 }, -- Improved Frost Nova
        { id = 11175, row = 1, max = 3 }, -- Permafrost
        { id = 11160, row = 2, max = 3 }, -- Frost Channeling
        { id = 11185, row = 2, max = 3 }, -- Improved Blizzard
        { id = 1312002, row = 2, max = 1 }, -- Ice Lance
        { id = 16757, row = 3, max = 2 }, -- Arctic Reach
        { id = 11958, row = 3, max = 1 }, -- Ice Block
        { id = 11170, row = 3, max = 3 }, -- Shatter
        { id = 11190, row = 4, max = 3 }, -- Improved Cone of Cold
        { id = 12472, row = 4, max = 1 }, -- Cold Snap
        { id = 400647, row = 4, max = 2, needs = 1312002 }, -- Fingers of Frost
        { id = 11180, row = 5, max = 5 }, -- Winter's Chill
        { id = 11426, row = 6, max = 1, needs = 12472 }, -- Ice Barrier
    },
}
-- Talents by spell: name, tree.
class.talents = {
    [6057] = { "wandSpecialization", 1 }, [11237] = { "improvedChanneling", 1 }, [28574] = { "arcaneResilience", 1 }, [11210] = { "arcaneSubtlety", 1 }, [29441] = { "magicAbsorption", 1 },
    [11213] = { "arcaneConcentration", 1 }, [400588] = { "missileBarrage", 1 }, [11247] = { "arcaneGeometry", 1 }, [11242] = { "arcaneImpact", 1 }, [400574] = { "arcaneBlast", 1 },
    [11252] = { "arcaneShielding", 1 }, [11255] = { "improvedCounterspell", 1 }, [18462] = { "arcaneMeditation", 1 }, [1326079] = { "arcaneWrath", 1 }, [12043] = { "presenceOfMind", 1 },
    [11232] = { "arcaneMind", 1 }, [15058] = { "arcaneInstability", 1 }, [12042] = { "arcanePower", 1 }, [18459] = { "incineration", 2 }, [11069] = { "accelerant", 2 },
    [11119] = { "ignite", 2 }, [11100] = { "flameThrowing", 2 }, [11103] = { "impact", 2 }, [11083] = { "burningSoul", 2 }, [11108] = { "improvedFlamestrike", 2 },
    [11366] = { "pyroblast", 2 }, [11078] = { "improvedFireBlast", 2 }, [11095] = { "improvedScorch", 2 }, [11094] = { "improvedFireWard", 2 }, [400624] = { "heatingUp", 2 },
    [29074] = { "masterOfElements", 2 }, [11115] = { "criticalMass", 2 }, [11113] = { "blastWave", 2 }, [11124] = { "firePower", 2 }, [11129] = { "combustion", 2 },
    [11189] = { "frostWarding", 3 }, [11070] = { "improvedFrostbolt", 3 }, [29438] = { "precision", 3 }, [11207] = { "iceShards", 3 }, [11071] = { "frostbite", 3 },
    [11165] = { "improvedFrostNova", 3 }, [11175] = { "permafrost", 3 }, [11160] = { "frostChanneling", 3 }, [11185] = { "improvedBlizzard", 3 }, [1312002] = { "iceLance", 3 },
    [16757] = { "arcticReach", 3 }, [11958] = { "iceBlock", 3 }, [11170] = { "shatter", 3 }, [11190] = { "improvedConeOfCold", 3 }, [12472] = { "coldSnap", 3 },
    [400647] = { "fingersOfFrost", 3 }, [11180] = { "wintersChill", 3 }, [11426] = { "iceBarrier", 3 },
}
class.builds = {
    { id = "arcane", tree = 1, name = "Arcane", points = "050205223101311531-5500003-003" },
    { id = "arcfire", tree = 1, name = "Arcane and fire", points = "050205203100311531-525000012001-003" },
    { id = "fire", tree = 2, name = "Scorch", points = "0502052001001-55500001230133031-003" },
    { id = "frostfire", tree = 2, name = "Frostfire", points = "-5550000123011303-2035010311013002" },
    { id = "frost", tree = 3, name = "Meditation", points = "2032250100003--053500001121331251" },
    { id = "frostinc", tree = 3, name = "Incineration", points = "203205-3-053500031121331251" },
}
