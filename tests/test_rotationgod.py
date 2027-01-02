"""RotationGod's tests, over a stand-in game for each class. A simulation, not the game. Run: python tests/test_rotationgod.py [picture folder]"""
import sys, time
import harness as H
passed = failed = 0
def check(name, ok, more=''):
    global passed, failed
    if ok: passed += 1
    else: failed += 1; print('FAILED:', name, more)
def start(spec, setup='', kind='worldboss'):
    lua = H.boot('Game.items[5140] = 20 ' + spec + '() ' + setup); lua.execute('Target(Enemy("%s")) Sim.Wait(0.2)' % kind); return lua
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

# Death Mark builds on a boss: Thistle Tea at once, Premeditation close to Death Mark, Shank up to four points
def moment(energy, cp, dm=0, spec='Subtlety', kind='worldboss', more='', setup=''):
    lua = start(spec, 'Game.items[7676] = 5 Game.group = true ' + setup, kind)
    lua.execute('Game.stealth = false Game.combat = true Game.energy = 100 Press("Hemorrhage") Sim.Wait(1.2) Game.cd = { [1325758] = { Sim.now, %s }, [14278] = { Sim.now, 20 }, [1857] = { Sim.now, 300 }, [14185] = { Sim.now, 600 }, [1259799] = { Sim.now, 180 } } local a = Game.target.auras a[11290], a[11275] = Sim.now + 15, Sim.now + 15 Game.energy, Game.cp = %s, %s %s Sim.Fire("SPELL_UPDATE_COOLDOWN") Sim.Wait(0.6)' % (dm, energy, cp, more)); return lua
def now(lua): return lua.eval('RG.plan[1].key'), lua.eval('RG.plan[1].wait')
NOSHANK = 'Game.cd[1329549] = { Sim.now, 10 } Game.cd[14183] = { Sim.now, 120 } '
check('tea at low energy with both bleeds up', now(moment(10, 2, 8, more=NOSHANK))[0] == 'thistleTea', now(moment(10, 2, 8, more=NOSHANK)))
check('no tea with energy left', now(moment(40, 2, 8, more=NOSHANK))[0] != 'thistleTea', now(moment(40, 2, 8, more=NOSHANK)))
check('no tea on ordinary enemies', now(moment(10, 2, 8, kind='normal', more=NOSHANK))[0] != 'thistleTea')
check('Slice and Dice builds: tea as before', now(moment(10, 2, 8, spec='SubtletySlice', more=NOSHANK))[0] != 'thistleTea')
SHANKED = 'Game.cd[1329549] = { Sim.now, 10 } '
check('Premeditation waits for Death Mark', now(moment(60, 2, 8, more=SHANKED))[0] != 'premeditation', now(moment(60, 2, 8, more=SHANKED)))
check('Premeditation with Death Mark close', now(moment(60, 2, 2, more=SHANKED))[0] == 'premeditation', now(moment(60, 2, 2, more=SHANKED)))
check('Slice and Dice builds: Premeditation as before', now(moment(60, 2, 8, spec='SubtletySlice', more=SHANKED))[0] == 'premeditation')
check('Shank at four points on a boss', now(moment(60, 4, 8))[0] == 'shank' and now(moment(60, 5, 8))[0] != 'shank', (now(moment(60, 4, 8)), now(moment(60, 5, 8))))
check('Shank at three on ordinary enemies', now(moment(60, 4, 8, kind='normal'))[0] != 'shank' and now(moment(60, 3, 8, kind='normal'))[0] == 'shank')

# With the game hiding its values, the suggestions stay the same
for points in ('false', 'true'):
    for spec in SPECS:
        n = names(follow(start(spec, HIDDEN % points))); m = names(logs[spec])
        same = next((i for i, (a, b) in enumerate(zip(n, m)) if a != b), min(len(n), len(m)))
        check('%s with values hidden (points hidden: %s)' % (spec, points), same >= min(len(n), len(m)) - 1, '%d of %d the same, then %s / %s' % (same, len(m), n[same:same + 3], m[same:same + 3]))

# A new enemy
for hidden in ('', HIDDEN % 'false'):
    tag = ' (hidden)' if hidden else ''
    lua = start('Subtlety', hidden + 'RotationGodDB = { cooldowns = "always" } ', 'normal'); lua.execute('One = Game.target Follow(12)')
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

# Immune to bleeds
def immune(spec, setup='', more=''):
    lua = start(spec, setup); lua.execute('One = Enemy("normal") One.guid = "Creature-0-1-2-3-777-0A" %s Target(One) Sim.Wait(0.2)' % more); return lua
for spec in SPECS:
    lua = immune(spec, more='One.type = 9'); log = follow(lua, 40); n = names(log); idle = max(b[1] - a[1] for a, b in zip(log, log[1:]))
    check(spec + ': no bleeds on a mechanical', not {'Garrote', 'Rupture'} & set(n) and idle < 7 and len(n) > 12, (n[:12], idle))
    lua = immune(spec, 'Game.group = true RotationGodDB = { cooldowns = "always" } ', 'One.immune = true'); n = names(follow(lua, 40))
    check(spec + ': immune: one bleed, then none, and no Vanish for it', lua.eval('Game.bleeds') == 1 and 'Vanish' not in n[2:], (lua.eval('Game.bleeds'), n))
    check(spec + ': remembered', lua.eval('RotationGodDB.noBleed[777]') is True)
lua.execute('Two = Enemy("normal") Two.guid = "Creature-0-1-2-3-777-0B" Two.immune = true Game.bleeds = 0 Target(Two) Game.combat = false Game.stealth = false Sim.Wait(6)')
follow(lua, 20); check('the next one of its kind: none at all', lua.eval('Game.bleeds') == 0)
lua.execute('Three = Enemy("normal") Three.guid = "Creature-0-1-2-3-778-0C" Target(Three) Game.combat = false Sim.Wait(12)'); check('others still get Garrote', 'Garrote' in names(follow(lua, 15)))
n = names(follow(immune('Subtlety', more='One.type = 9'), 40)); check('Subtlety without bleeds: Death Mark gets the points, no Ghostly Strike', n.count('DeathMark') >= 3 and 'Hemorrhage' in n and not {'GhostlyStrike', 'Eviscerate'} & set(n), n)
# Five points on an enemy immune to bleeds: kept when Death Mark is close
for left, want in ((1, 'DeathMark'), (3, 'DeathMark'), (4.5, 'Hemorrhage'), (7, 'Eviscerate')):
    lua = immune('Subtlety', more='One.type = 9'); lua.execute('Game.combat = true Game.stealth = false Game.cp = 5 Game.energy = 40 Game.cd[1329549] = { Sim.now, 9 } Game.cd[1325758] = { Sim.now - 10 + %s, 10 } Sim.Wait(0.1)' % left)
    check('immune, Death Mark in %s s: %s' % (left, want), lua.eval('RG.Tracker.model.noBleed and RG.Tracker.model.cp == 5') and lua.eval('RG.plan[1].key') == want[0].lower() + want[1:], lua.eval('RG.plan[1].key'))
lua = immune('Subtlety', 'RotationGodDB = { noBleed = { [777] = true } } '); check('known from an earlier day', not {'Garrote', 'Rupture'} & set(names(follow(lua, 15))))
def shield(lua): lua.execute('Press("Stealth") Sim.Wait(0.2) Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11290) Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 1) Sim.Wait(0.2)')
lua = immune('Subtlety'); shield(lua); check('immune: at once', lua.eval('RG.Tracker.model.noBleed') is True)
lua.execute('Sim.Wait(12) Sim.Fire("UNIT_COMBAT", "target", "WOUND", "", 5, 1) Sim.Wait(4)'); check('only shielded for a while: not remembered', lua.eval('not RG.Tracker.model.noBleed and next(RotationGodDB.noBleed) == nil'))
lua = immune('Subtlety'); lua.execute('Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11290) Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 4) Sim.Wait(0.2)'); check("someone else's fire doing nothing says nothing about bleeds", not lua.eval('RG.Tracker.model.noBleed'))
lua = immune('Subtlety', HIDDEN % 'false', 'One.immune = true'); follow(lua, 30); check('works with values hidden', lua.eval('Game.bleeds') == 1 and lua.eval('RG.Tracker.model.noBleed') is True, lua.eval('Game.bleeds'))
lua = immune('Subtlety', 'Game.late = true ', 'One.immune = true'); follow(lua, 30); check('the word after the cast', lua.eval('Game.bleeds') == 1 and lua.eval('RotationGodDB.noBleed[777]') is True, lua.eval('Game.bleeds'))
lua = immune('Subtlety', 'Game.silent = true ', 'One.immune = true'); follow(lua, 90); check('and gives up by itself if the game says nothing', lua.eval('Game.bleeds') <= 4, lua.eval('Game.bleeds'))
# In a raid the game tells about everybody's hits on your target
WORD = 'Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 1) Sim.Wait(0.1) Sim.Fire("UNIT_COMBAT", "target", "WOUND", "", 90, 1) '
CAST = 'Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11275) '
def bled(lua): lua.execute('Game.combat = true Game.stealth = false Game.cp = 5 Game.energy = 100 Sim.Wait(0.3) Press("Rupture") Sim.Wait(1)')
lua = immune('Subtlety'); lua.execute(CAST + 'Sim.Wait(0.41) ' + WORD + 'Sim.Wait(0.3)'); check("someone else's immune, 0.41s after your bleed: nothing", not lua.eval('RG.Tracker.model.noBleed') and lua.eval('next(RotationGodDB.noBleed) == nil'))
lua = immune('Subtlety', HIDDEN % 'false'); bled(lua); lua.execute(CAST + WORD + 'Sim.Wait(1)'); was = lua.eval('RG.Tracker.model.noBleed'); lua.execute('Sim.Wait(7)'); check('it bled before: out for a moment, never for good', was is True and not lua.eval('RG.Tracker.model.noBleed'), (was, lua.eval('RG.Tracker.model.noBleed')))
lua = immune('Subtlety', HIDDEN % 'false'); lua.execute('Game.combat = true ' + CAST + WORD + 'Sim.Wait(20)'); was = lua.eval('RG.Tracker.model.noBleed'); bled(lua); check('marked for good, then a bleed works: back on', was is True and not lua.eval('RG.Tracker.model.noBleed') and lua.eval('next(RotationGodDB.noBleed) == nil'), (was, lua.eval('RG.Tracker.model.noBleed')))
lua = start('Subtlety', HIDDEN % 'false', 'elite'); lua.execute('RotationGodDB.cooldowns = "always"'); n = []
for _ in range(6): n += names(follow(lua, 14)); lua.execute('Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 1)')
check('a raid boss with stray immunes: bleeds to the end', {'Garrote', 'Rupture'} & set(n[-25:]), n[-25:])
# A dungeon that hides who is who
HIDE = 'Game.dungeon = true Game.hide = { power=true, auras=true, cooldowns=true, guid=true } '
def pull(lua, more, s=15):
    lua.execute('Game.bleeds = 0 Game.combat = false Game.stealth = false Game.cd = {} Mob = Enemy("elite") %s Target(Mob) Sim.Wait(12)' % more); n = names(follow(lua, s)); return lua.eval('Game.bleeds')
lua = start('Subtlety', HIDE); got = [pull(lua, 'Mob.immune = true') for _ in range(4)]
check('hidden creatures: after one of a sort, no more', got == [1, 0, 0, 0], got)
for spec in ('Combat', 'CombatDaggers', 'Assassination'):
    lua = start(spec, HIDE); got = [pull(lua, 'Mob.immune = true') for _ in range(3)]; want = [1, 0, 0]
    check(spec + ', hidden creatures: one try', got == want, got)
    if spec == 'Combat': check('Combat: one is enough', got == [1, 0, 0], got)
lua = start('Combat', HIDE + 'Game.mute = true '); got = [pull(lua, 'Mob.immune = true') for _ in range(3)]; check('a strike that lands confirms it too', got == [1, 0, 0], got)
lua = start('Subtlety', HIDE); [pull(lua, 'Mob.immune = true') for _ in range(2)]
check('one level apart is the same sort', pull(lua, 'Mob.level = 59') == 0 and pull(lua, 'Mob.level = 61') == 0)
check('further apart still gets Garrote', pull(lua, 'Mob.level = 57') > 0)
lua = start('Subtlety', HIDE); pull(lua, 'Mob.immune = true'); saved = lua.eval('RotationGodDB.sorts.day'); keep = lua.eval('(function() local s = "" for k, v in pairs(RotationGodDB.sorts.seen) do for l, n in pairs(v) do s = s .. ("[%q]={[%d]={immune=%d,bled=%d,last=%q,n=%d}}"):format(k, l, n.immune, n.bled, n.last, n.n) end end return s end)()')
for day, want in ((saved, 0), ('2020-01-01', 1)):
    lua = start('Subtlety', HIDE + 'RotationGodDB = { sorts = { day = "%s", v = 2, n = 1, seen = { %s } } } ' % (day, keep)); got = pull(lua, 'Mob.immune = true'); check('after a reload, saved ' + day + ': ' + str(want), got == want, (got, keep))
lua = start('Subtlety', HIDE); pull(lua, 'Mob.immune = true'); lua.execute('Sim.Fire("ENCOUNTER_START")'); check('a boss of that sort still gets one try', pull(lua, 'Mob.immune = true') == 1)
lua = start('Subtlety', HIDE); got = [pull(lua, x) for x in ('', '', 'Mob.immune = true', 'Mob.immune = true', '')]
check('a sort where some bleed: out after the first immune one', got[0] > 0 and got[1] > 0 and got[2:] == [1, 0, 0], got)
check('report lists the sorts', 'last immune' in lua.eval('RG.Report.Text()'))
lua.execute('Game.combat = false Mob = Enemy("elite") Target(Mob) Game.energy = 100 Sim.Wait(1) Game.stealth = true Sim.Wait(0.3) Press("Garrote") Sim.Wait(2)')
check('your own bleed that works turns them back on', pull(lua, '') > 0)
# A sort where some were immune: no Ghostly Strike until a bleed held
def mixed(more='', setup=''):
    lua = start('Subtlety', HIDE + 'RotationGodDB = { cooldowns = "always" } ' + setup); pull(lua, 'Mob.immune = true'); pull(lua, 'Mob.immune = true')
    lua.execute('for _, s in pairs(RotationGodDB.sorts.seen) do for _, l in pairs(s) do l.last = "bled" end end Game.cp = 0 Game.cd = {} Game.bleeds = 0 Mob = Enemy("elite") %s Target(Mob) Game.combat = true Game.stealth = false Game.energy = 100 Sim.Wait(1.2)' % more); return lua
lua = mixed('Mob.immune = true'); check('doubt: not taken for immune, but in doubt', lua.eval('RG.Tracker.model.noBleed == false and RG.Tracker.model.bleedDoubt == true')); check('doubt: no Ghostly Strike in the row', 'GhostlyStrike' not in lua.eval('Shown()'), lua.eval('Shown()'))
n = names(follow(lua, 40)); check('doubt, immune: one Rupture, never Ghostly Strike', lua.eval('Game.bleeds') == 1 and 'Rupture' in n and not {'GhostlyStrike', 'Garrote'} & set(n), n)
lua = mixed(); n = names(follow(lua, 40)); check('doubt, bleeds: Ghostly Strike and Garrote after Rupture held', 'Rupture' in n and 'GhostlyStrike' in n[n.index('Rupture'):] and 'GhostlyStrike' not in n[:n.index('Rupture')] and 'Garrote' in n, n); check('and the doubt is gone', lua.eval('RG.Tracker.model.bleedDoubt') is False)
lua = mixed('Mob.level = 56'); check('no doubt about another sort', 'GhostlyStrike' in lua.eval('Shown()'), lua.eval('Shown()'))
lua = mixed(); lua.execute('Sim.Fire("ENCOUNTER_START") Sim.Wait(0.3)'); check('no doubt on a boss', lua.eval('RG.Tracker.model.bleedDoubt') is False)
# Ghostly Strike goes with the big cooldowns
for tag, hide in (('', ''), (' (hidden)', HIDE)):
    own = start('Subtlety', hide, 'elite'); own.execute('Game.stealth = false Game.combat = true Game.energy = 100 Sim.Wait(0.2)'); n = names(follow(own, 60)); gaps = 'Hemorrhage' in n and 'DeathMark' in n and len(n) > 15
    check('not a boss: no Ghostly Strike, and no waiting for it' + tag, 'GhostlyStrike' not in n and gaps, n)
    own = start('Subtlety', hide, 'elite'); own.execute('Game.stealth = false Game.combat = true Game.energy = 100 Sim.Wait(0.2) Press("GhostlyStrike") Game.energy = 100 Sim.Wait(1.1)')
    check('used by hand: Garrote next' + tag, own.eval('Shown()').startswith('Garrote'), own.eval('Shown()'))
    n = names(follow(start('Subtlety', hide), 60)); check('boss: Ghostly Strike' + tag, 'GhostlyStrike' in n, n)
    n = names(follow(start('Subtlety', hide + 'RotationGodDB = { cooldowns = "never" } '), 60)); check('never: not on a boss either' + tag, 'GhostlyStrike' not in n, n)
# Vanish only when Ghostly Strike can't set up the Garrote
def gap(more):
    own = start('Subtlety', 'Game.group = true ', 'worldboss'); own.execute('Game.stealth = false Game.combat = true Game.cp = 2 Game.energy = 100 Game.cd[14183], Game.cd[1329549], Game.cd[14185], Game.cd[1259799] = { Sim.now, 90 }, { Sim.now, 90 }, { Sim.now, 900 }, { Sim.now, 900 } %s Sim.Wait(2)' % more); return own.eval('Shown()')
now = gap(''); check('Ghostly Strike ready: that, not Vanish', now.startswith('GhostlyStrike') and 'Vanish' not in now, now)
now = gap('Game.cd[14278] = { Sim.now, 20 }'); check('on cooldown: Vanish', now.startswith('Vanish'), now)
now = gap('Game.cd[14278] = { Sim.now, 20 } Game.buffs[1329326] = Sim.now + 7'); check('its effect is up: Garrote, no Vanish', now.startswith('Garrote') and 'Vanish' not in now, now)
# Garrote follows Ghostly Strike, always (a raid log: its seven seconds ran out on Death Mark and Hemorrhage)
SLOW = 'function Lazy(seconds, lag) local stop, log, since, was = Sim.now + seconds, {}, 0, nil while Sim.now < stop do Sim.Wait(0.1) local f = RG.plan and RG.plan[1] local go = f and f.wait < 0.05 and f.key or nil if go ~= was then was, since = go, Sim.now end if go and Sim.now - since >= lag - 0.001 then local n = Shown():match("^%S+") local s = Spells[n] if (s.free or Game.gcd <= Sim.now) and Game.energy >= (Costs[s.id] or 0) then Press(n) log[#log + 1] = { n, Sim.now } was = nil end end end return log end'
def after(log): return [[n for n in log[i + 1:]][:next((k for k, n in enumerate(log[i + 1:]) if n == 'Garrote'), 99) + 1] for i, x in enumerate(log) if x == 'GhostlyStrike']
for tag, hide in (('', ''), (' (hidden)', HIDE)):
    for lag in (0, 0.5, 1.0):
        own = start('Subtlety', hide + 'Game.group = true ', 'worldboss'); own.execute(SLOW); n = [own.eval('L[%d][1]' % (i + 1)) for i in range(own.execute('L = Lazy(150, %s) return #L' % lag))]
        g = after(n)[:-1]; check('Garrote after each Ghostly Strike, %ss late%s' % (lag, tag), len(g) >= 3 and all(x[-1] == 'Garrote' and set(x[:-1]) <= {'Shank'} for x in g), g)
    own = start('Subtlety', hide + 'Game.group = true ', 'worldboss')
    own.execute('Game.stealth = false Game.combat = true Game.cp = 4 Game.energy = 100 Game.cd[1325758] = { Sim.now, 10 } Sim.Wait(0.2) Press("GhostlyStrike") Sim.Wait(1.1)')
    check('at five points too' + tag, own.eval('Game.cp') == 5 and own.eval('Shown()').startswith('Garrote'), own.eval('Shown()'))
    own.execute('Game.energy = 27 Game.cd[1325758] = nil Game.cd[1329549] = { Sim.now, 90 } Sim.Wait(0.1)'); check('energy is kept for it, no Death Mark' + tag, own.eval('Shown()').startswith('Garrote'), own.eval('Shown()'))
    own = start('Subtlety', hide + 'Game.group = true ', 'worldboss'); own.execute('Game.stealth = false Game.combat = true Game.cp = 1 Game.energy = 100 Sim.Wait(0.2) Press("GhostlyStrike", true) Game.energy = 100 Sim.Wait(1.5)')
    check('Ghostly Strike missed: no Garrote asked for' + tag, 'Garrote' != own.eval('Shown()').split()[0], own.eval('Shown()'))
    own = start('Subtlety', hide + 'Game.group = true C_Spell.IsSpellUsable = (function(f) return function(id) if id == 11290 and not Spells.Garrote.need() then return false, false end return f(id) end end)(C_Spell.IsSpellUsable) ', 'worldboss')
    own.execute('Game.stealth = false Game.combat = true Game.cp = 1 Game.energy = 100 Sim.Wait(0.2) Press("GhostlyStrike") Game.energy = 100 Sim.Wait(1.1) Press("Garrote", true) Game.buffs[1329326] = nil Game.energy = 100 Sim.Wait(1.5)')
    check('that Garrote missed: on with the rest' + tag, 'Garrote' != own.eval('Shown()').split()[0], own.eval('Shown()'))
