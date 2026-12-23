## From dust to a settled system: clumps appear, grow, fall into each other, and the last ones get names.
class_name BirthRule
extends Rule

const NAMING_STEP: int = 326


func step(universe: Universe) -> void:
	var clock: Clock = universe.clock
	if clock.step > Clock.ERA_STARTS[Clock.Era.SETTLED]:
		return
	_thin_disc(universe)
	if clock.step < Clock.ERA_STARTS[Clock.Era.DISC]:
		return
	for clump: Dictionary in universe.plan.clumps:
		if clump["step"] == clock.step:
			_gather(universe, clump)
	_grow(universe)
	if clock.step == Clock.ERA_STARTS[Clock.Era.COLLISIONS]:
		universe.milestones["clear"] = universe.record("disc_clears", 2, [universe.star.id], [universe.milestones["star"]])
		universe.plan.plan_falls(universe.planets.size() - universe.plan.worlds_to_keep)
	if universe.plan.fall_steps.has(clock.step):
		for i: int in universe.plan.fall_steps.count(clock.step):
			_start_fall(universe)
	for i: int in universe.plan.moon_steps.count(clock.step):
		_grow_moon(universe)
	if clock.step == 300 and universe.dice.chance(0.8):
		MoonBreaks.new().happen(universe)
	if clock.step >= NAMING_STEP and clock.step % 3 == 0:
		_name_next(universe)
	if clock.step == NAMING_STEP:
		_leave_belts(universe)
	if clock.step == Clock.ERA_STARTS[Clock.Era.SETTLED]:
		universe.milestones["settled"] = universe.record("system_settles", 3, [universe.star.id], [universe.milestones.get("last_fall", -1), universe.milestones["clear"]], {"worlds": universe.worlds().size()})


func _thin_disc(universe: Universe) -> void:
	var disc: Disc = universe.disc
	var progress: float = universe.clock.era_progress()
	match universe.clock.era():
		Clock.Era.CLOUD:
			disc.flatness = 0.7 * progress * progress
		Clock.Era.DISC:
			disc.flatness = 0.7 + 0.3 * minf(progress * 3.0, 1.0)
			disc.gas = 1.0 - progress * progress
			disc.dust = 1.0 - 0.6 * progress
		Clock.Era.COLLISIONS:
			disc.flatness = 1.0
			disc.gas = 0.0
			disc.dust = 0.4 * (1.0 - progress)
		_:
			disc.dust = 0.0


func _gather(universe: Universe, clump: Dictionary) -> void:
	var dice: Dice = universe.dice
	var planet: Planet = Planet.new()
	planet.mass = 0.004
	planet.radius = Shapes.rock_radius(planet.mass)
	planet.iciness = clump["iciness"]
	planet.axis = dice.between(0.0, 0.12)
	planet.spin_seconds = dice.between(35.0, 90.0)
	planet.orbit = _orbit(universe, clump["distance"])
	planet.parent_id = universe.star.id
	universe.add_body(planet)
	universe.plan.goals[planet.id] = clump["goal"]
	if clump["role"] != "":
		universe.plan.protected_ids.append(planet.id)
	if clump["role"] == "cradle":
		universe.plan.cradle_id = planet.id
		planet.orbit.stretch *= 0.3
	elif clump["role"] == "heir":
		universe.plan.heir_id = planet.id
		planet.iciness = 0.3
	if not universe.milestones.has("clump"):
		universe.milestones["clump"] = universe.record("first_clump", 2, [planet.id], [universe.milestones["star"]])


static func _orbit(universe: Universe, distance: float) -> Orbit:
	var orbit: Orbit = Orbit.new()
	orbit.distance = distance
	orbit.stretch = universe.dice.between(0.0, 0.1)
	orbit.lean = universe.dice.between(-0.008, 0.008)
	orbit.twist = universe.dice.unit()
	orbit.lap_seconds = lap_for(universe, distance)
	orbit.phase = universe.dice.unit()
	orbit.phase_second = universe.clock.seconds()
	return orbit


## Slower further out, but nothing like as much as in truth.
static func lap_for(universe: Universe, distance: float) -> float:
	return maxf(60.0, 240.0 * distance / universe.plan.scale)


func _grow(universe: Universe) -> void:
	var plan: BirthPlan = universe.plan
	var done: Array[int] = []
	for id: int in plan.goals:
		var planet: Planet = universe.body(id) as Planet
		if planet == null:
			done.append(id)
			continue
		var goal: float = plan.goals[id]
		planet.mass += (goal - planet.mass) * 0.07
		if goal > 10.0 and planet.mass > 8.0 and planet.is_rock():
			_become_giant(universe, planet, goal)
		if planet.mass > goal * 0.995:
			done.append(id)
		planet.radius = Shapes.radius_of(planet)
	for id: int in done:
		plan.goals.erase(id)


