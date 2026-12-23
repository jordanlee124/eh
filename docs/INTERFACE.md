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

`Universe` (`sim/universe.gd`) has `clock`, `star`, `disc`, `planets`, `moons`, `comets`, `belts` and `chronicle`.
The fields of each are described in its own file. Treat them all as read-only.

- `planets` holds clumps as well. `worlds()` gives only named ones (`is_world`).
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
| `comet_strikes` | planet, comet | `sent`, `on`: molten, dry, ocean, frozen, steam or gas; `aimed_at`: id; `water_before`, `water_after` |
| `comet_passes` | comet | |
| `oceans_begin` | planet | |
| `world_freezes`, `world_thaws`, `oceans_boil`, `air_lost` | planet | |
| `volcanoes_wake` | planet | |
| `rock_strikes` | planet | `size`: 0 to 1 |
| `moon_caught` | moon, planet | |
| `moon_breaks` | planet, moon | |
| `rings_fade` | planet | |
| `world_flung` | planet, giant | |
| `star_flares` | star, nearest planet | |
| `storm_rises`, `storm_ends` | planet | |
| `belt_shatters` | star | `belt`: id |
| `star_brightens` | star | `brightness` |
| `edge_reached` | star | |
