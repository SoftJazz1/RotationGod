<div align="center">

# RotationGod

**Your best next ability, as one big icon.**

[![Release](https://img.shields.io/github/v/release/SoftJazz1/RotationGod?label=download&color=69A7FF)](https://github.com/SoftJazz1/RotationGod/releases/latest)
![Game version](https://img.shields.io/badge/WoW%20Forever-1.60.1-F2B85A)
![Status](https://img.shields.io/badge/status-beta-42C993)

</div>

For World of Warcraft: Forever. **Rogue**, **Hunter**, **Mage**, **Shaman** and **Paladin**, from level 1 to 60. The big icon is what to press now, the smaller ones come after it. RotationGod only shows icons. It never casts, targets or presses anything by itself.

![Icons for a hunter](docs/images/hunter.png)

![Settings](docs/images/settings.png)

<sub>Pictures are drawn from the addon's code by a test tool, with blank icons. They are not in-game screenshots.</sub>

## Install

1. Download the zip from the [latest release](https://github.com/SoftJazz1/RotationGod/releases/latest).
2. Right-click it and choose **Extract All**.
3. Open the new folder and double-click **Install RotationGod**. If Windows asks, choose Run.
4. Press **Install**, then start the game, or restart it if it was open.

It finds your game by itself. If it can't, press **Change** and pick the World of Warcraft folder.

By hand: copy the `RotationGod` folder into `World of Warcraft\_forever_\Interface\AddOns`.

## Update

Open **RotationGod Updater** from the Start menu and press **Update** when there is one. It checks when you open it and every 30 minutes after that. Switch on **Start with Windows** to have it tell you. It never updates by itself.

In the game, you get one line in chat when someone in your guild or group has a newer version.

## What it does

- **Click the minimap button** for settings. Drag the icons while that window is open.
- **Only what you know.** Suggestions follow your abilities, talents and level, so it works while leveling.
- **Big cooldowns on bosses only**, unless you choose otherwise. With Hemorrhage, Ghostly Strike too.
- **Rogue:** Assassination, Combat and Subtlety, combo points, energy, poison reminders, no bleeds on creatures that are immune, and Rupture on each enemy in pulls of three or more.
- **Pick Lock button:** shows when a rogue carries a locked box they have the skill for. One click picks it, the next one opens it. Switch off **Open boxes too** to only pick, for other people's boxes. Hidden in fights and at shops.
- **Gold tracker:** a thin strip with your session gold, gold per hour, time, reset and pause, for every class. Skins you loot count at the auction price (with Forever Profiteer or Auctionator) or the vendor price, whichever is higher. Off until you switch it on under **Extras**.
- **Hunter:** Beast Mastery, Marksmanship and Survival, at range, weaving or in melee. Mana bar, reminders for pet and ammo, Multi-Shot and Volley when several enemies fight you.
- **Mage:** Arcane, Fire, Frostfire and Frost. Mana gems, Blizzard and Flamestrike for several enemies, and another school when an enemy is immune to yours.
- **Shaman:** Elemental and Enhancement. Totems against elites and bosses, and a reminder for your weapon buff. Damage only, no healing.
- **Paladin:** Retribution and Protection. Swaps seals for Unsealed Wrath, Consecration for several enemies, Exorcism and Holy Wrath on undead and demons, and a reminder for your blessing, aura and Righteous Fury. No healing.
- **A red icon** means you're out of its reach. For a weaving hunter: walk in, or walk back out.
- **Talents:** pick a build and see where your next points go. It never spends a point.

## Good to know

- The rogue rotations are used in the game. **Hunter, mage, shaman and paladin are so far only tested in a simulation.** Reports are welcome: settings, **Copy report**.
- In dungeon fights the game hides mana, cooldowns and effects from addons. RotationGod then works them out from what you cast.
- It can't see how much health an enemy or your pet has, so it won't suggest Mend Pet, heals or defensive cooldowns. Hammer of Wrath shows when the game says it can be used.
- It doesn't suggest crowd control, Concussive Shot, Feign Death, Disengage or Intimidation. Those are your call. The same goes for Polymorph, Counterspell, Frost Nova and interrupting with Earth Shock.

More in [docs/NOTES.md](docs/NOTES.md) and the [changelog](CHANGELOG.md).

## Thanks

The rotations and talent builds follow [WoWSims Forever](https://github.com/wowsims/forever) (MIT license, see `RotationGod/LICENSE-WoWSims.txt`). The font is Inter. RotationGod is a fan project, not made or endorsed by Blizzard.
