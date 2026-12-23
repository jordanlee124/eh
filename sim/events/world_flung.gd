## A giant's pull throws a world out into the dark. At most once in a universe.
class_name WorldFlung
extends StoryEvent


func name() -> String:
	return "world_flung"


func fit(universe: Universe) -> float:
	if universe.milestones.has("flung") or universe.clock.step < 1500 or _candidates(universe).is_empty():
		return 0.0
	return 0.35


func happen(universe: Universe) -> void:
	var candidates: Array[Planet] = _candidates(universe)
	var planet: Planet = candidates[universe.dice.whole(0, candidates.size() - 1)]
	var giant_id: int = BirthRule.stirrer(universe, planet)
	planet.course = Course.new()
	planet.course.end = Course.End.LEAVE
	planet.course.target_id = giant_id
	planet.course.from_step = universe.clock.step
	planet.course.to_step = universe.clock.step + 30
	planet.course.heading = universe.dice.unit()
	planet.course.climb = universe.dice.between(-0.2, 0.2)
	planet.course.far = universe.disc.reach * 2.0
	planet.marks["flung"] = universe.record("world_flung", 3, [planet.id, giant_id], [(universe.body(giant_id) as Planet).marks["grew"], planet.marks["named"]])
	universe.milestones["flung"] = planet.marks["flung"]


func _candidates(universe: Universe) -> Array[Planet]:
	var found: Array[Planet] = []
	var worlds: Array[Planet] = universe.worlds()
	if worlds.size() < 6:
		return found
	var targeted: Array[int] = []
	for comet: Comet in universe.comets:
		targeted.append(comet.course.target_id)
	for planet: Planet in worlds:
		if planet.is_rock() and planet.id != universe.plan.cradle_id and not targeted.has(planet.id) and BirthRule.stirrer(universe, planet) >= 0:
			found.append(planet)
	return found
