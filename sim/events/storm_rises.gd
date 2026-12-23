class_name StormRises
extends StoryEvent


func name() -> String:
	return "storm_rises"


func fit(universe: Universe) -> float:
	return 0.7 if _calm(universe) else 0.0


func happen(universe: Universe) -> void:
	var planet: Planet = _calm(universe)
	planet.storm = universe.dice.between(0.4, 1.0)
	planet.marks["storm"] = universe.record("storm_rises", 1, [planet.id], [planet.marks["grew"]])


func _calm(universe: Universe) -> Planet:
	for planet: Planet in universe.worlds():
		if not planet.is_rock() and planet.storm == 0.0:
			return planet
	return null
