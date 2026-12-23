## Owns everything the rules decide, and moves time on one step at a time.
## The same seed, first flag, nudges and step always give the same universe, on every platform.
class_name Universe
extends Stateful

const RULES_VERSION: int = 2
const NUDGE_FROM_STEP: int = 360

## One step has passed. Sent after the signals for whatever happened in it.
signal stepped
signal era_changed(era: Clock.Era)
signal body_added(body: CelestialBody)
## Sent just after removal. The body still holds its last state.
signal body_removed(body: CelestialBody)
signal recorded(entry: LogEntry)
signal renamed(body_id: int)
## Many steps passed at once, with none of the signals above. Rebuild from scratch.
signal jumped

var seed: int = 0
## The first universe always gets a yellow star.
var first: bool = true
var rules_version: int = RULES_VERSION
## The step from which worlds may live. -1 in a universe begun under the first rules, until let_life_in.
var life_from: int = -1
var clock: Clock = Clock.new()
var star: Star = Star.new()
var disc: Disc = Disc.new()
## Everything circling the star, clumps included, ordered by id.
var planets: Array[Planet] = []
var moons: Array[Moon] = []
var comets: Array[Comet] = []
var belts: Array[Belt] = []
## Creatures worth naming, living ones only, ordered by id.
var species: Array[Species] = []
var wildlife: Wildlife = Wildlife.new()
var chronicle: Chronicle = Chronicle.new()
var nudges: Array[Nudge] = []
## Names the player chose, by body id. No rule reads them.
var chosen_names: Dictionary[int, String] = {}
## Names the universe gave, by body id, kept after a body is gone.
var born_names: Dictionary[int, String] = {}
var dice: Dice = Dice.new()
var director: Director = Director.new()
var next_id: int = 0
## What became of lost bodies, by id: "how" (absorbed, struck, left or broken), "by" (a body id or -1),
## "entry" (a log entry id) and "step".
var fates: Dictionary[int, Dictionary] = {}
## Entries the rules need to point back to.
var milestones: Dictionary[String, int] = {}
var plan: BirthPlan = BirthPlan.new()

var _quiet: bool = false
var _by_id: Dictionary[int, CelestialBody] = {}
var _rules: Array[Rule] = [StarRule.new(), BirthRule.new(), CourseRule.new(), WorldRule.new(),
	ClimateRule.new(), LifeRule.new(), SpeciesRule.new()]


static func begin(from_seed: int, is_first: bool = true, life_from_step: int = 0) -> Universe:
	var universe: Universe = Universe.new()
	universe.seed = from_seed
	universe.first = is_first
	universe.life_from = life_from_step
	universe.dice.state = from_seed
	universe.plan.draw_up(universe)
	return universe


## Builds a universe again from the little that defines it.
static func replay(from_seed: int, is_first: bool, sent: Array[Nudge], to_step: int, life_from_step: int = 0) -> Universe:
	var universe: Universe = begin(from_seed, is_first, life_from_step)
	for nudge: Nudge in sent:
		universe.nudges.append(nudge)
	universe.jump(to_step)
	return universe


static func restore(state: Dictionary) -> Universe:
	var universe: Universe = Universe.new()
	universe.load_state(state)
	return universe


# --- Time -------------------------------------------------------------------

## Runs one step, sending signals. Does nothing at the edge of the star's death.
func step() -> void:
	if clock.is_waiting():
		return
	var before: Clock.Era = clock.era()
	clock.step += 1
	if clock.step == life_from and life_from > 0:
		record("life_let_in", 3, [star.id])
	for nudge: Nudge in nudges:
		if nudge.step == clock.step:
			CourseRule.send_comet(self, nudge.target_id, true)
	for rule: Rule in _rules:
		if has_life() or not rule is LivingRule:
			rule.step(self)
	director.step(self)
	if _quiet:
		return
	if clock.era() != before:
		era_changed.emit(clock.era())
	stepped.emit()


## Runs many steps without signals, then sends one "jumped". For catching up, call it in
## slices with finished = false for all but the last, so the screen can breathe.
func jump(steps: int, finished: bool = true) -> void:
	_quiet = true
	for i: int in steps:
		if clock.is_waiting():
			break
		step()
	_quiet = false
	if finished:
		jumped.emit()


# --- What the player can do -------------------------------------------------

