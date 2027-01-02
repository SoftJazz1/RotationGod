# RotationGod notes

## How it works
- `Classes/Rogue.lua`: the simulator's priority list, one for all specs. Lines for abilities you don't know are skipped. Differences are marked "Ours".
- `Engine.lua`: plays the list forward from the current state: first castable line goes, otherwise energy ticks on.
- `Tracker.lua`: reads the game where it can. Where the game hides a value in fights, it is worked out from your own casts.

## Source
WoWSims Forever commit 98b4a38 (2026-12-27): `ui/specs/rogue/dps/apls/default.apl.json`, `sim/rogue`, `sim/core/spelldata`. The list was copied over by hand and tested on its own. The simulator itself was not run.

## Not confirmed in the game
- The suggestions. In game so far: it loads, the minimap button and settings open, talents are read (Combat 17/34/0).
- Which values are hidden in fights. The report counts them.
- Energy coming back at 10 a second, per-point values of talents with only some points in them, Thistle Tea's cooldown.
- Whether combo points stay on the enemy or on you. Only matters if they are hidden.

## Known limits
- The lists are for long fights on one enemy. The simulator's rules for the last seconds of a fight are left out, because enemy health is hidden.
- It can't see whether you are behind the enemy.
- With energy hidden, random gains (Relentless Strikes below five points, Ruthlessness, Seal Fate) are only noticed through what lights up as affordable.
- Expose Armor, potions and trinkets are not suggested. Ambush is not either: the simulator's list has it off.

## Shank's energy cutoff (2026-12-27)

The simulator's list uses Shank at 80 energy or less. Its energy is 25, plus 3 for each point in Flash of Steel, so with 5/5 that loses energy above 65 (75 with Vigor).
The simulator itself was built from commit 98b4a38 and run: Night Elf, its pre-raid gear, no raid buffs, fights of 20, 60 and 180 seconds, 3000 to 6000 fights each, everything the same but the cutoff.

| Build | Cutoff 65 against 80 | Cutoff 50 against 80 |
|---|---|---|
| Combat, Sinister Strike | -0.02%, -0.04%, -0.06% | +0.22%, -0.09%, -0.07% |
| Combat, Venom | -0.17%, 0.00%, -0.04% | -1.64%, -0.13%, -0.12% |
| Assassination, Mutilate | +0.01%, -0.01%, -0.03% | +0.21%, -0.57%, -0.40% |

So the addon uses Shank only when none of its energy is lost, worked out from your talents and maximum energy. Without Flash of Steel that is the simulator's 80.

## Talents

