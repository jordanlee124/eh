## Strips air from small worlds close in, and lights up auroras on others.
class_name StarFlares
extends StoryEvent


func name() -> String:
	return "star_flares"


func fit(universe: Universe) -> float:
	return 1.4 if universe.star.kind == Star.Kind.RED else 0.7


func happen(universe: Universe) -> void:
	universe.star.flare = 1.0
	var nearest: Planet = null
	for planet: Planet in universe.worlds():
		if not planet.course and (nearest == null or planet.orbit.distance < nearest.orbit.distance):
			nearest = planet
	var entry: int = universe.record("star_flares", 1, [universe.star.id, nearest.id])
	for planet: Planet in universe.worlds():
		var exposed: bool = planet.is_rock() and planet.mass < 0.4 and planet.orbit.distance < universe.star.mild_zone().y
		if planet.magnetism > 0.4:
			continue
		if exposed and planet.usual_air > 0.0 and planet.marks.has("crust") and planet.id != universe.plan.cradle_id:
			planet.usual_air = maxf(0.0, planet.usual_air * 0.6 - 0.02)
			if planet.usual_air == 0.0:
				planet.air = 0.0
				planet.marks["air"] = universe.record("air_lost", 2, [planet.id], [entry, planet.marks.get("air", -1)])