# Bosses are remembered by room
ROOM = 'Game.room = "Hall" IsInInstance = function() return true, "party" end UnitIsBossMob = function() return false end GetSubZoneText = function() return Game.room end UnitExists = (function(e) return function(x) if x:find("^boss") then return false end return e(x) end end)(UnitExists) C_InstanceEncounter = nil '
def again(room, level=60): room.execute('Game.combat = false Game.cd = {} Mob = Enemy("elite") Mob.level = %d Target(Mob) Game.stealth = true Sim.Wait(8)' % level); return 'Premeditation' in room.eval('Shown()')
room = start('Subtlety', HIDE + ROOM, 'elite'); room.execute('Game.target.level = 60'); check('first time: an ordinary elite before the pull', not again(room))
room.execute('Game.stealth = false Game.combat = true Sim.Fire("ENCOUNTER_START", 1) Sim.Wait(1) Target(Enemy("elite")) Game.target.level = 58 Sim.Wait(1)'); check('one boss learned, not its helpers', room.eval('(function() local n = 0 for k in pairs(RotationGodDB.bosses) do n = n + 1 end return n end)()') == 1)
room.execute('Sim.Fire("ENCOUNTER_END", 1)'); check('next time: Premeditation first', again(room))
check('not on another level', not again(room, 58)); room.execute('Game.room = "Stairs"'); check('nor in another room', not again(room))
check('report lists it', 'boss remembered: ' in room.eval('RG.Report.Text()'))
room.execute('Game.combat = true Sim.Fire("ENCOUNTER_START", 1) Game.target.kind = "normal" Sim.Wait(6) Target(Enemy("elite")) Sim.Wait(1)'); check('a target picked long after the start is not learned', room.eval('(function() local n = 0 for k in pairs(RotationGodDB.bosses) do n = n + 1 end return n end)()') == 1)
# A boss fight the game never calls over, and helpers in one
def foe(room, level, fight=True): room.execute('Mob = Enemy("elite") Mob.level = %d Target(Mob) Game.stealth = false Game.combat = %s Sim.Wait(1)' % (level, 'true' if fight else 'false')); return room.eval('RG.Tracker.model.big')
for how, begin in (('event', 'Sim.Fire("ENCOUNTER_START", 1)'), ('asked', 'C_InstanceEncounter = { IsEncounterInProgress = function() return true end } Sim.Fire("ENCOUNTER_START", 1)')):
    room = start('Subtlety', HIDE + ROOM, 'elite'); foe(room, 58, False); room.execute(begin); tag = ' (' + how + ')'
    check('the boss counts' + tag, foe(room, 58) is True)
    check('a lower helper does not' + tag, foe(room, 57) is False and foe(room, 55) is False and foe(room, 58) is True)
    room.execute('Game.combat = false Sim.Wait(3) Game.combat = true Sim.Wait(1)'); check('a Vanish keeps it a boss' + tag, room.eval('RG.Tracker.model.big') is True)
    room.execute('Game.combat = false Sim.Wait(8)'); check('trash after the fight does not, whatever its level' + tag, not any(foe(room, l) for l in (55, 58, 60)))
    check('report says so' + tag, 'long after: 1' in room.eval('RG.Report.Text()'))
    room.execute('Game.combat = false Sim.Wait(1) Sim.Fire("ENCOUNTER_START", 2)'); check('the next boss counts again' + tag, foe(room, 60) is True)
room = start('Subtlety', HIDE + ROOM, 'elite'); foe(room, 58, False); room.execute('Sim.Fire("ENCOUNTER_START", 1)'); foe(room, 58); foe(room, 61); check('a higher one takes over from a helper hit first', foe(room, 58) is False and foe(room, 61) is True)
room = start('Subtlety', HIDE + ROOM, 'elite'); room.execute('Game.target.level = 60 Game.stealth = false Game.combat = true Sim.Fire("ENCOUNTER_START", 1) Sim.Wait(1) Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 0)'); check('after a wipe: Premeditation again', again(room))
room.execute('Sim.Fire("ENCOUNTER_START", 1) Game.stealth = false Game.combat = true Sim.Wait(1) Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 1)'); check('after the kill: not on trash like it', not again(room))
room.execute('Sim.Fire("PLAYER_ENTERING_WORLD")'); check('next run: again', again(room))
room = start('Subtlety', HIDE + ROOM + 'UnitAffectingCombat = function(u) if u == "party2" then return Game.ally or false end return u == "player" and Game.combat or false end ', 'elite'); foe(room, 58, False); room.execute('Sim.Fire("ENCOUNTER_START", 1)'); foe(room, 58)
room.execute('Game.ally = true Game.combat = false Sim.Wait(10)'); check('your group still fights: still a boss', room.eval('RG.Tracker.model.big') is True)
# Ordinary elites taken for a boss: one pull without a boss fight puts it right, for good
def strike(room, level, more='', s=7): room.execute('Game.combat = false Game.stealth = false Game.cd = {} Mob = Enemy("elite") Mob.level = %d Target(Mob) Sim.Wait(1) Game.energy = 100 Press("Hemorrhage") Game.combat = true %s Sim.Wait(%d)' % (level, more, s))
def spots(room): return dict(room.eval('RotationGodDB.bosses').items())
room = start('Subtlety', HIDE + ROOM, 'elite'); room.execute('Game.target.level = 60 Game.combat = true Sim.Fire("ENCOUNTER_START", 1) Sim.Wait(1) Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 0)'); check('trash targeted as the boss fight begins is learned', again(room), spots(room))
strike(room, 60, 'Mob.dead = true Target(nil)'); check('one pull later it is not, even if it died at once', not again(room), spots(room))
room.execute('Game.combat = true Sim.Fire("ENCOUNTER_START", 1) Sim.Wait(1) Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 0)'); check('and is not learned again', not again(room), spots(room))
check('report lists it as not a boss', 'looked like a boss, was not' in room.eval('RG.Report.Text()'))
room = start('Subtlety', HIDE + ROOM, 'elite'); room.execute('Game.target.level = 60 Game.combat = true Sim.Fire("ENCOUNTER_START", 1) Sim.Wait(1) Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 0)')
strike(room, 60, 'Sim.Wait(1) Sim.Fire("ENCOUNTER_START", 1)', 20); room.execute('Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 0)'); check('the real boss stays one', again(room), spots(room))
room.execute('Game.combat = true Sim.Fire("PLAYER_ENTERING_WORLD") Mob = Enemy("elite") Mob.level = 60 Target(Mob) Game.stealth = false Game.energy = 100 Sim.Wait(1) Press("Hemorrhage") Sim.Wait(8)'); check('also after a reload in the middle of it', again(room), spots(room))
room = start('Subtlety', HIDE + ROOM, 'elite'); check('two levels up: likely', again(room, 62)); strike(room, 62); check('until one was only trash', not again(room, 62), spots(room))
room = start('Subtlety', 'RotationGodDB = { bosses = { ["a:1:Gauntlet"] = true, ["a:2:Gauntlet"] = true, ["b:1:Gauntlet"] = true, ["a:1:Vault"] = true, ["b:1:Vault"] = true } } '); check('old memory: only the crowded room starts over', set(spots(room)) == {'a:1:Vault', 'b:1:Vault'}, spots(room))
# The game claims a boss fight on every pull: right after a reload, five pulls of ordinary elites, played for real
CLAIMS = 'C_InstanceEncounter = { IsEncounterInProgress = function() return true end } IsEncounterInProgress = C_InstanceEncounter.IsEncounterInProgress '
room = start('Subtlety', HIDE + ROOM + CLAIMS, 'elite'); check('after a reload, trash is trash', not any(foe(room, l) for l in (57, 55, 60, 58, 57)))
check('report shows the false claim', 'boss fight false, game claims one true' in room.eval('RG.Report.Text()'))
for spec in ('Subtlety', 'Combat', 'Assassination'):
    n = names(follow(start(spec, HIDE + ROOM + CLAIMS + 'Game.group = true ', 'elite'), 45)); check('none suggested on it: ' + spec, not {'BladeFlurry', 'AdrenalineRush', 'Vanish', 'Preparation', 'EluneLight', 'ColdBlood', 'Premeditation'} & set(n) and len(n) > 10, n)
# Before the pull
def before(level, where='party', kind='elite', more=''):
    lua = start('Subtlety', 'IsInInstance = function() return true, "%s" end UnitIsBossMob = function() return false end %s' % (where, more), kind); lua.execute('Game.target.level = %d Game.stealth = true Sim.Wait(0.5)' % level); return lua.eval('Shown()')
check('likely boss: Premeditation first', 'Premeditation' in before(62) and 'Premeditation' in before(-1, 'raid'), before(62))
check('not on trash, outside, or when you said never', not any('Premeditation' in x for x in (before(61), before(62, 'none'), before(62, kind='normal'), before(62, more='RotationGodDB = { cooldowns = "never" } '))))
check('report says what was heard', 'bleed on a hidden creature: IMMUNE' in lua.eval('RG.Report.Text()'), lua.eval('RG.Report.Text()')[-900:])
lua = immune('Subtlety'); lua.execute('Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11290) Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 0) Sim.Wait(0.2)'); check('immune without a school counts', lua.eval('RG.Tracker.model.noBleed') is True)
check('report counts them', 'Immune to bleeds: noticed 1 times, 0 creatures' in lua.eval('RG.Report.Text()'))
# Settings
lua = start('Combat', kind='normal'); n = names(follow(lua, 30)); check('no big cooldowns on ordinary enemies', not {'BladeFlurry', 'AdrenalineRush', 'Vanish'} & set(n))
BIG = {'BladeFlurry', 'AdrenalineRush', 'Vanish', 'Preparation', 'EluneLight', 'ColdBlood', 'Premeditation'}
for spec in SPECS:
    n = names(follow(start(spec, 'Game.group = true ', 'elite'), 45)); check(spec + ': none on elites, in a group either', not BIG & set(n) and len(n) > 15, BIG & set(n))
n = names(follow(start('Combat', 'Game.group = true ', 'boss'), 45)); check('dungeon boss, an elite to the game: all of them', {'BladeFlurry', 'AdrenalineRush', 'Vanish'} <= set(n), n)
lua = start('Combat', 'RotationGodDB = { cooldowns = "elite" } ', 'elite'); check('the old Elites setting becomes Bosses', lua.eval('RG.db.cooldowns') == 'boss' and 'BladeFlurry' not in names(follow(lua, 30)))
FRAMES = 'Game.bossUnit = true local e, u = UnitExists, UnitIsUnit UnitExists = function(x) if x == "boss1" then return Game.bossUnit end return e(x) end UnitIsUnit = function(a, b) if b == "boss1" then if Game.same == "hidden" then return Hidden(true) end return Game.same end return u and u(a, b) end '
def big(lua): lua.execute('Sim.Wait(0.3)'); return lua.eval('RG.Tracker.model.big')
lua = start('Combat', FRAMES + 'Game.same = true UnitIsBossMob = nil ', 'elite'); check('boss frame: a boss without the boss check', big(lua) is True)
lua.execute('Game.same = false'); check('an add beside the boss is not one', big(lua) is False)
lua.execute('Game.same = "hidden"'); check('hidden, no encounter: not a boss', big(lua) is False)
lua.execute('Sim.Fire("ENCOUNTER_START", 1)'); check('hidden, in an encounter: an elite counts', big(lua) is True)
lua.execute('Sim.Fire("ENCOUNTER_END", 1)'); check('and stops when it ends', big(lua) is False)
NOFRAMES = 'local e = UnitExists UnitExists = function(x) if x:find("^boss") then return false end return e(x) end UnitIsBossMob = function() return false end C_InstanceEncounter = { IsEncounterInProgress = function() return Game.encounter or false end } '
two = start('Combat', NOFRAMES, 'elite'); check('an elite nobody marks: not a boss', big(two) is False)
two.execute('Game.encounter = true'); check('the game only claims a boss fight: not a boss', big(two) is False)
two.execute('Sim.Fire("ENCOUNTER_START", 1)'); check('it announces one: a boss', big(two) is True)
check('and gets the big ones', 'AdrenalineRush' in names(follow(two, 30)))
two.execute('Sim.Fire("ENCOUNTER_END", 1, "x", 1, 5, 1)'); check('over when the fight is', big(two) is False)
two.execute('Game.target.kind = "normal" Sim.Fire("ENCOUNTER_START", 1)'); check('ordinary helpers never count', big(two) is False)
check('report lists the elites', 'elite level 60, boss check false, boss fight true, game claims one true, boss frame false: encounter' in two.eval('RG.Report.Text()'), two.eval('RG.Report.Text()')[-600:])
two = start('Combat', NOFRAMES + 'C_InstanceEncounter = nil ', 'elite'); two.execute('Sim.Fire("ENCOUNTER_START", 1)'); check('or announces one', big(two) is True and 'announced: 1' in two.eval('RG.Report.Text()'))
check('report says how bosses were noticed', 'Bosses noticed, and by what: boss frame 1' in lua.eval('RG.Report.Text()'))
lua = start('Combat', 'RotationGodDB = { cooldowns = "always" } ', 'normal'); check('unless you ask', 'BladeFlurry' in names(follow(lua, 30)))
lua = start('Combat', 'RotationGodDB = { cooldowns = "never" } '); check('or never', 'BladeFlurry' not in names(follow(lua, 30)))
lua = start('Combat'); check('no Vanish alone', 'Vanish' not in C); lua = start('Combat', 'Game.group = true '); check('Vanish in a group', 'Vanish' in names(follow(lua, 45)))
lua = start('Combat', 'RotationGodDB = { stealth = false } '); check('without Stealth', 'Stealth' not in lua.eval('Shown()'))
for k in (0, 3, 6):
    lua.execute('RG.Set("upcoming", %d) Sim.Wait(0.2)' % k); check('%d upcoming' % k, lua.eval('#RG.plan') == k + 1)
lua.execute('RG.Set("upcoming", 3)')
check('hidden without a target', not (lua.execute('Target(nil) Sim.Wait(0.2)') or lua.eval('RG.bar:IsShown()')))
lua.execute('Fr = Enemy() Fr.friend = true Target(Fr) Sim.Wait(0.2)'); check('hidden on a friend', not lua.eval('RG.bar:IsShown()'))
lua = H.boot('Game.class = { "Priest", "PRIEST", 5 }'); lua.execute('Sim.Wait(0.3) RotationGodMinimapButton:Click()'); check('other classes: no errors, settings open', lua.eval('RotationGodSettings:IsShown()'))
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

# Shank never wastes energy, and an icon on cooldown says how long
for spec in SPECS:
    lua = start(spec, 'Game.waste = 0 Game.shanks = 0 '); lua.execute("""local run = Spells.Shank.run Spells.Shank.run = function(...) local gain = 25 + 3 * (Game.talents[1329284] or 0) Game.shanks = Game.shanks + 1 Game.waste = math.max(Game.waste, Game.energy + gain - Game.max) return run(...) end""")
    follow(lua, 60); check(spec + ': Shank used, nothing lost', lua.eval('Game.shanks > 3 and Game.waste <= 1'), (lua.eval('Game.shanks'), lua.eval('Game.waste')))
lua = start('Combat', 'RotationGodDB = { upcoming = 6 } '); lua.execute('Press("Shank") Game.energy = 40 Sim.Wait(0.3) at = nil for i, p in ipairs(RG.plan) do if p.key == "shank" then at = i end end if at then ready = RG.plan[at].ready end')
check('Shank on cooldown shows its seconds', lua.eval('at ~= nil and at > 1 and ready > 5 and ready < 8'), (lua.eval('at'), lua.eval('ready')))

for hidden in ('', HIDDEN % 'false'):
    for slow in (0, 1.5):
        tag = '%s, %.1fs longer than known' % (' hidden' if hidden else '', slow)
        lua = start('Combat', hidden + 'RotationGodDB = { upcoming = 6 } Game.slow = %s ' % slow); lua.execute('''Press("Shank") early, late, number, big = 0, 0, 0, 0
            for _ = 1, 240 do Sim.Wait(0.05) Game.energy = 40
                local left = Game.cd[1329549][1] + Game.cd[1329549][2] - Sim.now
                for i, p in ipairs(RG.plan or {}) do if p.key == "shank" then
                    local f = RG.icons[i]
                    local text = f.wait:GetText() or ""
                    if left > 0.25 and text == "" then early = math.max(early, left) end
                    if left < -0.35 and text ~= "" then late = math.max(late, -left) end
                break end end
            end''')
        check('Shank says ready when it is' + tag, lua.eval('early == 0 and late == 0'), (lua.eval('early'), lua.eval('late')))
for hidden in ('', HIDDEN % 'false'):
    lua = start('Combat', hidden + 'Learn("ColdBlood") '); lua.execute('Press("Stealth") Press("Garrote") Sim.Wait(2) Game.cp = 3 Game.energy = 60 Press("SliceAndDice") Sim.Wait(1.1) Game.cp = 5 Game.energy = 30 Press("ColdBlood") seen, after = 0, nil for _ = 1, 40 do Sim.Wait(0.05) Game.cp = 5 Game.energy = 30 for _, p in ipairs(RG.plan) do if p.key == "coldBlood" then seen = seen + 1 end end end first = RG.plan[1].key')
    check('Cold Blood is not suggested again while it waits' + (' (hidden)' if hidden else ''), lua.eval('seen') == 0 and 'Eviscerate' in lua.eval('Shown()'), (lua.eval('seen'), lua.eval('Shown()')))
    lua.execute('Game.energy = 60 Press("Eviscerate") Sim.Wait(3)'); left = lua.eval('RG.Engine.Wait(RG.Tracker.model, "coldBlood")')
    check('and its cooldown counts from the strike' + (' (hidden)' if hidden else ''), 176 < left < 178, left)
