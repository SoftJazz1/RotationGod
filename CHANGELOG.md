# Changelog

## 0.13.3

- **Rogue: Garrote always follows Ghostly Strike.** Ghostly Strike lets you use Garrote without Stealth for seven seconds. Other suggestions could come in between and let that run out, which left the boss without Garrote for 20 seconds or more. Now only Shank can come between them, when you need the energy.
- This works at five combo points too, where Garrote used to be held back.
- Ghostly Strike comes in the last second of the old Garrote, so nothing is cut off.
- If Ghostly Strike or its Garrote misses, the suggestions move on.

**Known limits**

- Found in a raid log. The fix itself is tested in a simulation so far, not in the game.
- With perfect play the old order was about 4 damage per second better (0.4%). A single Garrote lost the old way costs more than that.

## 0.13.2

- **Rogue, in raids and groups:** Garrote and Rupture no longer disappear halfway through a boss. The game reports everybody's hits on your target, and someone else's "immune" could be taken for yours, which wrote the boss off as immune to bleeds.
- Once one of your bleeds has held on an enemy, it is never written off for good.
- If you use a bleed anyway and it works, the suggestions come back.

**Known limits**

- Found in a report from a raid. The fix itself is tested in a simulation so far, not in the game.
- What was learned today about which dungeon enemies are immune is forgotten once, so expect one try on each kind again.

## 0.13.1

- **Pick Lock button, pick only:** switch off **Open boxes too** under **Extras** and the button never opens a box. Each click picks the next locked one in your bags, for when you pick other people's boxes. It's on by default, so nothing changes until you switch it.

**Known limits**

- Tested in a simulation so far, not in the game.
- It's one click per box: the game doesn't let addons pick locks without one.

## 0.13.0

- **New class: Paladin.** Retribution and Protection, from level 1 to 60. It follows your talents and your shield, or pick Ret or Prot yourself under **Fight**.
- **Retribution:** Judgement, Hammer of Wrath, Holy Strike and Consecration around Seal of Command. With Unsealed Wrath it swaps between Seal of Command and Seal of Righteousness at the right swing. Holy Shock builds work too.
- **Protection:** Seal of Fury, Holy Shield, Holy Strike, Swift Judgement, and Consecration first when several enemies are close.
- Seal of the Crusader is judged first on bosses, and when a tank pulls an elite. Switch it off when another paladin does it.
- Exorcism and Holy Wrath on undead and demons only.
- A small window when your blessing, aura or Righteous Fury is missing, outside fights.
- Talent builds for Unsealed Wrath, Holy Shock, Shieldsworn and a healer.

**Known limits**

- Tested in a simulation so far, not in the game.
- No heals, Lay on Hands or defensive cooldowns: the game hides health from addons. Those are your call.
- Judging Seal of Fury taunts. If somebody else is tanking, set **Fight** to Ret.
- The level 60 lists were compared in a simulator. It has no lower levels, so leveling follows the same rules with more mana saved for heals.

## 0.12.4

- **Rogue, Death Mark builds, on bosses:** three small timing changes, together about 1.5% more damage in a 3-minute fight in the simulator, more in shorter ones.
- Thistle Tea is suggested as soon as you are at 25 energy or less. Before, it waited for Garrote and Rupture to run out.
- Premeditation is kept until Death Mark is at most 3 seconds away.
- Shank is suggested at four combo points too while Rupture is up, not only up to three.

**Known limits**

- Tested in a simulation so far, not in the game.
- Ordinary enemies, bosses immune to bleeds and builds with Improved Slice and Dice keep the old timing.

## 0.12.3

- **Rogue, Combat:** Blade Flurry is now suggested on ordinary enemies too, when two or more are close to you, after Slice and Dice. Adrenaline Rush and the other big cooldowns still wait for bosses.
- It counts enemies by their nameplates, so keep those on. To turn it off: settings, **Several enemies**.

**Known limits**

- Tested in a simulation so far, not in the game.

## 0.12.2

