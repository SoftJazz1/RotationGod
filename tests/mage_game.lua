Game.class = { "Mage", "MAGE", 8 }
local AB, MB, HEAT, FOF, CC = 400573, 400589, 400625, 400669, 12536
local FIRE, FROST, ARCANE = 4, 16, 64
local function chill() if Points(11180) > 0 and Chance(Points(11180) / 5) then Mark(12579, 15, 5) end if Points(400647) > 0 and Chance(0.075 * Points(400647)) then Game.stacks[FOF], Game.buffs[FOF] = 2, Sim.now + 15 end end
local function crit() if Points(400624) > 0 and Chance(0.35) then Gain(HEAT, 20, 3) end end
local function barrage() if Points(400588) > 0 and Chance(0.2 * Points(400588)) then Gain(MB, 15) end end
local function used(frost) if Stacks(FOF) > 0 then Game.stacks[FOF] = Game.stacks[FOF] - 1 if Game.stacks[FOF] <= 0 then Lose(FOF) end end end
local function free(c) return Up(CC) and 0 or Up(12042) and c * 1.3 or c end
local function quick(c) return Up(12043) and 0 or c end
local function accel(c) return quick(c - 0.1 * Points(11069)) end
local function spent(id) if Up(12043) then Lose(12043) Game.cd.poc = { Sim.now, 180 } end end
Spells = {
    Fireball = { ids = { 133, 143, 145, 3140, 8400, 8401, 8402, 10148, 10149, 10150, 10151, 25306 }, levels = { 1, 6, 12, 18, 24, 30, 36, 42, 48, 54, 60, 99 }, cost = { 30, 45, 65, 95, 140, 185, 220, 260, 305, 350, 395 }, price = free, cast = { 1.5, 2, 2.5, 3, 3.5 }, time = accel, shot = true, range = 35, school = FIRE, go = function() spent() used() end, hit = crit },
    Frostbolt = { ids = { 116, 205, 837, 7322, 8406, 8407, 8408, 10179, 10180, 10181, 25304 }, levels = { 4, 8, 14, 20, 26, 32, 38, 44, 50, 56, 99 }, cost = { 25, 35, 50, 65, 100, 130, 160, 195, 225, 260 }, price = free, cast = { 1.5, 1.8, 2.2, 2.6, 3 }, time = function(c) return quick(c - 0.1 * Points(11070)) end, shot = true, school = FROST, go = function() spent() used() end, hit = chill },
    FrostfireBolt = { ids = { 401502, 1237312, 1237313 }, levels = { 40, 50, 60 }, cost = { 220, 270, 320 }, price = free, cast = 3, time = accel, shot = true, school = 20, go = function() spent() used() end, hit = function() crit() chill() end },
    Scorch = { ids = { 2948, 8444, 8445, 8446, 10205, 10206, 10207 }, levels = { 22, 28, 34, 40, 46, 52, 58 }, cost = { 50, 65, 80, 100, 115, 135, 150 }, price = free, cast = 1.5, time = quick, shot = true, school = FIRE, go = function() spent() used() end, hit = function() crit() if Points(11095) == 3 then Mark(22959, 30, 5) end end },
    Pyroblast = { ids = { 11366, 12505, 12522, 12523, 12524, 12525, 12526, 18809 }, ranks = { 20, 24, 30, 36, 42, 48, 54, 60 }, cost = { 125, 150, 195, 240, 285, 335, 385, 440 }, price = free, cast = 6, time = function(c) return quick(c * (1 - 0.25 * Stacks(HEAT))) end, shot = true, range = 35, school = FIRE, go = function() if not Up(12043) then Lose(HEAT) end spent() used() end },
    FireBlast = { ids = { 2136, 2137, 2138, 8412, 8413, 10197, 10199 }, levels = { 6, 14, 22, 30, 38, 46, 54 }, cost = { 40, 75, 115, 165, 220, 280, 340 }, price = free, cat = 19, cd = function() return 8 - Points(11078) end, shot = true, range = 35, school = FIRE, go = used, hit = function() if Points(400624) > 0 then Gain(HEAT, 20, 3) end crit() end },
    IceLance = { ids = { 1312002, 400640, 1240044, 1240045, 1240046, 1240047 }, ranks = { 20, 28, 34, 42, 48, 56 }, cost = 120, price = free, cat = 19, cd = 8, shot = true, school = FROST, go = used, hit = function() if Points(11180) > 0 then Mark(12579, 15, 5) end end },
    ConeOfCold = { ids = { 120, 8492, 10159, 10160, 10161 }, levels = { 26, 34, 42, 50, 58 }, cost = { 210, 290, 380, 465, 555 }, price = free, cat = 50, cd = 10, shot = true, range = 10, school = FROST, go = function() used() Game.target.auras[12579] = nil end, hit = function() Game.cones = (Game.cones or 0) + 1 end },
    ArcaneBlast = { ids = { 400574, 1239696, 1239697, 1239699, 1239700 }, ranks = { 20, 30, 40, 50, 60 }, cost = 195, price = function(c) return free(c * (1 + Stacks(AB))) end, cast = 1.5, time = quick, shot = true, school = ARCANE, go = function() spent() Gain(AB, 18, 4, true) barrage() end },
    ArcaneWrath = { ids = { 1326079, 1326080, 1326081, 1326082 }, ranks = { 25, 36, 48, 60 }, cost = { 140, 220, 305, 395 }, price = free, cast = 3.5, time = accel, cat = "w", cd = 6, shot = true, school = ARCANE, go = function() spent() barrage() end },
    ArcaneMissiles = { ids = { 5143, 5144, 5145, 8416, 8417, 10211, 10212, 25345 }, levels = { 8, 16, 24, 32, 40, 48, 56, 99 }, cost = { 85, 140, 235, 320, 410, 500, 595 }, price = function(c) return Up(MB) and 0 or free(c) end, channel = function() return math.min(5, 2 + Rank("ArcaneMissiles")) * (Up(MB) and 0.5 or 1) end, shot = true, school = ARCANE, go = function() Lose(MB) end },
    Blizzard = { ids = { 10, 6141, 8427, 10185, 10186, 10187 }, levels = { 20, 28, 36, 44, 52, 60 }, cost = { 320, 520, 720, 935, 1160, 1400 }, price = free, channel = function() return 8 end, shot = true, school = FROST, go = used, hit = chill },
    Flamestrike = { ids = { 2120, 2121, 8422, 8423, 10215, 10216 }, levels = { 16, 24, 32, 40, 48, 56 }, cost = { 195, 330, 490, 650, 815, 990 }, price = free, cast = 3, time = quick, shot = true, school = FIRE, go = spent },
    IceBarrier = { ids = { 11426, 13031, 13032, 13033 }, ranks = { 40, 46, 52, 58 }, cost = 305, price = free, cat = "ib", cd = 30, go = function() Gain(1326891, 60) end },
    ColdSnap = { ids = { 12472 }, cat = "cs", cd = 600, free = true, go = function() Game.cd[50], Game.cd.ib = nil, nil end },
    Evocation = { ids = { 12051 }, levels = { 20 }, cat = "ev", cd = 480, channel = function() return 8 end, after = function() Game.mana = Game.maxMana end },
    Combustion = { ids = { 11129 }, cat = "poc", held = 11129, free = true, go = function() Game.buffs[11129] = Sim.now + 12 Game.cd.poc = { Sim.now, 192 } end },
    PresenceOfMind = { ids = { 12043 }, cat = "poc", held = 12043, free = true, go = function() Game.buffs[12043] = Sim.now + 999 end },
    ArcanePower = { ids = { 12042 }, cat = "ap", cd = 180, free = true, buff = 15 },
    EluneLight = { ids = { 1259799 }, levels = { 1 }, cat = "e", cd = 180, free = true, buff = 15 },
    ArcaneIntellect = { ids = { 1459, 1460, 1461, 10156, 10157 }, levels = { 1, 14, 28, 42, 56 }, cost = 60, buff = 3600 },
    FrostArmor = { ids = { 168, 7300, 7301 }, levels = { 1, 10, 20 }, cost = 60, buff = 1800 }, IceArmor = { ids = { 7302, 7320, 10219, 10220 }, levels = { 30, 40, 50, 60 }, cost = 110, buff = 1800 }, MageArmor = { ids = { 6117, 22782, 22783 }, levels = { 34, 46, 58 }, cost = 110, buff = 1800 },
    Shoot = { ids = { 5019 }, levels = { 1 }, shot = true, school = 1, need = function() return Game.gear[18] == 61 end },
    ManaRuby = { ids = { 10058 }, item = 8008, cat = "item", cd = 120, free = true, go = function() Game.mana = math.min(Game.maxMana, Game.mana + 1100) end },
    ManaCitrine = { ids = { 10057 }, item = 8007, cat = "item", cd = 120, free = true, go = function() Game.mana = math.min(Game.maxMana, Game.mana + 850) end },
}
for name in pairs(Spells) do KEYS[name:sub(1, 1):lower() .. name:sub(2)] = name end
Learned()
Game.trees = {
    { 6057, 11237, 28574, 11210, 29441, 11213, 400588, 11247, 11242, 400574, 11252, 11255, 18462, 1326079, 12043, 11232, 15058, 12042 },
    { 18459, 11069, 11119, 11100, 11103, 11083, 11108, 11366, 11078, 11095, 11094, 400624, 29074, 11115, 11113, 11124, 11129 },
    { 11189, 11070, 29438, 11207, 11071, 11165, 11175, 11160, 11185, 1312002, 16757, 11958, 11170, 11190, 12472, 400647, 11180, 11426 },
}
Game.lit = { ArcaneMissiles = function() return Up(MB) end, IceLance = function() return Up(FOF) end }
Level(60)
function Arcane() Build("050205223101311531-5500003-003") end
function ArcaneFire() Build("050205203100311531-525000012001-003") end
function Fire() Build("0502052001001-55500001230133031-003") end
function Frostfire() Build("-5550000123011303-2035010311013002") end
function Frost() Build("2032250100003--053500001121331251") end