lua = start('Combat', (HIDDEN % 'false') + 'Learn("ColdBlood") '); lua.execute('Press("Stealth") Press("Garrote") Sim.Wait(2) Game.cp = 3 Game.energy = 60 Press("SliceAndDice") Sim.Wait(1.1) Game.cp = 1 Game.energy = 100 Press("ColdBlood") Press("SinisterStrike") Sim.Wait(1.2) Game.energy = 45 Sim.Wait(0.2)')
check('Cold Blood spent on Sinister Strike: no early Eviscerate', lua.eval('RG.Engine.Buff(RG.Tracker.model, "coldBlood")') == 0 and lua.eval('RG.plan[1].key') != 'eviscerate', lua.eval('Shown()'))
lua = start('Combat', HIDDEN % 'false'); lua.execute('Press("Stealth") Press("Garrote") Sim.Wait(2) Game.held[13750] = true Sim.Wait(0.3) Game.held[13750] = nil Sim.Wait(0.05) Game.energy = 100 Press("SinisterStrike") Sim.Wait(0.5)')
check('an ability on hold for a moment is not put on cooldown by a strike', lua.eval('RG.Engine.Wait(RG.Tracker.model, "adrenalineRush")') == 0 or lua.eval('(function() Sim.Wait(1) return RG.Engine.Wait(RG.Tracker.model, "adrenalineRush") end)()') == 0, lua.eval('RG.Engine.Wait(RG.Tracker.model, "adrenalineRush")'))
# Talents: every build is legal, and from level 10 on the advice reaches it with every step allowed by the game's rules
lua = start('Combat')
check('every build has 51 points', lua.eval("""(function() for _, b in ipairs(RG.class.builds) do local n = 0 for d in b.points:gmatch("%d") do n = n + d end if n ~= 51 then return false end end return #RG.class.builds == 7 end)()"""))
check('the trees match the talents the addon reads', lua.eval("""(function() local n = 0 for t, tree in ipairs(RG.class.talentTrees) do for _, x in ipairs(tree) do n = n + 1 if not RG.class.talents[x.id] or RG.class.talents[x.id][2] ~= t then return false end end end return n == 54 end)()"""))
bad = lua.eval("""(function()
    for _, b in ipairs(RG.class.builds) do
        local have = {}
        for step = 1, 51 do
            local _, id = RG.Talents.Next(have, b, 1)
            if not id then return b.id .. " stops at " .. step end
            for _, tree in ipairs(RG.class.talentTrees) do for _, x in ipairs(tree) do if x.id == id then
                local above = 0 for _, y in ipairs(tree) do if y.row < x.row then above = above + (have[y.id] or 0) end if y.id == x.needs and (have[y.id] or 0) < y.max then return b.id .. " needs" end end
                if above < 5 * x.row or (have[id] or 0) >= x.max then return b.id .. " rule at " .. step end
            end end end
            have[id] = (have[id] or 0) + 1
        end
        if select(2, RG.Talents.Next(have, b, 1)) then return b.id .. " goes past 51" end
    end
    return "" end)()""")
check('every step of every build is allowed', bad == '', bad)
def say(lua): return lua.eval('(RG.Talents.Say(RG.Talents.Advice()))')
check('closest build found', lua.eval('RG.Talents.Advice().build.id') == 'sinister' and say(lua) == 'Your talents match this build.', say(lua))
lua.execute('RG.db.build = "deathmark" RG.Set("spec", 3)'); check('another spec: respec suggested', say(lua).startswith('Respec suggested: ') and lua.eval('RG.Talents.Advice().respec'), say(lua))
wrong = lua.eval('RG.Talents.Advice().wrong'); check('and counts the points', '%d points outside' % wrong in say(lua) and wrong > 30, (wrong, say(lua)))
lua.execute('RG.db.build = "backstab" RG.Set("spec", 2) RG.Set("spec", 0)'); check('without a pick it never suggests a respec', not lua.eval('RG.Talents.Advice().respec'))
lua = start('Combat', 'Build("00530320201-3200132202012") Game.free = 13 RotationGodDB = { spec = 2, build = "sinister" } ')
check('free points: says how many and where', say(lua).startswith('13 points to spend, next: '), say(lua))
lua.execute('OpenTalents()'); m = dict((x[:-2], int(x[-2:])) for x in lua.eval('Marks()').split()) if lua.eval('Marks()') else {}
check('marked on the talents page', sum(v for v in m.values()) == 13 and all(v > 0 for v in m.values()), lua.eval('Marks()'))
lua.execute('Game.talents[1329284] = 1 Game.free = 12 Sim.Fire("TRAIT_NODE_CHANGED") Sim.Wait(0.3)')
check('and follows each click', sum(int(x[-1]) for x in lua.eval('Marks()').split()) <= 12, lua.eval('Marks()'))
lua.execute('PlayerSpellsFrame.TalentsFrame.inspecting = true Sim.Fire("TRAIT_NODE_CHANGED") Sim.Wait(0.3)'); check('nothing on another player', lua.eval('Marks()') == '')
lua.execute('PlayerSpellsFrame.TalentsFrame.inspecting = false Game.free = 0 Game.talents[1329284] = nil PlayerSpellsFrame.TalentsFrame.config = 8 Game.second = { [16511] = 1 } RG.db.build = "sinister" Sim.Wait(0.3)')
check('the second spec tab is judged on its own', lua.eval('Marks()') == '16511-1', lua.eval('Marks()'))
lua = start('Combat', 'Build("") RotationGodDB = {} '); check('no points yet', 'Pick a spec' in say(lua), say(lua))
lua = H.boot('Combat() C_Traits = nil '); check('unreadable talents say so', "can't be read" in say(lua) and not lua.execute('RotationGodMinimapButton:Click()'), say(lua))
lua = H.boot('Game.class = { "Priest", "PRIEST", 5 }'); lua.execute('PlayerSpellsFrame = { TalentsFrame = CreateFrame("Frame") } Sim.Fire("ADDON_LOADED", "Blizzard_PlayerSpells") RotationGodMinimapButton:Click()'); check('other classes: no talent advice', lua.eval('RotationGodTalentMarks == nil'))
lua = start('Combat'); lua.execute('RotationGodMinimapButton:Click() RG.Set("spec", 2)')
seen = lua.eval("""(function() local n = {} for _, f in ipairs(Sim.frames) do if f.label and f._shown and f._parent._shown and ({ ["Sinister Strike"] = 1, Venom = 1, Mutilate = 1, ["Death Mark"] = 1 })[f.label:GetText()] then n[#n + 1] = f.label:GetText() end end return table.concat(n, ",") end)()""")
check('settings: only the picked spec shows its builds', set(seen.split(',')) == {'Sinister Strike', 'Venom'}, seen)

# The Pick Lock button. PRESS does what the game's own secure button does with the attributes.
LOCKS = """
Game.known[1804] = "Pick Lock" Game.items[5060] = 1 Sim.did = {} Game.bags = { [0] = {}, [1] = {} } LOCKED = "Locked"
C_Container = { GetContainerNumSlots = function(b) return Game.bags[b] and 16 or 0 end, GetContainerItemID = function(b, s) local i = Game.bags[b] and Game.bags[b][s] return i and i.id end }
local instant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(id) if id > 4000 then return id, "", "", "", 136000 + id % 7, id == 5140 and 5 or 15, 0 end return instant(id) end
C_TooltipInfo = { GetBagItem = function(b, s) local i = Game.bags[b][s] if not i then return end local l = { { leftText = "Box" } } if i.shut then l[2] = { leftText = "Locked", leftColor = { r = 1, g = .13, b = .13 } } l[3] = { leftText = "Requires Lockpicking (" .. (i.need or 1) .. ")", leftColor = i.hard and { r = 1, g = .13, b = .13 } or { r = 1, g = 1, b = 1 } } end return { lines = l } end }
C_PlayerInteractionManager = { IsInteractingWithNpcOfType = function(k) return Game.talk == k end }
function InCombatLockdown() return Sim.fight or false end
function GameTooltip:SetBagItem(b, s) assert(Game.bags[b][s]) end function GameTooltip:SetText() end
function Press(dragging)
    local b = RotationGodPickLock if not b or not b._shown then return "hidden" end
    b._scripts.PreClick(b) if not b._shown then return "hidden" end
    local a = b._attr assert(a.useOnKeyDown == false)
    if a.type == "spell" then assert(a.spell == 1804 and a["target-bag"] and a["target-slot"]) return "pick " .. a["target-bag"] .. " " .. a["target-slot"] elseif a.type == "item" then assert(not a["target-slot"]) return "use " .. a.item end return "nothing"
end
function Look() local b = RotationGodPickLock return b and b._shown and b.title:GetText() .. ": " .. b.say:GetText() or "" end
function Put(b, s, id, shut, hard) Game.bags[b][s] = id and { id = id, shut = shut, hard = hard } or nil Sim.Fire("BAG_UPDATE_DELAYED") Sim.Wait(0.3) end
"""
def bags(more='', game='rogue', spec='Combat'): lua = H.boot(spec + '() ' + LOCKS + more, game); lua.execute('Sim.Wait(1)'); return lua
b = bags(); check('no boxes: no button', b.eval('Look()') == '', b.eval('Look()'))
b.execute('Put(0, 3, 4100, false)'); check('ordinary item: no button', b.eval('Look()') == '')
b.execute('Put(1, 5, 4632, true)'); check('a locked box: button', b.eval('Look()') == 'Pick Lock: 1 box', b.eval('Look()')); check('click picks that box', b.eval('Press()') == 'pick 1 5', b.eval('Press()'))
b.execute('Sim.Fire("UNIT_SPELLCAST_START", "player", "g", 1804)'); check('while picking: says so, clicks do nothing', b.eval('Look()') == 'Picking...: 1 box' and b.eval('Press()') == 'nothing', b.eval('Look()'))
b.execute('Put(1, 7, 4633, true) Game.bags[1][5].shut = false Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 1804) Sim.Fire("UNIT_SPELLCAST_STOP", "player", "g", 1804) Sim.Wait(0.5)'); check('picked: opens that one next', b.eval('Look()') == 'Open: 2 boxes' and b.eval('Press()') == 'use 1 5', (b.eval('Look()'), b.eval('Press()')))
b.execute('Put(1, 5)'); check('opened: on to the next', b.eval('Press()') == 'pick 1 7', b.eval('Press()'))
b.execute('Game.bags[0][9], Game.bags[1][7] = Game.bags[1][7], nil'); check('moved in the bag right before the click: finds it', b.eval('Press()') == 'pick 0 9')
b.execute('Game.bags[0][9] = nil Game.bags[0][8] = { id = 4100 }'); check('gone right before the click: nothing is used', b.eval('Press()') == 'hidden')
for kind, name in ((5, 'shop'), (8, 'bank'), (17, 'mail'), (21, 'auction'), (1, 'trade'), (10, 'guild bank')):
    for shut in ('true', 'false'):
        b = bags('RotationGodDB = { boxes = { [4632] = true } } '); b.execute('Put(1, 5, 4632, %s)' % shut); was = b.eval('Press()'); b.execute('Game.talk = %d' % kind); check('%s: a click never uses the box (%s)' % (name, shut), was != 'hidden' and b.eval('Press()') == 'hidden', was)
        b.execute('Sim.Fire("PLAYER_INTERACTION_MANAGER_FRAME_HIDE", %d) Game.talk = nil Sim.Wait(0.3)' % kind); check('%s closed: back (%s)' % (name, shut), b.eval('Press()') == was)
b = bags(); b.execute('Put(1, 5, 4632, true) Sim.Fire("PLAYER_REGEN_DISABLED") Sim.fight = true Sim.Wait(1) Put(1, 6, 4633, true) RG.Layout() RG.Set("size", 60)'); check('fight: hidden, nothing touched', b.eval('Look()') == '')
b.execute('Sim.fight = false Sim.Fire("PLAYER_REGEN_ENABLED") Sim.Wait(0.3)'); check('after it: back', b.eval('Look()') == 'Pick Lock: 2 boxes', b.eval('Look()'))
b = bags(); b.execute('Put(1, 5, 4638, true, true)'); check('skill too low: no button', b.eval('Look()') == '')
b.execute('Put(1, 6, 4632, true)'); check('counts only what you can pick', b.eval('Look()') == 'Pick Lock: 1 box' and b.eval('Press()') == 'pick 1 6')
b = bags('Game.items[5060] = 0 '); b.execute('Put(1, 5, 4632, true)'); check("no Thieves' Tools: says so", b.eval('Look()') == "Pick Lock: No Thieves' Tools" and b.eval('Press()') == 'nothing', b.eval('Look()'))
b = bags('Game.known[1804] = nil '); b.execute('Put(1, 5, 4632, true)'); check('Pick Lock not learned: no button', b.eval('Look()') == '')
b = bags(); b.execute('Put(1, 5, 4632, true) RG.Set("locks", false)'); check('switched off: gone', b.eval('Look()') == ''); b.execute('RG.Set("locks", true)'); check('and on again', b.eval('Look()') != '')
b = bags(); b.execute('RG.Set("unbox", false) Put(1, 5, 4632, true) Put(1, 6, 4632, true) Put(1, 7, 4633, true)'); did = []
for slot in (5, 6, 7):
    did.append((b.eval('Look()'), b.eval('Press()')))
    b.execute('Sim.Fire("UNIT_SPELLCAST_START", "player", "g", 1804) Game.bags[1][%d].shut = false Sim.Fire("UNIT_SPELLCAST_SUCCEEDED", "player", "g", 1804) Sim.Fire("UNIT_SPELLCAST_STOP", "player", "g", 1804) Sim.Wait(0.5)' % slot)
check('pick only: box after box, none opened', did == [('Pick Lock: 3 boxes', 'pick 1 5'), ('Pick Lock: 2 boxes', 'pick 1 6'), ('Pick Lock: 1 box', 'pick 1 7')], did)
check('pick only, all picked: gone', b.eval('Look()') == '' and b.eval('Press()') == 'hidden', b.eval('Look()'))
b.execute('RG.Set("unbox", true) Sim.Wait(0.3)'); check('opening back on: offers them', b.eval('Look()') == 'Open: 3 boxes' and b.eval('Press()') == 'use 1 5', b.eval('Look()'))
b.execute('RG.Set("unbox", false)'); check('switched off while it says Open: a click opens nothing', b.eval('Press()') == 'hidden', b.eval('Press()'))
b = bags(); b.execute('RotationGodMinimapButton:Click()'); check('settings open: something to drag', b.eval('Look()') == 'Pick Lock: Nothing locked' and b.eval('Press()') == 'nothing', b.eval('Look()')); b.execute('RotationGodMinimapButton:Click()'); check('and gone with them', b.eval('Look()') == '')
b = bags(); b.execute('Put(1, 5, 4632, true) local p = RotationGodPickLock p.StopMovingOrSizing = function(s) s:ClearAllPoints() s:SetPoint("TOPLEFT", UIParent, "CENTER", 100, 50) end p._scripts.OnDragStart(p) p._scripts.OnDragStop(p)'); check('letting go after a drag is no click', b.eval('Press()') == 'nothing')
b.execute('Sim.Wait(0.4)'); check('stays where it was dragged', b.eval('Press()') == 'pick 1 5' and tuple(b.eval('RG.db.pickAt').values()) == (100, 50)); b.execute('RG.ResetPlace()'); check('reset puts it back', b.eval('RG.db.pickAt') is None)
b = bags(); b.execute('local tip = C_TooltipInfo.GetBagItem C_TooltipInfo.GetBagItem = function(...) local d = tip(...) if d then for _, l in ipairs(d.lines) do l.leftText = Hidden(l.leftText) end end return d end Put(1, 5, 4632, true)'); check('hidden tooltips: no errors, no button', b.eval('Look()') == '')
for grow in ('RIGHT', 'LEFT', 'UP', 'DOWN'):
    b = bags(); b.execute('Put(1, 5, 4632, true) RG.Set("grow", "%s") RotationGodMinimapButton:Click() RotationGodMinimapButton:Click() Target(Enemy("normal")) Sim.Wait(0.5)' % grow); over = b.eval('(function() local function hit(a, c) local l, d, r, t = Rect(a) local l2, d2, r2, t2 = Rect(c) return l < r2 and l2 < r and d < t2 and d2 < t end return hit(RotationGodPickLock, RG.bar) end)()'); check('not over the icons: ' + grow, over is False)
b = bags('Game.known[1804] = "x" ', 'hunter', 'Marks'); b.execute('Put(1, 5, 4632, true)'); check('hunter: no button', b.eval('RotationGodPickLock == nil'))
if len(sys.argv) > 1:
    b = bags(); b.execute('Put(1, 5, 4632, true) Put(1, 6, 4633, true) Target(Enemy("normal")) Sim.Wait(0.5)'); H.shot(b, sys.argv[1] + '/pick1.png', (480, 440, 860, 660))
    b.execute('Game.bags[1][5].shut = false Sim.Fire("BAG_UPDATE_DELAYED") Sim.Wait(0.3)'); H.shot(b, sys.argv[1] + '/pick2.png', (480, 440, 860, 660))

