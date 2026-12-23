## Lights the star, brightens it over the ages, and calms it after a flare.
class_name StarRule
extends Rule

const WARM_UP_STEPS: int = 6
const LIFETIME_RISE: float = 1.7


func step(universe: Universe) -> void:
	var star: Star = universe.star
	var clock: Clock = universe.clock
	if clock.step < Clock.ERA_STARTS[Clock.Era.DISC]:
		return
	if not star.lit:
		star.lit = true
		var names: Array[String] = ["red", "yellow", "white"]
		universe.milestones["star"] = universe.record("star_lights", 3, [star.id], [universe.milestones["cloud"]], {"star": names[star.kind]})
	var lit_for: int = clock.step - Clock.ERA_STARTS[Clock.Era.DISC]
	if lit_for < WARM_UP_STEPS:
		star.brightness = star.first_brightness * float(lit_for + 1) / float(WARM_UP_STEPS)
		return
	var life: float = clock.year() / clock.lifetime
	star.brightness = star.first_brightness * (1.0 + LIFETIME_RISE * life)
	star.flare = 0.0 if star.flare < 0.01 else star.flare * 0.95
	for quarter: int in [1, 2, 3]:
		var key: String = "brighter_%d" % quarter
		if life >= 0.25 * quarter and not universe.milestones.has(key):
			var id: int = universe.record("star_brightens", 2, [star.id], [universe.milestones.get("brighter", universe.milestones["star"])], {"brightness": star.brightness})
			universe.milestones[key] = id
			universe.milestones["brighter"] = id
	if clock.is_waiting():
		universe.record("edge_reached", 3, [star.id], [universe.milestones.get("brighter", -1)])
