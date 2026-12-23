# How the parts fit

One rule matters most: **the same seed, nudges and step always give the same universe.**
Nothing that draws may change the rules, and the rules never look at the camera or the wall clock.

| Folder | Holds | May use |
|---|---|---|
| `sim/` | The rules. `RefCounted` classes only | Nothing outside `sim/` |
| `view/` | `SystemView`, `PlanetView`, `CameraRig`, shaders | Reads `sim/` |
| `log/`, `ui/` | Wording, `LogPanel`, the why trail, the comet button | Reads `sim/`, calls `send` and `rename` |
| `save/` | `SaveGame`, `CatchUp` | `Universe.save_state`, `restore` |
| `app/` | `Game`, which joins them | Everything |

## Reading a universe

`Universe` (`sim/universe.gd`) has `clock`, `star`, `disc`, `planets`, `moons`, `comets`, `belts`, `species` and `chronicle`.
The fields of each are described in its own file. Treat them all as read-only.

- `planets` holds clumps as well. `worlds()` gives only named ones (`is_world`).
- `species_of(planet_id)` gives the named creatures living there now.
- `body(id)` finds a living body. `name_of(id)` also works for lost ones.
- Ids are never reused. `fates[id]` says what became of a lost body: `how`, `by`, `entry`, `step`.
- Fields change in jumps, once a step (10 real seconds). Views should ease toward them.

**Time for drawing** is a float of real seconds: `clock.seconds()` plus the fraction of the current step.
`Game` keeps it and hands it to the view. `place_of(id, seconds)` gives a smooth position in AU, and
`moon.orbit.position_at(seconds)` a moon's offset in planet radii. Distances run from about 0.1 to 45 AU, so squeeze them.

**Signals:** `stepped`, `era_changed`, `body_added`, `body_removed`, `recorded(entry)`, `renamed(id)`, and
`jumped`, which replaces all the others after catching up and means "rebuild from scratch".

**What is coming:** a body with a `course` is about to strike or leave. `about_to_happen()` lists them soonest first.

## A nudge

```gdscript
if universe.can_nudge():
	universe.send(Nudge.comet(planet.id))   # false if refused
```

It takes effect on the next step. A comet appears with `sent = true` and takes a minute to arrive. A giant may catch it instead.
One a day, from the first hour on. `steps_until_nudge()` counts down.

## Saving

`save_state()` gives plain values. Write them with `store_var` or `var_to_bytes`, never JSON, which rounds.
`Universe.restore(state)` brings it back. Keep `seed`, `first`, `nudges` and `clock.step` readable too: `Universe.replay` rebuilds from only those.
`RULES_VERSION` says which rules made it.

## What `Game` expects

```gdscript
class_name SystemView extends Node3D
signal body_tapped(body_id: int)            # -1 for empty space
func show_universe(universe: Universe) -> void
func draw_at(seconds: float) -> void        # every frame
func focus_on(body_id: int) -> void         # -1 for the whole system

class_name LogPanel extends Control         # holds the why trail, body card and comet button
signal body_chosen(body_id: int)
func show_universe(universe: Universe) -> void
func select(body_id: int) -> void
func show_away(universe: Universe, from_step: int) -> void   # "while you were away"

class_name SaveGame extends RefCounted
func load_universe() -> Universe            # null when there is none
func save(universe: Universe) -> void
func steps_due(universe: Universe) -> int   # from the wall clock
```

Catching up calls `jump` in slices. Names (`chosen_names`) are in the save but not in the digest.

A sent comet takes its luck from its own dice, so it changes only what it touches.

## Log entries

An entry has a `kind`, `body_ids` (main one first), `causes`, a `weight` from 1 to 3 and `facts`. The rules never write sentences.

