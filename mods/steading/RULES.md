# Steading: rules contract

Follows: the town-building genre's classic economy game, its rules looked up in the open-source remake's code (used for
behaviour only, never its code or art): the build tasks (roads, fields, levelling, timber then stone), the houses (5 a
good), the logistics (importance and tie-breaks), the inn, eating and the school. Where a number couldn't be found it
says so under the open questions. The contract was agreed with Dominic on 2026-11-22; this file is its home, next to the
mod's `data/`. It follows [Creel's template](https://github.com/Casaide/creel/blob/main/docs/rules-contract.md).

Every row names its test. `data/tests/<file>.lua` tests are the pack's own (each in a fresh town, every invariant
checked on every tick, run by `src/test_steading.lobster`, or alone with `lobster test_steading.lobster -- pack`, or
through the MCP's `creel_pack_tests`). `test_steading` tests are the game's whole-town checks in
`src/test_steading.lobster`, named by their function. KaM's ticks are 100 ms; ours are 50 ms (20 a second).

## Rules

### A. Bodies and movement

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| A1 | Bodies are solid: two units outside a house never overlap and never walk through each other | the engine's `solid` invariant, every tick of every pack test; `test_steading` `big_town` ("nobody walks through anybody") | engine (rules `solid_bodies`) |
| A2 | Townsfolk keep to the roads: a serf steps off one only to give way or to reach work off the road | `test_steading` `big_town` ("carriers keep to the roads and walk down their middle", at least 75%; 89 to 93% today) | engine (rules `roads`) |
| A3 | Two walkers meeting head on pass side by side; nobody is held up more than 4 s | `data/tests/movement.lua` `test_two_meet`; the engine's `stuck` invariant (rules `invariants.stuck_limit` 80 ticks) | engine |
| A4 | Walk speed is fixed per unit type, about a tile a second, with no road bonus | `data/tests/movement.lua` `test_walk_pace` (8 s on a road: 6 to 10 tiles) | data (`parts.json` speed, rules `roads` `speed_pct` 100) |
| A5 | A unit goes into a house only by its door, a visible step from the tile below it | `test_steading` `play` ("people go into a building only by its door") | engine (rules `doors`, `door_step`) |
| A6 | A unit inside a house isn't drawn and blocks nobody | `test_steading` `inn_seats` ("those at the inn's table are inside it: not drawn, and out of the crowd") | engine (the `inside` column) |

### B. Serfs and deliveries

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| B1 | A serf carries at most one good, always in its hands | `invariants()` "one in hand" (`data/hooks/contract.lua`), every tick; `data/tests/deliveries.lua` `test_delivery` | data (rules `carrier_load` 1) |
| B2 | Every good is in one place; it leaves the world only by a named event (used in a recipe, eaten, built in, a road laid) | `data/tests/deliveries.lua` `test_goods_kept`; the engine's `stock` and `holds` invariants | engine |
| B3 | Houses offer what they make; sites, road cells, the inn and the school ask for what they need; a delivery pairs one offer, one want and one serf | `data/tests/deliveries.lua` `test_delivery` | engine (the delivery market) |
| B4 | What goes first: gold to the school, food to the inn, goods to building sites, then the rest | `data/tests/deliveries.lua` `test_delivery_order_data`, `test_inn_first` | data (rules `deliveries.levels`) |
| B5 | Within one importance the shortest walk wins; a house's goods before the store's; a site nearer done first | `data/tests/deliveries.lua` `test_nearest_first`; creel `test_market` for the tie-breaks | data (rules `from_store`, `nearer_done_first`) |
| B6 | Once a serf starts a delivery it keeps it till it's done or its target is gone | `data/tests/deliveries.lua` `test_delivery` (the same serf from `sent` to `drop`) | engine |
| B7 | A delivery's steps: walk to the offer's door, step in, take the good, step out, walk to the want, put it down | `data/tests/deliveries.lua` `test_delivery` (`sent`, `pick` at the store, `drop` at the site, in order) | engine (rules `inside_ticks`) |
| B8 | A workplace holds up to 5 of each good it takes in or makes; full, it stops | `data/tests/stores.lua` `test_workplace_holds_five`, `test_full_hut_stops`; the engine's `holds` invariant | data (`buildings.json` `holds`) |
| B9 | An idle serf stands where it finished and can be pushed | `test_steading` `play` (#158) | Lua (`economy.lua`) |

### C. Roads and fields

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| C1 | A planned road cell costs nothing and is only a plan | `data/tests/sites.lua` `test_road_steps` | engine |
| C2 | A builder comes and digs it; it asks for its stone only once it's dug | `data/tests/sites.lua` `test_road_steps`; `invariants()` "level before goods" | data (`foundation_pct` 50, rules `goods_after_foundation`) |
| C3 | One builder digs it in 3 steps of about 1.1 s | `data/tests/sites.lua` `test_road_steps` (about 3.5 s) | data (`build_time` 7) and Lua (one builder a cell) |
| C4 | The builder waits till a serf brings the stone, in hand | `data/tests/roads.lua` `test_road_takes_one_stone`; `data/tests/sites.lua` `test_road_steps` | engine |
| C5 | With its stone in, it's laid in 3 more steps of about 1.1 s, then it's road | `data/tests/sites.lua` `test_road_steps` (60 to 90 ticks) | data |
| C6 | Each road cell uses exactly one stone, carried there by a serf | `data/tests/roads.lua` `test_road_of_ten`; `data/tests/deliveries.lua` `test_goods_kept` | data (cost 1 stone) |
| C7 | A field or vine cell is dug by a builder and needs no goods | `data/tests/sites.lua` `test_field_no_goods`; `test_steading` `fields` | data |

### D. House sites

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| D1 | A placed house is only its outline with its door marked: nothing built, nothing asked for | `data/tests/sites.lua` `test_site_levelled_first` | engine |
| D2 | A builder walks to it and the plan becomes a site; the door's tile gets a road plan | `test_steading` `start_rules` ("the tile in front of a door gets a road plan by itself") | Lua (`economy.lua` `door_roads`) |
| D3 | The builder levels the plot first, with no goods | `data/tests/sites.lua` `test_site_levelled_first`; `test_steading` `levelled_first` | data (stage 1, 30%) |
| D4 | No goods come while it's levelled | `invariants()` "level before goods", every tick | data (rules `goods_after_foundation`) |
| D5 | Then its planks and stone come; it's built planks first, then stone | `invariants()` "build from what's there" (no stage past one whose goods aren't in); `data/tests/sites.lua` `test_site_planks_then_stone` | data (`stages`, rules `stages_ahead` 2) |
| D6 | Builders build only from goods already brought; with none in, they wait | `invariants()` "build from what's there"; `test_steading` `play` ("no site was built ahead of its goods") | engine |
| D7 | Its look follows its build: frame, walls, roof last | look L3 | engine (stages) and the game's art |
| D8 | A house works only once it's finished | `test_steading` `play` (the trades start once their houses stand) | engine |
| D9 | Every good for a site is carried there by a serf, in hand | `data/tests/deliveries.lua` `test_delivery` (`pick` then `drop` by the same serf); look L1 | engine |

### E. Trades and workplaces

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| E1 | Each trade works only at its own house and goes in and out by its door | `test_steading` header checks ("is worked only by its own staff"), `play` ("a gatherer only ever drops at its own hut") | Lua (`jobs.lua`) |
| E2 | A recipe takes its inputs from its own house and puts its outputs there; serfs carry everything else | `test_steading` header checks ("makes only from its own recipe"), `play` ("the sawmill makes planks") | engine (recipes) |
| E3 | Gatherers walk out to their resource, work, and carry it home to their own house | `test_steading` `play` ("wood and stone come in, cut only by the specialists"), `woods`, `fish_chain` | Lua (`jobs.lua`) |
| E4 | A trade with nothing to do rests inside its house | `test_steading` `play` (#158) | Lua (`jobs.lua`) |
| E5 | A mine stands on its seam and stops when the seam runs out | `test_steading` `seam_check`, `play` ("a worked-out mine stops") | Lua (`mines.lua`) |
| E6 | Every trade looks different and shows it's working | look L2 | the game's art |

### F. Food and the inn

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| F1 | Everyone's bar lasts 45 minutes; a new one starts at 60%, give or take 10 | `data/tests/food.lua` `test_bar_starts` | data (rules `hunger`) |
| F2 | With about 6 minutes left, a unit finishes its step and goes to the nearest inn with food | `data/tests/food.lua` `test_goes_to_eat` | Lua (`hunger.lua`) |
| F3 | An inn seats 6; each sits over one food at a time, the most filling first (sausage 60, fish 50, bread 40, wine 30), till full | `data/tests/food.lua` `test_foods_data`; `test_steading` `inn_seats` | Lua (`hunger.lua`, the table a `process{}`) |
| F4 | With no food a unit stays hungry, and dies once its bar runs out | `data/tests/food.lua` `test_starves` | Lua (`hunger.lua`, rules `hunger.dies`; creel's `hurt`) |

### G. School, storehouse, unlocks

| Id | The rule, as tick steps | Test | Side |
|---|---|---|---|
| G1 | The school teaches a trade for gold, asked for first; the new unit walks out of its door | `data/tests/stores.lua` `test_school_takes_gold`; `data/tests/deliveries.lua` `test_delivery_order_data`; `test_steading` `play` (trained units go to work) | data (rules `cost`) |
| G2 | The storehouse takes and gives every good; goods go there only when no house asks for them | `data/tests/stores.lua` `test_store_takes_all`; creel `test_market` | data (`holds` `*`) |
| G3 | A map starts with a stocked storehouse, late goods and gold included | `test_steading` `start_rules` | data (rules `start`) |
| G4 | Houses unlock in a chain | `test_steading` `start_rules` ("only the first buildings are open") | data (`buildings.json` `after`) |

## Invariants

| Id | Holds after every tick | Checked by |
|---|---|---|
| I1 | Solid bodies: no two bodies outside a house overlap (A1) | the engine's `solid` |
| I2 | Nobody stuck: no walker is held up more than 4 s on its way (A3) | the engine's `stuck`, with rules `invariants.stuck_limit` |
| I3 | One in hand: no serf carries more than one good (B1) | `invariants()` in `data/hooks/contract.lua` |
| I4 | Goods are kept: no stock or hold is negative or over its room (B2, B8) | the engine's `stock`, `holds` |
| I5 | Deliveries are whole: every delivery's serf, source and target exist (B6) | the engine's `jobs` |
| I6 | Level before goods: no goods are brought to a site, or on their way, while it's levelled (C2, D4) | `invariants()` |
| I7 | Build from what's there: no site is built past what its goods allow, nor into a stage whose goods aren't all in (D5, D6) | `invariants()` |
| I8 | Same game, same hash: the same town twice, and through a save, gives the same hash | `test_steading` (`play` twice, `save_run`); the runner's hashes |

## Looks

| Id | What the player sees | Check |
|---|---|---|
| L1 | Every carried good in the serf's hands: a stone on its way to a road, planks to a site | by eye at game zoom: the walk poses `carry_<good>`; the draw probe (`probe:` capture option) lists each unit's pose |
| L2 | Every trade distinct, and working when it works | by eye at game zoom: each trade's `work_` pose |
| L3 | A site's look follows its stage: outline, levelled earth, frame, walls, roof last | by eye; the draw probe lists each building's stage |

## Deliberate differences

- Serfs carry and build: the source has separate labourers (Dominic, 2026-11-20). Every builder rule applies to a serf
  on a build job.
- No fighting for now (Dominic, 2026-11-20): the source's food for soldiers has no level in B4.
- Houses go up faster than the source's: a 2x2 plot is levelled in about 7 s, not 4 steps of 1.1 s a tile (17 s), and
  a house takes about 25 s in all. The order of every step is the source's; only the pace is quicker, so a child's town
  grows in a sitting. Roads and fields keep the source's pace.
- The inn and the marketplace hold more than 5 of a good (the inn keeps a table's worth of each food; the market holds
  what's traded), as the source's inn does.

## Open questions

- The share of walking on roads (A2): the contract asked for 95% (a number not found in the source); the town walks 89
  to 93% today, and the test holds it at 75% or more. Dominic decides the target.
- The house pace (above): keep it quick, or slow it to the source's? Dominic decides.