- **Rogue, Death Mark builds:** on enemies immune to bleeds, Eviscerate no longer goes right before Death Mark is ready. With less than 5 seconds left, your points are kept for Death Mark. In the simulator that is 3 to 6% more damage on such bosses.

**Known limits**

- Tested in a simulation so far, not in the game.

## 0.12.1

- **Gold tracker:** the skins no longer have their own number on the strip. They still count in the session and the gold per hour. Point at the strip for their total and each kind.

**Known limits**

- Tested in a simulation so far, not in the game.
- Auction prices need Forever Profiteer or Auctionator. Without them it's the vendor price.

## 0.12.0

- **Gold tracker: skins count too.** Leather, hides and scales you loot are added at the auction house price or the vendor price, whichever is higher. They're part of the session and the gold per hour, and have their own number. Point at the strip to see each kind and where its price is from.
- **Nothing counts twice:** when you sell them to a vendor, the gold takes their place. Skins up for auction keep counting, and their gold from the mailbox isn't added again.
- **Settings:** Extras, **Skins in the gold tracker**.

**Known limits**

- Tested in a simulation so far, not in the game.
- Auction prices need Forever Profiteer or Auctionator. Without them it's the vendor price.
- The auction price is the lowest one listed, before the auction house's cut.
- It counts from the moment you update. Skins already in your bags are left out.

## 0.11.0

- **New for rogues: pulls of three or more.** With a Death Mark build it now suggests Rupture at three points before Death Mark, so you can bleed one enemy and move to the next. It goes on until the fight is over, and never in boss fights.
- **Eviscerate on dying enemies:** on those pulls, below 60% health and with three points or more, Eviscerate shows over the big icon with an orange edge. Death Mark needs six seconds to pay out and is lost when the enemy dies first.
- **Settings:** Rotation, **Several enemies**. On by default.

**Known limits**

- Tested in a simulation so far, not in the game.
- Enemies are counted by their nameplates, within melee reach. With enemy nameplates off, nothing changes.
- It doesn't tell you when to switch targets, or to which.

## 0.10.0

- **New: Mage.** Arcane, Fire, Frostfire and Frost, from level 1 to 60. Mana bar, mana gems, a reminder when you carry none, Blizzard and Flamestrike for several enemies, and another school when an enemy is immune to yours.
- **New: Shaman.** Elemental and Enhancement, from level 1 to 60. Totems against elites and bosses, Lightning Bolt at five Maelstrom Weapon, Chain Lightning for several enemies, and a reminder for your weapon buff.
- **Talents:** ten builds for the two new classes.

**Known limits**

- Mage and Shaman are tested in a simulation so far, not in the game.
- Shaman shows damage only, no healing: the game hides health from addons. A Restoration shaman gets Flame Shock and Lightning Bolt.
- In dungeon fights your effects are hidden. Heating Up, Missile Barrage, Arcane Charges and Maelstrom Weapon are then read from prices and cast times. For Fingers of Frost that only works if the game lights up a button for it.
- Totems you put down for an ordinary creature are not suggested. Lower ranks to save mana are not suggested either.

## 0.9.7

- **Gold tracker:** your session now goes on after you log out, until you press reset. The time you're logged out doesn't count, and every character has its own session.

**Known limits**

- Tested in a simulation so far, not in the game.

## 0.9.6

- **Vanish:** no longer suggested for a second Garrote while Ghostly Strike is ready or its effect is up. Ghostly Strike comes first, and Vanish stays for when it's on cooldown.

**Known limits**

- Tested in a simulation so far, not in the game.

## 0.9.5

- **Fixed:** the addon could get stuck on a price that was too high, from before your talents counted. It then suggested abilities a little too late, and the energy line sat too far right. It now corrects itself once a lower price has held for 15 seconds and through one of your abilities.

**Known limits**

- Tested in a simulation so far, not in the game.

## 0.9.4

- **Ghostly Strike:** with Hemorrhage, it's now suggested along with your big cooldowns, so on bosses only by default. If you use it yourself on anything else, Garrote is suggested next, unless the enemy is known to be immune.

**Known limits**

- Tested in a simulation so far, not in the game.
- Set big cooldowns to always, and Ghostly Strike is suggested on everything again, with the immunity check from 0.9.3.

