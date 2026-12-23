# Making a mod (with an agent)

A mod is a folder of more data: parts, words, creatures, cultures, rules, and their voxel looks. This page is the
walkthrough; the format, the rules and the plan are in `docs/milestones/m21-modability.md`. The example
to copy from is `mods/scifi_test/` (an armoured future soldier). Paths are from the project root;
`lobster` is `~/Dev/lobster/bin/lobster`.

## 0. Your first mod, from the game (no repo needed)

For a friend with a build of the game (the Mac app, or the Steam Deck), not a checkout:

1. In the game's mod picker, press **Make a new mod**. The game makes a starter mod in your own mods folder and switches
   it on. It's called after its word: `jolly` first, then `merry`, `frosty`, `snowy`...
2. Start a battle with a race like `jolly romans` or `jolly sewer rats`: everyone wears a red hat with a white bobble.
3. Press **Open my mods folder** and change the files (any text editor; or ask an AI coding agent such as Claude Code to
   work in that folder and point it at this page). Then press **Look again** in the picker and start a new battle.
   If a mod is broken, its card says why.

Your own mods folder (`mods_private/` beside the game's `src/`, never shipped with the game):

| Where | Folder |
|---|---|
| Mac app | `~/Library/Application Support/com.casaide.ageofanything/mods_private` (Finder hides Library: use **Open my mods folder**, or Go > Go to Folder) |
| Steam Deck | `mods_private` in the folder the game is installed in. Gaming Mode can't open folders: the picker shows the full path, open it in Desktop Mode |
| A checkout | `mods_private/` at the repo root (gitignored) |

What's in the starter (`assets/mod_starter/`, copied with your word in place of `STARTER`):

- `pack.json`: `id`, `name`, `version`, `depends` (the game's id and version), and what the picker shows: `tagline` (one
  plain sentence, the row in the drop-down), `description` (the longer text in its card) and `pictures` (up to three PNGs
  inside the mod folder, 16:9, e.g. `["picture.png"]`). `launch`, if you add it, is the options the mod starts with
  (`rules:`, `map:`, `races:`, step 5b).
- `data/lexicon.json`: the word. `"signature": true` makes its parts win over a culture's own kit, so `jolly romans`
  wear the hat instead of their helmets (step 4).
- `data/parts.json`: the hat, a `head_gear` part that only appears when the word is typed (`only_if`).
- `data/voxel/gear.json` and `materials.json`: how it looks (step 3), and its colours.
- `README.md`: the same, short, for the player.

To share a mod, zip its folder; a friend unzips it into their own mods folder. To play one online, every player needs it.
The rest of this page is the full format, written for a checkout of the repo.

## 1. Scaffold

```sh
tools/mods/new_mod.sh <id> ["Name"] [--era <tag>] [--private]
```

- `<id>`: lower case, digits, underscores (`steam_rats`).
- `--era <tag>`: the mod brings an era (scifi, steam...): its parts only appear where the host's rules
  allow that era and the prompt asks for it. The scaffold opens it under Anything goes.
- `--private`: the folder goes in `mods_private/` (gitignored, never exported, never packed). Use it
  for anything based on someone else's franchise: those stay private and unofficial.

You get `pack.json`, `data/parts.json` (one example helmet), `data/lexicon.json` (one word),
`data/rules/anything.json` (with an era), `data/voxel/gear.json` (the helmet's voxel look and the rule that gives it
the part), `README.md`. It passes the checks as it is: check it now (step 4) so you start green.

## 2. Write the parts (data)

In `data/parts.json`, one entry per part. Copy a game part of the same slot from `data/parts.json` and
change it. What matters:

- `id`: `<kind>.<name>` (`weapon.pulse_rifle`, `helm.visor_sealed`, `armour.plate_composite`,
  `shield.arc_buckler`, `pack.power`). Never a game part's id unless the manifest lists it in `replaces`.
- `slot`: `hand_r` (the weapon: decides the line), `hand_l` (shield, satchel), `head_gear`, `torso`
  (worn armour), `back`. (Bodies, heads and legs are possible but need sockets: copy a game body.)
- `tags`: what the generator matches. The weapon's tags pick its line: `spear` (spear line), `ranged`
  without `bow` (skirmishers), `bow` (archers), `melee` + `blade` (swordsmen); `gun` holds it aimed like
  a musket; `heavy`, `armour`, `helmet`, `shield` are kinds an upgrade keeps.
- `only_if`: `[tag]` so it only appears when the prompt asks (your word gives that tag).
- `era`: `[your era]` if the mod has one; `upgrade_within`: your tag, so an upgrade only swaps it for
  more of your kit (no bronze helmet over your visor).
- `stats` and `points`: points set the price through the game's cost curve. Compare with a game part
  doing the same job (a musket: attack 9, range 7, 8 points). Don't make it free; don't special-case.
  `points` is also what the generator spends from a race's budget; the price can differ: `price_points`
  (the game's are calibrated by fights, D-195). `mod_check.sh` ends by fighting the lines that wear your
  parts against a fixed panel and prints the `price_points` each part should have; set them.
- `stats.air` on a body makes an aircraft (give it the `flying` tag too, for its movement): only a weapon that can hit air touches it. Ranged
  weapons can, melee and engines can't; a weapon's `stats.hits_air` of 1 or -1 says otherwise, and `stats.bonus` on the `air` tag makes it anti-air.
- `stats.mounts` on a body or weapon gives a unit guns that turn on their own, as many as it likes (a turret front and back, broadsides). Each is
  `{"part": "turret", "rest": 0, "arc": 360, "turn": 60, "tolerance": 5}`: the voxel part it turns, its rest facing off the hull, how wide it can go round that,
  degrees a second, and how far off its target it can fire. Its weapon falls back on the unit's where it says nothing: `range` (tiles), `reload` (ticks),
  `attack`, `damage`, `shot`. Each mount picks its own target inside its arc, and fires on the move. Without mounts a unit fires as soon as it's in reach.
- `tier`: 1-3, the age it can first appear. Add a tier-3 version to give the line an age-3 step.
- `face`: on head gear, `"covered"` for a face guard with eye openings, `"sealed"` for a closed helmet.
- `shapes`: a rough 2D outline (the data contract's reference): copy one from a similar game part.
- A part needs no model: its look is voxel gear (step 3).

## 3. Give the parts their looks (voxel data)

A unit is a voxel body (`docs/rendering.md`, "Voxel units"); a part shows as the gear `data/voxel/gear.json`'s
`parts` rules give it (by its id, a prefix, a tag or its slot; the first match wins). A part with no rule of its own
takes the game's rule for its tags (a `helmet` a cap, a `bow` a bow...). For a look of its own, the mod brings its
own `data/voxel/` (the same files as the game's; same ids replace the game's, its rules go first):

- `gear.json` `gear`: held gear (`hand`, `hold`, `dir`, `shapes` in the hold's frame) or worn gear (`fits` per body id,
  `*` for any other: `helm` on the body's helmet spot, `fit` over its armour spot, or shapes on its points; and `legs`
  and `arms`, shapes on each leg's `hip`, `knee`, `ankle` and arm's `shoulder`, `elbow`, `hand`, given for the right and
  mirrored: power armour's greaves and gauntlets), and `parts`: `{"part": "<your part id>", "gear": "<your gear>"}`.
  A held shape with `"if": ["firing"]` shows only at the blow's moment (a laser cutter's beam, a muzzle flash).
- `bodies/<id>.json`: a body for a new creature (points, legs, arms, shapes; copy a game body of the same build).
  `tools` swaps the kit's gear for its own (`{"axe": "sc_cutter"}`: a robot cuts wood with a laser), `bare` drops worn gear.
- `materials.json`: new colours (and `team`: put some team colour on every unit: a stripe, a crest, a band).

Draw it: `cd src && lobster voxel_proto.lobster -- /tmp/s.ppm legs <body> <gear>,<gear>` (standing, walking and
attacking in 8 facings), and play it: `./play.sh lobby mods:<id> rules:anything`. How to make a look read well at
game size: the voxel-art skill (`.claude/skills/voxel-art/`).

### Drawing it in MagicaVoxel (.vox)

A body or a piece of gear can be drawn in MagicaVoxel (or anything that writes `.vox`) instead of typed as shapes (#313).
Put the file in the mod's `data/voxel/models/`. One voxel is one baked pixel at `size` 1.

- **Gear or a single piece**: a shape `{"model": "spear.vox", "at": ["hand.r", 0, 0, 0], "to": ["hand.r", 0, 1, 0]}`
  sits the model's centre on a point, its +Y along `to`. `"mirror": true` draws it again on the left, flipped.
- **A whole body**: the body JSON keeps the behaviour (copy a game body of the same build: gait, legs, arms, size) and
  adds `"vox": "<file>.vox"`. Draw the figure standing, in one file, one object per piece:
  - limbs `thigh.r`, `shin.r`, `upper_arm.r`, `forearm.r` (and `foot.r`, `hand.r`): the hip, knee, ankle, shoulder,
    elbow and hand are where the pieces meet, so draw them touching. A missing `.l` is the `.r` mirrored.
  - anything else is named after the body point it rides (`head`, `chest`, `pelvis` ...).
  - a hidden layer named `points`, one voxel per object, moves a body's point, adds a new one, or places the helmet (`helm`).
- **Colours**: load `data/voxel/creel.vox`'s palette in MagicaVoxel and paint with it: each swatch is one of our
  materials (skin, team, metal, wood ...), recoloured per race and team like ours, no mapping needed. Any other colour
  is a material of its own; or map a palette index by name, `"mats": {"5": "team"}`. A MagicaVoxel `metal` material shines.
- A wrong file stops the load with `file: what's wrong` (a misspelt object, a limb's piece alone, a bad `mats` entry).
  After the game's materials change, `cd src && lobster vox_palette.lobster` rewrites `creel.vox`.

## 4. Words, rules, check

- `data/lexicon.json`: words that give your tag (`"tags": {"scifi": 5}`); with an era, the word also
  carries `era`, a `substitute` and a playful `note` for hosts that keep the era out. A word can set
  `creature`, `default_creature`, `family`. `"signature": true` on a word makes its tags signature tags, like the game's
  `roman` or `cheese`: a part with one is worn when the prompt names it, even where a culture's kit would put its own part.
- `data/rules/<rule>.json`: `{"+era": ["<your era>"]}` opens your era under that host rule.
- Cultures and creatures: `data/families.json` / `creatures.json`; `"extends": "imperial"` copies a
  game one and changes only what you name. A culture's `kits` say what its lines wear: roster slot, then age, then
  `{slot: part id}`, worn from that age on (the Romans' in `families.json`). They replace the generator's own picks, except
  a part the prompt asked for, or one the age or the rules' eras don't allow yet (#444).
- `pack.json` `check.prompts`: the prompts that show your parts (they drive the checks).

- Buildings: `data/buildings.json` in your mod changes them (below). The sim and the
  bots never look a building up by its id, only by what it does, so a building can be called anything. A building
  says what it does by `roles`, a list of:

  | Role | What it means |
  |---|---|
  | `hub` | The town's heart: a player who started with one is out when none is left; herded animals come home to it; the bots' home and first target |
  | `housing` | What the bots build for room before they run out |
  | `trade` | A market: buying, selling, trade carts between two |
  | `barracks` | The bots' first army building, put up before the first age |
  | `tower` | The tower the bots put up where they were raided (and count, with what research turns it into) |
  | `defence` | A strong point guarding a crossing (the bots won't lay a second tower by one) |
  | `wonder` | Stood long enough, it wins; the bots build one when rich and go for the enemy's |

  A building can play several (`"roles": ["tower", "defence"]`) or none. Where several share a role, the bots
  build the first by id. A farm, a pen and a drop-off need no role: `becomes`, `pen` and `drop_off` say it (a drop-off
  that isn't the hub is a camp). An unknown role stops the game at the start. What the bots build in order, raid and
  research is named by id in `data/ai.json`.

Then:

```sh
src/mod_check.sh <id>        # loads it (or says why not), the check prompts' races and who wears the mod's parts, its prices
cd src && lobster races.lobster -- mods:<id> anything "<prompt>"   # the whole race as JSON: who gets what, costs
```

A refusal says exactly what to fix ("parts.json helm.x: needs 'tags' (a list)").

## 4b. Change the game itself: buildings, tech, the AI, sound

A mod can bring `data/buildings.json`, `tech.json`, `ai.json` and `audio.json`. They merge over the game's for every
player in a match using the mod: the same id changes that entry (objects merge), `"remove": true` takes it out,
`"extends": "<id>"` copies a sibling, `"+key"` adds to a list and `"-key"` takes items out. A list with ids (`research`, or
`ages` by their `age`) merges item by item; any other list, such as `build_order`, is replaced whole. In a rule, `"-roster":
["large"]` takes lines out by slot, and `"role_body": {"worker": {"body": "body.robot", "only_if": ["scifi"]}}` gives a role
its own body (a part in the mod's `parts.json`) in races with one of those tags.

Taking a building out takes its research with it, an age stops asking for it, and the bots skip what
asked for it. The rest is refused at load with the reason: no `hub` or `housing` building left, `trains` naming a line no
roster has, a new building without `extends` (it uses that one's model, unless it has a `look` of its own: 4b1), ages that don't run 1, 2, 3 at
real buildings, research at a building that isn't there, a sound without `takes`.

Sounds: `<mod>/audio/sfx/<name>_<take>.wav` (also `voice/`, `music/`), used before the game's file of that name. A new sound
goes in `audio.json`; a shot look names its own with `"sound"` in `shots.json`. A shot look is knobs that mix freely (`arc`, `form`, `pulses`, `scatter`, `wobble`, `jag`, `fade`, `hit`, `trail`, `muzzle`, `impact` and more; `data/shots.json` says what each
does, and `"extends": "arrow"` starts from one of the game's). They only change what's drawn: the sim fires one shot and decides one hit. `audio.json` and WAVs stay out of the mod's
signature, so a sound never changes a race key.

In a network match everyone needs the same mods: a joiner who differs is turned away, told which mod. A save needs the
mods it was made with: start the game with them, and the Load page says which. `mods/scifi_short` is the example: infantry only, two ages:
`./play.sh lobby mods:scifi_test,scifi_short rules:short`. `src/test_mod_match.lobster` plays it to the end.

## 4b1. A building's own look

A building can wear a model of the mod's own, from data, with no code (#259). In `data/buildings.json`:

```json
"house": {"look": "prefab_module", "site_look": "beacon"}
```

- `look` names `data/voxel/buildings/<id>.json`. By architecture: `{"future": "hab_a", "*": "hab_b"}` (`*` for the rest).
  A building with a look wears it in every age (no `age_looks`); its variants are the look turned and mirrored.
- `site_look` is what its site shows while it goes up, instead of the look held back by height with a scaffold round
  it: one look for every stage, or a list, a stage each (four stages; the last one named is kept): a landing beacon, a
  marker, a crate. Without it, the look's own stages are used (its parts by height, the roof and lit parts last).
- A look and its models are in the mod's signature (a changed look is a different mod in network play) and in its
  bakes' key (it bakes again, once, into `bake_cache/`; the shipped `baked/` stays the game's). A look that can't be made
  in play falls back to the model of the building it `extends`, with a log line.

A look file, in world units: a tile is 1, y is up, the footprint's middle is the origin, and +z (the door's side) faces
the camera. A 2-tile house spans -1 to 1 on x and z; it may reach 0.15 past that (eaves, steps), not more.

```json
{
 "materials": {
  "hull": {"rgb": "#e6e6e1", "rough": 0.5, "metal": 0.0},
  "stone_grey": {"rgb": "#a0a0a0", "base": "stone"},
  "lamp": {"rgb": "#ffb040", "glow": true}
 },
 "shapes": [
  {"box": [0, 0.37, 0], "size": [1.5, 0.58, 1.15], "mat": "hull"},
  {"box": [0, 0.69, 0], "size": [1.58, 0.07, 1.23], "mat": "stone_grey", "roof": true},
  {"model": "crates.vox", "at": [0.72, 0, 0.84], "voxel": 0.03125, "mats": {"3": "team", "#ffb040": "lamp"}}
 ],
 "door": [0, 0, 0.6],
 "lights": [[0.45, 0.4, 0.55]],
 "doorway": [0, 0.08, 0.54, 0.28, 0.4]
}
```

- **Materials:** the look's own (`rgb`; `rough` and `metal`; `glow` lights it and it stays dark on a site; `base` tints
  one of the game's textured ones), `team` (the player's colour), or the game's own by name: `wood`, `stone`, `mud`,
  `tin`, `brick`, `plaster`, `terracotta`, `terracotta_dark`, `felt`, `weave`, `thatch`.
- **Shapes**, each with `mat`, and `rot` ([x, y, z] degrees) and `scale` where it takes them:
  `box` (its middle; `size`), `cyl` (its middle; `r`, or `[top, bottom]`; `h`; `sides`), `ball` (`r`), `dome` (a half
  ball standing on its point; `r`), `rod` (from it `to` another point; `r` or `[from, to]`), `slab` (a flat shape:
  `points` [x, y] in its plane, `thick` along z), `arch` (a curved band: `span` and `rise` inside, `band` thick, `depth`
  deep; turn it with `rot`), and `model` (a MagicaVoxel model in the mod's `data/voxel/models/`, its bottom middle `at`
  the point, `voxel` world units a voxel (1/32 by default), MagicaVoxel's z up and its front (-y) to +z; `mats` maps a
  palette index (`"3"`) or colour (`"#rrggbb"`) to a material; other colours are used as they are, emissive ones glow).
  `"roof": true` marks a part that goes on last.
- **Points:** `door` (and `window`: which sides a variant may turn away), `smoke` and `lantern` (a chimney's smoke, a
  lamp), `lights` (glows drawn over the bake at night), `doorway` (`[x, y, z, width, height]`: where units go in).

A broken look (a key, shape or material it doesn't know, a missing `.vox`) refuses the mod at load, with the reason.
`lobster mod_look_check.lobster -- <id> [dump:<folder>]` (in `src/`) checks the rest: each look stands on the ground
inside its footprint, bakes quickly with the team's colour where its data puts it, and goes up stage by stage with
nothing floating; `dump:` saves every frame as a PNG to look at. `mods/look_example` is the example.

## 4b2. Icons

A good of the mod's own (`resources.json`) is shown with the icon `data/icons/res_<id>.png` wherever the HUD shows a good:
the build cards' costs, the storehouse, the School. Any icon the HUD names can come from a mod the same way (a later mod's
wins over the game's). Draw them as SVGs in `art/icons/` and render them with `tools/mods/icons.sh <id>`. Icons only change
what's drawn, so they stay out of the mod's signature. `mods/steading` is the example.

## 4c. Rules of your own: Lua

A mod's own rules go in `data/hooks/*.lua`: what happens each tick, whether a building may go where it's placed, what a
hit does, and so on. They run in Creel's sandbox ([Creel's `docs/lua.md`](https://github.com/Casaide/creel/blob/main/docs/lua.md): the language, the hooks and the API): integers
only, a step budget, no files or clock, and state kept only in declared columns, so a match stays the same on every
machine. Settings stay in the mod's data (its rules file), read by the Lua as the match starts. `mods/steading` is the
example: doors on roads, builders who come (and come back) and idle villagers who wait by the store in `economy.lua`,
eating and the inn in `hunger.lua`, its tick in `rules.lua`; `test_sim -- part:eating,idle_wait,doors_on_roads,abandoned_site`
and `test_steading` check them.

## 5. Look at it

Look at every picture close up (3x) and at game size (1x) before showing anyone: the sheets
(`voxel_proto.lobster`, step 3), and in a match:
`./play.sh lobby mods:<id> rules:anything "races:<prompt>|romans" mute army:1 look:17,17 shot:/tmp/m.png at:20`.
A mod with its own voxel bodies should pass `lobster voxel_check.lobster` and `lobster voxel_proto.lobster -- - check`
with the mod on. A private mod's pictures stay in its own folder (`mods_private/<id>/renders/`), never in `archive/`.

## 5b. Choosing it in the battle setup

The battle setup has a **Mod** row under the mode. **Change** opens a list of the player's own mods (those in
`mods_private/`; the repo's `mods/` never shows there) with **None** at the top. Each row shows the mod's `name` and its
`tagline`; the one under the mouse or the pad's focus is shown beside the list with its `pictures`, its version and
`authors`, and its `description`. Picking one loads it (and the mods it `depends` on) without a restart. A mod with
`launch` also takes those options as if typed after `./play.sh lobby` (its map, rules and races); None puts the game back
as it is.

```json
"name": "Jolly Hats",
"tagline": "One plain sentence for the list.",
"description": "A few sentences for the card beside it.",
"pictures": ["pictures/field.png", "pictures/town.png"],
"launch": ["rules:jolly"]
```

`pictures` are PNGs inside the mod's folder (up to 3 are shown, one after another; 16:9 fits best). A single `picture`
works too.

**Playing it with friends.** When you host, everyone plays with your mod. A player who joins without it sees **Get
\<name\> from the host**, is asked before anything is written, and the host sends it over the game's own connection: only
the mod's data, Lua, pictures and text (json, lua, png, vox, txt, md), at most 32 MB, written only inside their mods
folder. It switches on for them by itself, and the host's **Start Battle** waits until everyone has it.

## 6. Pack

```sh
tools/mods/pack.sh <id>      # build/mods/<id>-<version>.zip (refuses private mods)
```

To install: unzip into the game's `mods/` folder and play with it (`mods:<id>`). Bump `version` when you change it: a shared race names
the mods (and their data) it was made with.

## Mod checklist

- [ ] Original work, or `--private` (never committed, packed or shared)
- [ ] Every part: id, slot, tags, `only_if`, points priced against a game part, tier, shapes; era and
      `upgrade_within` if the mod has an era
- [ ] Every part has a look (a voxel gear rule, its own or the game's); some team colour on every unit
- [ ] Words for the prompts (era words with a note and a substitute); rules open the era
- [ ] `pack.json`: version, depends (the game, `age_of_anything@0.21`, and any other mods), eras, check prompts
- [ ] `src/mod_check.sh <id>`: loaded
- [ ] Buildings with a `look`: `mod_look_check.lobster -- <id>` passes, and the frames looked at (`dump:`)
- [ ] Looked at close up and at game size; firing if it shoots
- [ ] A race without the mod's words gets none of it (`races.lobster -- mods:<id> anything` on a plain prompt)
- [ ] `tools/mods/pack.sh <id>` (public mods only)
