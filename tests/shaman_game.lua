Game.class = { "Shaman", "SHAMAN", 7 }
local MW, CC = 408505, 16246
local FIRE, FROST, NATURE = 4, 16, 8
local function free(c) return Up(CC) and 0 or c end
local function shock(c) return free(c * (Points(1223030) > 0 and 0.55 or 1)) end
local function totem(slot, seconds) return function(id) Game.totems[slot] = { Sim.now, type(seconds) == "function" and seconds() or seconds, "totem " .. id } Game.totemAt = Game.distance end end
local function shockCd() return 6 - 0.2 * Points(16040) end
local function bolt(c) return (c - 0.2 * Points(16578) - (Up(16166) and 0.5 or 0)) * (1 - 0.2 * Stacks(MW)) end
Spells = {
    LightningBolt = { ids = { 403, 529, 548, 915, 943, 6041, 10391, 10392, 15207, 15208 }, levels = { 1, 8, 14, 20, 26, 32, 38, 44, 50, 56 }, cost = { 15, 30, 45, 75, 105, 135, 165, 195, 230, 265 }, price = function(c) return free(c * (1 - 0.2 * Stacks(MW))) end, cast = { 1.5, 2, 2.5 }, time = bolt, shot = true, school = NATURE, go = function() Lose(MW) end },
    ChainLightning = { ids = { 421, 930, 2860, 10605 }, levels = { 32, 40, 48, 56 }, cost = { 280, 380, 490, 605 }, price = free, cast = 2.5, time = function(c) return c - 0.2 * Points(16578) end, cat = "cl", cd = function() return Up(16166) and 0 or 6 end, shot = true, school = NATURE },
    EarthShock = { ids = { 8042, 8044, 8045, 8046, 10412, 10413, 10414 }, levels = { 4, 8, 14, 24, 36, 48, 60 }, cost = { 30, 50, 85, 145, 240, 345, 450 }, price = shock, cat = "s", cd = shockCd, shot = true, range = 20, school = NATURE },
    FlameShock = { ids = { 8050, 8052, 8053, 10447, 10448, 29228 }, levels = { 10, 18, 28, 40, 52, 99 }, cost = { 55, 95, 160, 250, 345 }, price = shock, cat = "s", cd = shockCd, shot = true, range = 20, school = FIRE, go = function(id) if not Game.immuneTo[FIRE] then Mark(id, 12) end end },
    Stormstrike = { ids = { 17364 }, cost = 120, cat = "ss", cd = 8, melee = true, go = function(id) Mark(id, 12) end },
    FireNova = { ids = { 408341, 408342, 408343, 408344, 408345 }, levels = { 12, 22, 32, 42, 52 }, cost = { 95, 170, 280, 395, 520 }, price = free, cat = "fn", cd = function() return 10 - Points(16086) end, need = function() local t = Game.totems[1] return t and t[1] + t[2] > Sim.now end },
    SearingTotem = { ids = { 3599, 6363, 6364, 6365, 10437, 10438 }, levels = { 10, 20, 30, 40, 50, 60 }, cost = 150, gcd = 1, go = totem(1, function() return 25 + 5 * Rank("SearingTotem") end) },
    MagmaTotem = { ids = { 8190, 10585, 10586, 10587 }, levels = { 26, 36, 46, 56 }, cost = 600, gcd = 1, go = totem(1, function() return 20 + 10 * Points(16086) end) },
    StrengthOfEarthTotem = { ids = { 8075, 8160, 8161, 10442, 25361 }, levels = { 10, 24, 38, 52, 99 }, cost = 250, gcd = 1, go = function(id) totem(2, 300)(id) Game.near = { 10441 } end },
    ManaSpringTotem = { ids = { 5675, 10495, 10496, 10497 }, levels = { 26, 36, 46, 56 }, cost = 100, gcd = 1, go = totem(3, 300) },
    WindfuryTotem = { ids = { 8512, 10613, 10614 }, levels = { 32, 42, 52 }, cost = 250, gcd = 1, go = totem(4, 300) },
    GraceOfAirTotem = { ids = { 8835, 10627, 25359 }, levels = { 42, 56, 99 }, cost = 310, gcd = 1, go = totem(4, 300) },
    ManaTideTotem = { ids = { 16190, 17354, 17359, 1325256 }, ranks = { 40, 48, 54, 60 }, cost = 20, cat = "mt", cd = 300, gcd = 1, go = function(id) totem(3, 13)(id) Game.mana = math.min(Game.maxMana, Game.mana + 1500) end },
    LightningShield = { ids = { 324, 325, 905, 945, 8134, 10431, 10432 }, levels = { 8, 16, 24, 32, 40, 48, 56 }, cost = 200, buff = 600 },
    WaterShield = { ids = { 408510 }, buff = 600 },
    LightningMastery = { ids = { 16166 }, cat = "lm", cd = 120, free = true, buff = 15 },
    RageOfTheFarseer = { ids = { 425336 }, cat = "rf", cd = 180, free = true, buff = 25 },
    BloodFury = { ids = { 20572 }, levels = { 1 }, cat = "bf", cd = 120, free = true, buff = 15 },
}
for name in pairs(Spells) do KEYS[name:sub(1, 1):lower() .. name:sub(2)] = name end
Learned()
Game.trees = {
    { 16039, 16035, 30160, 16040, 16578, 16038, 16164, 28996, 16086, 29062, 1222988, 28999, 16120, 408438, 16089, 16166 },
    { 16043, 16255, 17485, 16258, 415140, 16261, 16266, 1223030, 16254, 16252, 16256, 17364, 16262, 16268, 30812, 1223031, 408498, 425336 },
    { 16182, 16179, 1223033, 29187, 16173, 16184, 16176, 16181, 408510, 16194, 16187, 16190, 29206, 16188, 16178, 408521 },
}
-- A swing every 2.6 seconds feeds Maelstrom Weapon. Strength of Earth is on you while you stay near it.
local swing = 0
function Game.Beat()
    if Game.combat and Game.distance <= 5 and Sim.now >= swing then swing = Sim.now + 2.6 if Points(408498) > 0 and Chance(0.45) then Gain(MW, 30, 5) end end
    local t = Game.totems[2]
    if t and t[1] + t[2] > Sim.now and not Game.away then Game.buffs[10441] = Sim.now + 5 else Game.buffs[10441] = nil end
end
Level(60)
function Elemental() Build("3500331023101351-04-053150001001") end
function Focus() Build("4500331023101351-05500001-053") end
function Enhance() Game.distance = 4 Build("053303102-055030110051212151-01") end
function Resto() Build("--5533523315513151") end
