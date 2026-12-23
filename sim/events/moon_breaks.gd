## A moon drifts too close and is pulled apart. The pieces become rings.
class_name MoonBreaks
extends StoryEvent


func name() -> String:
	return "moon_breaks"


func fit(universe: Universe) -> float:
	var ringed: int = 0
	for planet: Planet in universe.planets:
		ringed += 1 if planet.rings > 0.0 else 0
	return 0.2 if ringed < 2 and _candidate(universe) else 0.0


func happen(universe: Universe) -> void:
	var planet: Planet = _candidate(universe)
	if planet == null:
		return
	var nearest: Moon = null
	for moon: Moon in universe.moons_of(planet.id):
		if nearest == null or moon.orbit.distance < nearest.orbit.distance:
			nearest = moon
	planet.rings = 1.0
	var entry: int = universe.record("moon_breaks", 3, [planet.id, nearest.id], [_origin(universe, nearest.id)])
	planet.marks["rings"] = entry
	universe.remove_body(nearest, "broken", planet.id, entry)


func _candidate(universe: Universe) -> Planet:
	var best: Planet = null
	var most: int = 1
	for planet: Planet in universe.worlds():
		var count: int = universe.moons_of(planet.id).size()
		if planet.rings < 0.1 and count > most and not planet.course and not planet.is_rock():
			best = planet
			most = count
	return best


func _origin(universe: Universe, moon_id: int) -> int:
	for entry: LogEntry in universe.chronicle.entries:
		if entry.body_ids[0] == moon_id:
			return entry.id
	return -1