func can_nudge() -> bool:
	return steps_until_nudge() == 0 and not clock.is_waiting()


## 0 when one is ready. Missed days do not stack up.
func steps_until_nudge() -> int:
	var ready: int = NUDGE_FROM_STEP
	if not nudges.is_empty():
		ready = nudges[-1].step + Clock.STEPS_PER_DAY
	return maxi(0, ready - clock.step)


## Takes effect on the next step. False when it isn't allowed now.
func send(nudge: Nudge) -> bool:
	var target: Planet = body(nudge.target_id) as Planet
	if not can_nudge() or target == null or not target.is_world or target.course != null:
		return false
	nudge.step = clock.step + 1
	nudges.append(nudge)
	return true


## True once the rules of climate and life run here.
func has_life() -> bool:
	return life_from >= 0 and clock.step >= life_from


## Lets an older universe follow the newer rules, from the next step on. Nothing already recorded changes.
## Only ever on the player's word.
func let_life_in() -> void:
	if life_from < 0 and not clock.is_waiting():
		life_from = clock.step + 1
		rules_version = RULES_VERSION


## An empty name brings back the one it was born with.
func rename(body_id: int, new_name: String) -> void:
	if new_name.strip_edges().is_empty():
		chosen_names.erase(body_id)
	else:
		chosen_names[body_id] = new_name.strip_edges()
	renamed.emit(body_id)


# --- Reading ----------------------------------------------------------------

func body(id: int) -> CelestialBody:
	return _by_id.get(id)


## Works for bodies that are gone. Empty for clumps that never earned a name.
func name_of(id: int) -> String:
	return chosen_names.get(id, born_names.get(id, ""))


func worlds() -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in planets:
		if planet.is_world:
			found.append(planet)
	return found


## The creatures known to live there now. Those nobody has seen for ages are left out unless asked for.
func species_of(planet_id: int, hidden_too: bool = false) -> Array[Species]:
	var found: Array[Species] = []
	for one: Species in species:
		if one.planet_id == planet_id and (hidden_too or not one.hidden):
			found.append(one)
	return found


## Null when it has died out, or was never a creature.
func find_species(id: int) -> Species:
	for one: Species in species:
		if one.id == id:
			return one
	return null


func moons_of(planet_id: int) -> Array[Moon]:
	var found: Array[Moon] = []
	for moon: Moon in moons:
		if moon.parent_id == planet_id:
			found.append(moon)
	return found


## Bodies about to strike or leave, soonest first, so that a camera can turn in time.
func about_to_happen() -> Array[CelestialBody]:
	var found: Array[CelestialBody] = []
	for one: CelestialBody in _by_id.values():
		if one.course:
			found.append(one)
	found.sort_custom(func(a: CelestialBody, b: CelestialBody) -> bool:
		return a.course.to_step < b.course.to_step or (a.course.to_step == b.course.to_step and a.id < b.id))
	return found


## For pictures only. Where a body is, with the star at the centre, in AU.
## For moons this is the planet's place: add moon.orbit.position_at(seconds), in planet radii.
func place_of(id: int, seconds: float) -> Vector3:
	var one: CelestialBody = body(id)
	if one == null or one == star:
		return Vector3.ZERO
	if one is Moon:
		return place_of(one.parent_id, seconds)
	if one.course == null:
		return one.orbit.position_at(seconds)
	var course: Course = one.course
	var t: float = course.progress_at(seconds)
	var from: Vector3 = course.dark_point() if course.from_dark else one.orbit.position_at(seconds)
	if course.end == Course.End.LEAVE:
		if not course.from_dark:
			return from.lerp(course.dark_point(), t * t)
		# A comet that only passes: in from one side, round the star, and out the other.
		var out: Vector3 = from.rotated(Vector3.UP, TAU * 0.4)
		var near: Vector3 = from.rotated(Vector3.UP, TAU * 0.2).normalized() * one.orbit.distance
		var control: Vector3 = near * 2.0 - (from + out) * 0.5
		return from.lerp(control, t).lerp(control.lerp(out, t), t)
	return from.lerp(place_of(course.target_id, seconds), t * t if course.from_dark else t * t * t)


# --- For the rules ----------------------------------------------------------

