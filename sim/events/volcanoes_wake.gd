## Thickens the air. It can thaw a frozen world or smother a mild one.
class_name VolcanoesWake
extends StoryEvent


func name() -> String:
	return "volcanoes_wake"


func fit(universe: Universe) -> float:
	return 0.0 if _candidates(universe).is_empty() else 1.0


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var planet: Planet = candidates[universe.dice.whole(0, candidates.size() - 1)]
	planet.volcanoes = 1.0
	planet.air += universe.dice.between(0.4, 1.8)
	planet.usual_air += universe.dice.between(0.0, 0.25)
	planet.marks["air"] = universe.record("volcanoes_wake", 2, [planet.id], [planet.marks.get("dust", planet.marks["crust"])])


func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in universe.worlds():
		if planet.is_rock() and planet.mass > 0.25 and planet.marks.has("crust") and planet.volcanoes < 0.05 and not planet.course:
			found.append(planet)
	return found
