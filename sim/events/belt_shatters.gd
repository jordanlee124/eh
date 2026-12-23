## Two large rocks meet. The belt thickens, and strays reach the inner worlds for hours.
class_name BeltShatters
extends StoryEvent


func name() -> String:
	return "belt_shatters"


func fit(universe: Universe) -> float:
	return 0.35 if not universe.belts.is_empty() else 0.0


func happen(universe: Universe) -> void:
	var belt: Belt = universe.belts[0]
	belt.density = minf(1.0, belt.density + 0.15)
	universe.milestones["shatter"] = universe.record("belt_shatters", 2, [universe.star.id], [universe.milestones["settled"]], {"belt": belt.id})
