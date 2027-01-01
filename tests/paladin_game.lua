-- The paladin's side of the stand-in game, over caster_game.lua. Written from the simulator's spell table, apart from the addon's own data.
Game.class = { "Paladin", "PALADIN", 2 }
Game.distance, Game.gear, Game.attack, Game.reveal = 4, { [16] = 60, [17] = 62 }, 2.6, true
local HOLY = 2
local ECHO = { SealOfCommand = 1311703, SealOfRighteousness = 1311704, SealOfFury = 1311701, SealOfWisdom = 1328206 }
local CRUSADER = 20303
local function active() for name, s in pairs(Spells) do if s.seal then for _, id in ipairs(s.ids) do if Up(id) then return name end end end end end
local function swear() for _, s in pairs(Spells) do if s.seal then for _, id in ipairs(s.ids) do Lose(id) end end end end
Swings, Used = 0, {}
-- A melee attack that lands: it keeps your judgement up, stores an Echo and uses the others.
local function lands()
    local e = Game.target
    if (e.auras[CRUSADER] or 0) > Sim.now then Mark(CRUSADER, 40) end
    local name = active()
    if Points(1310735) == 0 or not name then return end
    for other, id in pairs(ECHO) do if other ~= name and Up(id) then Used[#Used + 1] = { other, Stacks(id) } Lose(id) end end
    if ECHO[name] then Gain(ECHO[name], 15, 3) end
end
local function unleash() if active() == "SealOfTheCrusader" then Mark(CRUSADER, 40) end Judged = Judged or {} Judged[#Judged + 1] = active() end
local function seal(ids, levels, cost) return { ids = ids, levels = levels, cost = cost, seal = true, go = function(id) swear() Gain(id, 30) end } end
local function unholy() return Game.target and (Game.target.type == 6 or Game.target.type == 3) end
local function purify(seconds) return function() local p = Points(429144) return seconds * (p == 2 and 0.67 or p == 1 and 0.83 or 1) end end
local function shield() return Game.gear[17] == 62 end
Spells = {
    SealOfRighteousness = seal({ 20154, 21084, 20287, 20288, 20289, 20290, 20291, 20292, 20293 }, { 1, 3, 10, 18, 26, 34, 42, 50, 58 }, { 20, 20, 40, 60, 90, 120, 140, 170, 200 }),
    SealOfCommand = seal({ 20375, 20915, 20918, 20919, 20920 }, nil, { 65, 110, 140, 180, 210 }),
    SealOfFury = seal({ 1311649, 1311656, 20163, 20419, 20421, 20422, 20423 }, { 10, 18, 26, 34, 42, 50, 58 }, { 40, 60, 90, 120, 140, 170, 200 }),
    SealOfTheCrusader = seal({ 21082, 20162, 20305, 20306, 20307, 20308 }, { 6, 12, 22, 32, 42, 52 }, { 25, 40, 65, 90, 125, 160 }),
    SealOfWisdom = seal({ 20166, 20356, 20357 }, { 38, 48, 58 }, { 135, 170, 200 }),
    SealOfLight = seal({ 20165, 20347, 20348, 20349 }, { 30, 40, 50, 60 }, { 110, 140, 180, 210 }),
    Judgement = { ids = { 20271 }, levels = { 4 }, cost = 90, cat = "j", cd = function() return 10 - Points(25956) end, free = true, shot = true, range = 10, school = HOLY, need = active, go = unleash },
    SwiftJudgement = { ids = { 1310994 }, cat = "sj", cd = 60, free = true, shot = true, range = 10, school = HOLY, need = active, go = unleash },
    HolyStrike = { ids = { 679, 678, 1866, 680, 2495, 5569, 10332, 10333 }, levels = { 6, 12, 20, 28, 36, 44, 52, 60 }, cost = 20, cat = "hs", cd = function() return 10 - 4 * Points(1328544) end, melee = true, go = lands },
    Consecration = { ids = { 26573, 20116, 20922, 20923, 20924 }, levels = { 20, 30, 40, 50, 60 }, cost = { 135, 235, 320, 435, 565 }, cat = "co", cd = 8 },
    Exorcism = { ids = { 879, 5614, 5615, 10312, 10313, 10314 }, levels = { 20, 28, 36, 44, 52, 60 }, cost = { 85, 135, 180, 235, 285, 345 }, cat = "ex", cd = purify(15), shot = true, school = HOLY, need = unholy },
    HolyWrath = { ids = { 2812, 10318 }, levels = { 50, 60 }, cost = { 645, 805 }, cat = "hw", cd = purify(60), cast = 2, need = unholy },
    HammerOfWrath = { ids = { 24275, 24274, 24239 }, levels = { 44, 52, 60 }, cost = { 295, 360, 425 }, cat = "how", cd = 6, gcd = 1, cast = 1, time = function(c) return c - 0.2 * Points(1311084) end, shot = true, school = HOLY, need = function() return Game.dying end },
    HolyShock = { ids = { 1311606, 20473, 20929, 20930 }, ranks = { 30, 40, 48, 56 }, cost = { 160, 225, 275, 325 }, cat = "sh", cd = 10, shot = true, range = 20, school = HOLY, go = function() if Up(20216) then Lose(20216) Game.cd.df = { Sim.now, 120 } end end },
    DivineFavor = { ids = { 20216 }, cost = 60, cat = "df", free = true, held = 20216, buff = 3600 },
    HolyShield = { ids = { 20925, 20927, 20928, 1239570 }, ranks = { 30, 40, 50, 60 }, cost = { 100, 150, 195, 240 }, cat = "hsh", cd = 10, buff = 10, need = shield },
    RighteousFury = { ids = { 25780 }, levels = { 10 }, cost = 400, buff = 1800 },
}
for name in pairs(Spells) do KEYS[name:sub(1, 1):lower() .. name:sub(2)] = name end
Learned()
Game.trees = {
    { 20205, 20262, 20237, 1310899, 20224, 429144, 20216, 20210, 1237268, 1310904, 426065, 1328548, 1310905, 1311606, 1328550, 5923, 1310911 },
    { 20257, 20127, 20189, 20174, 1224697, 1311015, 20487, 20150, 20143, 1310994, 20468, 20096, 1328546, 20925, 20177, 1311034, 1328544 },
    { 20060, 20101, 25956, 20117, 1311074, 9452, 9453, 20375, 26022, 9799, 1311087, 20111, 1328370, 20066, 20049, 1311084, 1310735 },
}
-- 62 is a shield. Exorcism's range check has no answer for other creatures, and Hammer of Wrath lights up for the dying.
local kinds, usable, range = C_Item.GetItemInfoInstant, C_Spell.IsSpellUsable, C_Spell.IsSpellInRange
C_Item.GetItemInfoInstant = function(id) if id == 62 then return id, "", "", "", 1, 4, 6 end return kinds(id) end
C_Spell.IsSpellUsable = function(id) if byID[id] == "HammerOfWrath" and not Game.dying then return false, false end return usable(id) end
C_Spell.IsSpellInRange = function(id, u) if byID[id] == "Exorcism" and Game.reveal and not unholy() then return nil end return range(id, u) end
UnitAttackSpeed = function() if Game.hide.auras and Game.combat then return Hidden(Game.attack) end return Game.attack end
-- The game announces each swing, unless Game.mute.
local due = 0
function Game.Beat()
    if not (Game.combat and Game.target and Game.distance <= 5) then due = 0 return end
    if Sim.now < due then return end
    due = Sim.now + Game.attack
    Swings = Swings + 1
    if not (Game.miss and Chance(Game.miss)) then lands() Sim.Fire("UNIT_COMBAT", "target", "WOUND", "", 100, 1) end
    if not Game.mute then Sim.Fire("PLAYER_SWING", Game.attack, 0) end
end
Level(60)
function Unsealed() Game.gear[17] = nil Game.attack = 3.5 Build("050050002-503-05233011201301351") end
function Shock() Game.gear[17] = nil Game.attack = 3.5 Build("05025210221021--0523300121130133") end
function Prot() Build("-05302102313501531-50233000201") end
function Heal() Game.gear[17] = nil Build("55320015022101251-503020005001") end