## 0.9.3

- **Bleed immunity:** in dungeons, once one enemy was immune, Ghostly Strike is no longer suggested on others like it. It comes back on an enemy that your Rupture or Garrote worked on.

**Known limits**

- Tested in a simulation so far, not in the game.
- Dungeons hide which enemy you target, so the first immune one of a kind can still get a Ghostly Strike. Bosses still get one try.
- On enemies like that which do bleed, Garrote comes later than before.

## 0.9.2

- **Gold tracker:** clearer hover texts. The buttons now say Reset, Pause and Start.

**Known limits**

- The pause button, and the green energy line from 0.9.1, are tested in a simulation so far.

## 0.9.1

- **Gold tracker:** a pause button next to reset. While paused, neither time nor gold counts.
- **Energy bar:** the line turns green when the next ability costs less than usual. Boot Knife takes 10 off the next finisher after Shank, so Eviscerate is ready at 25 instead of 35 then.
- **Fixed:** after a Shank that missed, the line could still show that discount.

**Known limits**

- The gold tracker works in the game. The pause button, the green line and the fix are tested in a simulation so far.
- The fix goes by the prices the game reports. If those don't follow discounts, the addon works it out from your casts, as before.

## 0.9.0

- **Gold tracker:** a thin strip for the top of your screen with the gold you made this session, how much that is an hour, and the time. The arrow starts a new session. Off by default: switch it on under Extras. Works for every class.
- The Alerts tab is now called **Extras**.

**Known limits**

- Tested in a simulation so far, not in the game.
- It's the change in your purse, so repairs, shopping and mail count too, not just loot.
- A session starts when you log in, and a reload goes on with it.

## 0.8.0

- **Pick Lock button for rogues:** it shows up when a locked box in your bags can be picked with your skill. One click picks the lock, the next one opens the box. Drag it where you want it, or switch it off under Alerts.

**Known limits**

- Tested in a simulation so far, not in the game.
- Picking and opening are two clicks. The game doesn't let an addon open the box by itself after the cast.
- Boxes that need a higher Lockpicking skill are left out.
- It's hidden in fights, and while a shop, bank, mail, auction or trade window is open, so a click can never sell or send a box.

## 0.7.1

- **Flash Powder reminder in capital cities:** it was hidden there, because reminders are off while you rest. Now it shows and flashes in capital cities, and only flashes there. Elsewhere it's a still line.

**Known limits**

- Tested in a simulation so far, not in the game.

## 0.7.0

- **New settings window:** four tabs (Rotation, Look, Alerts, Talents) instead of one long list. Point at a row to read what it does.
- **Sharper:** its lines and shapes are drawn for your screen's exact pixels, so nothing is blurred.
- **Flash Powder flashes:** the reminder pulses red when you have none left, amber when you run low. Switch it off under Alerts.
- Reminders show the item's icon.

**Known limits**

- The new window and the flashing are tested in a simulation so far, not in the game.
- So is the hunter part.

## 0.6.0

- **Hunter, all specs and all levels:** Beast Mastery, Marksmanship and Survival, at range, weaving or in melee. How you fight follows your talents, or pick it in the settings.
- Mana bar, and small reminders for a missing or unhappy pet and low ammo.
- Multi-Shot, Volley and Explosive Trap when several enemies fight you.
- Hunter's Mark before the pull, not in the middle of short fights. Serpent Sting is skipped on creatures that turned out to be immune.
- **Install RotationGod:** double-click, press Install, done.
- **RotationGod Updater** in the Start menu, and a line in chat when someone near you has a newer version.

**Known limits**

- The hunter part is only tested in a simulation so far, not in the game.
- Enemies are counted by their nameplates, so those have to be on.
- Serpent Sting is suggested for your target only, not for a second or third one.
- When mana runs low it doesn't switch to lower ranks.
- The shots don't wait for Auto Shot's timing.

## 0.5.2 and before

Rogue: Assassination, Combat and Subtlety, talent advice, combo points, energy bar, poison reminders and boss detection.
