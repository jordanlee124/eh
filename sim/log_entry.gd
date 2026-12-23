## One thing that happened, and what caused it. The rules record facts; the log panel finds the words.
class_name LogEntry
extends Stateful

## Every kind the rules can record. docs/INTERFACE.md lists the facts each one carries.
const KINDS: Array[String] = [
	"cloud_gathers", "star_lights", "first_clump", "giant_grows", "disc_clears",
	"clumps_collide", "great_impact", "moon_forms", "world_named", "system_settles",
	"crust_cools", "comet_comes", "comet_strikes", "comet_passes", "oceans_begin",
	"world_freezes", "world_thaws", "oceans_boil", "air_lost", "volcanoes_wake",
	"rock_strikes", "moon_caught", "moon_breaks", "rings_fade", "world_flung",
	"star_flares", "storm_rises", "storm_ends", "belt_shatters", "star_brightens",
	"edge_reached",
	"life_begins", "air_clears", "life_moves_ashore", "animals_appear", "life_dies_back",
	"life_recovers", "life_ends", "land_changes", "ice_advances", "ice_retreats", "lava_floods",
	"great_storm", "dust_storm", "shield_fails", "life_let_in",
	"species_appears", "species_changes", "species_moves", "species_turns", "species_pairs",
	"species_endures", "species_vanishes", "species_returns", "species_spreads", "species_dwindles",
	"species_ends",
]

## Entries are numbered from 0 in order, so id is also the index in Chronicle.entries.
var id: int = 0
var kind: String = ""
var step: int = 0
var year: float = 0.0
## Bodies involved, main one first. Some may be gone: use Universe.name_of.
var body_ids: Array[int] = []
## Ids of earlier entries that led to this one.
var causes: Array[int] = []
## How much it matters: 1 is small, 2 is worth telling, 3 is a turning point.
var weight: int = 1
## Plain numbers and words that differ by kind.
var facts: Dictionary = {}