| Kind | Bodies | Facts |
|---|---|---|
| `cloud_gathers` | star | |
| `star_lights` | star | `star`: red, yellow or white |
| `first_clump` | clump | |
| `giant_grows` | planet | `kind`: gas or ice |
| `disc_clears` | star | |
| `clumps_collide` | survivor, lost | `stirred_by`: giant's id or -1 |
| `great_impact` | survivor, lost | `share`: size of the smaller against the larger; `stirred_by` |
| `moon_forms` | moon, planet | `how`: impact or grew |
| `world_named` | planet | `place`: hot, mild or cold |
| `system_settles` | star | `worlds`: count |
| `crust_cools` | planet | |
| `comet_comes` | comet, target | `sent`: bool |
| `comet_strikes` | planet, comet | `sent`, `on`: molten, dry, ocean, frozen, steam or gas; `aimed_at`: id; `water_before`, `water_after`; with life: `life_before`, `life_after` |
| `comet_passes` | comet | |
| `oceans_begin` | planet | |
| `world_freezes`, `world_thaws`, `oceans_boil`, `air_lost` | planet | |
| `volcanoes_wake` | planet | |
| `rock_strikes` | planet | `size`: 0 to 1; with life: `life_before`, `life_after` |
| `moon_caught` | moon, planet | |
| `moon_breaks` | planet, moon | |
| `rings_fade` | planet | |
| `world_flung` | planet, giant | |
| `star_flares` | star, nearest planet | |
| `storm_rises`, `storm_ends` | planet | |
| `belt_shatters` | star | `belt`: id |
| `star_brightens` | star | `brightness` |
| `edge_reached` | star | |
| `life_begins` | planet, planet it came from (if any) | `where`: vent, shore, ice, comet or rock (thrown from another living world); `tint` |
| `air_clears` | planet | |
| `life_moves_ashore` | planet | `form`; `tides`: bool, a large moon hurried it; `from_stage` |
| `animals_appear` | planet | `form`: what they live among |
| `life_dies_back` | planet | `by`: cold, heat, dust, lava, thin_air or poison_air; `lost`: 0 to 1; `left`: seas, deep, shore, land or ice; `stage_before`, `stage_after`, `form_before` |
| `life_recovers` | planet | `form`; `before`: the old form; `left`: where it came back from; `tint` |
| `land_changes` | planet | `form`, `before` |
| `life_ends` | planet | `by`; `stage_before` |
| `ice_advances`, `ice_retreats` | planet | |
| `lava_floods` | planet | `size`: 0 to 1 |
| `great_storm`, `dust_storm` | planet | |
| `shield_fails` | planet | |
| `life_let_in` | star | |
| `species_appears` | creature, planet, parent, prey or lost kind | `how`: first, split, heir, hunter or cut_off; `from`, `prey`: ids or -1; `home`, `food`, `shape`, `gifts` |
| `species_changes` | creature, planet, hunter or prey | `gift`; `why`: hunted, chase, cold, dark, hunger, grass or room |
| `species_moves` | creature, planet, the other | `from`, `to`; `why`: ice, thaw, empty, hunted or crowded |
| `species_turns` | hunter, planet, new prey, old prey | `to`, `after`: ids |
| `species_pairs` | guest, planet, host | `how`: lodges, cleans, follows or shares |
| `species_endures`, `species_vanishes` | creature, planet | `by`; `thanks`: the gift that saved it, deep or luck; `alone` |
| `species_returns` | creature, planet | `away`: steps; `home` |
| `species_spreads`, `species_dwindles` | creature, planet, the other | `without`: id; `why`: hunger or partner; `home` |
| `species_ends` | creature, planet, the other | `by`: a disaster, crowded, changed, hunted, starved, partner, lost_world or alone; `home`, `prey`, `lasted` |

Stage, form and tint facts are the words in `Biosphere.STAGE_NAMES`, `FORM_NAMES` and `TINT_NAMES`.
`life_before` and `life_after` are `Biosphere.vigour`. `world_freezes` may have `air_clears` as a cause.

## Climate and life

Each `Planet` has `haze`, `oxygen`, `clouds`, `weather`, `magnetism` and `warmth`, and a `biosphere` that is never null.
On a lifeless world its `stage` is `NONE`. `microbes`, `plants`, `animals` and `withered` are amounts to draw; `form`, `tint` and `hue` say how.
Only `MOSS`, `FOREST` and `GRASSLAND` cover land. The view decides where the land is.
`Scar.kind` is a crater or a lava field.

In about a third of new universes, `plan.heir_id` is a frozen world that thaws around the time the first living world boils.

Marks added for causes: `life`, `oxygen`, `plants`, `animals`, `dieback`, `recovery`, `land`, `ice_age`, `chill`, `lava`, `shield`.
`biosphere.refuge` is where life is holding on after an extinction, and empty in good times.

Rules run in this order: star, birth, courses, worlds, climate, life, species, then the director.
`ClimateRule`, `LifeRule` and `SpeciesRule` are `LivingRule`s. Each living world, and `SpeciesRule`, rolls its own dice.

## Creatures

`SpeciesRule` follows up to six kinds of animal on each world. What a `Species` is decides what it can live through:
its `home`, whom it hunts, and up to three `gifts`. Each thing that can happen is a `WildEvent` in `sim/life/events/`.
Its dice come from the seed, the step and the planet, so nothing about creatures ever changes a climate.
Creatures share ids and names with bodies, but `body(id)` is null for them: use `find_species(id)`.
`Story.open(teller, key)` tells any story. A key is an id, or an id and a part: `"12"`, `"12:seas"`, `"12:ice"`, `"12:life"`.

## Universes begun before life

A save made by the first rules has `life_from == -1` and plays on exactly as it would have. The panel may offer to let
life in, and only the player's yes calls `let_life_in()`. The past stays as recorded; `life_let_in` marks the moment.
`has_life()` says which rules are running. `tests/old_saves_test.gd` holds this to be true.

## How a living planet is drawn

`WorldLook.of_planet` is the only place that turns a planet's numbers into colours and amounts, and `LivingGlobe` draws them.
The coasts, rivers and deserts come from `look_seed`; `Weather` places storms and lightning. None of it reaches the rules.
A universe where `has_life()` is false keeps clouds and blue air as they were before.
Tapping a world goes to it, and tapping it again goes round to its night side. `SystemView.NEWS` lists the entries the camera turns to look at.

Pictures to judge by, all needing a screen: `view/tests/stages.tscn` (made-up worlds at each stage, and how well their
colours alone tell them apart), `life_stills.tscn` (universe 3 at telling moments) and `planet_visit.tscn` (taps and zooms).

## Room for peoples

A civilisation will hang from a planet as `biosphere` does, begin only at `Stage.ANIMALS`, and add its own kinds, rule
and era. New stages go at the end of the enum. Anything newer than a save must have a default that means "not yet".