# The gold strip
GOLD = """
function GameTooltip:SetText() end
function Strip() local f = RotationGodGold if not f or not f._shown then return "" end local out = {}
    for _, g in ipairs(f.groups) do local t = {} for _, p in ipairs(g.parts) do if p._text ~= "" then t[#t + 1] = p._text end end out[#out + 1] = g.label._text .. " " .. table.concat(t, " ") end return table.concat(out, ", ") .. ", " .. f.clock._text end
function Enter(login) Sim.Fire("PLAYER_ENTERING_WORLD", login, not login) end
"""
def gold(more='', on=True, game='rogue', spec='Combat'): lua = H.boot(spec + '() ' + GOLD + 'Game.money = 1130000 RotationGodDB = { gold = %s %s } ' % (str(on).lower(), more), game); lua.execute('Enter(true) Sim.Wait(0.1)'); return lua
g = gold(on=False); check('gold strip: off unless switched on', g.eval('Strip()') == '' and H.boot('Combat()').eval('RG.db.gold') is False)
g.execute('Game.money = 1131000 Sim.Wait(100) RG.Set("gold", true) RG.Gold()'); check('switched on later: the session began at login', g.eval('Strip()').startswith('Session 10s 0c, Per hour 3g 6'), g.eval('Strip()'))
g = gold(); check('at the start', g.eval('Strip()') == 'Session 0c, Per hour -, 0m 00s', g.eval('Strip()'))
g.execute('Sim.now = Sim.now + 1102 Game.money = 1130000 + 116635 Sim.Fire("PLAYER_MONEY") Sim.Wait(0.1)'); check('as in the example: 11g 66s 35c in 18m 22s', g.eval('Strip()') == 'Session 11g 66s 35c, Per hour 38g 10s, 18m 22s', g.eval('Strip()'))
g.execute('Enter(false) Sim.Wait(0.1)'); check('a reload or a loading screen goes on', g.eval('Strip()').startswith('Session 11g 66s 35c'))
saved = tuple(g.eval('RG.db.session').values()); r = H.boot('Combat() ' + GOLD + 'Sim.now = 2000 Game.money = 1130500 RotationGodDB = { gold = true, session = { money = 1130000, from = 1700000100 } } '); r.execute('Enter(false) Sim.Wait(0.1)'); check('after a reload: the saved session', r.eval('Strip()') == 'Session 5s 0c, Per hour 9s 47c, 31m 40s', r.eval('Strip()'))
r.execute('Sim.Fire("PLAYER_LOGOUT") Sim.now = Sim.now + 90000 Enter(true) Sim.Wait(0.1)'); check('after logging in: goes on, without the time away', r.eval('Strip()') == 'Session 5s 0c, Per hour 9s 47c, 31m 40s', r.eval('Strip()'))
r.execute('Game.money = 1131000 Sim.now = Sim.now + 100 Sim.Wait(1)'); check('and counts on', r.eval('Strip()').startswith('Session 10s 0c') and r.eval('Strip()').endswith('33m 21s'), r.eval('Strip()'))
r.execute('Sim.Fire("PLAYER_LOGOUT") Game.me = "Player-1-0002" Game.money = 500 Sim.now = Sim.now + 50 Enter(true) Sim.Wait(0.1)'); check('another character has its own', r.eval('Strip()') == 'Session 0c, Per hour -, 0m 00s', r.eval('Strip()'))
r.execute('Game.money = 700 Sim.Fire("PLAYER_LOGOUT") Game.me = nil Game.money = 1131000 Sim.now = Sim.now + 5000 Enter(true) Sim.Wait(0.1)'); check('and the first one goes on when it is back', r.eval('Strip()').startswith('Session 10s 0c') and r.eval('Strip()').endswith('33m 21s'), r.eval('Strip()'))
r.execute('Sim.Fire("PLAYER_LOGOUT") Game.me = "Player-1-0002" Game.money = 700 Enter(true) Sim.Wait(0.1)'); check('so does the second', r.eval('Strip()').startswith('Session 2s 0c'), r.eval('Strip()'))
r.execute('Sim.Fire("PLAYER_LOGOUT") Sim.now = Sim.now + 30 Enter(false) Sim.Wait(0.1)'); check('a reload keeps it too', r.eval('Strip()').startswith('Session 2s 0c'), r.eval('Strip()'))
q = H.boot('Combat() ' + GOLD + 'Sim.now = 2000 Game.money = 5 RotationGodDB = { gold = true, sessions = { ["Player-1-0001"] = "x" }, session = { money = 1130000, from = 1700000100 } } '); q.execute('Enter(true) Sim.Wait(0.1)'); check('a session from an older version, on login: a new one', q.eval('Strip()').startswith('Session 0c'), q.eval('Strip()'))
g.execute('Game.money = 1130000 - 25010 Sim.Fire("PLAYER_MONEY") Sim.Wait(1)'); check('spent more than made: minus', g.eval('Strip()').startswith('Session -2g 50s 10c, Per hour -8g '), g.eval('Strip()'))
g.execute('RotationGodGoldReset:Click() Sim.Wait(0.1)'); check('reset', g.eval('Strip()') == 'Session 0c, Per hour -, 0m 00s', g.eval('Strip()'))
g.execute('Sim.now = Sim.now + 7265 Sim.Wait(1)'); check('hours', g.eval('Strip()').endswith(', 2h 01m'), g.eval('Strip()'))
g.execute('GetMoney = function() return Hidden(5) end Sim.Wait(2)'); check('hidden money: no errors', True)
g = gold('', True, 'hunter', 'Marks'); check('hunter has it too', g.eval('Strip()') != ''); m = H.boot('Game.class = { "Priest", "PRIEST", 5 } ' + GOLD + 'RotationGodDB = { gold = true } '); m.execute('Enter(true) Sim.Wait(0.1) RotationGodMinimapButton:Click()'); check('and classes without a rotation', m.eval('Strip()') != '')
g = gold(); g.execute('local p = RotationGodGold p.StopMovingOrSizing = function(s) s:ClearAllPoints() s:SetPoint("TOP", UIParent, "TOP", 200, -100) end p._scripts.OnDragStop(p)'); check('stays where it was dragged', tuple(g.eval('RG.db.goldAt').values()) == (200, -100)); g.execute('RG.ResetPlace()'); check('gold strip: reset position', g.eval('RG.db.goldAt') is None)
for loaded in ('true', 'false'):
    for money in (0, 5, 116635, 98765432, -98765432):
        g = gold(); g.execute('Sim.fontsLoaded = %s RotationGodGoldReset:Click() Sim.now = Sim.now + 4000 Game.money = 1130000 + %d Sim.Wait(1.1) Sim.fontsLoaded = true' % (loaded, money))
        bad = g.eval("""(function() local f, out = RotationGodGold, "" local l, _, r = Rect(f) local at, row = l + 4, {} for _, s in ipairs(f.groups) do row[#row + 1] = s.label for _, p in ipairs(s.parts) do if p._text ~= "" then row[#row + 1] = p end end end row[#row + 1] = f.clock row[#row + 1] = RotationGodGoldReset row[#row + 1] = RotationGodGoldPause
            for _, t in ipairs(row) do local a, _, b = Rect(t) if a < at - 0.5 then out = out .. " " .. (t._text or "reset") end at = b end if at > r + 0.5 then out = out .. " outside" end return out end)()"""); check('gold strip: nothing overlaps, %d, font loaded %s' % (money, loaded), bad == '', bad)
if len(sys.argv) > 1: g = gold(); g.execute('Sim.fontsLoaded = true Sim.now = Sim.now + 1102 Game.money = 1130000 + 116635 Sim.Wait(1)'); H.shot(g, sys.argv[1] + '/gold.png', (420, 0, 860, 40))

g = gold(); g.execute('Sim.now = Sim.now + 600 Game.money = 1130000 + 50000 Sim.Wait(1) RotationGodGoldPause:Click() Sim.Wait(0.1)'); was = g.eval('Strip()'); check('pause: as it was', was.startswith('Session 5g 0s 0c, Per hour 29g 9') and was.endswith(', 10m 01s'), was)
g.execute('Sim.now = Sim.now + 3000 Game.money = 9 Sim.Fire("PLAYER_MONEY") Sim.Wait(1.1)'); check('paused: time and gold stand still', g.eval('Strip()') == was, g.eval('Strip()'))
g.execute('Enter(false) Sim.Wait(0.1)'); check('still paused after a reload', g.eval('Strip()') == was)
g.execute('RotationGodGoldPause:Click() Sim.Wait(0.1)'); check('goes on from there', g.eval('Strip()') == was, g.eval('Strip()')); g.execute('Game.money = 10009 Sim.now = Sim.now + 60 Sim.Wait(0.1)'); check('and counts again', g.eval('Strip()').startswith('Session 6g 0s 0c') and g.eval('Strip()').endswith(', 11m 01s'), g.eval('Strip()'))
g.execute('RotationGodGoldPause:Click() RotationGodGoldReset:Click() Sim.now = Sim.now + 5 Sim.Wait(0.1)'); check('reset while paused: a new session that runs', g.eval('Strip()') == 'Session 0c, Per hour -, 0m 05s', g.eval('Strip()'))
g = gold(); g.execute('Said = "" function GameTooltip:SetText(t) Said = Said .. t .. "," end RotationGodGoldReset._scripts.OnEnter(RotationGodGoldReset) RotationGodGoldPause._scripts.OnEnter(RotationGodGoldPause) RotationGodGoldPause:Click() RotationGodGoldPause:Click()'); check('gold strip: hover texts', g.eval('Said') == 'Reset,Pause,Start,Pause,', g.eval('Said'))
g.execute('RotationGodGoldPause:Click() Sim.Wait(0.1)'); was = g.eval('Strip()'); g.execute('Sim.Fire("PLAYER_LOGOUT") Sim.now = Sim.now + 5000 Enter(true) Sim.now = Sim.now + 5 Sim.Wait(0.1)'); check('still paused after a logout', g.eval('Strip()') == was, g.eval('Strip()'))
g.execute('RotationGodGoldPause:Click() Sim.Wait(0.1)'); check('and goes on from there', g.eval('Strip()') == was, g.eval('Strip()'))
if len(sys.argv) > 1: g = gold(); g.execute('Sim.fontsLoaded = true Sim.now = Sim.now + 1102 Game.money = 1130000 + 116635 Sim.Wait(1)'); H.shot(g, sys.argv[1] + '/gold1.png', (420, 0, 860, 40)); g.execute('RotationGodGoldPause:Click()'); H.shot(g, sys.argv[1] + '/gold2.png', (420, 0, 860, 40))

# Skins in the gold strip. Each bag slot holds one kind; Game.items has how many
SKIN = '''
Goods = { [8170] = { "Rugged Leather", 500, 7, 6 }, [15417] = { "Devilsaur Leather", 500, 7, 6 }, [8171] = { "Rugged Hide", 500, 7, 6 }, [15420] = { "Ironfeather", 100, 7, 6 }, [14047] = { "Runecloth", 400, 7, 5 } }
Bag = {} Houses = {}
C_Container = { GetContainerNumSlots = function(b) return b == 0 and 16 or 0 end, GetContainerItemID = function(b, s) return b == 0 and Bag[s] or nil end }
C_Item.GetItemInfoInstant = function(id) local g = Goods[id] return id, "", "", "", 136000, g and g[3] or 2, g and g[4] or 7 end
C_Item.GetItemInfo = function(id) local g = Goods[id] if g then return g[1], "", 1, 1, 1, "", "", 20, "", 1, g[2], g[3], g[4] end end
ForeverProfiteer = { Market = { Current = function(id, neutral) assert(neutral == false) return Houses[id], 5, 60 end } }
function Have(id, n) Game.items[id] = n > 0 and n or nil Bag = {} for k in pairs(Game.items) do Bag[#Bag + 1] = k end table.sort(Bag) Sim.Fire("BAG_UPDATE_DELAYED") end
function Loot(id, n) Sim.Fire("LOOT_READY") Sim.Fire("LOOT_CLOSED") Have(id, (Game.items[id] or 0) + n) Sim.Wait(1.1) end
function Money(n) Game.money = Game.money + n Sim.Fire("PLAYER_MONEY") Sim.Wait(1.1) end
function Hides() local f, said = RotationGodGold, "" if not f then return "" end assert(#f.groups == 2 and not f.skins) local old = GameTooltip.SetText GameTooltip.SetText = function(_, t) said = t end Tips = {} f._scripts.OnEnter(f) GameTooltip.SetText = old return (said:gsub("^Skins: ", "")) end
function Made() return (Strip():match("^Session (.-),")) end
Tips = {} function GameTooltip:AddDoubleLine(a, b) Tips[#Tips + 1] = a .. ": " .. b end
'''
def skins(more=''):
    lua = H.boot('Combat() ' + GOLD + SKIN + 'Game.money = 1130000 RotationGodDB = { gold = true } '); lua.execute('Enter(true) Sim.Wait(0.1) ' + more + ' Sim.Wait(1.1)'); return lua
k = skins('Loot(8170, 3)'); check('skins: vendor price when nothing knows an auction price', k.eval('Hides()') == '15s 0c' and k.eval('Made()') == '15s 0c', (k.eval('Hides()'), k.eval('Made()')))
k = skins('Houses[8170] = 900 Loot(8170, 3)'); check('auction price when higher', k.eval('Hides()') == '27s 0c' and k.eval('Made()') == '27s 0c', k.eval('Hides()'))
k = skins('Houses[8170] = 300 Loot(8170, 3)'); check('vendor price when that is higher', k.eval('Hides()') == '15s 0c', k.eval('Hides()'))
k = skins('ForeverProfiteer = nil Auctionator = { API = { v1 = { GetAuctionPriceByItemID = function(who, id) assert(who == "RotationGod") return 700 end } } } Loot(8170, 2)'); check('Auctionator does too', k.eval('Hides()') == '14s 0c', k.eval('Hides()'))
for bad in ('error("x")', 'return "a"', 'return -5', 'return Hidden(9)', 'return 0'):
    k = skins('ForeverProfiteer.Market.Current = function() %s end Loot(8170, 2)' % bad); check('a price that is none: vendor (%s)' % bad, k.eval('Hides()') == '10s 0c', k.eval('Hides()'))
k = skins('ForeverProfiteer = "x" Auctionator = 5 Loot(8170, 2)'); check('other things by those names: vendor', k.eval('Hides()') == '10s 0c')
k = skins('Loot(14047, 5) Loot(15420, 5) Loot(8170, 0)'); check('cloth and feathers are no skins', k.eval('Hides()') == '' and k.eval('Made()') == '0c')
k = skins('Have(8170, 40) Sim.Fire("PLAYER_ENTERING_WORLD", false, true) Loot(8170, 1)'); check('what you had already does not count', k.eval('Hides()') == '5s 0c', k.eval('Hides()'))
k = skins('Have(8170, 5)'); check('nor what turns up without looting', k.eval('Hides()') == '', k.eval('Hides()'))
k = skins('Houses[15417] = 50000 Loot(15417, 2) Loot(8170, 4) Money(1000)'); check('several kinds, and gold on top', k.eval('Hides()') == '10g 20s' and k.eval('Made()') == '10g 30s 0c', (k.eval('Hides()'), k.eval('Made()')))
k.execute('Tips = {} RotationGodGold._scripts.OnEnter(RotationGodGold)'); check('hover: what they are', k.eval('table.concat(Tips, ", ")') == '2 Devilsaur Leather: 10g 0s  auction, 4 Rugged Leather: 20s 0c  vendor', k.eval('table.concat(Tips, ", ")'))
# To a vendor: gold takes their place
k = skins('Houses[8170] = 900 Loot(8170, 10) Sim.Fire("MERCHANT_SHOW") Have(8170, 0) Money(5000)'); check('sold to a vendor: only the gold', k.eval('Hides()') == '' and k.eval('Made()') == '50s 0c', (k.eval('Hides()'), k.eval('Made()')))
k.execute('Have(8170, 10) Money(-5000)'); check('bought back', k.eval('Hides()') == '90s 0c' and k.eval('Made()') == '90s 0c', k.eval('Made()'))
k.execute('Have(8170, 15) Money(-9000)'); check('bought from a vendor: not loot', k.eval('Hides()') == '90s 0c' and k.eval('Made()') == '0c', k.eval('Made()'))
k = skins('Have(8170, 20) Sim.Fire("PLAYER_ENTERING_WORLD", false, true) Loot(8170, 5) Sim.Fire("MERCHANT_SHOW") Have(8170, 0) Money(12500)'); check('sold with older ones: never below none', k.eval('Hides()') == '' and k.eval('Made()') == '1g 25s 0c', k.eval('Made()'))
k = skins('Loot(8170, 4) Sim.Fire("MERCHANT_SHOW") Sim.Fire("MERCHANT_CLOSED") Have(8170, 0) Money(2000)'); check('the bag catching up after the vendor window closed', k.eval('Made()') == '20s 0c' and k.eval('Hides()') == '', k.eval('Made()'))
# To the auction house: they stay, and their gold doesn't count twice
k = skins('Houses[8170] = 1000 Loot(8170, 20) Sim.Fire("AUCTION_HOUSE_SHOW") Have(8170, 0) Sim.Fire("AUCTION_HOUSE_CLOSED") Sim.Wait(2)'); check('up for auction: still counted', k.eval('Hides()') == '2g 0s' and k.eval('Made()') == '2g 0s 0c', k.eval('Hides()'))
k.execute('Sim.Fire("MAIL_SHOW") Money(19000)'); check('their gold from the mail: not twice', k.eval('Made()') == '2g 0s 0c', k.eval('Made()'))
k.execute('Money(50000)'); check('more than that is new gold', k.eval('Made()') == '6g 90s 0c', k.eval('Made()'))
k = skins('Houses[8170] = 1000 Loot(8170, 5) Sim.Fire("AUCTION_HOUSE_SHOW") Have(8170, 0) Sim.Fire("AUCTION_HOUSE_CLOSED") Sim.Wait(2) Sim.Fire("MAIL_SHOW") Have(8170, 5) Money(700)'); check('came back unsold: the same skins, other mail counts', k.eval('Hides()') == '50s 0c' and k.eval('Made()') == '57s 0c', k.eval('Made()'))
k = skins('Loot(8170, 5) Sim.Fire("MAIL_SHOW") Have(8170, 0) Money(3000)'); check('mailed away: kept, and mail gold counts', k.eval('Hides()') == '25s 0c' and k.eval('Made()') == '55s 0c', k.eval('Made()'))
k = skins('Loot(8170, 5) Sim.Fire("BANKFRAME_OPENED") Have(8170, 0) Sim.Wait(1) Have(8170, 5) Sim.Fire("BANKFRAME_CLOSED")'); check('into the bank and out: once', k.eval('Hides()') == '25s 0c', k.eval('Hides()'))
# With the session
k = skins('Loot(8170, 5)'); k.execute('Sim.Fire("PLAYER_ENTERING_WORLD", false, true) Sim.Wait(1.1)'); check('a reload keeps them', k.eval('Hides()') == '25s 0c')
k.execute('Sim.Fire("PLAYER_LOGOUT") Sim.now = Sim.now + 900 Enter(true) Sim.Wait(1.1)'); check('so does a logout', k.eval('Hides()') == '25s 0c')
k.execute('RotationGodGoldPause:Click() Loot(8170, 5)'); check('paused: not counted', k.eval('Hides()') == '25s 0c'); k.execute('RotationGodGoldPause:Click() Loot(8170, 1)'); check('goes on after', k.eval('Hides()') == '30s 0c', k.eval('Hides()'))
k.execute('RotationGodGoldReset:Click() Sim.Wait(1.1)'); check('reset empties them', k.eval('Hides()') == '' and k.eval('Made()') == '0c'); k.execute('Loot(8170, 1)'); check('and counts anew', k.eval('Hides()') == '5s 0c')
k.execute('RG.Set("skins", false) Sim.Wait(1.1)'); check('switched off: gold only', k.eval('Hides()') == '' and k.eval('Made()') == '0c')
k = H.boot('Combat() ' + GOLD + SKIN + 'Sim.now = 2000 Game.money = 1130000 RotationGodDB = { gold = true, session = { money = 1130000, from = 1700000100, skins = { [8170] = 2, x = 5, [8171] = "a" }, posted = 7, cashed = {} } } '); k.execute('Enter(false) Sim.Wait(1.1)'); check('a damaged file: what is sound stays', k.eval('Hides()') == '10s 0c', k.eval('Hides()'))
for loaded in ('true', 'false'):
    for n in (1, 40, 4000):
        k = skins('Sim.fontsLoaded = %s Houses[15417] = 98765 Loot(15417, %d) Sim.Wait(70) Sim.fontsLoaded = true' % (loaded, n))
        bad = k.eval('(function() local f, out, row = RotationGodGold, "", {} for _, s in ipairs(f.groups) do row[#row + 1] = s.label for _, p in ipairs(s.parts) do if p._text ~= "" then row[#row + 1] = p end end end row[#row + 1] = f.clock row[#row + 1] = RotationGodGoldReset local at = Rect(f) + 4 for _, t in ipairs(row) do local a, _, b = Rect(t) if a < at - 0.5 then out = out .. " " .. (t._text or "reset") end at = b end return out end)()'); check('with skins: nothing overlaps, %d, font loaded %s' % (n, loaded), bad == '', bad)
if len(sys.argv) > 1:
    k = skins('Sim.fontsLoaded = true Houses[15417] = 42000 Loot(15417, 3) Loot(8170, 24) Money(46635) Sim.now = Sim.now + 1100 Sim.Wait(1.1)'); H.shot(k, sys.argv[1] + '/skins.png', (380, 0, 900, 40))
    k.execute('RotationGodMinimapButton:Click() Sim.Wait(0.3)'); k.execute('for _, f in ipairs(Sim.frames) do if f._shown and f._scripts.OnClick and f.label and f.label.GetText and f.label:GetText() == "Extras" then f._scripts.OnClick(f) end end Sim.Wait(0.2)'); H.shot(k, sys.argv[1] + '/skins_settings.png', (640, 0, 1280, 800))

