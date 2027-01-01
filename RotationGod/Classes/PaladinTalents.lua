-- Paladin talents: the trees and the builds. Both follow WoWSims Forever (MIT, see LICENSE-WoWSims.txt), commit 98b4a38.
-- A talent: spell, row, most points, the talent it needs. A build: a digit for each talent, in this order.
local _, RG = ...
local class = RG.classes.PALADIN
class.talentTrees = {
    {
        { id = 20205, row = 0, max = 5 }, -- Spiritual Focus
        { id = 20262, row = 0, max = 5 }, -- Divine Strength
        { id = 20237, row = 1, max = 3 }, -- Healing Light
        { id = 1310899, row = 1, max = 2 }, -- Reverence
        { id = 20224, row = 1, max = 5 }, -- Improved Seals
        { id = 429144, row = 1, max = 2 }, -- Purifying Power
        { id = 20216, row = 2, max = 1 }, -- Divine Favor
        { id = 20210, row = 2, max = 5, needs = 1310899 }, -- Illumination
        { id = 1237268, row = 2, max = 2 }, -- Holy Conduit
        { id = 1310904, row = 3, max = 2 }, -- Divine Precision
        { id = 426065, row = 3, max = 2 }, -- Infusion of Light
        { id = 1328548, row = 3, max = 1 }, -- Oath of Light
        { id = 1310905, row = 4, max = 2 }, -- Consecrated Ground
        { id = 1311606, row = 4, max = 1 }, -- Holy Shock
        { id = 1328550, row = 4, max = 2, needs = 1311606 }, -- Boundless Light
        { id = 5923, row = 5, max = 5 }, -- Holy Power
        { id = 1310911, row = 6, max = 1, needs = 1311606 }, -- Light's Vigil
    },
    {
        { id = 20257, row = 0, max = 5 }, -- Divine Intellect
        { id = 20127, row = 0, max = 5 }, -- Redoubt
        { id = 20189, row = 1, max = 3 }, -- Precision
        { id = 20174, row = 1, max = 2 }, -- Guardian's Favor
        { id = 1224697, row = 1, max = 2 }, -- Sacred Duty
        { id = 1311015, row = 2, max = 1 }, -- Templar's Bulwark
        { id = 20487, row = 2, max = 3 }, -- Improved Hammer of Justice
        { id = 20150, row = 2, max = 2, needs = 20127 }, -- Shield Specialization
        { id = 20143, row = 2, max = 5 }, -- Toughness
        { id = 1310994, row = 3, max = 1, needs = 1311015 }, -- Swift Judgement
        { id = 20468, row = 3, max = 3 }, -- Improved Righteous Fury
        { id = 20096, row = 3, max = 5 }, -- Anticipation
        { id = 1328546, row = 4, max = 2 }, -- Stoicism
        { id = 20925, row = 4, max = 1 }, -- Holy Shield
        { id = 20177, row = 4, max = 5 }, -- Reckoning
        { id = 1311034, row = 5, max = 3 }, -- Iron Creed
        { id = 1328544, row = 6, max = 1, needs = 20925 }, -- Shieldsworn
    },
    {
        { id = 20060, row = 0, max = 5 }, -- Deflection
        { id = 20101, row = 0, max = 5 }, -- Benediction
        { id = 25956, row = 1, max = 2 }, -- Improved Judgement
        { id = 20117, row = 1, max = 3 }, -- Conviction
        { id = 1311074, row = 1, max = 3 }, -- Sanctified Judgement
        { id = 9452, row = 2, max = 3 }, -- Vindication
        { id = 9453, row = 2, max = 2 }, -- Unyielding Faith
        { id = 20375, row = 2, max = 1 }, -- Seal of Command
        { id = 26022, row = 2, max = 2 }, -- Pursuit of Justice
        { id = 9799, row = 3, max = 2 }, -- Eye for an Eye
        { id = 1311087, row = 3, max = 1 }, -- Sacred Arbiter
        { id = 20111, row = 3, max = 3 }, -- Two-Handed Weapon Specialization
        { id = 1328370, row = 4, max = 2 }, -- Turn Evil
        { id = 20066, row = 4, max = 1 }, -- Repentance
        { id = 20049, row = 4, max = 3, needs = 20375 }, -- Vengeance
        { id = 1311084, row = 5, max = 5 }, -- Champion of the Light
        { id = 1310735, row = 6, max = 1, needs = 20066 }, -- Unsealed Wrath
    },
}
-- Talents by spell: name, tree.
class.talents = {
    [20205] = { "spiritualFocus", 1 }, [20262] = { "divineStrength", 1 }, [20237] = { "healingLight", 1 }, [1310899] = { "reverence", 1 }, [20224] = { "improvedSeals", 1 },
    [429144] = { "purifyingPower", 1 }, [20216] = { "divineFavor", 1 }, [20210] = { "illumination", 1 }, [1237268] = { "holyConduit", 1 }, [1310904] = { "divinePrecision", 1 },
    [426065] = { "infusionOfLight", 1 }, [1328548] = { "oathOfLight", 1 }, [1310905] = { "consecratedGround", 1 }, [1311606] = { "holyShock", 1 }, [1328550] = { "boundlessLight", 1 },
    [5923] = { "holyPower", 1 }, [1310911] = { "lightsVigil", 1 }, [20257] = { "divineIntellect", 2 }, [20127] = { "redoubt", 2 }, [20189] = { "precision", 2 },
    [20174] = { "guardiansFavor", 2 }, [1224697] = { "sacredDuty", 2 }, [1311015] = { "templarsBulwark", 2 }, [20487] = { "improvedHammerOfJustice", 2 }, [20150] = { "shieldSpecialization", 2 },
    [20143] = { "toughness", 2 }, [1310994] = { "swiftJudgement", 2 }, [20468] = { "improvedRighteousFury", 2 }, [20096] = { "anticipation", 2 }, [1328546] = { "stoicism", 2 },
    [20925] = { "holyShield", 2 }, [20177] = { "reckoning", 2 }, [1311034] = { "ironCreed", 2 }, [1328544] = { "shieldsworn", 2 }, [20060] = { "deflection", 3 },
    [20101] = { "benediction", 3 }, [25956] = { "improvedJudgement", 3 }, [20117] = { "conviction", 3 }, [1311074] = { "sanctifiedJudgement", 3 }, [9452] = { "vindication", 3 },
    [9453] = { "unyieldingFaith", 3 }, [20375] = { "sealOfCommand", 3 }, [26022] = { "pursuitOfJustice", 3 }, [9799] = { "eyeForAnEye", 3 }, [1311087] = { "sacredArbiter", 3 },
    [20111] = { "twohandedWeaponSpecialization", 3 }, [1328370] = { "turnEvil", 3 }, [20066] = { "repentance", 3 }, [20049] = { "vengeance", 3 }, [1311084] = { "championOfTheLight", 3 },
    [1310735] = { "unsealedWrath", 3 },
}
class.builds = {
    { id = "vigil", tree = 1, name = "Light's Vigil", points = "55320015022101251-503020005001" },
    { id = "unsealed", tree = 3, name = "Unsealed Wrath", points = "050050002-503-05233011201301351" },
    { id = "shock", tree = 3, name = "Holy Shock", points = "05025210221021--0523300121130133" },
    { id = "shieldsworn", tree = 2, name = "Shieldsworn", points = "-05302102313501531-50233000201" },
}
