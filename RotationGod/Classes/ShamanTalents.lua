-- Shaman talents: the trees and the builds. Both follow WoWSims Forever (MIT, see LICENSE-WoWSims.txt), commit 98b4a38.
-- A talent: spell, row, most points, the talent it needs. A build: a digit for each talent, in this order.
local _, RG = ...
local class = RG.classes.SHAMAN
class.talentTrees = {
    {
        { id = 16039, row = 0, max = 5 }, -- Convection
        { id = 16035, row = 0, max = 5 }, -- Concussion
        { id = 30160, row = 1, max = 3 }, -- Elemental Devastation
        { id = 16040, row = 1, max = 5 }, -- Reverberation
        { id = 16578, row = 1, max = 3 }, -- Elemental Alacrity
        { id = 16038, row = 1, max = 3 }, -- Call of Flame
        { id = 16164, row = 2, max = 1 }, -- Elemental Focus
        { id = 28996, row = 2, max = 3 }, -- Elemental Warding
        { id = 16086, row = 3, max = 2 }, -- Trial by Fire
        { id = 29062, row = 3, max = 3 }, -- Eye of the Storm
        { id = 1222988, row = 3, max = 1 }, -- Earthbound
        { id = 28999, row = 4, max = 2 }, -- Elemental Reach
        { id = 16120, row = 4, max = 1 }, -- Call of Thunder
        { id = 408438, row = 4, max = 3, needs = 16578 }, -- Lightning Overload
        { id = 16089, row = 5, max = 5, needs = 408438 }, -- Elemental Fury
        { id = 16166, row = 6, max = 1, needs = 16120 }, -- Lightning Mastery
    },
    {
        { id = 16043, row = 0, max = 2 }, -- Earth's Grasp
        { id = 16255, row = 0, max = 5 }, -- Thundering Strikes
        { id = 17485, row = 0, max = 5 }, -- Ancestral Knowledge
        { id = 16258, row = 1, max = 2 }, -- Guardian Totems
        { id = 415140, row = 1, max = 3 }, -- Mental Dexterity
        { id = 16261, row = 1, max = 3 }, -- Improved Lightning Shield
        { id = 16266, row = 2, max = 3 }, -- Elemental Weapons
        { id = 1223030, row = 2, max = 1 }, -- Shamanistic Focus
        { id = 16254, row = 2, max = 3 }, -- Anticipation
        { id = 16252, row = 3, max = 5 }, -- Toughness
        { id = 16256, row = 3, max = 5, needs = 415140 }, -- Flurry
        { id = 17364, row = 3, max = 1 }, -- Stormstrike
        { id = 16262, row = 3, max = 2 }, -- Improved Ghost Wolf
        { id = 16268, row = 4, max = 1 }, -- Spirit Weapons
        { id = 30812, row = 4, max = 2 }, -- Mental Quickness
        { id = 1223031, row = 4, max = 2, needs = 17364 }, -- Improved Stormstrike
        { id = 408498, row = 5, max = 5 }, -- Maelstrom Weapon
        { id = 425336, row = 6, max = 1, needs = 30812 }, -- Rage of the Farseer
    },
    {
        { id = 16182, row = 0, max = 5 }, -- Improved Healing Wave
        { id = 16179, row = 0, max = 5 }, -- Tidal Focus
        { id = 1223033, row = 1, max = 3 }, -- Mindfulness
        { id = 29187, row = 1, max = 3 }, -- Natural Grace
        { id = 16173, row = 1, max = 5 }, -- Totemic Focus
        { id = 16184, row = 1, max = 2 }, -- Improved Reincarnation
        { id = 16176, row = 2, max = 3 }, -- Ancestral Healing
        { id = 16181, row = 2, max = 3 }, -- Healing Focus
        { id = 408510, row = 2, max = 1 }, -- Water Shield
        { id = 16194, row = 3, max = 5 }, -- Tidal Mastery
        { id = 16187, row = 3, max = 5 }, -- Restorative Totems
        { id = 16190, row = 3, max = 1 }, -- Mana Tide Totem
        { id = 29206, row = 4, max = 3 }, -- Healing Way
        { id = 16188, row = 4, max = 1 }, -- Nature's Swiftness
        { id = 16178, row = 5, max = 5 }, -- Purification
        { id = 408521, row = 6, max = 1, needs = 29206 }, -- Riptide
    },
}
-- Talents by spell: name, tree.
class.talents = {
    [16039] = { "convection", 1 }, [16035] = { "concussion", 1 }, [30160] = { "elementalDevastation", 1 }, [16040] = { "reverberation", 1 }, [16578] = { "elementalAlacrity", 1 },
    [16038] = { "callOfFlame", 1 }, [16164] = { "elementalFocus", 1 }, [28996] = { "elementalWarding", 1 }, [16086] = { "trialByFire", 1 }, [29062] = { "eyeOfTheStorm", 1 },
    [1222988] = { "earthbound", 1 }, [28999] = { "elementalReach", 1 }, [16120] = { "callOfThunder", 1 }, [408438] = { "lightningOverload", 1 }, [16089] = { "elementalFury", 1 },
    [16166] = { "lightningMastery", 1 }, [16043] = { "earthsGrasp", 2 }, [16255] = { "thunderingStrikes", 2 }, [17485] = { "ancestralKnowledge", 2 }, [16258] = { "guardianTotems", 2 },
    [415140] = { "mentalDexterity", 2 }, [16261] = { "improvedLightningShield", 2 }, [16266] = { "elementalWeapons", 2 }, [1223030] = { "shamanisticFocus", 2 }, [16254] = { "anticipation", 2 },
    [16252] = { "toughness", 2 }, [16256] = { "flurry", 2 }, [17364] = { "stormstrike", 2 }, [16262] = { "improvedGhostWolf", 2 }, [16268] = { "spiritWeapons", 2 },
    [30812] = { "mentalQuickness", 2 }, [1223031] = { "improvedStormstrike", 2 }, [408498] = { "maelstromWeapon", 2 }, [425336] = { "rageOfTheFarseer", 2 }, [16182] = { "improvedHealingWave", 3 },
    [16179] = { "tidalFocus", 3 }, [1223033] = { "mindfulness", 3 }, [29187] = { "naturalGrace", 3 }, [16173] = { "totemicFocus", 3 }, [16184] = { "improvedReincarnation", 3 },
    [16176] = { "ancestralHealing", 3 }, [16181] = { "healingFocus", 3 }, [408510] = { "waterShield", 3 }, [16194] = { "tidalMastery", 3 }, [16187] = { "restorativeTotems", 3 },
    [16190] = { "manaTideTotem", 3 }, [29206] = { "healingWay", 3 }, [16188] = { "naturesSwiftness", 3 }, [16178] = { "purification", 3 }, [408521] = { "riptide", 3 },
}
class.builds = {
    { id = "tide", tree = 1, name = "Mana Tide", points = "3500331023101351-04-053150001001" },
    { id = "focus", tree = 1, name = "Cheap shocks", points = "4500331023101351-05500001-053" },
    { id = "enhance", tree = 2, name = "Maelstrom", points = "053303102-055030110051212151-01" },
    { id = "riptide", tree = 3, name = "Riptide", points = "--5533523315513151" },
}
