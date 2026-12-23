## Keeps the timing of what happens to the animals of each world. The kinds themselves are in Universe.species.
class_name Wildlife
extends Stateful

## The step on which something may next happen, by planet id.
var next_steps: Dictionary[int, int] = {}
## The last die-back each planet's animals have been through, by planet id.
var lived_through: Dictionary[int, int] = {}
## The step each sort of event last happened on, by planet id and name.
var last_time: Dictionary[String, int] = {}


## Records the end of a kind. The other kind involved comes last, or -1.
static func end(universe: Universe, one: Species, by: String, weight: int, causes: Array[int], other: int = -1) -> int:
	var ids: Array[int] = [one.id, one.planet_id]
	if other >= 0:
		ids.append(other)
	var entry: int = universe.record("species_ends", weight, ids, causes + ([one.marks["born"]] as Array[int]), {
		"by": by, "home": Species.home_word(one.home), "food": one.food, "prey": one.prey_id, "lasted": universe.clock.step - one.born_step,
	})
	universe.fates[one.id] = {"how": "died_out", "by": other, "entry": entry, "step": universe.clock.step}
	universe.species.erase(one)
	return entry


## A hidden kind that nobody saw again. Nothing is recorded, because nobody noticed.
static func forget(universe: Universe, one: Species) -> void:
	universe.fates[one.id] = {"how": "unseen", "by": -1, "entry": one.marks["hidden"], "step": universe.clock.step}
	universe.species.erase(one)
