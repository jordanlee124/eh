## On a dry world with air, wind can lift the ground until none of it shows.
class_name DustStorm
extends StoryEvent


func name() -> String:
	return "dust_storm"


func fit(universe: Universe) -> float:
	return 0.0 if _candidates(universe).is_empty() else 0.8


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var planet: Planet = candidates[universe.dice.whole(0, candidates.size() - 1)]
	planet.weather = 1.0
	planet.dust = minf(1.0, planet.dust + 0.5)
	planet.marks["dust"] = universe.record("dust_storm", 1, [planet.id])


func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in universe.worlds():
		if planet.surface == Planet.Surface.DRY and planet.marks.has("crust") and planet.air > 0.05 and planet.dust < 0.1 and not planet.course:
			found.append(planet)
	return found
