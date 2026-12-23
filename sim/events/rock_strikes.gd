## A stray rock hits a world. Shattered belts send more of them.
class_name RockStrikes
extends StoryEvent


func name() -> String:
	return "rock_strikes"


func fit(universe: Universe) -> float:
	var since: int = universe.clock.step - _shatter_step(universe)
	return 3.0 if since < 1500 else 1.0


func happen(universe: Universe) -> void:
	var targets: Array[Planet] = []
	for planet: Planet in universe.worlds():
		if planet.is_rock() and not planet.course:
			targets.append(planet)
	if targets.is_empty():
		return
	var planet: Planet = targets[universe.dice.whole(0, targets.size() - 1)]
	var size: float = universe.dice.unit() * universe.dice.unit()
	planet.dust = minf(1.0, planet.dust + 0.2 + 0.8 * size)
	CourseRule.scar(universe, planet, 0.06 + 0.24 * size, universe.dice)
	var causes: Array[int] = []
	if universe.clock.step - _shatter_step(universe) < 1500:
		causes.append(universe.milestones["shatter"])
	planet.marks["dust"] = universe.record("rock_strikes", 2 if size > 0.35 else 1, [planet.id], causes, {"size": size})


func _shatter_step(universe: Universe) -> int:
	if not universe.milestones.has("shatter"):
		return -100000
	return universe.chronicle.entry(universe.milestones["shatter"]).step
