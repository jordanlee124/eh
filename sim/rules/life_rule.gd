## How life begins, spreads, changes its world, nearly ends, and comes back different. Worked out once a minute.
class_name LifeRule
extends LivingRule

const HOUR: float = 60.0
## Hours for each stage to ripen into the next, at its best and at its slowest.
const HOURS: Dictionary[Biosphere.Stage, Vector2] = {
	Biosphere.Stage.NONE: Vector2(1.0, 3.5),
	Biosphere.Stage.MICROBES: Vector2(9.0, 16.0),
	Biosphere.Stage.OXYGEN: Vector2(9.0, 15.0),
	Biosphere.Stage.PLANTS: Vector2(8.0, 15.0),
}
## Beyond this, in kelvin, all but the smallest things cook.
const TOO_HOT: float = 322.0
const TOO_THIN: float = 0.12
## A smaller loss than this passes without the world changing.
const DIE_BACK: float = 0.42
const AFTERMATH_STEPS: int = 720
## Survivors are hardy. It takes this long for life to grow as soft as it was.
const HARDY_STEPS: float = 5400.0


func step(universe: Universe) -> void:
	if universe.clock.step % WorldRule.EVERY != 0:
		return
	for planet: Planet in universe.planets:
		if not planet.biosphere.drawn_up:
			continue
		if planet.biosphere.is_alive():
			_live(universe, planet)
		elif planet.biosphere.ceiling > Biosphere.Stage.NONE:
			_wait_for_life(universe, planet)
		_spread(planet)


# --- Beginning --------------------------------------------------------------