# What an ability costs right now: the line under the icons
PRICE = """
local plain = C_Spell.GetSpellPowerCost
C_Spell.GetSpellPowerCost = function(id) local c = plain(id) if c and Game.less and (Game.less.all or RG.class.spells.eviscerate.ids[RG.Tracker.model.rank.eviscerate] == id) then c[1].cost = c[1].cost - (Game.less.all or Game.less.finisher) end return c end
function Mark(key) local m = RG.Tracker.model for _, f in ipairs(Sim.frames) do if f.fill and f.mark then local p, w = f.mark._points.CENTER, f:GetWidth() return f.mark._shown and math.floor((p[3] - 1) / (w - 2) * m.maxEnergy + 0.5), f.mark._color[1] < 0.5 end end end
"""
def price(more=''): lua = start('Subtlety', PRICE + 'Game.cp = 5 ' + more); lua.execute('Sim.Wait(1)'); return lua
c = price(); full = c.eval('RG.Tracker.model.cost.eviscerate'); check('full price', full == 35, full)
c.execute('Game.less = { finisher = 10 } Sim.Wait(0.5)'); check('a discount in the game is noticed, the full price kept', c.eval('RG.db.livePrices') is True and c.eval('RG.Tracker.model.live.eviscerate') == 25 and c.eval('RG.Tracker.model.cost.eviscerate') == 35)
c.execute('Sim.Fire("SPELLS_CHANGED") Sim.Wait(0.05)'); check('reading the spells again during it keeps it too', c.eval('RG.Tracker.model.cost.eviscerate') == 35)
c.execute('Game.less = nil Sim.Wait(0.5) RG.Tracker.model.buff.bootKnife = Sim.now + 9 Sim.Wait(0.5)'); check('full price in the game: no Boot Knife', c.eval('RG.Tracker.model.buff.bootKnife') is None)
# A price from before the talents counted
hemo = 'RG.Tracker.model.cost.hemorrhage'
c = price(); full = c.eval(hemo); c.execute('Game.less = { all = 5 } Sim.Wait(20)'); check('lower while you stand there: may be Poised, full price kept', c.eval(hemo) == full, c.eval(hemo))
c.execute('Game.energy = 100 Press("Hemorrhage") Sim.Wait(1.2)'); check('still lower after an ability: that is the price', c.eval(hemo) == full - 5, c.eval(hemo)); c.execute('RG.Tracker.Learn() Sim.Wait(1)'); check('and it stays', c.eval(hemo) == full - 5)
c.execute('Game.less = nil Sim.Wait(0.5)'); check('back up at once', c.eval(hemo) == full)
c = price(); c.execute('Game.less = { all = 10 } Sim.Wait(20) Game.energy = 100 Press("Hemorrhage") Game.less = nil Sim.Wait(20)'); check('Poised used up: full price', c.eval(hemo) == full)
c = price(); c.execute('Game.less = { finisher = 10 } for i = 1, 25 do RG.Tracker.model.buff.bootKnife = Sim.now + 9 Game.energy = 100 if i % 2 == 0 then Press("Hemorrhage") end Sim.Wait(1.1) end'); check('Boot Knife kept up for long: full price kept', c.eval('RG.Tracker.model.cost.eviscerate') == 35, c.eval('RG.Tracker.model.cost.eviscerate'))
c = price(); c.execute('Game.hide.auras = true Game.combat = true RG.Tracker.model.buff.bootKnife = Sim.now + 9 Sim.Wait(0.5)'); check('prices never seen to change: goes by the casts', c.eval('RG.Tracker.model.buff.bootKnife') is not None)
c = price('Game.combat = true Game.cd[1329549] = { 100, 60 } Game.buffs = {} '); c.execute('RG.db.livePrices = true Game.cp = 0 for id in pairs(Costs) do if RG.Tracker.model.spell.hemorrhage ~= id then Game.cd[id] = { Sim.now, 60 } end end Game.cd[14183], Game.cd[1856], Game.cd[1857], Game.cd[14185], Game.cd[14177], Game.cd[1259799] = { Sim.now, 90 }, { Sim.now, 90 }, { Sim.now, 90 }, { Sim.now, 90 }, { Sim.now, 90 }, { Sim.now, 90 } Sim.Wait(0.5)'); at, green = c.eval('Mark()'); key = ''; check('full price: white line', green is False, (at, green, key)); c.execute('Game.less = { all = 10 } Sim.Wait(0.5)'); low, green = c.eval('Mark()'); check('discount: green line, 10 lower', green is True and at - low == 10, (at, low, green))

# Poisons: a small window of its own
BLADES = 'Game.gear = { [16] = 60, [17] = 61 } Game.poison = { [0] = 1800, [1] = 1800 } Game.resting = false IsResting = function() return Game.resting end C_Item.GetWeaponEnchantInfo = function(slot) if Game.secret then return { { hasEnchant = Hidden(true), timeLeft = Hidden(5) } } end local left = (Game.poison[slot] or 0) - (Sim.now - 100) if left <= 0 then return {} end return { { hasEnchant = true, timeLeft = left * 1000, charges = 0 } } end '
def pois(lua, more=''):
    lua.execute(more + ' Sim.Wait(0.7)')
    return lua.eval("""(function() if not RotationGodPoisons:IsShown() then return "" end local n = {} for _, f in ipairs(Sim.frames) do if f.hand and f.say and f._shown then n[#n + 1] = f.hand:GetText() .. ": " .. f.say:GetText() end end return table.concat(n, ", ") end)()""")
p = start('Subtlety', BLADES)
check('poisons on: nothing shown', pois(p) == '', pois(p))
check('running low', pois(p, 'Game.poison[1] = Sim.now - 100 + 115') == 'Off hand: 2 min left', pois(p))
check('last minute', pois(p, 'Game.poison[1] = Sim.now - 100 + 30') == 'Off hand: Under 1 min', pois(p))
check('gone', pois(p, 'Game.poison[1] = 0') == 'Off hand: No poison', pois(p))
check('both', pois(p, 'Game.poison[0] = 0') == 'Main hand: No poison, Off hand: No poison', pois(p))
check('shown without a target too', pois(p, 'Target(nil)') != '' and not p.eval('RotationGodBar:IsShown()'))
check('not while resting', pois(p, 'Game.resting = true') == '')
check('back when you leave', pois(p, 'Game.resting = false') != '')
check('no weapon in the off hand', pois(p, 'Game.gear[17] = nil') == 'Main hand: No poison', pois(p))
check('a held item is no weapon', pois(p, 'Game.gear[17] = 150') == 'Main hand: No poison', pois(p))
check('fresh poison: gone', pois(p, 'Game.gear[17] = 61 Game.poison = { [0] = 9999, [1] = 9999 }') == '')
check('hidden in a fight: goes by the last time', pois(p, 'Game.poison = { [0] = Sim.now - 100 + 200, [1] = 9999 } Sim.Wait(0.7) Game.secret = true Sim.Wait(60)') == 'Main hand: 3 min left', pois(p))
check('and counts down to nothing', pois(p, 'Sim.Wait(150)') == 'Main hand: No poison', pois(p))
check('switched off', pois(p, 'RG.Set("poisons", false)') == '')
p = start('Subtlety', BLADES); check('something to drag while the settings are open', pois(p, 'RotationGodMinimapButton:Click()') == 'Reminders: All good', pois(p))
check('gone when they close', pois(p, 'RotationGodMinimapButton:Click()') == '')
p = start('Subtlety', BLADES)
check('Flash Powder runs low', pois(p, 'Game.items[5140] = 4') == 'Flash Powder: 4 left', pois(p))
check('and out', pois(p, 'Game.items[5140] = 0') == 'Flash Powder: None', pois(p))
check('all three', pois(p, 'Game.poison = {}') == 'Main hand: No poison, Off hand: No poison, Flash Powder: None', pois(p))
check('restocked', pois(p, 'Game.items[5140] = 5 Game.poison = { [0] = 9999, [1] = 9999 }') == '', pois(p))
p = start('Subtlety', BLADES + 'Game.poison = {} '); pois(p)
check('can be dragged outside a fight, settings closed', p.eval('RotationGodPoisons._mouse') is True)
check('clicks go through it in a fight', pois(p, 'Game.combat = true') != '' and p.eval('RotationGodPoisons._mouse') is False)
p.execute('Game.combat = false RotationGodPoisons:ClearAllPoints() RotationGodPoisons:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 200, -100) RotationGodPoisons._scripts.OnDragStop(RotationGodPoisons)')
top = p.eval('RotationGodPoisons:GetTop()'); left = p.eval('RotationGodPoisons:GetLeft()'); pois(p, 'Game.poison[0] = 9999')
check('stays where it was dropped, however many rows', (left, top) == (200, 700) == (p.eval('RotationGodPoisons:GetLeft()'), p.eval('RotationGodPoisons:GetTop()')), (left, top))
p.execute('RG.ResetPlace()'); check('Reset position brings it back', p.eval('RotationGodPoisons:GetLeft()') != 200)
p = start('Subtlety', BLADES + 'Game.known[1857] = nil Game.items[5140] = 0 '); check('no Vanish yet: no word about powder', pois(p) == '', pois(p))
p = start('Subtlety', BLADES + 'C_Item.GetWeaponEnchantInfo = nil '); check('a client that lacks it: silent', pois(p) == '')
p = start('Subtlety', BLADES + 'Game.poison = {} UnitLevel = function() return 15 end '); check('not before poisons', pois(p) == '')
p = start('Combat', 'Game.group = true Game.items[5140] = 0 '); check('no Flash Powder: no Vanish', 'Vanish' not in names(follow(p, 45)))

# Combo points
def arc(lua): return lua.eval("""(function() local s = "" for i = 1, 5 do for _, f in ipairs(Sim.frames) do if f.pieces and f._shown then local c = f.pieces[i]._color s = s .. (c[1] > 0.9 and c[2] < 0.6 and "O" or c[1] > 0.9 and "Y" or ".") end end end return s end)()""")
m = start('Subtlety'); seen = {}
for cp in (0, 1, 3, 4, 5, 2): m.execute('Game.cp = %d Sim.Wait(1)' % cp); seen[cp] = arc(m)
check('combo points fill the arc', seen == {0: '.....', 1: 'Y....', 2: 'YY...', 3: 'YYY..', 4: 'YYYY.', 5: 'OOOOO'}, seen)
m.execute('RG.Set("points", false) Sim.Wait(0.3)'); check('and can be switched off', arc(m) == '', arc(m))
m.execute('RG.Set("points", true) RG.Set("grow", "LEFT") Sim.Wait(0.3)'); check('back on, also with the icons to the left', len(arc(m)) == 5, arc(m))
m = start('Subtlety', HIDDEN % 'false' + 'Game.cp = 3 '); m.execute('Game.cp = 3 Sim.Wait(1)'); check('works where values are hidden', arc(m) == 'YYY..', arc(m))
# Energy
BARS = """(function() for _, f in ipairs(Sim.frames) do if f.fill and f.fill.SetStatusBarTexture and f.fill._fillTex then return f end end end)()"""
m = start('Subtlety', BLADES); m.execute('EB = ' + BARS + ' Game.energy = 40 Sim.Wait(0.1)')
check('energy bar shows the energy', m.eval('EB._shown and EB.fill._value == UnitPower("player", 3) and EB.fill._most == 100 and tonumber(EB.text:GetText()) == UnitPower("player", 3)'))
m.execute('RG.Set("energy", false) Sim.Wait(0.3)'); check('and can be switched off', m.eval('EB._shown') is False)
m = start('Subtlety', HIDDEN % 'false'); m.execute('EB = ' + BARS + ' Follow(5)'); check('hidden energy goes straight into the bar, unread', m.eval('issecretvalue(EB.fill._value) and issecretvalue(EB.text._given)'))
for grow in ('RIGHT', 'LEFT', 'UP', 'DOWN'):
    m = start('Subtlety', BLADES + 'Game.poison = {} RotationGodDB = { grow = "%s" } ' % grow); m.execute('EB = ' + BARS + ' Sim.Wait(0.7)')
    clear = m.eval('(function() local l, b, r, t = Rect(EB) local L, B, R, T = Rect(RotationGodPoisons) local l2, b2, r2, t2 = Rect(RotationGodBar) return t <= b2 and (T <= b or B >= t) end)()'); check('energy bar clear of icons and reminders: ' + grow, clear)
AT = '(function() local l, b, r, t = Rect(EB.mark) local L, B, R, T = Rect(EB) return EB.mark._shown and ((l + r) / 2 - L - 1) / (R - L - 2) * RG.Tracker.model.maxEnergy or -1 end)()'
for hidden in ('', HIDDEN % 'false'):
    for most in (100, 110):
        m = start('Subtlety', hidden + 'Game.max = %d ' % most); m.execute('EB = ' + BARS + ' Press("Stealth") Sim.Wait(0.3)'); seen, wrong = set(), []
        for _ in range(60):
            m.execute('Follow(0.4)'); key, cost, at = m.eval('RG.plan[1].key'), m.eval('RG.plan[1].cost'), m.eval(AT); seen.add(cost)
            if abs(at - (cost or -1)) > 0.6: wrong.append((key, cost, at))
        check('mark at the cost of the big icon, max %d%s' % (most, ', hidden' if hidden else ''), not wrong and len(seen) > 2, (seen, wrong[:5]))
# How much work it is: a minute of fighting, drawn and planned ten times a second
t = time.process_time(); lua = start('Subtlety', HIDDEN % 'true'); follow(lua, 60); ms = (time.process_time() - t) * 1000 / 60; check('light enough', ms < 40, ms)
if len(sys.argv) > 1:
    print('work: %.1f ms for each second of fighting, test game included' % ms); print(text)
    out = sys.argv[1]
    lua = start('Subtlety', 'Game.bars = { [16511] = { 3 }, [1329549] = { 62 }, [11290] = { 1 }, [1325758] = { 5 } } Game.keys = { ACTIONBUTTON1 = "1", ACTIONBUTTON3 = "3", ACTIONBUTTON5 = "R", MULTIACTIONBAR1BUTTON2 = "SHIFT-E" } ')
    follow(lua, 4); H.shot(lua, out + '/bar.png', (480, 520, 800, 660)); lua.execute('RotationGodMinimapButton:Click()'); H.shot(lua, out + '/settings.png', (480, 20, 1180, 790)); H.shot(lua, out + '/minimap.png', (1080, 0, 1280, 200))
    for i, (cp, more) in enumerate(((3, ''), (5, ''), (4, 'RG.Set("grow", "LEFT")'), (2, 'RG.Set("grow", "UP")'), (4, 'RG.Set("grow", "DOWN")'))):
        lua = start('Subtlety', BLADES + 'Game.poison = { [1] = 110 } '); lua.execute('Game.cp = %d %s Game.stealth = false Game.combat = true Game.energy = 20 Sim.Wait(1)' % (cp, more)); H.shot(lua, out + '/moon%d.png' % i, (500, 420, 780, 740))
    lua = start('Subtlety', BLADES + 'Game.poison = { [1] = 110 } Game.items[5140] = 0 '); lua.execute('Sim.Wait(1)'); H.shot(lua, out + '/poisons.png', (480, 520, 800, 700))
    lua = start('Combat', 'RotationGodDB = { spec = 3, build = "deathmark" } '); lua.execute('RotationGodMinimapButton:Click()'); H.shot(lua, out + '/settings2.png', (480, 20, 1180, 790))
    lua = start('Combat', 'Build("00530320201-3200132202012") Game.free = 13 Game.talents[14079] = 2 RotationGodDB = { spec = 2, build = "sinister" } '); lua.execute('OpenTalents()'); H.shot(lua, out + '/talents.png', (30, 40, 1250, 780))

# Hunter: every build for 75 seconds on a boss. Press fails the test when the game would refuse
def hunt(spec, setup='', kind='worldboss', dodge=True):
    lua = H.boot('Game.group = true ' + (spec + '() ' if spec else '') + setup, 'hunter'); lua.execute('%s Target(Enemy("%s")) Sim.Wait(0.3)' % ('Game.dodge = true' if dodge else '', kind)); return lua
def used(lua, s=75, walks='true'): return [r[1] for r in lua.eval('Follow(%d, %s)' % (s, walks)).values()]
HUNTS = ('Beasts', 'Marks', 'Survival', 'Weave', 'Melee')
for spec, points, style in zip(HUNTS, ('31/20/0', '7/39/5', '3/19/29', '0/20/31', '16/10/25'), ('ranged', 'ranged', 'ranged', 'weave', 'melee')):
    lua = hunt(spec); name, text, total = lua.eval('RG.Tracker.Spec()'); check(spec + ' talents', text == points and total == 51, text); n = used(lua)
    check(spec + ': fights the way its talents ask', lua.eval('RG.Tracker.model.style') == style)
    check(spec + ': marks before the pull, once', n.count('HuntersMark') == 1 and n.index('HuntersMark') < n.index('SerpentSting'), n)
    check(spec + ': Serpent Sting never doubled', 2 <= n.count('SerpentSting') + (style == 'melee') <= 6, n)
    check(spec + ': the right aspect, once', n.count('Beast' if style == 'melee' else 'Hawk') == 1 and ('Hawk' in n) != (style == 'melee'), n)
    check(spec + ': cooldowns on a boss', {'RapidFire', 'EluneLight'} <= set(n) and ('BestialWrath' in n) == (spec == 'Beasts'), n)
    check(spec + ': keeps going', len(n) >= 18, len(n))
    if spec == 'Beasts': check('two hawks for each Arcane Shot', [x for x in n if x in ('SummonHawk', 'ArcaneShot')][:6] == ['SummonHawk', 'SummonHawk', 'ArcaneShot'] * 2, n)
    if spec == 'Marks': check('opens with Sniper Shot', next(x for x in n if x in ('SniperShot', 'AimedShot', 'ArcaneShot')) == 'SniperShot', n)
    if style == 'ranged': check(spec + ': never walks in', not {'RaptorStrike', 'WingClip', 'ImmolationTrap'} & set(n), n)
    if style == 'weave': check('weaves: shots and strikes', {'AimedShot', 'ArcaneShot', 'RaptorStrike', 'WingClip', 'ImmolationTrap', 'MongooseBite'} <= set(n), n)
    if style == 'melee': check('melee: strikes, no Aimed Shot', {'RaptorStrike', 'StriderKick', 'MongooseBite', 'WingClip', 'ImmolationTrap', 'SummonHawk'} <= set(n) and 'AimedShot' not in n, n)
    h = used(hunt(spec, 'Game.mana = 40000 Game.maxMana = 40000 Game.hide = { power=true, auras=true, cooldowns=true, guid=true } ')); m = used(hunt(spec, 'Game.mana = 40000 Game.maxMana = 40000 '))
    # The sting's flight can't be seen then, so it may trade places with its neighbour
    cut = min(len(h), len(m)); check(spec + ': the same with values hidden', abs(len(h) - len(m)) <= 2 and all(abs(h[:cut].count(x) - m[:cut].count(x)) <= 1 for x in set(h + m)) and h[:10] == m[:10], (h, m))

