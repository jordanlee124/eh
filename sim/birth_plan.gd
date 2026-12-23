## Drawn up from the seed before anything exists: which star, where clumps appear, and how many worlds remain.
class_name BirthPlan
extends Stateful

const CLUMPS: int = 34
const FIRST_CLUMP_STEP: int = 24
const LAST_CLUMP_STEP: int = 82
## The last fall ends by here, so that names and belts can follow before the system settles.
const LAST_FALL_STEP: int = 322
const FALL_STEPS: int = 4

## Every distance is multiplied by this: 1 for a yellow star, less for a red one.
var scale: float = 1.0
## Ordered by step: step, distance, goal (mass), iciness and role ("", "cradle", "heir", "gas" or "ice").
var clumps: Array[Dictionary] = []
var worlds_to_keep: int = 6
## Steps on which a clump starts to fall.
var fall_steps: Array[int] = []
var moon_steps: Array[int] = []
## The mass each growing clump is heading for, by body id.
var goals: Dictionary[int, float] = {}
## Clumps that always survive.
var protected_ids: Array[int] = []
## The rock world that is promised a mild place.
var cradle_id: int = -1
## In some universes, a colder world further out that thaws as the star brightens, about when the cradle boils. Else -1.
var heir_id: int = -1


func draw_up(universe: Universe) -> void:
	_choose_star(universe)
	_place_clumps(universe.dice, universe.life_from == 0)
	for i: int in universe.dice.whole(5, 9):
		moon_steps.append(universe.dice.whole(110, 330))
	moon_steps.sort()
	universe.milestones["cloud"] = universe.record("cloud_gathers", 2, [universe.star.id])


func _choose_star(universe: Universe) -> void:
	var star: Star = universe.star
	star.kind = Star.Kind.YELLOW
	if not universe.first:
		star.kind = universe.dice.pick([0.4, 0.42, 0.18]) as Star.Kind
	match star.kind:
		Star.Kind.RED:
			star.first_brightness = 0.03
			star.surface_heat = 3300.0
			star.mass = 100000.0
			star.radius = 35.0
			universe.clock.lifetime = 2.0e11
		Star.Kind.YELLOW:
			star.first_brightness = 0.7
			star.surface_heat = 5750.0
			star.mass = 333000.0
			star.radius = 109.0
			universe.clock.lifetime = 1.0e10
		Star.Kind.WHITE:
			star.first_brightness = 5.0
			star.surface_heat = 8400.0
			star.mass = 560000.0
			star.radius = 175.0
			universe.clock.lifetime = 1.6e9
	universe.add_body(star)
	universe.give_name(star)
	scale = sqrt(star.first_brightness / 0.7)
	universe.disc.reach = 45.0 * scale
	universe.disc.look_seed = star.look_seed


func _place_clumps(dice: Dice, may_have_heir: bool) -> void:
	var roles: Dictionary[int, String] = {}
	var distances: Array[float] = []
	var reach: float = 0.25
	for i: int in CLUMPS:
		distances.append(reach * dice.between(0.96, 1.04))
		reach *= 1.158
	roles[_claim(distances, dice.between(0.9, 1.08), roles)] = "cradle"
	if may_have_heir and dice.chance(0.35):
		roles[_claim(distances, dice.between(1.5, 1.75), roles)] = "heir"
	var giant: float = dice.between(3.2, 5.5)
	roles[_claim(distances, giant, roles)] = "gas"
	if dice.chance(0.65):
		giant *= dice.between(1.8, 2.3)
		roles[_claim(distances, giant, roles)] = "gas"
	for i: int in dice.whole(0, 2):
		giant *= dice.between(1.6, 2.0)
		roles[_claim(distances, minf(giant, 31.0), roles)] = "ice"
	worlds_to_keep = maxi(dice.whole(4, 8), roles.size() + 2)
	for i: int in CLUMPS:
		var role: String = roles.get(i, "")
		var icy: bool = distances[i] > 2.7
		var goal: float = dice.between(0.03, 0.26)
		match role:
			"cradle", "heir": goal = dice.between(0.45, 0.8)
			"gas": goal = dice.between(60.0, 420.0)
			"ice": goal = dice.between(11.0, 24.0)
		# The inner disc turns faster, so clumps gather there first.
		var turn: float = (float(i) / CLUMPS + dice.unit()) * 0.5
		clumps.append({
			"step": FIRST_CLUMP_STEP + int(turn * float(LAST_CLUMP_STEP - FIRST_CLUMP_STEP)),
			"distance": distances[i] * scale,
			"goal": goal,
			"iciness": dice.between(0.4, 0.8) if icy else dice.between(0.0, 0.05),
			"role": role,
			"order": i,
		})
	clumps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.step < b.step or (a.step == b.step and a.order < b.order))


func _claim(distances: Array[float], wanted: float, roles: Dictionary[int, String]) -> int:
	var best: int = -1
	for i: int in distances.size():
		if not roles.has(i) and (best < 0 or absf(distances[i] - wanted) < absf(distances[best] - wanted)):
			best = i
	distances[best] = wanted
	return best


## Spreads the falls over the era, most of them early.
func plan_falls(count: int) -> void:
	var from: int = Clock.ERA_STARTS[Clock.Era.COLLISIONS]
	var room: float = float(LAST_FALL_STEP - FALL_STEPS - from)
	for i: int in count:
		var share: float = float(i + 1) / float(count)
		fall_steps.append(from + int(room * share * sqrt(share)))
