## Ends each fall and each departure, and decides what a comet does to what it hits.
class_name CourseRule
extends Rule

const COMET_STEPS: int = 6
const PASS_STEPS: int = 14


func step(universe: Universe) -> void:
	for one: CelestialBody in universe.about_to_happen():
		if one.course.to_step > universe.clock.step:
			break
		if one.course.end == Course.End.LEAVE:
			_leave(universe, one)
		elif one is Comet:
			_strike(universe, one as Comet, universe.body(one.course.target_id) as Planet)
		else:
			BirthRule.merge(universe, universe.body(one.course.target_id) as Planet, one as Planet)


## A giant may catch what was meant for a smaller world.
static func send_comet(universe: Universe, target_id: int, sent: bool, causes: Array[int] = []) -> void:
	var target: Planet = universe.body(target_id) as Planet
	if target == null or target.course:
		return
	# A sent comet has its own dice, so that sending one changes only what it touches.
	var dice: Dice = universe.dice
	if sent:
		dice = Dice.new(universe.seed ^ (universe.clock.step * 1000003 + target_id))
	var comet: Comet = _new_comet(universe, dice)
	comet.sent = sent
	comet.ice = dice.between(0.16, 0.3)
	comet.course.to_step = universe.clock.step + COMET_STEPS
	comet.course.target_id = target_id
	if target.is_rock() and dice.chance(0.18):
		for planet: Planet in universe.planets:
			if planet.kind == Planet.Kind.GAS_GIANT and planet.orbit.distance > target.orbit.distance and not planet.course:
				comet.course.target_id = planet.id
				break
	universe.add_body(comet)
	comet.entry_id = universe.record("comet_comes", 2 if sent else 1, [comet.id, target_id], causes, {"sent": sent})


static func pass_comet(universe: Universe) -> void:
	var comet: Comet = _new_comet(universe, universe.dice)
	comet.course.end = Course.End.LEAVE
	comet.course.to_step = universe.clock.step + PASS_STEPS
	comet.orbit.distance = universe.dice.between(0.4, 3.0) * universe.plan.scale
	universe.add_body(comet)


static func _new_comet(universe: Universe, dice: Dice) -> Comet:
	var comet: Comet = Comet.new()
	comet.mass = 0.00001
	comet.radius = 0.02
	comet.parent_id = universe.star.id
	comet.course = Course.new()
	comet.course.from_dark = true
	comet.course.from_step = universe.clock.step
	comet.course.heading = dice.unit()
	comet.course.climb = dice.between(-0.35, 0.35)
	comet.course.far = universe.disc.reach * 1.2
	return comet


func _leave(universe: Universe, one: CelestialBody) -> void:
	var entry: int = -1
	if one is Comet:
		entry = universe.record("comet_passes", 1, [one.id])
	else:
		entry = (one as Planet).marks["flung"]
	universe.remove_body(one, "left", one.course.target_id, entry)


func _strike(universe: Universe, comet: Comet, planet: Planet) -> void:
	var surfaces: Array[String] = ["molten", "dry", "ocean", "frozen", "steam", "gas"]
	var before: float = planet.water
	var harm: float = LifeRule.harm_of(universe, planet, 0.1 + comet.ice * 2.6)
	if planet.is_rock():
		planet.water += comet.ice * (1.0 - planet.water)
		planet.dust = minf(1.0, planet.dust + 0.45)
		scar(universe, planet, comet.ice * 0.8, Dice.new(comet.look_seed))
	else:
		scar(universe, planet, 0.08, Dice.new(comet.look_seed))
	var aimed_at: int = universe.chronicle.entry(comet.entry_id).body_ids[1]
	var facts: Dictionary = {
		"sent": comet.sent, "on": surfaces[planet.surface], "aimed_at": aimed_at,
		"water_before": before, "water_after": planet.water,
	}
	if universe.has_life():
		facts["life_before"] = planet.biosphere.vigour
		facts["life_after"] = planet.biosphere.vigour * (1.0 - harm)
	var entry: int = universe.record("comet_strikes", 2, [planet.id, comet.id], [comet.entry_id], facts)
	if planet.is_rock():
		planet.marks["water"] = entry
		planet.marks["dust"] = entry
		LifeRule.die_back(universe, planet, "dust", harm, [entry])
	universe.remove_body(comet, "struck", planet.id, entry)


static func scar(universe: Universe, planet: Planet, size: float, dice: Dice, kind: Scar.Kind = Scar.Kind.CRATER) -> void:
	var mark: Scar = Scar.new()
	mark.latitude = dice.between(-60.0, 60.0)
	mark.longitude = dice.between(-180.0, 180.0)
	mark.size = size
	mark.kind = kind
	mark.step = universe.clock.step
	planet.scars.append(mark)
	if planet.scars.size() > Planet.SCARS_KEPT:
		planet.scars.remove_at(_faintest(planet.scars) if universe.has_life() else 0)


## Large marks outlast small ones. Never the newest, which is still being looked at.
static func _faintest(scars: Array[Scar]) -> int:
	var best: int = 0
	for i: int in scars.size() - 1:
		if scars[i].size < scars[best].size:
			best = i
	return best