- Trees and builds: `ui/sim/talents/trees/rogue.json` and `ui/specs/rogue/dps/presets.ts`, same commit. The simulator offers these builds at 60. Which is best was not compared here.
- The order while leveling is ours: main tree first, as deep as it already reaches.
- Not confirmed in the game: free points from `C_Traits.GetTreeCurrencyInfo`, the marks on the talents page (`PlayerSpellsFrame.TalentsFrame`, Forever's client source).

## Bosses (0.2.1)

Big cooldowns, Vanish and Preparation are suggested on bosses only. A boss is what `UnitIsBossMob` says (the game's own target frame uses it), a world boss, or the unit in a boss frame. If the game hides whether your target is the one in the boss frame, any elite counts while an encounter runs. Not confirmed in game: which dungeon bosses `UnitIsBossMob` knows. The report lists how each boss was noticed.

## Immune to bleeds (0.2.2)

- Mechanicals: always. In the public CMaNGOS Classic database (1.12) all 106 are. Of elementals 21%, of undead 35%, of the rest next to none, so those are learned instead of assumed. No creature list was copied from it.
- Learned from `UNIT_COMBAT` with IMMUNE and school 1 around your own Garrote or Rupture. Saved by creature number once something physical hurts it within 6 seconds, so a passing shield is not saved. Not confirmed in game: that the event comes for a bleed, and whether before or after the cast.
- Without that word: three bleeds in a row that did nothing, for that enemy only.
- Then out: Garrote, Rupture, Vanish for Garrote, and Ghostly Strike for those with Hemorrhage. Death Mark builds use Eviscerate at five points.

Simulator, Death Mark build, bleeds taken out of the list, 90 seconds (+-0.4): all bleeds 581; none and nothing for spare points 313; Eviscerate at five points 331; that without Ghostly Strike 342 (measured with Eviscerate held for 4 seconds before Death Mark, itself 330).

0.2.3: reported in game: "Immune" seen on a Risen Protector (Scholomance) and Garrote still suggested. Cause not confirmed. The client's documentation has a map-wide addon restriction that hides which creature a unit is, so remembering by number may not work in dungeons.
- There, creatures are told apart by map, level, rank, class and power. Two of a sort immune and none that bled: no more bleeds on that sort until logout or reload.
- IMMUNE without a school counts too. Without the word: two bleeds that did nothing and were not dodged, parried or missed.
- The report lists what the game said after each bleed.

0.2.4, from a report of 0.2.2 in game (Combat 17/34/0, dungeon): the IMMUNE word does come for a bleed (noticed 2 times). In fights the enemy's identity was hidden 3433 of 3433 times, its nameplate readable 3386 of 3433, combo points never hidden, energy, cooldowns, buffs and debuffs always hidden, own casts and the affordable check always readable.
- One immune enemy of a sort is enough, except for builds with Blood Splatter or Hemorrhage (two).

0.2.5, from a report of 0.2.4 in game: a dungeon boss in Scholomance was not noticed by `UnitIsBossMob`, its classification or a boss frame. In the CMaNGOS Classic data most dungeon bosses have rank 1, the same as trash. Now an elite counts as a boss while `C_InstanceEncounter.IsEncounterInProgress` or ENCOUNTER_START says a boss fight is on. Not confirmed that Forever says so in dungeons: the report lists it for each elite.
- The IMMUNE word came with school 1, 0.00s after the cast was reported.
- 0.13.2, from a 0.13.1 raid report: Garrote and Rupture stopped halfway through a boss (level -1, bled 3, immune 0). One bleed had "IMMUNE 1 after 0.41s": UNIT_COMBAT tells about everybody's hits on the target, so that was most likely someone else's. Now the word only counts within 0.15s of your bleed, an enemy that bled is never marked for good, and a bleed that spends its points without the word clears the mark.

0.2.6: Flash of Steel takes 0.4s a point off Shank (simulator data), not 0.5s. Found because Shank said ready about 1.5s early in game: 0.5s from that, 1.05s from hiding the last second of every cooldown. The other talent and cooldown numbers were checked against the same data and hold. `isActive` in SpellCooldownInfo is documented as never secret, so an ability that is still running is no longer called ready, whatever the numbers say.

0.2.7, from a report of 0.2.6 in game: a dungeon boss (elite, level 62) was announced by the game as a boss fight, no boss check and no boss frame. 14 other elites were rightly not bosses. Blade Flurry, the racial, Adrenaline Rush and Cold Blood were suggested on the boss and used. Cold Blood was then suggested again while it waited: its cooldown starts when it is used up (`isEnabled` false until then).

0.2.8: Cold Blood is also used up by Sinister Strike and Backstab (tooltip). From a report of 0.2.7 in game: Cold Blood is no longer repeated; helpers in a boss fight count as bosses (5 enemies in 2 announced fights).

## Bleeds, again (0.2.10)

From a 0.2.9 report (Death Mark build, dungeon): IMMUNE came twice, on two enemies in a row, both likely level 61, and Garrote was suggested on the second. Cause: builds with Hemorrhage or Blood Splatter waited for two immune ones of a sort. Reloading also forgot them.
- Now one is enough for every build. A sort takes in one level up and down. Bleeds stay out while more of the sort were immune than bled.
- Kept in `RotationGodDB.sorts` until the day changes, so a reload doesn't start over.
- A boss always gets one try.
- Confirmed in game with 0.2.9: the marks on the talents page (red before the respec, green after it) and the free points.

0.2.11, from a 0.2.10 report (dungeon boss, level 62): the boss was noticed when the fight began, Elune's Light was suggested and used, Premeditation before the pull was not.
- Before the pull, an elite two levels above you in a dungeon or raid counts as likely a boss, for the opening Premeditation and for one bleed try only. Dungeon bosses below that level are still missed.
- Bleeds follow the last result of a sort instead of the majority: in mixed groups the majority kept suggesting them.
- Preparation follows the simulator: Ghostly Strike, Premeditation and Shank all on cooldown. A fight of 28 seconds never got there.

0.2.12, from a 0.2.11 report (Scholomance): Premeditation was missing before Lorekeeper Polkelt; both bosses of the run are plain level 60 elites. The class of a unit is hidden there too (`nil` in the sort), so a sort is map, rank, power and level.
- The target within 5 seconds of ENCOUNTER_START is remembered by sort, level and `GetSubZoneText` (`RotationGodDB.bosses`). Next time, one like it in that room gets the opening Premeditation, and so may trash like it there. Not confirmed in game: that the room's name is readable in dungeons.
- Confirmed in game with 0.2.11: Premeditation suggested and used at a boss, Preparation in a boss fight (0.2.10).

Confirmed in game with 0.2.12 (Scholomance, Death Mark build): four bosses remembered with their room's name, so `GetSubZoneText` is readable in dungeons. Not confirmed yet: the opening Premeditation on a remembered boss. The player reports top damage on the last boss, 720 DPS.

## Poison reminder (0.2.13)

A small window under the icons, dragged on its own while the settings are open (`RotationGodDB.poisonAt`). One row for each weapon without a poison or with less than 3 minutes left. Not while resting, dead, below level 20, or with the icons hidden.
- Read with `C_Item.GetWeaponEnchantInfo` (0 main hand, 1 off hand; `timeLeft` in milliseconds, as the game's own buff frame uses it). If a fight hides it, the last reading counts down. Any temporary weapon coating counts, sharpening stones too. Not confirmed in game.
- Vanish is not suggested without a Flash Powder (item 5140) in the bags.
- 0.2.14: also a row for Flash Powder, at none or fewer than 5, once you know Vanish.
- 0.2.15: it can be dragged whenever you are out of combat, not only with the settings open. Kept by its top corner (`noteAt`).

## Combo points (0.3.0)

Five pieces of an arc left of the big icon (right of it when the icons go left), filled from the bottom, yellow like the energy bar, all orange at five (blue and gold before 0.5.1). Pictures from `tools/make_moon.py`. New picture files need a full restart of the game. Combo points were never hidden in any report.
- 0.3.1: 0.3.0 failed at login in the real game: it kept its pictures in the frame itself and used index 0, where the client keeps a frame's own handle. The stand-in client now does the same, and shows the failure.

2026-12-27, the player confirmed in game with 0.3.1: the combo point arc, the opening Premeditation on a remembered boss, the poison and Flash Powder reminders and dragging their window. Also Targeted By 1.5.1: enemy nameplates on and friendly ones off in dungeons.

## Energy bar (0.4.0)

Under the icons, the number beside it. `UnitPower` is hidden in dungeon fights, so its value goes unread into `StatusBar:SetValue` and `FontString:SetText`, which the client's documentation allows for hidden values. It shows the real energy, not the addon's estimate. Not confirmed in game.

Tests: `python tests/run.py [picture folder]` runs every check in parts at the same time (8 seconds instead of 18).

## Boss fights that never end (0.4.1)

From a 0.4.0 report (Stratholme): one boss fight announced, eight elites taken for bosses, over several pulls with breaks of 20 seconds and more. The game went on saying a fight was on.
- After six seconds with neither the player nor a readable group member in combat, the fight counts as over until the next ENCOUNTER_START. The report counts those.
- In a boss fight only elites of the highest level seen in it count. Helpers of the boss's own level still do.
- A boss's room no longer gets the opening Premeditation once that boss was killed (last value of ENCOUNTER_END), until the next loading screen.
- The energy bar is confirmed in game.

## Only the start signal counts (0.4.2)

A 0.4.1 report (Stratholme, right after a reload): no ENCOUNTER_START, but IsEncounterInProgress said yes on a plain level 57 elite. That question is no longer used, only shown in the report ("game claims one"). Price: after a /reload in the middle of a boss fight, a boss that neither UnitIsBossMob nor a boss frame marks isn't known until the next pull.

## Mark on the energy bar (0.5.0)

A thin line where the big icon's ability has enough energy: its cost (discounts included) over the last readable maximum. None for abilities without a cost. It doesn't read the energy, so it works while that is hidden. Not confirmed in game.

## Unlearning false bosses (0.5.2)

From a 0.5.1 report (Stratholme): no elite counted as a boss in a fight, but The Gauntlet had four remembered "bosses". The target at ENCOUNTER_START is learned, and that can be trash; all like it then got the opening Premeditation, and one more bleed after an immune one.
- Striking something that passes for a boss before the pull, without an ENCOUNTER_START within five seconds, marks its sort in that room as ordinary for good. Also ends the two-levels-above guess for it.
- Not judged after a reload in combat, when the signal may have been missed.
- Rooms with more than two remembered bosses were cleared once.
- The bosses-only rule in fights is confirmed by that report (15 elites, none a boss).

## Ghostly Strike in doubt (0.9.3)

From a 0.9.2 report (Scholomance): Ghostly Strike was suggested on enemies the player knew to be immune. Both sorts there are mixed (immune 1 to 2, bled up to 5 a level), so after one that bled the next started over with Ghostly Strike for Garrote, 90 energy for a test. Rooms with a remembered boss skipped the memory as well.
- While one of the sort was immune that day and this enemy hasn't bled yet: no Ghostly Strike and no Vanish for Garrote. Rupture (25) is the test. A Garrote from Stealth still counts as one.
- Only for builds with Hemorrhage. Not on bosses.

0.9.4, asked for by the player: with Hemorrhage, Ghostly Strike follows the big cooldowns setting. Saving energy for it stops as well. The doubt rule above now only matters with big cooldowns on always.

## Prices that stuck (0.9.5)

A 0.9.2 report had Hemorrhage 35, Sinister Strike 45 and Garrote 50. A 0.9.4 report of the same build had 30, 40 and 30: exactly Improved Sinister Strike (5) and Dirty Deeds (20). Since 0.9.1 the highest price seen counted as the full one, and nothing could lower it again. Likely cause, not confirmed: at login the game answers before the talents count. Changing talents within the same totals would do it too.
- A lower price that holds for 15 seconds, and through an ability with a cost (that would use up Poised), is now the full price. Boot Knife's discount lasts 10 and is left out.
- Ghostly Strike was suggested on none of the 60 casts listed in the 0.9.4 report, ordinary enemies and a boss fight.

## Vanish waits for Ghostly Strike (0.9.6)

From a 0.9.5 report (boss fight): Ghostly Strike missed, Preparation reset it, and Vanish was suggested with Ghostly Strike ready. The simulator's list does the same. WoWSims Forever, Death Mark build, 6000 fights each, dps at 19 / 40 / 60 / 90 / 180 s:
- its rule: 611 / 580 / 579 / 581 / 581
- Vanish only while Ghostly Strike is on cooldown and its effect is not up: 611 / 580 / 578 / 581 / 580
- no Vanish: 599 / 572 / 571 / 573 / 573

## Hunter (0.6.0)

Sources: WoWSims Forever 98b4a38, `ui/specs/hunter/dps/apls` (turret, turret_hawk, normal_weave, melee) and `sim/hunter`. Tested in the simulator and in the stand-in game, not yet in the real one.

Damage per second in that simulator, pre-raid gear, no buffs, 3000 fights each:

| Fight | Mark before the pull | Mark in the fight | No mark |
|---|---|---|---|
| 12 s, BM / MM / SV | 381 / 512 / 457 | 345 / 462 / 431 | 370 / 497 / 442 |
| 60 s, BM / MM / SV | 377 / 421 / 423 | 368 / 421 / 416 | 366 / 408 / 410 |

So: before the pull, and in a fight only on what lives long. Alone against ordinary creatures there is none, since the cast costs time as well.

Weaving: normal_weave against the default weave is 684 / 583 at 12 s, 655 / 587 at 20 s, 455 / 478 at 60 s, 308 / 317 at 180 s. It needs far less precise steps, so that's the one used.

Ours, not the simulator's:
- Aspect of the Viper below 15% mana, back at 60%. The spell is in the game's files (10% mana every 3 s, 10% less damage). Whether players can learn it is unknown. If you don't know it, it's never shown.
- No Aimed Shot Rank 1 and no Serpent Sting Rank 4 when mana is short.
- The fighting style by talents: Strider Kick means melee. Lacerating Strikes, or Savage Strikes with Predator's Edge, means weaving.
- Leveling uses the same order with what you know. The simulator only plays level 60.
- Which creatures are immune to Serpent Sting is learned: the game says "immune", or the sting doesn't show up twice in a row.

## Mage and Shaman (0.10.0)

Sources: WoWSims Forever 98b4a38, `ui/specs/mage/dps/apls` (arcane, arcaneFireFill, deepFire, ffb, frost), `ui/specs/shaman/elemental/defaults.siml`, `ui/specs/shaman/enhancement/defaults.siml`, `sim/mage`, `sim/shaman`. Talent trees from `ui/sim/talents/trees`. Tested in the simulator and in the stand-in game, not yet in the real one.

Damage per second in that simulator, pre-raid gear, 2000 fights each. "None" is without buffs (mage: own Intellect), "full" is with all raid buffs. The simulator's list, then the change:

| Change, and why | Fight | None | Full |
|---|---|---|---|
| Frostfire: Pyroblast and Fire Blast before Scorch | 12 / 40 / 180 s | 538 to 678, 641 to 659, 362 to 355 | 620 to 775, 728 to 753, 580 to 573 |
| Fire: no Scorch stacking and no Arcane Blast on ordinary creatures | 12 / 20 / 40 s | 713 to 809, 679 to 772, 748 to 719 | 810 to 899, 775 to 863, 849 to 813 |
| Arcane: Arcane Blast above three charges only from 60% mana, else Scorch | 12 / 90 / 180 s | 1031 to 1031, 625 to 626, 433 to 451 | 1182 to 1182, 774 to 774, 702 to 710 |
| Elemental: no Chain Lightning on one enemy (with Searing and Mana Spring) | 20 / 40 / 180 s | 607 to 612, 611 to 604, 490 to 546 | 690 to 696, 693 to 689, 666 to 661 |

Totems, seconds against damage of your own (Elemental without buffs, 12 / 40 / 180 s): none 602 / 618 / 450, Searing 539 / 641 / 459, Strength and Windfury 423 / 576 / 435. So none on ordinary creatures, a fire totem on an elite alone, the rest for a group or, in melee, for yourself. An Enhancement shaman without buffs gains from Magma, Strength and Windfury even at 12 seconds (549 to 576), but that is with level 60 gear and costs mana that a leveling shaman needs for the next fight.

Ours, not the simulator's:
- The school or way of fighting follows the tree with the most points. With no points a mage plays Frostbolt from level 4 on, a shaman fights in melee.
- Arcane before Arcane Blast (level 20) plays Frostbolt. A frost mage without Ice Lance uses Fire Blast above 40% mana.
- Alone against ordinary creatures a shaman in melee keeps 30% mana for heals: no shocks below that.
- Evocation at 10% mana or less, 5% for Frost, or when the next spell can't be paid.
- Flamestrike from four enemies, for Arcane and Fire. Blizzard from three for Frost, as in the simulator. The simulator has no list for several enemies for the other specs. There (20, 40 and 90 s), with three targets Flamestrike won only for Fire and Frostfire at 20 s. With five it won at every length for Arcane fire, Fire and Frostfire. Four was not simulated, it's the step between.
- Immunity goes by school. The game says "immune" right after your spell. Once something else hurts that enemy within six seconds, it is remembered for its kind. A hit of that school forgets it.
- Out of mana: the wand, if you carry one.

What stands in for hidden effects in fights:
- Arcane Charges: the live price of Arcane Blast. Missile Barrage: Arcane Missiles is free while other spells are not. Heating Up: the live cast time of Pyroblast. Maelstrom Weapon: the live cast time of Lightning Bolt.
- Fingers of Frost changes neither. It shows only if the game lights up Ice Lance or puts its art on the screen.
- Totems: `GetTotemInfo` when it can be read, otherwise your own casts. Strength of Earth or Mana Spring gone from you means you walked off.

Not confirmed in the game:
- That prices and cast times go on following these effects while the effects are hidden, and that the game lights up anything for Fingers of Frost or Missile Barrage.
- Whether plain Attack tells its reach. A shaman without Stormstrike is taken to be close when it doesn't.
- The order of the four totem slots (fire, earth, water, air, from the client's own constants).
- Winter's Chill and Fire Vulnerability: with effects hidden, the stacks are counted from your casts and the talent's chance.

## Several enemies, rogue (0.11.0)

Simulator, commit 98b4a38, Subtlety 13/7/31, level 60 enemies with 3000 armor, light buffs, 3000 runs a row. Enemies die one after the other, each time off by up to 15%. Total damage against the old list on the kill target (Death Mark first):

| Rule | 3 enemies, dead at 6/11/16 s | 8/15/22 | 12/22/32 | 14/16/18 | 4 enemies, 6/10/14/18 | 8/14/20/26 | 14/16/18/20 | mean |
|---|---|---|---|---|---|---|---|---|
| Rupture at 3, no Eviscerate | +5.0% | +10.2% | +6.6% | -0.7% | +3.3% | +8.0% | -0.1% | +4.6% |
| Rupture at 3, Eviscerate below 40% | +10.9% | +23.8% | +12.0% | +1.0% | +10.9% | +18.1% | +1.8% | +11.2% |
| **Rupture at 3, Eviscerate below 60%** | +25.8% | +24.4% | +13.2% | -1.5% | +21.9% | +20.7% | -0.9% | +14.8% |
| Rupture at 4, Eviscerate below 60% | +25.7% | +21.3% | +8.3% | -2.4% | +22.2% | +18.3% | -2.0% | +13.1% |

- Going back to the old list with two enemies left was worse (mean +8.0%), so the mode stays on until the fight ends.
- When all enemies die at the same moment, spreading loses about 5% to one target. An earlier test had only that case, and its Ruptures on the others never went off: combo points stay with the enemy they were built on.
- Kind to spreading: no time lost on switching. Health is taken to fall evenly while an enemy is the kill target. 70% did a little better there, but the others lose health to area damage too, so 60%.
- Health is always hidden (`UnitHealth`, `UnitHealthPercent`: SecretReturns). `UnitHealthPercent` takes a curve and `SetAlpha` takes a hidden value, both by the client's documentation, so the game itself makes the Eviscerate icon solid below 60%.

Not confirmed in the game: that it draws the icon, and that nameplates can be counted in dungeon fights. The report says both.

## Eviscerate on bleed-immune bosses (0.12.2)

From a 0.12.1 report (level 62 dungeon boss, immune to bleeds): at five points Eviscerate was suggested just as Death Mark came off cooldown, and the player pressed Death Mark. Simulator, commit 98b4a38, Death Mark build, no bleeds, 10000 runs, dps at 60 / 180 s:

| Eviscerate at five points | level 62, light buffs | raid boss, full buffs |
|---|---|---|
| always (0.12.1) | 449 / 421 | 848 / 757 |
| Death Mark 3 s away or more | 457 / 433 | 863 / 779 |
| 4 s | 463 / 445 | 871 / 798 |
| **5 s** | 462 / 445 | 871 / 800 |
| 6 s | 450 / 442 | 851 / 793 |
| never | 417 / 414 | 784 / 755 |

An older test, with other gear and Eviscerate held for 4 seconds, showed no gain (0.2.2 above).

## Skins in the gold tracker (0.12.0)

- What counts: item class 7, subclass 6 in the client's item table, without salts and feathers. More of it in your bags within five seconds of loot, with no shop, mailbox, auction, bank or trade window open.
- Prices: `ForeverProfiteer.Market.Current(id, false)` (the global that addon sets, lowest price at your faction's house), else `Auctionator.API.v1.GetAuctionPriceByItemID`, else nothing. Against `sellPrice` from `GetItemInfo`, the higher one. Kept for a minute.
- Fewer of them at a shop: taken off, the purse has the gold. Fewer at the auction house: noted as posted. Purse gains at the mailbox then count as already counted, up to what the posted ones are worth. Other mail gold in that session is swallowed too, up to the same amount.
- Not confirmed in the game: all of it.

## Blade Flurry on ordinary enemies (0.12.3)

Simulator, level 60 enemies, Combat 16/35/0 with a sword and a mace, damage per second. The sheet keeps every big cooldown for bosses, but most of what Blade Flurry gives is in short pulls of two or more:

| Pull | Blade Flurry and Adrenaline Rush ready | neither |
|---|---|---|
| 2 enemies, 15 s | 1208 | 639 |
| 2 enemies, 30 s | 990 | 593 |

It comes back every 2 minutes, Adrenaline Rush every 5, so only Blade Flurry is suggested there. Not confirmed in the game.

## Small timings on bosses (0.12.4)

Simulator, commit 98b4a38, Subtlety 13/7/31 (Hemorrhage, Death Mark, no Slice and Dice), raid boss, full buffs. The addon's list was written out for it and about 130 changes tried one or two at a time, then the best again with two other seeds, 6000 fights a row, reaction 0.1 and 0.3 s. Damage per second, mean of the two:

| | 60 s | 120 s | 180 s | 300 s |
|---|---|---|---|---|
| 0.12.3 | 1067 | 1035 | 1033 | 1026 |
| Thistle Tea at 25 energy or less, whatever the bleeds | +52 | +22 | +9 | +4 |
| and Premeditation with Death Mark 3 s away or less | +55 | +28 | +12 | +7 |
| and Shank up to four points | +60 | +31 | +16 | +9 |

- Shank up to four points starved Rupture in the stand-in game, which has no lucky extra points. Two more runs (other seeds, 5000 fights), against tea and Premeditation: always +5 / +3 / +4 / +2, **only while Rupture is up +6 / +4 / +5 / +5**. The addon uses the last one.
- The old tea rule left it unused in half of the 60 s fights and a quarter of the 120 s ones. Its cooldown is 5 minutes.
- Worse or no better: Death Mark at five points, with both bleeds up or with energy saved; Rupture first in the opener; refreshing bleeds early; Slice and Dice; Eviscerate with spare points; other limits for saving energy; no Vanish.
- Only for that case. Not simulated, so unchanged: ordinary enemies, enemies immune to bleeds, builds with Improved Slice and Dice.

## Paladin (0.13.0)

Sources: WoWSims Forever 98b4a38, `ui/specs/paladin/retribution/apls` (default, holy_shock), `ui/specs/paladin/protection/apls/default`, `sim/paladin`. Talent trees from `ui/sim/talents/trees`. Tested in the simulator and in the stand-in game, not yet in the real one.

Damage per second in that simulator, pre-raid gear, 2000 fights each. "Alone" is a level 60 enemy with Greater Blessing of Might only. "Raid" is a boss with all raid buffs, but no other paladin's Judgement of the Crusader.

| Retribution, Unsealed Wrath | alone, 12 / 20 / 40 / 90 / 180 s | raid |
|---|---|---|
| The simulator's list (walks in from 25 yards) | 346 / 399 / 466 / 443 / 408 | 523 / 596 / 701 / 731 / 762 |
| Seal of Command only (all raid buffs) | 475 / 400 / 406 / 405 / 342 | 777 / 659 / 668 / 672 / 666 |
| **Ours, without the Crusader** | 527 / 445 / 458 / 418 / 378 | 791 / 687 / 703 / 712 / 717 |
| **Ours, the Crusader first** | 441 / 436 / 474 / 452 / 409 | 660 / 651 / 713 / 752 / 770 |

With another paladin's Judgement of the Crusader up, the same swapping list does 851 / 736 / 750 / 759 / 763, to compare with Seal of Command only.

- The Crusader costs a global cooldown and the first judgement. It pays from about 40 seconds on, so Retribution does it on bosses only.
- Swapping: Seal of Righteousness at three Echoes of Command, and only when Judgement won't be ready before the next swing and a global cooldown. Seal of Command again after one Echo of Righteousness. Two Echoes did about the same.
- Consecration down to 10, 30 or 50% mana: the same up to 20 s, 30% a little better in long fights alone.
- Several enemies: Consecration before or after Holy Strike made no clear difference (x2, x3, x5).
- Undead: Exorcism last was as good as first. Holy Wrath last, for two or more: +6 to 20% in fights of 20 s, a loss in 90 s fights because of its mana. So only above half mana.
- Without Unsealed Wrath, one-handed: Seal of Command and Seal of Righteousness did the same (241 to 240). With a two-hander Command won (463 to 435).
- Seal of Wisdom when low on mana was no better.

| Protection, damage / threat | alone, 12 / 20 / 40 s | raid |
|---|---|---|
| The simulator's list | 318/1057, 317/1045, 292/959 | 363/1151, 362/1145, 359/1145 |
| **Ours, one enemy** (Holy Shield, Holy Strike, Consecration) | 339/1138, 333/1113, 299/989 | 399/1282, 378/1215, 361/1157 |
| **Ours, three enemies** (Consecration first), 20 / 40 / 90 s | 492/1599, 437/1391, 396/1250 | |

Seal of Righteousness gave 1 to 7% more threat than Seal of Fury, but Seal of Fury also shields you with each hit, so it stays, as in the simulator.

Ours, not the simulator's:
- Auto plays Protection with the most points there and a shield in hand, otherwise Retribution. Holy plays Retribution.
- Alone against ordinary creatures: Consecration for a single enemy only above 80% mana, for two or more above 40%.
- Retribution never judges under Seal of Fury, because it taunts.

What stands in for hidden effects in fights:
- Seals: your own casts, 30 seconds each.
- Echoes: counted from `PLAYER_SWING`, the event behind the game's own swing timer, and Holy Strike. A miss counts as a hit, which costs an Echo now and then. If the event never comes, swings are guessed from `UnitAttackSpeed`.
- Hammer of Wrath: `IsSpellUsable`.
- The kind of creature, where it's hidden: whether Exorcism's range check has an answer. Used only after it gave none on a creature known to be neither undead nor demon.

Not confirmed in the game:
- That `PLAYER_SWING` reaches addons in dungeon fights. The client's documentation doesn't mark it as hidden. The report counts it ("your swings").
- That `IsSpellUsable` lights Hammer of Wrath only for the dying, and that Exorcism's range check is silent on other creatures.
- That a seal stays on when judged, as the simulator has it.
- Leveling. The simulator only knows level 60.

## Garrote right after Ghostly Strike (0.13.3)

From a raid log (0.13.1 and 0.13.2, Death Mark build) and its player: after Ghostly Strike came Death Mark, Rupture or Hemorrhage, and its seven seconds ran out. Twice in one fight, with Garrote gone for 4 and 20 seconds. Other gaps in that log were a Ghostly Strike that missed, which this does not change. At five points the list refused Garrote altogether. The log shows that other abilities do not end the effect, only time and Garrote.

WoWSims Forever 98b4a38, same setup as "Small timings on bosses", 3000 fights, damage per second against 0.13.2 at 60 / 120 / 180 / 300 s:

| | 60 s | 120 s | 180 s | 300 s |
|---|---|---|---|---|
| Garrote next, Ghostly Strike at 1 s left or less, saving up to 75 energy | +2 | -4 | -5 | -6 |
| **the same, saving up to 65** | +3 | -3 | -7 | -9 |
| Ghostly Strike at 2 s or less | -3 | -6 | -9 | -12 |
| at 4 s or less | -9 | -7 | -9 | -13 |

- The simulator presses without delay and never loses the effect, so it can't show what the old order cost in a real fight.
- A Garrote that missed: the game's own "usable" is only believed once it has said yes during that same effect. Not confirmed in game that it follows Ghostly Strike.
