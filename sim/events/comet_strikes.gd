## A comet falls inward. It tends to find worlds that are still dry.
class_name CometStrikes
extends StoryEvent


func name() -> String:
	return "comet_strikes"


func fit(universe: Universe) -> float:
	if _promised(universe):
		return 40.0
	# Fewer are left as the system ages.
	return 2.5 - 1.8 * universe.clock.era_progress()


func happen(universe: Universe) -> void:
	var targets: Array[Planet] = []
	var weights: Array[float] = []
	for planet: Planet in universe.worlds():
		if not planet.course:
			targets.append(planet)
			var weight: float = 1.0 if planet.is_rock() else 0.6
			if planet.id == universe.plan.cradle_id:
				weight = 50.0 if _promised(universe) else 0.4
			weights.append(weight)
	var choice: int = universe.dice.pick(weights)
	if choice >= 0:
		CourseRule.send_comet(universe, targets[choice].id, false, [universe.milestones["settled"]])


## Every universe gets one mild world with seas, and this is what brings them.
func _promised(universe: Universe) -> bool:
	var cradle: Planet = universe.body(universe.plan.cradle_id) as Planet
	return cradle != null and cradle.marks.has("crust") and cradle.water < 0.45 and not cradle.marks.has("boil")
