# NAME

Your own mod for Age of Anything. It already works: in the game's **Mods** page it's switched on, and
typing **STARTER** with any race in the battle setup (try `STARTER romans` or `STARTER sewer rats`) gives
them a red hat with a white bobble.

Change a file, save it, press **Reload** on the Mods page, and start a new battle to see it.
If something's wrong, the mod's card says why in red.

## What's in here

| File | What it does |
|---|---|
| `pack.json` | The mod's name, the line on its card (`tagline`), its version |
| `data/lexicon.json` | Words players type, and the tags they pull in |
| `data/parts.json` | Parts: hats, weapons, armour, shields. Each has tags, stats and a price in `points` |
| `data/voxel/gear.json` | What each part looks like, in voxel shapes (`cap`, `disc`, `bead`, `box`) |
| `data/voxel/materials.json` | Your colours |

## Things to try

- Change the hat's colours in `data/voxel/materials.json`.
- Rename the word: change `STARTER` in `data/lexicon.json` (and in the part's `tags` and `only_if`).
- Give the hat armour: `"stats": {"armour": {"melee": 1, "pierce": 1}}`, and raise its `points` so it costs more.
- Copy a part from the game's own `data/parts.json` and make it yours (a new `id`, your tag in `only_if`).

## Making it with an AI

The easiest way is to ask an AI coding agent (Claude Code, for example) to work in this folder. Tell it what
you want ("a candy cane spear for the STARTER word, that's good against cavalry") and point it at the
modding guide: https://github.com/Casaide/age-of-anything/blob/main/docs/modding.md

## Sharing it

Zip this folder and send it. A friend unzips it into their own mods folder (**Open my mods folder** on the
Mods page), presses **Reload**, and switches it on. To play together online, both of you need the same mod.
