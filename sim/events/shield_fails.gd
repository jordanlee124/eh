## The core of a small world cools, its magnetic shield goes, and the star begins to wear its air away.
class_name ShieldFails
extends StoryEvent


func name() -> String:
	return "shield_fails"


func fit(universe: Universe) -> float:
	if universe.clock.era_progress() < 0.1 or _candidates(universe).is_empty():
		return 0.0
	return 0.3


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var planet: Planet = candidates[universe.dice.whole(0, candidates.size() - 1)]
	planet.magnetism = 0.0
	planet.usual_air *= 0.4
	planet.marks["shield"] = universe.record("shield_fails", 2, [planet.id], [planet.marks["crust"]])
	planet.marks["air"] = planet.marks["shield"]


## Never the world that was promised mild seas.
func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in universe.worlds():
		var small: bool = planet.is_rock() and planet.mass < 0.9 and planet.id != universe.plan.cradle_id
		if small and planet.marks.has("crust") and planet.magnetism > 0.1 and planet.usual_air > 0.05 and not planet.course:
			found.append(planet)
	return found