func _become_giant(universe: Universe, planet: Planet, goal: float) -> void:
	planet.kind = Planet.Kind.GAS_GIANT if goal > 40.0 else Planet.Kind.ICE_GIANT
	planet.surface = Planet.Surface.GAS
	planet.molten = 0.0
	planet.spin_seconds = universe.dice.between(22.0, 40.0)
	planet.is_world = true
	universe.give_name(planet)
	var kind: String = "gas" if planet.kind == Planet.Kind.GAS_GIANT else "ice"
	planet.marks["grew"] = universe.record("giant_grows", 3 if kind == "gas" else 2, [planet.id], [universe.milestones["clump"]], {"kind": kind})


# --- Falling together -------------------------------------------------------

func _start_fall(universe: Universe) -> void:
	var busy: Dictionary[int, bool] = {}
	for planet: Planet in universe.planets:
		if planet.course:
			busy[planet.id] = true
			busy[planet.course.target_id] = true
	var free: Array[Planet] = []
	for planet: Planet in universe.planets:
		if not planet.course:
			free.append(planet)
	free.sort_custom(func(a: Planet, b: Planet) -> bool: return a.orbit.distance < b.orbit.distance)
	var weights: Array[float] = []
	for i: int in free.size() - 1:
		weights.append(_pull(universe, free[i], free[i + 1], busy))
	var choice: int = universe.dice.pick(weights)
	if choice < 0:
		# Every neighbour is taken for now, so try again next step.
		universe.plan.fall_steps.append(universe.clock.step + 1)
		return
	var target: Planet = free[choice]
	var falling: Planet = free[choice + 1]
	if _outranks(universe, falling, target):
		target = free[choice + 1]
		falling = free[choice]
	falling.course = Course.new()
	falling.course.target_id = target.id
	falling.course.from_step = universe.clock.step
	falling.course.to_step = universe.clock.step + BirthPlan.FALL_STEPS


## Close neighbours meet soonest, and a giant nearby stirs them up.
func _pull(universe: Universe, inner: Planet, outer: Planet, busy: Dictionary[int, bool]) -> float:
	var kept: Array[int] = universe.plan.protected_ids
	if kept.has(inner.id) and kept.has(outer.id):
		return 0.0
	if busy.has(inner.id) or busy.has(outer.id):
		return 0.0
	var gap: float = (outer.orbit.distance - inner.orbit.distance) / (outer.orbit.distance + inner.orbit.distance)
	var pull: float = 1.0 / ((gap + 0.02) * (gap + 0.02))
	return pull * (3.0 if stirrer(universe, inner) >= 0 else 1.0)


## The giant close enough to upset this orbit, or -1.
static func stirrer(universe: Universe, planet: Planet) -> int:
	for other: Planet in universe.planets:
		if other.kind == Planet.Kind.GAS_GIANT and other != planet:
			var ratio: float = other.orbit.distance / planet.orbit.distance
			if ratio < 3.0 and ratio > 0.34:
				return other.id
	return -1


func _outranks(universe: Universe, a: Planet, b: Planet) -> bool:
	var kept: Array[int] = universe.plan.protected_ids
	if kept.has(a.id) != kept.has(b.id):
		return kept.has(a.id)
	return a.mass > b.mass


## Called by CourseRule when a clump arrives.
static func merge(universe: Universe, survivor: Planet, lost: Planet) -> void:
	var share: float = lost.mass / survivor.mass
	var whole: float = survivor.mass + lost.mass
	var stirred_by: int = stirrer(universe, survivor)
	var causes: Array[int] = [survivor.marks.get("impact", -1), lost.marks.get("impact", -1), universe.milestones["clear"]]
	if stirred_by >= 0:
		causes.push_front((universe.body(stirred_by) as Planet).marks["grew"])
	var great: bool = survivor.is_rock() and share > 0.3 and whole > 0.3
	if great and not survivor.is_world:
		_name_world(universe, survivor)
	var entry: int = universe.record("great_impact" if great else "clumps_collide", 2 if great else 1, [survivor.id, lost.id], causes, {"share": share, "stirred_by": stirred_by})
	survivor.marks["impact"] = entry
	universe.milestones["last_fall"] = entry
	if not universe.plan.protected_ids.has(survivor.id):
		var distance: float = (survivor.orbit.distance * survivor.mass + lost.orbit.distance * lost.mass) / whole
		survivor.orbit.move_to(distance, lap_for(universe, distance), universe.clock.seconds())
	survivor.orbit.stretch = minf(survivor.orbit.stretch * 0.8 + share * 0.02, 0.12)
	survivor.iciness = (survivor.iciness * survivor.mass + lost.iciness * lost.mass) / whole
	if universe.plan.goals.has(survivor.id):
		universe.plan.goals[survivor.id] += lost.mass
	survivor.mass = whole
	survivor.radius = Shapes.radius_of(survivor)
	if survivor.is_rock():
		survivor.molten = minf(1.0, survivor.molten + share * 2.0)
		survivor.surface = Planet.Surface.MOLTEN
		survivor.axis = universe.dice.between(0.0, 0.12)
	universe.remove_body(lost, "absorbed", survivor.id, entry)
	if great and universe.moons_of(survivor.id).is_empty() and universe.dice.chance(0.6):
		var moon: Moon = add_moon(universe, survivor, Moon.Origin.IMPACT, whole * 0.012)
		moon.orbit.distance = universe.dice.between(6.0, 12.0)
		universe.record("moon_forms", 3, [moon.id, survivor.id], [entry], {"how": "impact"})


