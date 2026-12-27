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
