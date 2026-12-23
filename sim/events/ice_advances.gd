## A world's path sways a little, summers fail, and ice comes down from the poles.
class_name IceAdvances
extends StoryEvent

## Steps of mild weather between one ice age and the next.
const BETWEEN: int = 4000


func name() -> String:
	return "ice_advances"


func fit(universe: Universe) -> float:
	return 0.0 if _candidates(universe).is_empty() else 0.45


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var planet: Planet = candidates[universe.dice.whole(0, candidates.size() - 1)]
	var room: float = planet.heat - WorldRule.FREEZES - 5.0
	planet.marks["ice_age"] = universe.record("ice_advances", 2, [planet.id], [planet.marks.get("dust", -1) if planet.dust > 0.05 else -1])
	ClimateRule.chill(planet, minf(room, universe.dice.between(14.0, 30.0)), planet.marks["ice_age"])


func _rested(universe: Universe, planet: Planet) -> bool:
	if ClimateRule.in_ice_age(planet) or planet.warmth_goal < -2.0 or planet.warmth < -2.0:
		return false
	return not planet.marks.has("ice_age") or universe.clock.step - universe.chronicle.entry(planet.marks["ice_age"]).step > BETWEEN


func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in universe.worlds():
		var mild: bool = planet.heat > WorldRule.FREEZES + 15.0 and planet.heat < 306.0
		if planet.surface == Planet.Surface.OCEAN and mild and _rested(universe, planet) and not planet.course:
			found.append(planet)
	return found
