class_name RingsFade
extends StoryEvent


func name() -> String:
	return "rings_fade"


func fit(universe: Universe) -> float:
	return 0.5 if _oldest(universe) else 0.0


func happen(universe: Universe) -> void:
	var planet: Planet = _oldest(universe)
	planet.rings = 0.0
	universe.record("rings_fade", 2, [planet.id], [planet.marks["rings"]])


## Rings last at least a real day.
func _oldest(universe: Universe) -> Planet:
	for planet: Planet in universe.worlds():
		if planet.rings > 0.0 and not planet.course:
			if universe.clock.step - universe.chronicle.entry(planet.marks["rings"]).step > Clock.STEPS_PER_DAY:
				return planet
	return null