func _wait_for_life(universe: Universe, planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	if planet.surface == Planet.Surface.OCEAN and planet.heat < TOO_HOT and planet.dust < 0.5:
		life.ripeness += _pace(life)
	elif planet.id != universe.plan.heir_id and _has_sea_under_ice(universe, planet):
		life.ripeness += _pace(life) * 0.08
	if life.ripeness < 1.0:
		return
	var where: String = "vent"
	var causes: Array[int] = [planet.marks.get("oceans", planet.marks["crust"])]
	if planet.surface == Planet.Surface.FROZEN:
		where = "ice"
	elif large_moon(universe, planet) >= 0 and life.dice.chance(0.6):
		where = "shore"
	elif _fed_by_comet(universe, planet) and life.dice.chance(0.6):
		where = "comet"
		causes.push_front(planet.marks["water"])
	begin(universe, planet, where, causes)


static func begin(universe: Universe, planet: Planet, where: String, causes: Array[int], from: int = -1) -> void:
	var life: Biosphere = planet.biosphere
	life.stage = Biosphere.Stage.MICROBES
	life.form = Biosphere.Form.MATS
	life.ceiling = maxi(life.ceiling, Biosphere.Stage.MICROBES) as Biosphere.Stage
	life.ripeness = 0.0
	life.vigour = 0.05
	life.refuge = ""
	var ids: Array[int] = [planet.id]
	if from >= 0:
		ids.append(from)
	planet.marks["life"] = universe.record("life_begins", 3, ids, causes, {"where": where, "tint": life.tint_name()})


## Rocks thrown off a living world can carry life to another that has seas and none of its own.
static func carry(universe: Universe, from: Planet, strike: int) -> void:
	if not from.biosphere.is_alive():
		return
	for planet: Planet in universe.worlds():
		var barren: bool = planet.biosphere.drawn_up and not planet.biosphere.is_alive() and planet.surface == Planet.Surface.OCEAN
		if barren and planet.heat < TOO_HOT and not planet.course and planet.biosphere.dice.chance(0.4):
			planet.biosphere.tint = from.biosphere.tint
			planet.biosphere.ceiling = from.biosphere.ceiling
			planet.marks["carried"] = strike
			begin(universe, planet, "rock", [strike, from.marks["life"]], from.id)
			return


## The moon heavy enough, and near enough, to raise real tides, or -1.
static func large_moon(universe: Universe, planet: Planet) -> int:
	for moon: Moon in universe.moons_of(planet.id):
		if moon.mass > planet.mass * 0.006:
			return moon.id
	return -1


func _has_sea_under_ice(universe: Universe, planet: Planet) -> bool:
	var warm_inside: bool = planet.mass > 0.15 or not universe.moons_of(planet.id).is_empty()
	return planet.surface == Planet.Surface.FROZEN and planet.water > 0.4 and warm_inside


func _fed_by_comet(universe: Universe, planet: Planet) -> bool:
	return planet.marks.has("water") and universe.chronicle.entry(planet.marks["water"]).kind == "comet_strikes"


## Drawn afresh each minute, so that no two stages take quite as long.
func _pace(life: Biosphere) -> float:
	var hours: Vector2 = HOURS[life.stage]
	return 1.0 / (HOUR * life.dice.between(hours.x, hours.y))


# --- Living -----------------------------------------------------------------

func _live(universe: Universe, planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	var brighter: int = universe.milestones.get("brighter", -1)
	var thick_air: int = planet.marks.get("air", -1) if planet.air > planet.usual_air + 0.1 else -1
	if planet.surface == Planet.Surface.STEAM or planet.surface == Planet.Surface.MOLTEN:
		_end(universe, planet, "heat", [planet.marks.get("boil", brighter), planet.marks.get("dieback", -1)])
		return
	if planet.surface == Planet.Surface.DRY:
		_end(universe, planet, "thin_air", [planet.marks.get("air", -1)])
		return
	if life.refuge == "":
		if planet.surface == Planet.Surface.FROZEN and planet.marks.get("freeze", -1) > planet.marks["life"]:
			die_back(universe, planet, "cold", life.dice.between(0.75, 0.95), [planet.marks["freeze"]])
		elif planet.heat > TOO_HOT:
			die_back(universe, planet, "heat", life.dice.between(0.55, 0.85), [thick_air, brighter])
		elif planet.air < TOO_THIN and life.stage >= Biosphere.Stage.PLANTS:
			die_back(universe, planet, "thin_air", life.dice.between(0.6, 0.9), [planet.marks.get("air", -1)])
	elif universe.clock.step >= life.stunned_until and _comfort(planet) > 0.45:
		_recover(universe, planet)
	if life.refuge != "":
		return
	life.vigour += (_comfort(planet) - life.vigour) * 0.012
	if planet.surface == Planet.Surface.OCEAN and life.vigour > 0.5:
		_ripen(universe, planet)


## How well life could do here now, 0 to 1.
func _comfort(planet: Planet) -> float:
	if planet.surface != Planet.Surface.OCEAN:
		return 0.2
	var fits: float = 1.0 - absf(planet.heat - 291.0) / 55.0
	return clampf(fits - 0.5 * planet.dust, 0.05, 1.0)


func _ripen(universe: Universe, planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	if life.stage >= Biosphere.Stage.PLANTS:
		_change_land(universe, planet)
	if life.stage >= life.ceiling:
		return
	var pace: float = _pace(life)
	var tides: bool = life.stage == Biosphere.Stage.OXYGEN and large_moon(universe, planet) >= 0
	if tides:
		pace *= 1.6
	elif life.stage == Biosphere.Stage.PLANTS and planet.marks.has("animals"):
		# Something with legs came through, so the way back is shorter.
		pace *= 2.5
	if planet.marks.has("carried"):
		# What arrived had already learned most of this somewhere else.
		pace *= 2.0
	life.ripeness += pace
	if life.ripeness < 1.0:
		return
	life.ripeness = 0.0
	life.stage = (life.stage + 1) as Biosphere.Stage
	match life.stage:
		Biosphere.Stage.OXYGEN:
			life.form = Biosphere.Form.REEFS
			planet.marks["oxygen"] = universe.record("air_clears", 3, [planet.id], [planet.marks["life"]])
			_lose_haze(universe, planet)
		Biosphere.Stage.PLANTS:
			life.form = Biosphere.Form.MOSS
			life.form_since = universe.clock.step
			planet.marks["plants"] = universe.record("life_moves_ashore", 3, [planet.id], [planet.marks["oxygen"]], {"form": life.form_name(), "tides": tides, "from_stage": "oxygen"})
		Biosphere.Stage.ANIMALS:
			planet.marks["animals"] = universe.record("animals_appear", 3, [planet.id], [maxi(planet.marks.get("recovery", -1), planet.marks["plants"])], {"form": life.form_name()})


## The haze was a blanket. Without it some worlds only cool, and some freeze from pole to pole.
func _lose_haze(universe: Universe, planet: Planet) -> void:
	var room: float = planet.heat - WorldRule.FREEZES
	if planet.biosphere.dice.chance(0.4):
		ClimateRule.chill(planet, room + 14.0, planet.marks["oxygen"])
	elif room > 14.0:
		ClimateRule.chill(planet, minf(room - 6.0, 24.0), planet.marks["oxygen"])
		planet.marks["ice_age"] = universe.record("ice_advances", 2, [planet.id], [planet.marks["oxygen"]])


## Moss gives way to taller things, ice opens the forests, and warmth closes them again.
func _change_land(universe: Universe, planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	var since: int = universe.clock.step - life.form_since
	var next: Biosphere.Form = life.form
	var cause: int = maxi(planet.marks.get("recovery", -1), planet.marks["plants"])
	if life.form == Biosphere.Form.MOSS and since > 1000:
		next = Biosphere.Form.FOREST if life.dice.chance(0.65) else Biosphere.Form.GRASSLAND
	elif life.form == Biosphere.Form.FOREST and since > 1800 and ClimateRule.in_ice_age(planet) and planet.ice_cover > 0.25:
		next = Biosphere.Form.GRASSLAND
		cause = planet.marks["ice_age"]
	elif life.form == Biosphere.Form.GRASSLAND and since > 3000 and planet.heat > ClimateRule.COMFORT and planet.ice_cover < 0.1:
		next = Biosphere.Form.FOREST
		cause = planet.marks.get("ice_age_over", cause)
		if cause >= universe.chronicle.entries.size() or universe.chronicle.entry(cause).kind != "ice_retreats":
			cause = universe.milestones.get("brighter", planet.marks["plants"])
	if next == life.form:
		return
	var before: String = life.form_name()
	life.form = next
	life.form_since = universe.clock.step
	planet.marks["land"] = universe.record("land_changes", 1, [planet.id], [cause], {"form": life.form_name(), "before": before})


## Pictures follow slowly: a forest takes an hour or two to cross a continent.
func _spread(planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	var microbes: float = 0.0
	var plants: float = 0.0
	var animals: float = 0.0
	if life.is_alive():
		microbes = life.vigour * (1.0 if life.stage < Biosphere.Stage.PLANTS else 0.4)
		if life.stage >= Biosphere.Stage.PLANTS and life.refuge == "":
			plants = life.vigour * (1.0 - planet.ice_cover)
		if life.stage >= Biosphere.Stage.ANIMALS and life.refuge == "":
			animals = minf(1.0, plants * 1.2)
	life.microbes += (microbes - life.microbes) * 0.015
	life.plants += (plants - life.plants) * 0.012
	life.animals += (animals - life.animals) * 0.012
	life.withered = maxf(0.0, life.withered * 0.988 - 0.0005)


# --- Dying and coming back --------------------------------------------------

## The share of life that a strike would take, and nothing more: call it before recording the strike.
static func harm_of(universe: Universe, planet: Planet, force: float) -> float:
	if not planet.biosphere.is_alive() or planet.surface == Planet.Surface.FROZEN:
		return 0.0
	var softness: float = minf(1.0, float(universe.clock.step - planet.biosphere.last_dieback) / HARDY_STEPS)
	return clampf(force * planet.biosphere.dice.between(0.6, 1.25) * (0.25 + 0.75 * softness), 0.0, 0.97)


## Takes a share of all life. A large enough loss sets the world back and is recorded, with what caused it.
static func die_back(universe: Universe, planet: Planet, by: String, lost: float, causes: Array[int]) -> void:
	var life: Biosphere = planet.biosphere
	if not life.is_alive():
		return
	var before: Biosphere.Stage = life.stage
	var form_before: Biosphere.Form = life.form
	var fallen: float = life.plants * lost
	life.plants -= fallen
	life.withered = minf(1.0, life.withered + fallen)
	life.animals *= 1.0 - minf(1.0, lost * 1.3)
	life.microbes *= 1.0 - lost * 0.5
	life.vigour *= 1.0 - lost
	if lost < DIE_BACK or life.refuge != "":
		return
	if before >= Biosphere.Stage.PLANTS and lost > 0.8:
		life.stage = Biosphere.Stage.OXYGEN
	elif before == Biosphere.Stage.ANIMALS and lost > 0.55:
		life.stage = Biosphere.Stage.PLANTS
	life.refuge = _refuge(planet, by, life.stage)
	life.form_lost = form_before
	life.stage_lost = before
	life.extinctions += 1
	life.ripeness *= 0.6 if life.stage == before else 0.0
	life.last_dieback = universe.clock.step
	life.stunned_until = universe.clock.step + AFTERMATH_STEPS + int(lost * 720.0)
	planet.marks["dieback"] = universe.record("life_dies_back", 3 if lost > 0.55 else 2, [planet.id], causes, {
		"by": by, "lost": lost, "left": life.refuge, "stage_before": Biosphere.STAGE_NAMES[before],
		"stage_after": life.stage_name(), "form_before": Biosphere.FORM_NAMES[form_before],
	})


## Where the last of it held on. This decides what comes back.
static func _refuge(planet: Planet, by: String, stage: Biosphere.Stage) -> String:
	if planet.surface == Planet.Surface.FROZEN:
		return "deep"
	match by:
		"heat":
			return "ice" if planet.ice_cover > 0.02 else "deep"
		"thin_air":
			return "seas"
		"poison_air":
			return "deep"
		"lava":
			return "land" if stage >= Biosphere.Stage.PLANTS else "deep"
	return "shore" if stage >= Biosphere.Stage.PLANTS else "seas"


func _recover(universe: Universe, planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	var next: Biosphere.Form = life.form_lost
	if life.stage_lost >= Biosphere.Stage.PLANTS:
		life.stage = maxi(life.stage, Biosphere.Stage.PLANTS) as Biosphere.Stage
		# Survivors of the land spread as grass, while the shore sends moss and the sea starts over.
		var weights: Array[float] = [0.0, 0.0, 0.0, 1.0, 0.8, 0.8]
		match life.refuge:
			"land", "ice": weights = [0.0, 0.0, 0.0, 0.2, 0.7, 2.0]
			"shore": weights = [0.0, 0.0, 0.0, 0.8, 1.6, 0.8]
			"seas", "deep": weights = [0.0, 0.0, 0.0, 2.5, 0.4, 0.4]
		weights[life.form_lost] = 0.0
		next = life.dice.pick(weights) as Biosphere.Form
	elif life.stage == Biosphere.Stage.OXYGEN:
		next = Biosphere.Form.MATS if life.form_lost == Biosphere.Form.REEFS else Biosphere.Form.REEFS
	else:
		life.tint = ((life.tint + life.dice.whole(1, 2)) % 3) as Biosphere.Tint
	life.form = next
	life.form_since = universe.clock.step
	life.hue = life.dice.unit()
	var facts: Dictionary = {"form": life.form_name(), "before": Biosphere.FORM_NAMES[life.form_lost], "left": life.refuge, "tint": life.tint_name()}
	life.refuge = ""
	life.vigour = maxf(life.vigour, 0.2)
	planet.marks["recovery"] = universe.record("life_recovers", 2, [planet.id], [planet.marks["dieback"]], facts)


func _end(universe: Universe, planet: Planet, by: String, causes: Array[int]) -> void:
	var life: Biosphere = planet.biosphere
	var before: String = life.stage_name()
	life.withered = minf(1.0, life.withered + life.plants)
	life.plants = 0.0
	life.animals = 0.0
	life.vigour = 0.0
	life.ripeness = 0.0
	life.refuge = ""
	life.stage = Biosphere.Stage.NONE
	life.form = Biosphere.Form.NONE
	planet.marks["life_ended"] = universe.record("life_ends", 3, [planet.id], causes, {"by": by, "stage_before": before})
