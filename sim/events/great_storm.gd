## One storm, large enough to see from anywhere, crossing a sea with nothing to stop it.
class_name GreatStorm
extends StoryEvent


func name() -> String:
	return "great_storm"


func fit(universe: Universe) -> float:
	return 0.0 if _candidates(universe).is_empty() else 0.8


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var planet: Planet = candidates[universe.dice.whole(0, candidates.size() - 1)]
	planet.weather = 1.0
	planet.clouds = minf(1.0, planet.clouds + 0.25)
	planet.marks["storm"] = universe.record("great_storm", 1, [planet.id])


## Warm seas feed storms.
func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in universe.worlds():
		if planet.surface == Planet.Surface.OCEAN and planet.heat > 284.0 and not planet.course:
			found.append(planet)
	return found