func add_body(one: CelestialBody) -> void:
	one.id = _take_id()
	one.born_step = clock.step
	one.look_seed = Dice.new(seed ^ (one.id * 7919)).roll() & 0x7FFFFFFF
	_by_id[one.id] = one
	if one is Planet:
		planets.append(one)
	elif one is Moon:
		moons.append(one)
	elif one is Comet:
		comets.append(one)
	if not _quiet:
		body_added.emit(one)


## Gives it an id and a name. Leave removing it to SpeciesRule, which also fills in its fate.
func add_species(one: Species) -> void:
	one.id = _take_id()
	one.born_name = SpeciesNamer.name_for(seed, one, born_names.values())
	born_names[one.id] = one.born_name
	species.append(one)


func add_belt(belt: Belt) -> void:
	belt.id = _take_id()
	belt.look_seed = Dice.new(seed ^ (belt.id * 7919)).roll() & 0x7FFFFFFF
	belts.append(belt)


## Takes a planet's moons with it.
func remove_body(one: CelestialBody, how: String, by: int, entry_id: int) -> void:
	fates[one.id] = {"how": how, "by": by, "entry": entry_id, "step": clock.step}
	if one is Planet:
		for moon: Moon in moons_of(one.id):
			remove_body(moon, how, by, entry_id)
		planets.erase(one)
	elif one is Moon:
		moons.erase(one)
	elif one is Comet:
		comets.erase(one)
	_by_id.erase(one.id)
	if not _quiet:
		body_removed.emit(one)


func give_name(one: CelestialBody) -> void:
	one.born_name = Namer.name_for(seed, one.id, born_names.values())
	born_names[one.id] = one.born_name


## Causes below 0 are dropped, so a rule can pass a mark that may not exist.
func record(kind: String, weight: int, body_ids: Array[int], causes: Array[int] = [], facts: Dictionary = {}) -> int:
	assert(LogEntry.KINDS.has(kind))
	var entry: LogEntry = LogEntry.new()
	entry.kind = kind
	entry.step = clock.step
	entry.year = clock.year()
	entry.weight = weight
	entry.body_ids = body_ids
	for cause: int in causes:
		if cause >= 0 and not entry.causes.has(cause):
			entry.causes.append(cause)
	entry.facts = facts
	chronicle.add(entry)
	if not _quiet:
		recorded.emit(entry)
	return entry.id


func _take_id() -> int:
	next_id += 1
	return next_id - 1


# --- Saving -----------------------------------------------------------------

## Plain values only. Store it with var_to_bytes or FileAccess.store_var: JSON would round the numbers.
func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["planets"] = _saved(planets)
	state["moons"] = _saved(moons)
	state["comets"] = _saved(comets)
	state["belts"] = _saved(belts)
	state["nudges"] = _saved(nudges)
	state["species"] = _saved(species)
	return state


func load_state(state: Dictionary) -> void:
	var rest: Dictionary = state.duplicate()
	for list: String in ["planets", "moons", "comets", "belts", "nudges", "species"]:
		rest.erase(list)
	super(rest)
	_by_id = {star.id: star}
	planets.clear()
	moons.clear()
	comets.clear()
	belts.clear()
	nudges.clear()
	species.clear()
	for one: Dictionary in state["planets"]:
		planets.append(_loaded(Planet.new(), one))
	for one: Dictionary in state["moons"]:
		moons.append(_loaded(Moon.new(), one))
	for one: Dictionary in state["comets"]:
		comets.append(_loaded(Comet.new(), one))
	for one: Dictionary in state["belts"]:
		belts.append(_loaded(Belt.new(), one))
	for one: Dictionary in state["nudges"]:
		nudges.append(_loaded(Nudge.new(), one))
	for one: Dictionary in state.get("species", []):
		species.append(_loaded(Species.new(), one))


## Two universes with the same digest are the same in every detail but the player's names.
func digest() -> String:
	var state: Dictionary = save_state()
	state.erase("chosen_names")
	var hashing: HashingContext = HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(var_to_bytes(state))
	return hashing.finish().hex_encode()


func _saved(list: Array) -> Array[Dictionary]:
	var states: Array[Dictionary] = []
	for one: Stateful in list:
		states.append(one.save_state())
	return states


func _loaded(blank: Stateful, state: Dictionary) -> Stateful:
	blank.load_state(state)
	if blank is CelestialBody:
		_by_id[(blank as CelestialBody).id] = blank
	return blank