# --- Moons, names and leftovers ---------------------------------------------

static func add_moon(universe: Universe, planet: Planet, origin: Moon.Origin, mass: float) -> Moon:
	var dice: Dice = universe.dice
	var moon: Moon = Moon.new()
	moon.origin = origin
	moon.mass = mass
	moon.radius = Shapes.rock_radius(mass)
	moon.iciness = planet.iciness if origin == Moon.Origin.IMPACT else dice.between(0.2, 0.9)
	moon.parent_id = planet.id
	var furthest: float = 3.0
	for other: Moon in universe.moons_of(planet.id):
		furthest = maxf(furthest, other.orbit.distance)
	moon.orbit.distance = furthest * dice.between(1.35, 1.7)
	moon.orbit.stretch = dice.between(0.0, 0.05)
	moon.orbit.lean = dice.between(-0.02, 0.02)
	moon.orbit.twist = dice.unit()
	moon.orbit.phase = dice.unit()
	moon.orbit.phase_second = universe.clock.seconds()
	moon.orbit.lap_seconds = 12.0 * moon.orbit.distance * (-1.0 if origin == Moon.Origin.CAUGHT else 1.0)
	universe.add_body(moon)
	universe.give_name(moon)
	return moon


func _grow_moon(universe: Universe) -> void:
	var giants: Array[Planet] = []
	var weights: Array[float] = []
	for planet: Planet in universe.planets:
		if not planet.is_rock():
			giants.append(planet)
			weights.append((2.0 if planet.kind == Planet.Kind.GAS_GIANT else 1.0) / float(1 + universe.moons_of(planet.id).size()))
	var choice: int = universe.dice.pick(weights)
	if choice < 0:
		return
	var moon: Moon = add_moon(universe, giants[choice], Moon.Origin.GREW, universe.dice.between(0.002, 0.03))
	universe.record("moon_forms", 1, [moon.id, giants[choice].id], [giants[choice].marks["grew"]], {"how": "grew"})


func _name_next(universe: Universe) -> void:
	for planet: Planet in universe.planets:
		if not planet.is_world:
			_name_world(universe, planet)
			return


static func _name_world(universe: Universe, planet: Planet) -> void:
	planet.is_world = true
	universe.give_name(planet)
	var zone: Vector2 = universe.star.mild_zone()
	var place: String = "mild"
	if planet.orbit.distance < zone.x:
		place = "hot"
	elif planet.orbit.distance > zone.y:
		place = "cold"
	planet.marks["named"] = universe.record("world_named", 2, [planet.id], [planet.marks.get("impact", universe.milestones["clump"])], {"place": place})


func _leave_belts(universe: Universe) -> void:
	var first_giant: float = 1.0e9
	var last_rock: float = 0.0
	var outermost: float = 0.0
	for planet: Planet in universe.planets:
		outermost = maxf(outermost, planet.orbit.distance)
		if planet.kind == Planet.Kind.GAS_GIANT:
			first_giant = minf(first_giant, planet.orbit.distance)
	for planet: Planet in universe.planets:
		if planet.orbit.distance < first_giant:
			last_rock = maxf(last_rock, planet.orbit.distance)
	if first_giant > last_rock * 1.8:
		var middle: float = sqrt(first_giant * last_rock)
		_add_belt(universe, middle * 0.88, middle * 1.14, false)
	_add_belt(universe, outermost * 1.3, outermost * 1.75, true)


func _add_belt(universe: Universe, inner: float, outer: float, icy: bool) -> void:
	var belt: Belt = Belt.new()
	belt.inner = inner
	belt.outer = outer
	belt.icy = icy
	belt.density = universe.dice.between(0.35, 0.7)
	universe.add_belt(belt)
