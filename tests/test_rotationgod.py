"""RotationGod's tests, over a stand-in rogue game. A simulation, not the game. Run: python tests/test_rotationgod.py [picture folder]"""
import sys, time
import harness as H
passed = failed = 0
def check(name, ok, more=''):
    global passed, failed
    if ok: passed += 1
    else: failed += 1; print('FAILED:', name, more)
def start(spec, setup='', kind='worldboss'):
    lua = H.boot(spec + '() ' + setup); lua.execute('Target(Enemy("%s")) Sim.Wait(0.2)' % kind); return lua
def follow(lua, s=60): return [(r[1], round(r[2] - 100, 1), r[3], r[4]) for r in lua.eval('Follow(%d)' % s).values()]
def names(log): return [r[0] for r in log]
HIDDEN = 'Game.hide = { power=true, points=%s, auras=true, cooldowns=true, guid=true } '
SPECS = ('Subtlety', 'SubtletySlice', 'Combat', 'CombatDaggers', 'Assassination')

# Each build, read as the simulator writes it
for spec, points, tree in (('Subtlety', '13/7/31', 'Subtlety'), ('Combat', '19/32/0', None), ('Assassination', '31/19/1', 'Assassination')):
    lua = start(spec); name, text, total = lua.eval('RG.Tracker.Spec()')
    check(spec + ' talents add up to 51', total == 51 or spec == 'Combat', text)
    check(spec + ' named', name == (tree or 'Combat'), name)

# Following the big icon for a minute never asks for something the game refuses (Press fails the test if so)
logs = {}
for spec in SPECS:
    t = time.time(); lua = start(spec); logs[spec] = follow(lua); took = time.time() - t
    n = names(logs[spec]); check(spec + ' opens from Stealth with Garrote', n[0] == 'Stealth' and 'Garrote' in n[:3], n[:4])
    idle = max(b[1] - a[1] for a, b in zip(logs[spec], logs[spec][1:])); check(spec + ' never stalls', idle < 7 and len(n) >= 20, (idle, len(n)))
    if len(sys.argv) > 1: print('%-14s %s' % (spec, ' '.join('%s@%.0f' % r[:2] for r in logs[spec])))
S, C, A, D = (names(logs[x]) for x in ('Subtlety', 'Combat', 'Assassination', 'CombatDaggers'))
check('Subtlety never uses Eviscerate or Slice and Dice', not {'Eviscerate', 'SliceAndDice'} & set(S))
check('Subtlety uses its own abilities', {'DeathMark', 'Rupture', 'Hemorrhage', 'GhostlyStrike', 'Shank', 'Premeditation'} <= set(S))
check('Ghostly Strike comes before each later Garrote', all('GhostlyStrike' in S[max(0, i - 6):i] for i, x in enumerate(S) if x == 'Garrote' and i > 3))
check('Death Mark at four points or more', all(r[0] != 'DeathMark' for r in logs['Combat']))
check('Combat', {'SliceAndDice', 'Eviscerate', 'SinisterStrike', 'BladeFlurry', 'AdrenalineRush'} <= set(C) and 'Rupture' not in C)
check('Combat daggers uses Backstab', 'Backstab' in D and 'SinisterStrike' not in D)
check('Assassination', {'Mutilate', 'SliceAndDice', 'Eviscerate', 'ColdBlood'} <= set(A) and 'SinisterStrike' not in A)

# With the game hiding its values, the suggestions stay the same
for points in ('false', 'true'):
    for spec in SPECS:
        n = names(follow(start(spec, HIDDEN % points))); m = names(logs[spec])
        same = next((i for i, (a, b) in enumerate(zip(n, m)) if a != b), min(len(n), len(m)))
        check('%s with values hidden (points hidden: %s)' % (spec, points), same >= min(len(n), len(m)) - 1, '%d of %d the same, then %s / %s' % (same, len(m), n[same:same + 3], m[same:same + 3]))

