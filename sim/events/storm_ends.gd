class_name StormEnds
extends StoryEvent


func name() -> String:
	return "storm_ends"


func fit(universe: Universe) -> float:
	return 0.4 if _stormy(universe) else 0.0


func happen(universe: Universe) -> void:
	var planet: Planet = _stormy(universe)
	planet.storm = 0.0
	universe.record("storm_ends", 1, [planet.id], [planet.marks["storm"]])


## Storms last at least three real hours.
func _stormy(universe: Universe) -> Planet:
	for planet: Planet in universe.worlds():
		if planet.storm > 0.0 and universe.clock.step - universe.chronicle.entry(planet.marks["storm"]).step > 1080:
			return planet
	return null