# Hunter while leveling: only what is known, in reach, and never a dead end
for level in (1, 4, 6, 8, 10, 12, 16, 18, 20, 26, 30, 40, 50, 59):
    for near in (False, True):
        lua = hunt('', 'Game.group = false Level(%d) Game.distance = %d Game.mana = 40000 Game.maxMana = 40000 ' % (level, 4 if near else 25), 'normal'); n = used(lua, 25, 'false'); tag = 'level %d, %s: ' % (level, 'close' if near else 'at range')
        check(tag + 'always something to show', lua.eval('#RG.plan') > 0)
        if near: check(tag + 'Raptor Strike', 'RaptorStrike' in n, n); check(tag + 'Mongoose Bite when allowed', ('MongooseBite' in n) == (level >= 16), n)
        elif level >= 4: check(tag + 'Serpent Sting', 'SerpentSting' in n and ('ArcaneShot' in n) == (level >= 6) and ('AimedShot' in n) == (level >= 20) and ('MultiShot' in n) == (18 <= level < 20), n)
        check(tag + 'no cooldowns, no mark on an ordinary creature', not {'RapidFire', 'EluneLight', 'HuntersMark', 'SniperShot'} & set(n), n)
        if level >= 10 and not near: check(tag + 'Aspect of the Hawk', n[0] == 'Hawk' and n.count('Hawk') == 1, n)
lua = hunt('', 'Game.group = false Level(20) ', 'elite'); check('an elite alone is worth the mark', 'HuntersMark' in used(lua, 8))

# Hunter: several enemies
lua = hunt('Marks', 'Game.adds = 2 ', 'elite'); n = used(lua, 30); check('three enemies: Multi-Shot', 'MultiShot' in n and 'Volley' not in n and 'AimedShot' not in n[6:], n)
lua = hunt('Marks', 'Game.adds = 5 ', 'elite'); check('six: Volley', 'Volley' in used(lua, 30))
lua = hunt('Marks', 'Game.adds = 5 RotationGodDB = { count = false } ', 'elite'); check('counting switched off', not {'Volley', 'MultiShot'} & set(used(lua, 30)))
lua = hunt('Melee', 'Game.adds = 2 Game.distance = 4 ', 'elite'); check('melee: Explosive Trap', 'ExplosiveTrap' in used(lua, 45))

# Hunter: marks and stings of others, immunity, misses
lua = hunt('Marks'); lua.execute('Game.target.others = 14325 Sim.Wait(2.5)'); check("another hunter's mark counts", 'HuntersMark' not in lua.eval('Shown()'), lua.eval('Shown()'))
lua = hunt('Marks', 'RotationGodDB = { mark = false } '); check('mark switched off', 'HuntersMark' not in used(lua, 15))
for quiet in ('', 'Game.silent = true '):
    for hid in ('', 'Game.hide = { power=true, auras=true, cooldowns=true, guid=true } '):
        if quiet and hid: continue
        lua = hunt('Marks', quiet + hid, 'elite'); lua.execute('Game.target.immune = true'); used(lua, 40); want = 2 if quiet else 1
        check('immune to poison: %d try, %s%s' % (want, 'nothing said' if quiet else 'the game says so', ', hidden' if hid else ''), lua.eval('Game.stings') == want, lua.eval('Game.stings'))
        if not quiet and not hid:
            check('remembered', lua.eval('next(RotationGodDB.noSting) ~= nil and next(RotationGodDB.noBleed) == nil')); check('in the report', '1 creatures remembered' in lua.eval('RG.Report.Text()'))
            lua.execute('Two = Enemy("elite") Two.guid = Game.target.guid Two.immune = true Game.stings = 0 Game.combat = false Target(Two)'); used(lua, 20); check('the next of its kind gets none', lua.eval('Game.stings') == 0)
lua = hunt('Marks'); lua.execute('Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 4) Sim.Wait(1)'); check("someone else's fire says nothing about poison", 'SerpentSting' in used(lua, 15))

# Hunter: casting. The icons show what comes after the shot on its way
for late in ('', 'Game.late = true '):
    lua = hunt('Survival', late); lua.execute('Press("Hawk") Sim.Wait(1.6) Press("TrueshotAura") Sim.Wait(1.6)' if False else 'Sim.Wait(0.1)')
    lua.execute('S = "" local w = Sim.Fire function Sim.Fire(e, ...) w(e, ...) if e == "UNIT_SPELLCAST_START" then S = Shown() end end Press("AimedShot")')
    check('while casting: what comes next' + (' (stop first)' if late else ''), not lua.eval('S').startswith('AimedShot') and lua.eval('S') != '', lua.eval('S'))
    check('one cast, one line in the report' + (' (stop first)' if late else ''), lua.eval('#RG.Report.casts') <= 1); check('its cooldown runs', lua.eval('RG.Engine.Wait(RG.Tracker.model, "aimedShot") > 5 and RG.Engine.Wait(RG.Tracker.model, "multiShot") > 5'))
lua = hunt('Survival', 'Game.hide = { power=true, auras=true, cooldowns=true, guid=true } '); lua.execute('Press("AimedShot", 0.8) Sim.Wait(0.3)'); check('an interrupted cast uses nothing up', lua.eval('RG.Tracker.model.casting == nil and RG.Engine.Wait(RG.Tracker.model, "aimedShot") == 0'))
lua = hunt('Survival', 'Game.haste = 0.5 '); lua.execute('Sim.Wait(1.2)'); check('cast time from the game', abs(lua.eval('RG.Tracker.model.castTime.aimedShot') - 1) < 0.01)

# Hunter: mana
lua = hunt('Marks', 'Game.manaRegen = 0 RotationGodDB = { cooldowns = "never" } '); lua.execute('Game.combat = true Game.mana = 0 Sim.Wait(0.5)'); check('out of mana: one icon, marked', lua.eval('#RG.plan == 1 and RG.plan[1].poor == true'))
check('and blue', lua.eval('RG.icons[1].icon._color[3] == 1 and RG.icons[1].icon._color[1] < 0.5'))
lua = hunt('Marks', 'Game.known[415423] = "Viper" '); n = used(lua, 120); check('low on mana: Viper, then Hawk again', 'Viper' in n and 'Hawk' in n[n.index('Viper'):] and n.count('Viper') <= 3, n)
lua = hunt('Marks'); check('without that aspect it is never shown', 'Viper' not in used(lua, 60))
lua = hunt('Marks', 'Game.known[415423] = "Viper" Game.hide = { power=true } '); check('hidden mana: no guess about Viper', 'Viper' not in used(lua, 60))
lua = hunt('Marks', 'Game.buffs[14322] = 9999 '); check('Hawk already up', 'Hawk ' not in lua.eval('Shown()') + ' ')
lua = hunt('Marks', 'Game.combat = true Game.hide = { power=true, auras=true, cooldowns=true, guid=true } '); check('after a reload in a hidden fight: no guess about the aspect', 'Hawk' not in used(lua, 10))
check('bar shows mana, unread', lua.eval('RotationGodBar:IsShown()') and 'Mana hidden' in lua.eval('RG.Report.Text()'))

# Hunter: reminders for pet and ammo
def rows(setup, spec='Beasts'):
    lua = hunt(spec, 'IsResting = function() return Game.rest end ' + setup); lua.execute('Sim.Wait(1)'); return lua.eval('(function() local t = {} for _, f in ipairs(Sim.frames) do if f._parent == RotationGodPoisons and f._shown and f.hand and RotationGodPoisons._shown then t[#t + 1] = f.hand:GetText() .. ": " .. f.say:GetText() end end return table.concat(t, ", ") end)()')
for setup, want in (('', ''), ('Game.pet = false', 'Pet: Not out'), ('Game.pet = "dead"', 'Pet: Dead'), ('Game.mood = 1', 'Pet: Unhappy, feed it'), ('Game.mood = 2', 'Pet: Not happy yet'), ('Game.ammo = 120', 'Ammo: 120 left'),
        ('Game.ammo = 0 Game.gear[0] = nil', 'Ammo: None'), ('Game.pet = false IsMounted = function() return true end', ''), ('Game.pet = false Game.rest = true', ''), ('Game.talents[415370] = 1 Game.pet = true', 'Lone Wolf: Pet is out'),
        ('Game.talents[415370] = 1 Game.pet = false', ''), ('Game.pet = false Level(8)', ''), ('Game.gear = {}', ''), ('RotationGodDB = { poisons = false } Game.pet = false', '')):
    got = rows(setup + ' '); check('reminder: ' + (setup or 'nothing wrong'), got == want, got)
lua = hunt('Beasts', 'Game.pet = false '); check('no pet: no Bestial Wrath', 'BestialWrath' not in used(lua, 20))

# Hunter: settings, talents, pictures
lua = hunt('Marks'); lua.execute('RotationGodMinimapButton:Click()'); t = lua.eval('(function() local t = {} for _, f in ipairs(Sim.frames) do for _, c in ipairs(f._children) do if c._text then t[#t + 1] = c._text end end end return table.concat(t, "|") end)()')
check('hunter settings', all(x in t for x in ("Hunter's Mark", 'Count enemies', 'Pet and ammo', 'Mana bar', 'Weave', 'Marks')) and 'Backstab' not in t and 'Combo points' not in t, t)
if len(sys.argv) > 1: H.shot(lua, sys.argv[1] + '/hunter_settings.png', (300, 0, 1280, 800))

# Mage and shaman: every build for 75 seconds on a boss. Press fails the test when the game would refuse
BLIND = 'Game.hide = { power=true, auras=true, cooldowns=true, guid=true, totems=true } '
def cast(game, spec, setup='', kind='worldboss', group=True):
    lua = H.boot(('Game.group = true ' if group else '') + (spec + '() ' if spec else '') + setup, game); lua.execute('Target(Enemy("%s")) Sim.Wait(0.3)' % kind); return lua
def pressed(lua, s=75, walks='true'): return [r[1] for r in lua.eval('Follow(%d, %s)' % (s, walks)).values()]
RICH = 'Game.mana = 60000 Game.maxMana = 60000 '
for spec, points, plays, must, never in (
        ('Arcane', '35/13/3', 'arcane', 'ArcaneWrath ArcaneBlast ArcaneMissiles FireBlast ArcanePower PresenceOfMind EluneLight', 'Fireball Frostbolt Pyroblast'),
        ('ArcaneFire', '32/16/3', 'arcane', 'ArcaneWrath ArcaneBlast ArcaneMissiles FireBlast Pyroblast ArcanePower PresenceOfMind', 'Fireball Frostbolt'),
        ('Fire', '16/32/3', 'fire', 'Scorch FireBlast Pyroblast Fireball ArcaneBlast Combustion', 'Frostbolt ArcaneWrath'),
        ('Frostfire', '0/29/22', 'fire', 'Scorch FireBlast Pyroblast FrostfireBolt', 'Fireball Frostbolt IceLance'),
        ('Frost', '18/0/33', 'frost', 'Frostbolt ConeOfCold IceBarrier ColdSnap', 'Fireball Scorch FireBlast')):
    lua = cast('mage', spec, RICH); name, text, total = lua.eval('RG.Tracker.Spec()'); check(spec + ' mage talents', text == points and total == 51, text); n = pressed(lua)
    check(spec + ' mage: plays its school', lua.eval('RG.Tracker.model.style') == plays); check(spec + ' mage: uses its spells', set(must.split()) <= set(n), n); check(spec + ' mage: nothing from other schools', not set(never.split()) & set(n), n)
    check(spec + ' mage: armor and Intellect once', n[:2] == ['ArcaneIntellect', 'MageArmor'] and n.count('MageArmor') == 1, n); check(spec + ' mage: keeps going', len(n) >= 30, len(n))
    log = [list(r.values()) for r in lua.eval('Game.log').values()]
    check(spec + ' mage: Arcane Missiles only free', all(r[2] == 0 for r in log if r[0] == 'ArcaneMissiles'), log); check(spec + ' mage: later Pyroblasts with three Heating Up', all(r[4] == 3 for r in log[4:] if r[0] == 'Pyroblast'), log)
    check(spec + ' mage: report', 'plays auto (now %s)' % plays in lua.eval('RG.Report.Text()'))
    dark = cast('mage', spec, RICH + BLIND); h = pressed(dark); check(spec + ' mage, values hidden: the same spells', set(must.split()) - {'IceLance'} <= set(h) and not set(never.split()) & set(h) and abs(len(h) - len(n)) <= 5, h)
    log = [list(r.values()) for r in dark.eval('Game.log').values()]
    check(spec + ' mage, hidden: Missile Barrage seen by its price', all(r[2] == 0 for r in log if r[0] == 'ArcaneMissiles'), log); check(spec + ' mage, hidden: Heating Up seen by cast time', all(r[4] == 3 for r in log[4:] if r[0] == 'Pyroblast'), log)

# Mage: details
lua = cast('mage', 'Fire', RICH); n = pressed(lua, 60); cut = n[:n.index('Combustion')]; check('five Scorches before Combustion', cut.count('Scorch') >= 5, n)
lua = cast('mage', 'Fire', RICH, 'normal', False); n = pressed(lua, 40); check('ordinary creature: no Scorch, no cooldowns', not {'Scorch', 'Combustion', 'EluneLight', 'ArcaneBlast'} & set(n) and {'Fireball', 'FireBlast', 'Pyroblast'} <= set(n), n)
lua = cast('mage', 'Frost', RICH + 'RotationGodDB = { cone = false } '); check('Cone of Cold switched off', 'ConeOfCold' not in pressed(lua, 60))
lua = cast('mage', 'Frost', RICH, 'normal', False); check('cone after five chills', 'ConeOfCold' in pressed(lua, 40)); lua = cast('mage', 'Frost', RICH + BLIND); check('hidden: cone still comes', 'ConeOfCold' in pressed(lua, 60))
for choice, want in (('arcane', 'ArcaneWrath'), ('fire', 'Fireball'), ('frost', 'Frostbolt')):
    lua = cast('mage', 'Arcane', RICH + 'RotationGodDB = { school = "%s" } ' % choice); check('school by hand: ' + choice, want in pressed(lua, 40) and lua.eval('RG.Tracker.model.style') == choice)
for adds, spec, want in ((3, 'Fire', 'Flamestrike'), (4, 'Arcane', 'Flamestrike'), (2, 'Frost', 'Blizzard')):
    check('%d more enemies, %s: %s' % (adds, spec, want), want in pressed(cast('mage', spec, RICH + 'Game.adds = %d ' % adds, 'elite'), 30)); check('counting off, ' + spec, want not in pressed(cast('mage', spec, RICH + 'Game.adds = %d RotationGodDB = { count = false } ' % adds, 'elite'), 30)); check('alone, ' + spec, want not in pressed(cast('mage', spec, RICH, 'elite'), 30))
lua = cast('mage', 'Fire', 'Game.mana = 900 Game.maxMana = 6000 Game.items[8008] = 1 Game.combat = true '); check('a mana gem when low', pressed(lua, 5)[0] == 'ManaRuby')
lua = cast('mage', 'Fire', 'Game.mana = 900 Game.maxMana = 6000 Game.items[8008] = 1 Game.combat = true RotationGodDB = { items = false } '); check('gems switched off', 'ManaRuby' not in pressed(lua, 5))
lua = cast('mage', 'Fire', 'Game.mana = 100 Game.maxMana = 6000 Game.combat = true Game.manaRegen = 0 '); n = pressed(lua, 12); check('dry: Evocation', n[0] == 'Evocation', n)
lua = cast('mage', 'Fire', 'Game.mana = 0 Game.maxMana = 6000 Game.combat = true Game.manaRegen = 0 Game.cd.ev = { Sim.now, 480 } '); check('dry, no Evocation: the wand', pressed(lua, 6)[0] == 'Shoot')
lua = cast('mage', 'Fire', 'Game.mana = 0 Game.maxMana = 6000 Game.combat = true Game.manaRegen = 0 Game.cd.ev = { Sim.now, 480 } Game.gear[18] = nil '); check('no wand: nothing it cannot do', lua.eval('RG.plan[1] == nil or RG.plan[1].poor == true'))
for school, spec, want, off in ((4, 'Fire', 'Frostbolt', 'Fireball'), (16, 'Frost', 'Fireball', 'Frostbolt')):
    for hid in ('', BLIND):
        lua = cast('mage', spec, RICH + hid + 'Game.immuneTo = { [%d] = true } ' % school, 'elite'); n = pressed(lua, 40); check('immune to school %d%s: the other one' % (school, ', hidden' if hid else ''), n.count(want) >= 5 and n[8:].count(off) <= 3, n)
        if not hid: check('remembered by kind', lua.eval('next(RotationGodDB.noSchool) ~= nil and next(RotationGodDB.noBleed) == nil')); check('and in the report', 'Immune to a school' in lua.eval('RG.Report.Text()'))
lua = cast('mage', 'Fire', RICH, 'elite'); lua.execute('Sim.Fire("UNIT_COMBAT", "target", "IMMUNE", "", 0, 16) Sim.Wait(1)'); check("someone else's frost says nothing", lua.eval('RG.Tracker.model.no[16] == nil and RG.Tracker.model.no[4] == nil'))
lua = cast('mage', 'Arcane', RICH + BLIND); lua.execute('Game.combat = true Sim.Wait(1) for i = 1, 3 do Press("ArcaneBlast") Sim.Wait(0.1) end Sim.Wait(0.6)'); check('hidden: Arcane Charges by price', lua.eval('RG.Tracker.model.stack.charges') == 3, lua.eval('RG.Tracker.model.stack.charges')); check('its full price is the lowest', lua.eval('RG.Tracker.model.cost.arcaneBlast') == 195, lua.eval('RG.Tracker.model.cost.arcaneBlast'))
lua = cast('mage', 'Arcane', RICH + BLIND); lua.execute('Game.combat = true Sim.Wait(1) Gain(12536, 15) Sim.Wait(1)'); check('hidden: Clearcasting is not taken for Missile Barrage', lua.eval('RG.Engine.Buff(RG.Tracker.model, "barrage")') == 0)
lua = cast('mage', 'Frost', RICH + BLIND + 'Game.glow = true '); lua.execute('Game.combat = true Sim.Wait(1) Gain(400669, 15) Game.stacks[400669] = 2 Sim.Wait(0.6)'); check('hidden: Fingers of Frost by its glow', lua.eval('RG.Tracker.model.stack.fingers') == 2); lua.execute('Lose(400669) Sim.Wait(0.6)'); check('and gone with it', lua.eval('RG.Engine.Buff(RG.Tracker.model, "fingers")') == 0)
lua = cast('mage', 'Frost', RICH + BLIND); lua.execute('Game.combat = true Sim.Wait(1) Sim.Fire("SPELL_ACTIVATION_OVERLAY_SHOW", 400669) Sim.Wait(0.6)'); check('or by the art on screen', lua.eval('RG.Tracker.model.stack.fingers') == 2)
lua = cast('mage', 'Fire', RICH); lua.execute('Press("Fireball", 1) Sim.Wait(0.3)'); check('an interrupted Fireball uses nothing up', lua.eval('RG.Tracker.model.casting == nil'))

# Mage while leveling: only what is known, never a dead end
for level in (1, 4, 6, 8, 14, 20, 22, 30, 34, 40, 50, 59):
    for build in ('', '-55500000', '--0535', '05020522') if level >= 20 else ('',):
        for hid in ('', BLIND):
            lua = cast('mage', '', 'Level(%d) Build("%s") %s' % (level, build, RICH) + hid, 'normal', False); n = pressed(lua, 25); tag = 'mage level %d %s%s: ' % (level, build, ' hidden' if hid else '')
            check(tag + 'always something', lua.eval('#RG.plan') > 0 and len(n) >= 9, n); check(tag + 'no slow or big spells', not {'Scorch', 'Evocation', 'EluneLight', 'Flamestrike', 'Blizzard'} & set(n), n)
            check(tag + 'armor once', sum(n.count(a) for a in ('FrostArmor', 'IceArmor', 'MageArmor')) == 1, n); check(tag + 'its main spell', ('Fireball' if level < 4 or build.startswith('-5') else 'Frostbolt') in n, n)

