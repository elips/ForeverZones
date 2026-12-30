# ForeverZones

A small addon for **WoW: Forever** that tells you two things, in the middle of the screen, when they matter for what you wear:

- **The type of place you're in**: Forest, Swamp, Wasteland, Desert, Mountain, Snowy, Haunted, Stronghold, Underground. Many of Forever's items get a bonus by the type of place. A place can be several types at once (Tirisfal Glades is Forest, Wasteland and Haunted), and each is shown in its own color.
- **The type of creature you target**: Beast, Humanoid, Undead, Elemental, Demon, Dragonkin, Giant, Mechanical and so on, each in its own color.

Works for every class. Out of combat only: nothing shows during a fight.

With ElipsUI installed and a class HUD (ArchDruid, WarLord) wearing a theme, the settings window wears it too: a soft glow of its color along the top, and its color on what's lit, selected or ticked in the settings. Without them, the bronze look.

## What it does

- The zone's type shows for 5 seconds whenever the type of place changes: a new zone, walking into a town or a dungeon, or passing over places on a flight path.
- While you stay there, it shows again for 5 seconds every 30 seconds.
- Target a creature you can attack and its type shows under the zone's type, so both are in front of you at once. The creature's type stays for as long as it's your target (a setting makes it 5 seconds, like the zone's). Not for players, their pets or corpses.
- A fight ends with a creature still targeted: its type comes back.
- Walk into somewhere new during a fight and it shows when the fight ends.

## Commands

| Command | What it does |
| --- | --- |
| `/fz` | Opens the settings |
| `/fz where` | Says in chat what type of place this is, and which names it was found by |
| `/fz test` | Shows both lines for a few seconds |
| `/fz move` | A blue box where the lines show: drag it, then `/fz move` again. While you drag, it lines up with the middle of the screen and with the other addons' frames (a green line shows what it lined up with); hold Shift to place it freely. |
| `/fz kind plant` | Says your target is a Plant (or any other finer kind); again to take it off, `/fz kind forget` to undo |
| `/fz probe` | Lists in chat everything the game says about your target's kind (its type, family, race, tooltip lines) and the game's creature-type functions, to find where Forever keeps its finer types |
| `/fz reset` | Settings and position back to how they came |

## Settings

- Zone type: on or off; whether it comes back while you're there, and how often (15 to 300 seconds).
- Creature type: on or off; whether it stays while the creature is your target; whether friendly creatures (vendors, guards) count too.
- How long the lines stay (2 to 15 seconds) and the text size.

## Where the zone types come from

The game has no way for an addon to ask "what type of place is this". Each type is a fixed list of zones, towns, dungeons and raids in the game's files, and those lists (from build 1.60.1) are copied into `Data.lua`. A town or a dungeon adds its own types to its zone's: Booty Bay is a Stronghold in a Forest.

That means the lists can be wrong or go out of date when a patch changes them. If the line doesn't match what your items say, stand there, type `/fz where`, and report what it prints. The game's Volcanic type has no list yet, so it never shows.

Creature types are read from the game each time, so they are always right.

## Install

Put the `ForeverZones` folder in `World of Warcraft\_forever_\Interface\AddOns\` and restart the game.

## Biome icons

A colored picture for each type of place you're in (trees for Forest, a castle for Stronghold, a ghost for Haunted...), always up, even in a fight. They start at the top left; use Move in /fz to place them (they snap to the middle of the screen and to other frames; hold Shift to place them freely). Mouse over one for its name. Switch them off or change their size in /fz.

## Target icon

The creature you target gets an icon too, beside the biome icons: a paw for Beasts, a skull for Undead, a flame for Elementals and so on. It stays while it's your target, in a fight as well when the game lets the type be read. Mouse over it for its type and name; Move places it; switch it off in /fz.

## In dungeons and raids

Inside an instance the game hides every creature's name and type from addons, in or out of a fight: an addon can put them on screen but can't read them. So there the type's icon and line are shown as the game hands them over (the line in one color), and the finer kinds can only go by the creature's body, if the game tells that. Your own `/fz kind` corrections work outside only.

## Finer kinds

Forever's items name kinds of creature beyond the plain types ("3 times as much damage to Plants", "doubled against Orcs and Ogres"). The target icon shows those too, as extra icons beside the type, and so does the line in the middle of the screen (Humanoid · Ogre). There are 23: Ogre, Orc, Troll, Dwarf, Elf, Furbolg, Murloc, Naga, Satyr, Worgen, Qiraji, Silithid, Titan-forged, Golem, Earth Elemental, Fire Elemental, Plant, Swine, Wolf, Dinosaur, Serpentine, Winged and Aquatic.

**These are worked out, not read from the game.** The game only tells addons the plain type, so ForeverZones goes by the creature's body (every ogre wears the ogre model, whatever it's called), then its pet family, then its name. Mouse over an icon to see which. Some are judgment calls: quilboar count as Swine and crocolisks as Aquatic, for instance, and the game may see it otherwise.

If one is wrong, right click the target icon and tick the right kinds, or type `/fz kind plant` (again to take it off; `/fz kind forget` to undo). It's kept for every creature of that name.

The lists are in `Kinds.lua` (names and families) and `Models.lua` (bodies). Switch the finer kinds off in /fz.

ForeverZones also keeps what it made of the last few hundred creatures you targeted (out of combat), to put the lists right with.

## For other addons

`ForeverZonesAPI` tells what this place and your target are: `Here()` (the keys of the place's types), `Target()` (the plain type and the finer kinds' keys, or nil when hidden), `Places()` and `Kinds()` (every one there is) and `OnChange(fn)`. TrinketSwapper's rules use it.
