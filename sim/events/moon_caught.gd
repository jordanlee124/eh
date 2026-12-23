class_name MoonCaught
extends StoryEvent


func name() -> String:
	return "moon_caught"


func fit(universe: Universe) -> float:
	return 0.15 if universe.moons.size() < 14 else 0.0


## It circles backwards, as caught moons often do.
func happen(universe: Universe) -> void:
	var worlds: Array[Planet] = universe.worlds()
	var weights: Array[float] = []
	for planet: Planet in worlds:
		var room: float = 3.0 if universe.moons_of(planet.id).size() < 5 else 0.0
		weights.append(0.0 if planet.course else (0.4 if planet.is_rock() else room))
	var choice: int = universe.dice.pick(weights)
	if choice < 0:
		return
	var moon: Moon = BirthRule.add_moon(universe, worlds[choice], Moon.Origin.CAUGHT, universe.dice.between(0.0005, 0.004))
	universe.record("moon_caught", 2, [moon.id, worlds[choice].id], [worlds[choice].marks.get("grew", -1), universe.milestones.get("shatter", -1)])