# Shaman: every build for 75 seconds on a boss
for spec, points, plays, must, never in (
        ('Elemental', '31/4/16', 'ranged', 'WaterShield FlameShock LightningBolt LightningMastery BloodFury WindfuryTotem StrengthOfEarthTotem ManaSpringTotem SearingTotem', 'EarthShock ChainLightning Stormstrike LightningShield MagmaTotem'),
        ('Focus', '32/11/8', 'ranged', 'LightningShield FlameShock LightningBolt LightningMastery SearingTotem', 'EarthShock ChainLightning Stormstrike WaterShield'),
        ('Enhance', '17/33/1', 'melee', 'LightningShield Stormstrike FlameShock EarthShock LightningBolt FireNova MagmaTotem WindfuryTotem StrengthOfEarthTotem RageOfTheFarseer', 'ChainLightning SearingTotem'),
        ('Resto', '0/0/51', 'ranged', 'WaterShield FlameShock LightningBolt SearingTotem', 'EarthShock ChainLightning Stormstrike')):
    lua = cast('shaman', spec, RICH); name, text, total = lua.eval('RG.Tracker.Spec()'); check(spec + ' shaman talents', text == points and total == 51, text); n = pressed(lua)
    check(spec + ' shaman: fights the way its talents ask', lua.eval('RG.Tracker.model.style') == plays); check(spec + ' shaman: uses its spells', set(must.split()) <= set(n), n); check(spec + ' shaman: nothing else', not set(never.split()) & set(n), n)
    check(spec + ' shaman: long totems once', all(n.count(t) == 1 for t in ('WindfuryTotem', 'StrengthOfEarthTotem', 'ManaSpringTotem')), n); check(spec + ' shaman: keeps going', len(n) >= 22, len(n))
    log = [list(r.values()) for r in lua.eval('Game.log').values()]; at = [r[1] for r in log if r[0] == 'FlameShock']; check(spec + ' shaman: Flame Shock runs out first', all(b - a >= 11.9 for a, b in zip(at, at[1:])), at)
    if plays == 'melee': check('Lightning Bolt at five Maelstrom Weapon', all(r[6] == 5 for r in log if r[0] == 'LightningBolt'), log)
    check(spec + ' shaman: report', 'plays auto (now %s)' % plays in lua.eval('RG.Report.Text()'))
    dark = cast('shaman', spec, RICH + BLIND); h = pressed(dark); check(spec + ' shaman, values hidden: the same', abs(len(h) - len(n)) <= 2 and all(abs(h.count(x) - n.count(x)) <= 2 for x in set(h + n)), (n, h))
    if plays == 'melee': check('hidden: Maelstrom Weapon by cast time', 'LightningBolt' in h and all(r[6] == 5 for r in (list(r.values()) for r in dark.eval('Game.log').values()) if r[0] == 'LightningBolt'))

# Shaman: details
TOTEMS = {'SearingTotem', 'MagmaTotem', 'WindfuryTotem', 'StrengthOfEarthTotem', 'ManaSpringTotem', 'GraceOfAirTotem', 'ManaTideTotem'}
for spec in ('Elemental', 'Enhance'):
    check(spec + ': no totems for an ordinary creature', not TOTEMS & set(pressed(cast('shaman', spec, RICH, 'normal', False), 30))); check(spec + ': totems switched off', not TOTEMS & set(pressed(cast('shaman', spec, RICH + 'RotationGodDB = { totems = false } '), 30)))
    alone = set(pressed(cast('shaman', spec, RICH, 'elite', False), 30)); check(spec + ': an elite alone gets a fire totem', bool({'SearingTotem', 'MagmaTotem'} & alone) and ('WindfuryTotem' in alone) == (spec == 'Enhance'), alone)
lua = cast('shaman', 'Elemental', RICH + 'Game.adds = 2 ', 'elite'); n = pressed(lua, 30); check('several, at range: Chain Lightning, no Magma Totem', 'ChainLightning' in n and not {'MagmaTotem', 'FireNova'} & set(n), n)
lua = cast('shaman', 'Elemental', RICH + 'Game.adds = 2 Game.distance = 4 ', 'elite'); n = pressed(lua, 30); check('several, up close: Magma Totem and Fire Nova', {'ChainLightning', 'MagmaTotem', 'FireNova'} <= set(n), n)
lua = cast('shaman', 'Enhance', RICH + 'Game.adds = 2 ', 'normal', False); n = pressed(lua, 30); check('melee, several ordinary ones: Magma Totem and Fire Nova', {'MagmaTotem', 'FireNova'} <= set(n), n)
lua = cast('shaman', 'Elemental', 'Game.mana = 2000 Game.maxMana = 6000 Game.combat = true '); check('Mana Tide below half', pressed(lua, 6)[0] == 'ManaTideTotem')
for choice in ('ranged', 'melee'): lua = cast('shaman', 'Elemental' if choice == 'melee' else 'Enhance', 'RotationGodDB = { form = "%s" } ' % choice); check('fight by hand: ' + choice, lua.eval('RG.Tracker.model.style') == choice)
lua = cast('shaman', 'Enhance', RICH); pressed(lua, 20); lua.execute('Game.away = true Sim.Wait(1)'); n = pressed(lua, 12); check('walked away from the totems: put down again, once', all(n.count(t) == 1 for t in ('WindfuryTotem', 'ManaSpringTotem')), n)
lua = cast('shaman', 'Enhance', RICH); pressed(lua, 20); lua.execute('Game.away = true Game.noAttack = true Sim.Wait(1)'); n = pressed(lua, 40); check("a buff that never shows is no reason to repeat a totem", n.count('StrengthOfEarthTotem') <= 1, n)
lua = cast('shaman', 'Enhance', RICH); pressed(lua, 20); lua.execute('Game.combat = false Sim.Wait(12) Target(Enemy("worldboss")) Sim.Wait(0.2)'); n = pressed(lua, 12); check('next fight: a new fire totem', 'MagmaTotem' in n, n)
lua = cast('shaman', 'Elemental', RICH + 'Game.immuneTo = { [8] = true } ', 'elite'); n = pressed(lua, 40); check('immune to lightning: a try or two, then fire', n.count('LightningBolt') <= 6 and 'FlameShock' in n, n)
lua = cast('shaman', 'Elemental', RICH + 'Game.immuneTo = { [4] = true } ', 'elite'); n = pressed(lua, 40); check('immune to fire: one Flame Shock', n.count('FlameShock') <= 3 and n.count('LightningBolt') >= 8, n)

# Shaman while leveling
for level in (1, 4, 8, 10, 14, 20, 26, 32, 40, 50, 59):
    for build in ('', '05335', '-0550301100', '--5533') if level >= 20 else ('',):
        for hid in ('', BLIND, 'Game.noAttack = true '):
            lua = cast('shaman', '', 'Level(%d) Build("%s") %s' % (level, build, RICH) + hid, 'normal', False); n = pressed(lua, 25); tag = 'shaman level %d %s%s: ' % (level, build, ' hidden' if hid == BLIND else ' no reach' if hid else '')
            check(tag + 'pulls with Lightning Bolt', [x for x in n if x != 'LightningShield'][0] == 'LightningBolt', n); check(tag + 'no totems, no cooldowns', not (TOTEMS | {'BloodFury', 'ChainLightning'}) & set(n), n)
            check(tag + 'shield once', n.count('LightningShield') == (level >= 8), n); check(tag + 'shocks', ('FlameShock' in n) == (level >= 10) and (level < 4 or 'EarthShock' in n or 'LightningBolt' in n[4:]), n)

# Paladin: every build for 75 seconds on a boss
def paladin(spec, setup='', kind='worldboss', group=True): return cast('paladin', spec, RICH + setup, kind, group)
def used_up(lua): return [list(r.values()) for r in lua.eval('Used').values()]
for spec, points, plays, must, never in (
        ('Unsealed', '12/8/31', 'ret', 'SealOfTheCrusader Judgement SealOfCommand SealOfRighteousness HolyStrike Consecration', 'SealOfFury Exorcism HolyWrath HammerOfWrath HolyShield RighteousFury SwiftJudgement HolyShock'),
        ('Shock', '23/0/28', 'ret', 'SealOfTheCrusader Judgement SealOfCommand HolyStrike Consecration HolyShock DivineFavor', 'SealOfFury SealOfRighteousness Exorcism HolyWrath HammerOfWrath HolyShield RighteousFury'),
        ('Prot', '0/35/16', 'prot', 'RighteousFury SealOfTheCrusader Judgement SwiftJudgement SealOfFury HolyShield HolyStrike Consecration', 'SealOfCommand SealOfRighteousness Exorcism HolyWrath HammerOfWrath')):
    lua = paladin(spec); name, text, total = lua.eval('RG.Tracker.Spec()'); check(spec + ' paladin talents', text == points and total == 51, text); n = pressed(lua)
    check(spec + ' paladin: fights the way its talents ask', lua.eval('RG.Tracker.model.style') == plays); check(spec + ' paladin: uses its spells', set(must.split()) <= set(n), n); check(spec + ' paladin: nothing else', not set(never.split()) & set(n), n)
    check(spec + ' paladin: the Crusader first, once', n[:3 if plays == 'prot' else 2][-2:] == ['SealOfTheCrusader', 'Judgement'] and n.count('SealOfTheCrusader') == 1, n); check(spec + ' paladin: keeps going', len(n) >= 28, len(n))
    check(spec + ' paladin: judges on cooldown', n.count('Judgement') >= (8 if plays == 'ret' else 7), n.count('Judgement'))
    if spec == 'Shock': check('Divine Favor goes into Holy Shock', n[n.index('DivineFavor') + 1] == 'HolyShock', n)
    if spec == 'Unsealed': u = used_up(lua); check('Echoes of Command are used three at a time', len(u) >= 8 and all(r[1] == 3 for r in u if r[0] == 'SealOfCommand'), u); check('Judgement goes off under Seal of Command', lua.eval('(function() local n, all = 0, 0 for _, s in ipairs(Judged) do all = all + 1 if s == "SealOfCommand" then n = n + 1 end end return n / all end)()') >= 0.75)
    check(spec + ' paladin: report', 'plays auto (now %s)' % plays in lua.eval('RG.Report.Text()') and 'your swings' in lua.eval('RG.Report.Text()'))
    for more in (BLIND, BLIND + 'Game.mute = true ', BLIND + 'Game.miss = 0.1 ', 'Game.miss = 0.1 '):
        dark = paladin(spec, more); h = pressed(dark); check(spec + ' paladin, %s: much the same' % more, abs(len(h) - len(n)) <= 4 and set(must.split()) <= set(h) and not set(never.split()) & set(h), (len(n), len(h), h))
        if spec == 'Unsealed': u = [r[1] for r in used_up(dark) if r[0] == 'SealOfCommand']; check('Echoes, %s' % more, len(u) >= 5 and sum(u) / len(u) >= (2.2 if 'mute' in more else 2.5), u)

# Paladin: details
lua = paladin('Unsealed', 'RotationGodDB = { crusader = false } '); n = pressed(lua, 40); check('the Crusader switched off', 'SealOfTheCrusader' not in n and n[:2] == ['SealOfCommand', 'Judgement'], n)
lua = paladin('Unsealed', '', 'normal', False); n = pressed(lua, 30); check('an ordinary creature: no Crusader', 'SealOfTheCrusader' not in n and n[:3] == ['SealOfCommand', 'Judgement', 'HolyStrike'], n)
lua = paladin('Unsealed', 'Game.distance = 9 '); lua.execute('Mark(20303, 30) Sim.Wait(0.3)'); n = pressed(lua, 6); check('another paladin judged the Crusader already', n[0] == 'SealOfCommand', n)
lua = paladin('Prot', '', 'elite'); n = pressed(lua, 30); check('a tank pulls an elite with the Crusader', n[:3] == ['RighteousFury', 'SealOfTheCrusader', 'Judgement'], n)
lua = paladin('Prot', '', 'normal', False); n = pressed(lua, 30); check('alone, ordinary: straight to Seal of Fury', 'SealOfTheCrusader' not in n and 'SealOfFury' in n, n)
lua = paladin('Prot', 'Game.gear[17] = nil '); n = pressed(lua, 30); check('no shield: no Holy Shield, and it plays Retribution', 'HolyShield' not in n and lua.eval('RG.Tracker.model.style') == 'ret', n)
lua = paladin('Prot', 'Game.gear[17] = nil RotationGodDB = { duty = "prot" } '); n = pressed(lua, 30); check('no shield, Prot by hand: still no Holy Shield', 'HolyShield' not in n and 'SealOfFury' in n, n)
lua = paladin('Unsealed', 'RotationGodDB = { duty = "prot" } '); check('Prot by hand', 'SealOfFury' in pressed(lua, 20) and lua.eval('RG.Tracker.model.style') == 'prot'); lua = paladin('Prot', 'RotationGodDB = { duty = "ret" } '); check('Ret by hand: no Seal of Fury', 'SealOfFury' not in pressed(lua, 20))
def undead(spec, more='', kind='elite', s=40, type_=6):
    lua = paladin(spec, more, kind); lua.execute('local e = Enemy("%s") e.type = %d Target(e) Sim.Wait(0.3)' % (kind, type_)); return pressed(lua, s)
for spec in ('Unsealed', 'Shock', 'Prot'):
    for kind in (6, 3): check(spec + ': Exorcism on undead and demons, %d' % kind, 'Exorcism' in undead(spec, type_=kind))
    check(spec + ': not on beasts', not {'Exorcism', 'HolyWrath'} & set(undead(spec, 'Game.adds = 2 ', type_=1)))
    n = undead(spec, 'Game.adds = 2 '); check(spec + ': Holy Wrath for a pack of undead', ('HolyWrath' in n) == (spec != 'Prot'), n)
    lua = paladin(spec); lua.execute('Follow(5) Game.dying = true'); n = pressed(lua, 20); check(spec + ': Hammer of Wrath when the game lights it up', 'HammerOfWrath' in n, n)
for more, want in (('', True), ('Game.reveal = false ', False)):
    lua = paladin('Unsealed', 'Game.hide = { guid = true } ' + more, 'elite'); lua.execute('Sim.Wait(0.5) Game.dungeon = true local e = Enemy("elite") e.type = 6 Target(e) Sim.Wait(0.3)'); n = pressed(lua, 30); check('kind hidden, range check %s' % ('tells' if want else 'says nothing'), ('Exorcism' in n) == want, n)
    lua.execute('Game.combat = false local e = Enemy("elite") e.type = 1 Target(e) Sim.Wait(0.3)')
    if want: check('kind hidden, a beast', 'Exorcism' not in pressed(lua, 20))
lua = paladin('Unsealed', 'Game.immuneTo = { [2] = true } ', 'elite'); lua.execute('local e = Enemy("elite") e.type = 6 Target(e) Sim.Wait(0.3)'); n = pressed(lua, 40); check('immune to holy: Exorcism tried once or twice', n.count('Exorcism') <= 2 and n.count('HolyStrike') >= 3, n)
lua = cast('paladin', 'Unsealed', 'Game.mana = 1500 Game.maxMana = 4000 Game.manaRegen = 5 ', 'normal', False); check('alone and low: no Consecration', 'Consecration' not in pressed(lua, 20))
lua = paladin('Unsealed', 'Game.distance = 25 ', 'normal', False); first = lua.eval('Shown()'); check('from afar: seal, judge, walk in', first.startswith('SealOfCommand Judgement HolyStrike'), first)
lua = paladin('Prot', 'Game.adds = 2 ', 'elite'); n = pressed(lua, 20); check('a pack: Consecration before Holy Strike', n.index('Consecration') < n.index('HolyStrike'), n)

# Paladin while leveling
def raised(level, hid):
    for build in ('', '--0523300121', '-053021023', '05025210221') if level >= 20 else ('',):
        for hands in ('', 'Game.gear[17] = nil '):
            lua = paladin('', 'Level(%d) Build("%s") %s' % (level, build, hands) + hid, 'normal', False); n = pressed(lua, 35); tag = 'paladin level %d %s%s%s: ' % (level, build, hid, hands); tank = build.startswith('-0') and not hands; best = 'SealOfFury' if tank else 'SealOfCommand' if build.startswith('--') else 'SealOfRighteousness'
            check(tag + 'its seal first and kept up', [x for x in n if x != 'RighteousFury'][0] == best and n.count(best) >= 2 and not {x for x in n if x.startswith('Seal')} - {best}, n)
            check(tag + 'judges', ('Judgement' in n) == (level >= 4), n); check(tag + 'strikes', ('HolyStrike' in n) == (level >= 6), n); check(tag + 'no cooldowns', 'DivineFavor' not in n, n)

# Paladin while leveling, part 1
for level in (1, 4, 6, 10, 14, 20, 29, 34): raised(level, '')

# Paladin while leveling, part 2
for level in (40, 44, 50, 59): raised(level, '')

# Paladin while leveling, part 3
for level in (1, 4, 6, 10, 14, 20, 29, 34): raised(level, BLIND)

# Paladin while leveling, part 4
for level in (40, 44, 50, 59): raised(level, BLIND)

# Paladin while leveling, part 5
for level in (1, 4, 6, 10, 14, 20, 29, 34): raised(level, 'Game.noAttack = true ')

# Paladin while leveling, part 6
for level in (40, 44, 50, 59): raised(level, 'Game.noAttack = true ')

# Paladin while leveling, part 7
for level in (1, 4, 6, 10, 14, 20, 29, 34): raised(level, BLIND + 'Game.mute = true ')

# Paladin while leveling, part 8
for level in (40, 44, 50, 59): raised(level, BLIND + 'Game.mute = true ')

# Mage and shaman: reminders, settings, talents, pictures
def said(game, setup):
    lua = cast(game, 'Prot' if game == 'paladin' else '', 'IsResting = function() return Game.rest end ' + setup); lua.execute('Sim.Wait(1)'); return lua.eval('(function() local t = {} for _, f in ipairs(Sim.frames) do if f._parent == RotationGodPoisons and f._shown and f.hand and RotationGodPoisons._shown then t[#t + 1] = f.hand:GetText() .. ": " .. f.say:GetText() end end return table.concat(t, ", ") end)()')
for game, setup, want in (('mage', '', ''), ('mage', 'Game.known[759] = "x" Game.known[10054] = "x"', 'Mana gem: None'), ('mage', 'Game.known[10054] = "x" Game.items[8007] = 1', ''), ('mage', 'Game.known[10054] = "x" Game.rest = true', ''), ('mage', 'Game.known[10054] = "x" RotationGodDB = { poisons = false }', ''),
        ('shaman', '', 'Weapon: No buff'), ('shaman', 'Game.imbue = { [0] = 1800 }', ''), ('shaman', 'Game.imbue = { [0] = 110 }', 'Weapon: 2 min left'), ('shaman', 'Game.rest = true', ''), ('shaman', 'Game.gear = {}', ''), ('shaman', 'Level(1)', ''),
        ('paladin', 'Game.known[19740] = "x" Game.known[465] = "x"', 'Blessing: None, Aura: None, Righteous Fury: Off'), ('paladin', 'Game.known[19740] = "x" Game.known[465] = "x" Gain(25898, 900) Gain(10301, 9000)', 'Righteous Fury: Off'), ('paladin', 'Game.known[19740] = "x" Gain(20217, 900) Gain(25780, 900)', ''),
        ('paladin', 'Unsealed() Gain(25780, 900)', 'Righteous Fury: Still on'), ('paladin', 'Unsealed()', ''), ('paladin', 'Game.group = false', ''), ('paladin', 'Game.known[19740] = "x" Game.combat = true', ''), ('paladin', 'Game.known[19740] = "x" Game.rest = true', ''), ('paladin', 'Level(1)', '')):
    got = said(game, setup + ' '); check('%s reminder: %s' % (game, setup or 'nothing special'), got == want, got)
