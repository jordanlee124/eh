## The ground splits, and lava covers a country. It fouls the air for a long time after.
class_name LavaFloods
extends StoryEvent


func name() -> String:
	return "lava_floods"


func fit(universe: Universe) -> float:
	return 0.0 if _candidates(universe).is_empty() else 0.4


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var weights: Array[float] = []
	for planet: Planet in candidates:
		weights.append(2.0 if planet.biosphere.is_alive() else 1.0)
	var planet: Planet = candidates[universe.dice.pick(weights)]
	var size: float = universe.dice.between(0.35, 1.0)
	planet.volcanoes = 1.0
	planet.air += 0.6 + size
	planet.dust = minf(1.0, planet.dust + 0.3 * size)
	CourseRule.scar(universe, planet, 0.18 + 0.22 * size, universe.dice, Scar.Kind.LAVA_FIELD)
	var entry: int = universe.record("lava_floods", 2, [planet.id], [planet.marks.get("lava", planet.marks["crust"])], {"size": size})
	planet.marks["lava"] = entry
	planet.marks["air"] = entry
	var by: String = "poison_air" if planet.air > 3.0 else "lava"
	LifeRule.die_back(universe, planet, by, LifeRule.harm_of(universe, planet, 0.85 * size), [entry])


func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in universe.worlds():
		if planet.is_rock() and planet.mass > 0.25 and planet.marks.has("crust") and planet.volcanoes < 0.05 and not planet.course:
			found.append(planet)
	return found