# A new enemy
for hidden in ('', HIDDEN % 'false'):
    tag = ' (hidden)' if hidden else ''
    lua = start('Subtlety', hidden, 'normal'); lua.execute('One = Game.target Follow(12)')
    check('debuffs up on the first' + tag, lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") > 0'))
    lua.execute('Game.cp = 5 Two = Enemy("normal") Target(Two) Game.energy = 100 Sim.Wait(1.1)')
    check('new enemy starts clean' + tag, lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") == 0 and RG.Engine.Debuff(RG.Tracker.model, "rupture") == 0'))
    check('new enemy: Ghostly Strike first, to put Garrote up' + tag, 'GhostlyStrike' in lua.eval('Shown()') and 'Garrote' in lua.eval('Shown()'), lua.eval('Shown()'))
    lua.execute('Press("GhostlyStrike") Sim.Wait(1.1)'); check('then Garrote' + tag, lua.eval('Shown()').startswith('Garrote'), lua.eval('Shown()'))
    lua.execute('Press("Garrote") Target(One) Sim.Wait(0.2)'); check('the first is remembered' + tag, lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") > 0'))
    lua.execute('Target(Two) Sim.Wait(0.2)'); check('and the second' + tag, lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") > 20'))
lua = start('Subtlety', (HIDDEN % 'false') + 'Game.plates = false '); lua.execute('Follow(8) Target(Enemy()) Sim.Wait(0.2)')
check('no nameplate and no identity: a new target counts as new', lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") == 0'))

# A strike that misses
lua = start('Subtlety', HIDDEN % 'false'); lua.execute('Press("Stealth") Sim.Wait(0.2) Press("Garrote", true) Sim.Wait(0.2)')
check('Garrote counted at once', lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") > 0'))
lua.execute('Sim.Wait(0.6)'); check('a missed Garrote is taken back', lua.eval('RG.Engine.Debuff(RG.Tracker.model, "garrote") == 0 and RG.Tracker.misses == 1'))

# Settings
lua = start('Combat', kind='normal'); n = names(follow(lua, 30)); check('no big cooldowns on ordinary enemies', not {'BladeFlurry', 'AdrenalineRush', 'Vanish'} & set(n))
lua = start('Combat', 'RotationGodDB = { cooldowns = "always" } ', 'normal'); check('unless you ask', 'BladeFlurry' in names(follow(lua, 30)))
lua = start('Combat', 'RotationGodDB = { cooldowns = "never" } '); check('or never', 'BladeFlurry' not in names(follow(lua, 30)))
lua = start('Combat'); check('no Vanish alone', 'Vanish' not in C); lua = start('Combat', 'Game.group = true '); check('Vanish in a group', 'Vanish' in names(follow(lua, 45)))
lua = start('Combat', 'RotationGodDB = { stealth = false } '); check('without Stealth', 'Stealth' not in lua.eval('Shown()'))
for k in (0, 3, 6):
    lua.execute('RG.Set("upcoming", %d) Sim.Wait(0.2)' % k); check('%d upcoming' % k, lua.eval('#RG.plan') == k + 1)
lua.execute('RG.Set("upcoming", 3)')
check('hidden without a target', not (lua.execute('Target(nil) Sim.Wait(0.2)') or lua.eval('RG.bar:IsShown()')))
lua.execute('Fr = Enemy() Fr.friend = true Target(Fr) Sim.Wait(0.2)'); check('hidden on a friend', not lua.eval('RG.bar:IsShown()'))
lua = H.boot('Game.class = { "Mage", "MAGE", 8 }'); lua.execute('Sim.Wait(0.3) RotationGodMinimapButton:Click()'); check('other classes: no errors, settings open', lua.eval('RotationGodSettings:IsShown()'))
lua = H.boot('Combat() Game.talents = {} C_Traits = nil '); lua.execute('Target(Enemy()) Sim.Wait(0.2)'); check('works without the talent list', len(lua.eval('Shown()')) > 5)
lua = H.boot('Game.known = { [1752] = "Sinister Strike", [2098] = "Eviscerate" } Costs[1752] = 45 Costs[2098] = 35 '); lua.execute('Target(Enemy()) Sim.Wait(0.2)')
check('level 1: Sinister Strike', lua.eval('Shown()') == 'SinisterStrike SinisterStrike SinisterStrike SinisterStrike', lua.eval('Shown()'))

# Window, minimap button, report
lua = start('Combat'); lua.execute('RotationGodMinimapButton:Click() Sim.fontsLoaded = true')
bad = lua.eval('''(function() local bad = {} for _, f in ipairs(Sim.frames) do local l = f.label if l and f._type == "Button" and l:GetStringWidth() + 8 > f:GetWidth() then bad[#bad + 1] = l:GetText() end end return table.concat(bad, ", ") end)()''')
check('every button is wide enough for its text', bad == '', bad)
lua = start('Subtlety', 'Game.bars = { [16511] = { 3 }, [1329549] = { 62 } } Game.keys = { ACTIONBUTTON3 = "3", MULTIACTIONBAR1BUTTON2 = "SHIFT-E" } ')
check('bar lets clicks through', lua.eval('not RG.bar._clicks'))
lua.execute('RotationGodMinimapButton:Click()'); check('minimap click opens settings', lua.eval('RotationGodSettings:IsShown() and RG.bar._clicks'))
lua.execute('RotationGodMinimapButton:Click()'); check('and closes them', lua.eval('not RotationGodSettings:IsShown() and not RG.bar._clicks'))
follow(lua, 25); text = lua.eval('RG.Report.Text()')
check('report', 'Casts that matched the big icon' in text and 'energy: ' in text and '13/7/31' in text, text[:300])
hits, total = lua.eval('RG.Report.hits'), lua.eval('RG.Report.total'); check('report counts matches', total > 8 and hits >= total - 1, (hits, total))

# How much work it is: a minute of fighting, drawn and planned ten times a second
t = time.time(); lua = start('Subtlety', HIDDEN % 'true'); follow(lua, 60); ms = (time.time() - t) * 1000 / 60; check('light enough', ms < 40, ms)
if len(sys.argv) > 1:
    print('work: %.1f ms for each second of fighting, test game included' % ms); print(text)
    out = sys.argv[1]
    lua = start('Subtlety', 'Game.bars = { [16511] = { 3 }, [1329549] = { 62 }, [11290] = { 1 }, [1325758] = { 5 } } Game.keys = { ACTIONBUTTON1 = "1", ACTIONBUTTON3 = "3", ACTIONBUTTON5 = "R", MULTIACTIONBAR1BUTTON2 = "SHIFT-E" } ')
    follow(lua, 4); H.shot(lua, out + '/bar.png', (480, 520, 800, 660)); lua.execute('RotationGodMinimapButton:Click()'); H.shot(lua, out + '/settings.png', (480, 60, 1180, 740)); H.shot(lua, out + '/minimap.png', (1080, 0, 1280, 200))
print('%d passed, %d failed' % (passed, failed)); sys.exit(failed > 0)