for game, spec, want in (('mage', 'Fire', ('School', 'Step in for Cone of Cold', 'Mana gems', 'Count enemies', 'Mana gem', 'Mana bar', 'Arcane')), ('shaman', 'Enhance', ('Totems', 'Count enemies', 'Weapon buff', 'Mana bar', 'Ranged', 'Enhance')), ('paladin', 'Unsealed', ('Judge the Crusader', 'Count enemies', 'Blessing, aura and Righteous Fury', 'Mana bar', 'Prot', 'Ret', 'Holy'))):
    lua = cast(game, spec); lua.execute('RotationGodMinimapButton:Click()'); t = lua.eval('(function() local t = {} for _, f in ipairs(Sim.frames) do for _, c in ipairs(f._children) do if c._text then t[#t + 1] = c._text end end end return table.concat(t, "|") end)()')
    check(game + ' settings', all(x in t for x in want) and 'Backstab' not in t and "Hunter's Mark" not in t, t)
for game, specs, count in (('mage', ('Arcane', 'ArcaneFire', 'Fire', 'Frostfire', 'Frost'), 6), ('shaman', ('Elemental', 'Focus', 'Enhance', 'Resto'), 4), ('paladin', ('Unsealed', 'Shock', 'Prot', 'Heal'), 4)):
    for spec in specs: lua = cast(game, spec); check(spec + ': its own build is recognised, nothing to fix', lua.eval('RG.Talents.Advice().missing') == 0 and lua.eval('RG.Talents.Advice().wrong') == 0, lua.eval('RG.Talents.Say(RG.Talents.Advice())'))
    check(game + ': all builds tried', lua.eval('#RG.class.builds') == count)
    for i in range(1, count + 1): lua = H.boot('Level(60)', game); got = lua.eval('(function() local b, have = RG.class.builds[%d], {} for p = 1, 51 do local add = RG.Talents.Next(have, b, 1) local id = next(add) if not id then return p end have[id] = (have[id] or 0) + 1 end return "all" end)()' % i); check('%s build %d can be reached point by point' % (game, i), got == 'all', got)
if len(sys.argv) > 1:
    for game, spec in (('mage', 'Fire'), ('shaman', 'Enhance'), ('paladin', 'Unsealed')): lua = cast(game, spec, 'Game.known[10054] = "x" '); lua.execute('Follow(16) Sim.Wait(1.5)'); H.shot(lua, sys.argv[1] + '/%s_bar.png' % game, (440, 520, 880, 760)); lua.execute('RotationGodMinimapButton:Click() RotationGodSettings:Hide() OpenTalents()'); H.shot(lua, sys.argv[1] + '/%s_talents.png' % game, (30, 40, 1250, 780))

# The settings window: tabs, whole pixels at every resolution, nothing outside its card
TAB = 'for _, f in ipairs(Sim.frames) do if f._type == "Button" and f.label and f.label:GetText() == "%s" then f:Click() break end end '
EDGES = '''(function() local win, k = RotationGodSettings, %s local out, n = {}, 0
    for _, o in ipairs(DrawList()) do if o.kind == "tex" and o.file:find("ui_") then n = n + 1 for _, v in ipairs({ o.l * k, o.t * k, o.r * k, o.b * k }) do if math.abs(v - math.floor(v + 0.5)) > 0.02 then out[#out + 1] = o.file:match("ui_%%S+") .. " " .. v end end end end
    return n > 50 and table.concat(out, ", ", 1, math.min(6, #out)) or "nothing drawn" end)()'''
for wide, high, scale, want in ((2560, 1600, 1, 'ui_%S+_20'), (1280, 800, 1, '_10'), (1920, 1200, 1, '_15'), (3840, 2400, 1, '_30'), (2560, 1600, 0.7, '_15'), (1366, 854, 0.64, '_10')):
    for game, names_ in ((g, ('Rotation', 'Look', 'Extras', 'Talents')) for g in ('rogue', 'hunter', 'mage', 'shaman', 'paladin')):
        lua = H.boot('Sim.wide, Sim.tall, UIParent._scale = %d, %d, 1 %s' % (wide, high, {'rogue': 'Subtlety()', 'hunter': 'Weave()', 'mage': 'Fire()', 'shaman': 'Enhance()', 'paladin': 'Unsealed()'}[game]), game); lua.execute('UIParent.GetEffectiveScale = function() return %g end UIParent.GetHeight = function() return 800 / %g end UIParent.GetWidth = function() return 1280 / %g end RotationGodMinimapButton:Click()' % (scale, scale, scale))
        for one in names_:
            lua.execute(TAB % one); bad = lua.eval(EDGES % (high / 800)); check('whole pixels: %dx%d at %g, %s, %s' % (wide, high, scale, game, one), bad == '', bad)
        l, b, r, t = lua.eval('Rect(RotationGodSettings)'); check('fits the screen: %dx%d at %g, %s' % (wide, high, scale, game), l >= 0 and b >= 0 and r <= 1280 and t <= 800, (l, b, r, t))
for game, spec in (('rogue', 'Subtlety'), ('hunter', 'Marks'), ('mage', 'Fire'), ('shaman', 'Enhance'), ('paladin', 'Unsealed')):
    lua = H.boot(spec + '() Game.items[5140] = 20 ', game); lua.execute('Sim.fontsLoaded = true RotationGodMinimapButton:Click()')
    for one in ('Rotation', 'Look', 'Extras', 'Talents'):
        lua.execute(TAB % one); shown = lua.eval('(function() local n = "" for _, p in ipairs(RotationGodSettings.pages) do if p._shown then n = n .. p.name end end return n end)()'); check(game + ' tab: ' + one, shown == one, shown)
        clash = lua.eval('''(function() local out = {} for _, f in ipairs(Sim.frames) do if f._points and f._w == 368 and f._h == 36 then local name, l0, _, r0 = f._children[#f._children], Rect(f)
            local _, _, nr = Rect(name) for _, o in ipairs(Sim.frames) do if o._parent == f and o._shown then local ol = Rect(o) if ol < nr + 4 then out[#out + 1] = name:GetText() end end end end end return table.concat(out, ", ") end)()'''); check(game + ' ' + one + ': no label under its control', clash == '', clash)
        if len(sys.argv) > 1: lua.execute('Sim.Wait(0.2)'); H.shot(lua, sys.argv[1] + '/new_%s_%s.png' % (game, one), tuple(int(v) + d for v, d in zip((lambda l, b, r, t: (l, 800 - t, r, 800 - b))(*lua.eval('Rect(RotationGodSettings)')), (-6, -6, 7, 7))))

# The Flash Powder reminder pulses
def shades(setup, more='', map=1453, resting=True):
    lua = start('Subtlety', BLADES + 'Game.resting = %s C_Map = { GetBestMapForUnit = function() return %s end } Game.items[5140] = %s ' % (str(resting).lower(), map, setup)); lua.execute(more + ' Sim.Wait(0.6)'); return lua.eval('''(function() local low, high = 9, 0 for i = 1, 40 do Sim.Wait(0.05) for _, f in ipairs(Sim.frames) do if f.hand and f._shown and f.hand:GetText() == "Flash Powder" then low, high = math.min(low, f.back._color[1]), math.max(high, f.back._color[1]) end end end return low, high end)()''')
low, high = shades('0'); check('none left: pulses', low < 0.12 and high > 0.5, (low, high))
low, high = shades('3'); check('a few left: pulses too', high > 0.5, (low, high))
low, high = shades('0', 'RG.Set("flash", false)'); check('switched off: still', high < 0.08 and low < 1, (low, high))
low, high = shades('20'); check('enough: not shown', low == 9, (low, high))
for city in range(1453, 1459): low, high = shades('0', map=city); check('flashes in capital %d' % city, high > 0.5, (low, high))
low, high = shades('0', resting=False); check('flashes in a capital where you do not rest', high > 0.5, (low, high))
low, high = shades('0', map=1439, resting=False); check('outside: shown, but still', high < 0.08 and low < 1, (low, high))
low, high = shades('0', map=1439); check('at an inn elsewhere: not shown', low == 9, (low, high))
low, high = shades('0', map='nil', resting=False); check('map unknown: shown, but still', high < 0.08 and low < 1, (low, high))
lua = start('Subtlety', BLADES + 'Game.resting = true Game.poison = {} C_Map = { GetBestMapForUnit = function() return 1455 end } Game.items[5140] = 0 '); check('in a capital: Flash Powder only, no poisons', pois(lua) == 'Flash Powder: None', pois(lua))
lua = start('Subtlety', BLADES + 'Game.poison = { [1] = 110 } Game.items[5140] = 20 '); lua.execute('RotationGodMinimapButton:Click() RG.Set("flash", true) RG.FlashNow(true) Sim.Wait(0.6)'); check('switching it on shows it for a moment', 'Flash Powder: Preview' in pois(lua), pois(lua)); lua.execute('Sim.Wait(4)'); check('then it is gone', 'Preview' not in pois(lua), pois(lua))
if len(sys.argv) > 1: lua = start('Subtlety', BLADES + 'Game.poison = { [1] = 110 } Game.items[5140] = 0 '); lua.execute('Sim.Wait(1.7)'); H.shot(lua, sys.argv[1] + '/flash.png', (480, 520, 860, 760))
for spec in HUNTS:
    lua = hunt(spec); check(spec + ': its own build is recognised, nothing to fix', lua.eval('RG.Talents.Advice().missing') == 0 and lua.eval('RG.Talents.Advice().wrong') == 0, lua.eval('RG.Talents.Say(RG.Talents.Advice())'))
for i in range(1, 6):
    lua = H.boot('Level(60)', 'hunter'); got = lua.eval('(function() local b, have = RG.class.builds[%d], {} for p = 1, 51 do local add = RG.Talents.Next(have, b, 1) local id = next(add) if not id then return p end have[id] = (have[id] or 0) + 1 end return "all" end)()' % i); check('leveling: build %d can be reached point by point' % i, got == 'all', got)
if len(sys.argv) > 1:
    lua = hunt('Beasts', 'Game.pet = false Game.ammo = 60 '); lua.execute('Follow(16) Sim.Wait(1.5)'); H.shot(lua, sys.argv[1] + '/hunter_bar.png', (440, 520, 880, 760))
# Several enemies, no boss: Rupture on each at three points, Eviscerate on the dying
def crowd(adds=2, kind='elite', setup='', spec='Subtlety', cp=3, more=''):
    lua = start(spec, setup, kind); lua.execute('Game.adds = %d Game.combat = true Game.stealth = false Game.cp = %d Game.energy = 60 Game.cd[1329549] = { Sim.now, 9 } %s Sim.now = Sim.now + 1 Sim.Wait(0.6)' % (adds, cp, more)); return lua
first = lambda lua: lua.eval('Shown()').split(' ')[0]
for hidden in ('', HIDE):
    tag = ' (hidden)' if hidden else ''
    check('three close: Rupture at three points' + tag, first(crowd(setup=hidden)) == 'Rupture', first(crowd(setup=hidden)))
    check('and before Death Mark at five' + tag, first(crowd(setup=hidden, cp=5)) == 'Rupture')
    check('not below three' + tag, first(crowd(setup=hidden, cp=2)) == 'Hemorrhage')
    check('two close: as before' + tag, first(crowd(1, setup=hidden)) == 'Hemorrhage' and first(crowd(1, setup=hidden, cp=5)) == 'DeathMark')
    check('a boss with helpers: as before' + tag, first(crowd(3, 'boss', hidden, cp=5)) == 'DeathMark' and not crowd(3, 'boss', hidden, cp=5).eval('RG.Tracker.model.pack'))
    lua = crowd(setup=hidden, cp=5); lua.execute('Sim.Fire("ENCOUNTER_START") Sim.Wait(0.5)'); check('a boss fight starting ends it' + tag, first(lua) == 'DeathMark', first(lua))
    lua.execute('Target(Enemy("normal")) Game.cp = 5 Sim.Wait(0.5)'); check('also on its helpers' + tag, first(lua) == 'DeathMark', first(lua))
    lua = crowd(setup=hidden); lua.execute('Press("Rupture") Sim.Wait(1.1) Game.cp = 4 Game.energy = 60 Sim.Wait(0.5)'); check('with Rupture up: Death Mark' + tag, first(lua) == 'DeathMark', first(lua))
    lua.execute('Target(Enemy("elite")) Game.cp = 3 Game.energy = 60 Sim.Wait(0.5)'); check('the next enemy: Rupture again' + tag, first(lua) == 'Rupture', first(lua))
    lua.execute('Game.adds = 0 Sim.Wait(0.5)'); check('goes on with one left' + tag, first(lua) == 'Rupture', first(lua))
    lua.execute('Game.combat = false Sim.Wait(0.5) Game.combat = true Sim.Wait(0.5)'); check('over with the fight' + tag, first(lua) == 'Hemorrhage', first(lua))
    # The dying: the game draws it, the addon never learns the health
    lua = crowd(setup=hidden, more='Game.target.health = 0.9'); check('healthy: nothing over the icon' + tag, not lua.eval('Over()'))
    lua.execute('Game.target.health = 0.55 Sim.Wait(0.2)'); check('dying: Eviscerate over the icon' + tag, lua.eval('Over()') and lua.eval('RG.last.icon._file ~= nil') and lua.eval('RG.Tracker.model.low') is False)
    lua.execute('Game.cp = 2 Sim.Wait(1)'); check('not below three points' + tag, not lua.eval('Over()'))
    check('not with two enemies' + tag, not crowd(1, setup=hidden, more='Game.target.health = 0.3').eval('Over()'))
    check('not on a boss' + tag, not crowd(3, 'boss', hidden, more='Game.target.health = 0.3').eval('Over()'))
lua = crowd(setup='Game.open = true ', cp=4, more='Game.target.health = 0.3'); check('health readable: Eviscerate itself', first(lua) == 'Eviscerate' and not lua.eval('Over()'), first(lua))
lua = crowd(setup='Game.refuse = true ', more='Game.target.health = 0.3'); check('the game refuses: no icon, no error', not lua.eval('Over()') and 'dying refused' in lua.eval('RG.Report.Text()'), lua.eval('RG.Report.Text()')[:400])
lua = crowd(setup='UnitHealthPercent = nil C_CurveUtil = nil ', more='Game.target.health = 0.3'); check('a client without it: no error', first(lua) == 'Rupture' and not lua.eval('Over()'))
lua = crowd(setup='RotationGodDB = { count = false } ', cp=5); check('switched off: as before', first(lua) == 'DeathMark')
lua = crowd(more='local e = Enemy("elite") e.type = 9 Target(e) Game.cp = 4'); check('no Rupture on what cannot bleed', first(lua) == 'DeathMark', first(lua))
# Blade Flurry on ordinary enemies: two or more close, after Slice and Dice. Adrenaline Rush stays with bosses.
for hidden in ('', HIDE):
    tag = ' (hidden)' if hidden else ''
    for spec in ('Combat', 'CombatDaggers'):
        n = names(follow(crowd(1, spec=spec, setup=hidden), 40)); check(spec + ': Blade Flurry with two close' + tag, n.count('BladeFlurry') == 1 and 'SliceAndDice' in n[:n.index('BladeFlurry')] and not {'AdrenalineRush', 'ColdBlood', 'ThistleTea', 'Vanish'} & set(n), n)
    n = names(follow(crowd(0, spec='Combat', setup=hidden), 40)); check('one enemy: none' + tag, 'BladeFlurry' not in n, n)
    n = names(follow(crowd(0, 'worldboss', spec='Combat', setup=hidden), 60)); check('a boss: both, as before' + tag, {'BladeFlurry', 'AdrenalineRush'} <= set(n), n)
n = names(follow(crowd(1, spec='Combat', setup='RotationGodDB = { cooldowns = "never" } '), 40)); check('cooldowns never: no Blade Flurry', 'BladeFlurry' not in n, n)
n = names(follow(crowd(1, spec='Combat', setup='RotationGodDB = { count = false } '), 40)); check('not counting enemies: no Blade Flurry', 'BladeFlurry' not in n, n)
for spec in ('Assassination',):
    check(spec + ': the same with three enemies', names(follow(crowd(2, spec=spec), 25)) == names(follow(crowd(0, spec=spec), 25)) and not crowd(2, spec=spec, more='Game.target.health = 0.2').eval('Over()'))
n = names(follow(crowd(3), 60)); check('three enemies, staying on one: all of it can be pressed', {'Rupture', 'DeathMark', 'Hemorrhage', 'Shank'} <= set(n), n)
check('the report tells', 'pull of several' in (lambda l: (follow(l, 5), l.eval('RG.Report.Text()'))[1])(crowd()))
if len(sys.argv) > 1:
    lua = crowd(more='Game.target.health = 0.3 Game.keys = { ACTIONBUTTON4 = "4" } Game.bars = { [11300] = { 4 } }'); lua.execute('Sim.fontsLoaded = true RG.ForgetKeys() Sim.Wait(0.3)'); H.shot(lua, sys.argv[1] + '/dying.png', (480, 520, 860, 680))
    lua.execute('Game.target.health = 1 Sim.Wait(0.3)'); H.shot(lua, sys.argv[1] + '/pack.png', (480, 520, 860, 680))
    lua.execute('RotationGodMinimapButton:Click() Sim.Wait(0.3)'); H.shot(lua, sys.argv[1] + '/pack_settings.png', (300, 0, 1280, 800))

# News of a newer version
V = 'Sent = {} Later = {} C_Timer = { After = function(s, f) Later[#Later + 1] = f end } C_ChatInfo = { RegisterAddonMessagePrefix = function() end, SendAddonMessage = function(p, t, c) Sent[#Sent + 1] = p .. t .. c end } IsInGuild = function() return true end print = function(t) Sim.prints[#Sim.prints + 1] = t end '
def heard(more, setup=''):
    lua = H.boot(V + setup); lua.execute(more); return lua
lua = heard('Later[1]()'); check('tells the guild its version, nothing else', lua.eval('table.concat(Sent, " ")') == 'RotationGod' + lua.eval('RG.VERSION') + 'GUILD', lua.eval('table.concat(Sent, " ")'))
lua = heard('for i = 1, 3 do Sim.Fire("CHAT_MSG_ADDON", "RotationGod", "1.0.0", "GUILD") end'); check('a newer one: one line', lua.eval('#Sim.prints') == 1 and '1.0.0' in lua.eval('Sim.prints[1]'))
lua = heard('Sim.Fire("CHAT_MSG_ADDON", "RotationGod", "0.1.0", "GUILD") Later[2]()'); check('an older one gets an answer', lua.eval('#Sim.prints') == 0 and lua.eval('#Sent') == 1)
lua = heard('Sim.Fire("CHAT_MSG_ADDON", "RotationGod", "99.0.0", "GUILD") Sim.Fire("CHAT_MSG_ADDON", "RotationGod", "|cffx", "GUILD") Sim.Fire("CHAT_MSG_ADDON", "Other", "1.0.0", "GUILD") Sim.Fire("CHAT_MSG_ADDON", Hidden("RotationGod"), Hidden("1.0.0"), Hidden("GUILD"))'); check('nonsense is ignored', lua.eval('#Sim.prints') == 0)
lua = heard('Later[1]() Sim.Fire("CHAT_MSG_ADDON", "RotationGod", "1.0.0", "GUILD")', 'RotationGodDB = { updates = false } '); check('switched off: silent', lua.eval('#Sent + #Sim.prints') == 0)
lua = H.boot('Level(12)', 'hunter'); check('no target: hidden', not lua.eval('RotationGodBar:IsShown()'))
print('%d passed, %d failed' % (passed, failed)); sys.exit(failed > 0)
