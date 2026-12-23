## Weather, haze, ice ages, and the slow give and take between seas and air. Worked out once a minute.
class_name ClimateRule
extends LivingRule

## Rain washes air away down to this much, and no further.
const THIN_AS_RAIN_GOES: float = 0.8
const COMFORT: float = 290.0
## An ice age counts as over once less than this many degrees of it are left.
const LAST_CHILL: float = 5.0


func step(universe: Universe) -> void:
	if universe.clock.step % WorldRule.EVERY != 0:
		return
	for planet: Planet in universe.planets:
		if planet.is_rock() and planet.marks.has("crust"):
			if not planet.biosphere.drawn_up:
				draw_up(universe, planet)
			_wash(planet)
			_warm(universe, planet)
			_blow(universe, planet)
			_colour_air(planet)


## What a world is given once its crust is cold: a shield, and how far life could ever get there.
static func draw_up(universe: Universe, planet: Planet) -> void:
	var life: Biosphere = planet.biosphere
	life.drawn_up = true
	life.dice = Dice.new(universe.seed ^ (planet.id * 15485863 + 11))
	life.hue = life.dice.unit()
	life.tint = life.dice.whole(0, 2) as Biosphere.Tint
	if planet.id == universe.plan.cradle_id:
		life.ceiling = Biosphere.Stage.ANIMALS
	elif planet.id == universe.plan.heir_id:
		life.ceiling = life.dice.whole(Biosphere.Stage.MICROBES, Biosphere.Stage.ANIMALS) as Biosphere.Stage
	else:
		life.ceiling = life.dice.pick([0.3, 0.25, 0.1, 0.15, 0.2]) as Biosphere.Stage
	planet.magnetism = life.dice.between(0.55, 1.0) if planet.mass > 0.35 else life.dice.between(0.0, 0.3)


static func in_ice_age(planet: Planet) -> bool:
	return planet.marks.get("ice_age", -1) > planet.marks.get("ice_age_over", -1)


## Starts a cold spell. What chilled it is remembered, in case the seas freeze over.
static func chill(planet: Planet, degrees: float, cause: int) -> void:
	planet.warmth_goal = minf(planet.warmth_goal, -degrees)
	planet.marks["chill"] = cause


## Warm seas make rain, and rain takes air down into the rock. Cold worlds rain less, so theirs builds up.
func _wash(planet: Planet) -> void:
	if planet.surface != Planet.Surface.OCEAN:
		return
	if planet.heat > COMFORT and planet.usual_air > THIN_AS_RAIN_GOES:
		planet.usual_air -= 0.004 * (planet.usual_air - THIN_AS_RAIN_GOES)
	elif planet.heat < COMFORT - 14.0 and planet.warmth_goal > -LAST_CHILL:
		planet.usual_air += 0.001


func _warm(universe: Universe, planet: Planet) -> void:
	planet.warmth_goal *= 0.994
	planet.warmth += (planet.warmth_goal - planet.warmth) * 0.06
	if in_ice_age(planet) and planet.warmth_goal > -LAST_CHILL:
		planet.marks["ice_age_over"] = planet.marks["ice_age"] + 1
		if planet.surface == Planet.Surface.OCEAN:
			planet.marks["ice_age_over"] = universe.record("ice_retreats", 2, [planet.id], [planet.marks["ice_age"]])


## Clouds and wind drift about, always near what the world's warmth calls for.
func _blow(universe: Universe, planet: Planet) -> void:
	var cloudy: float = 0.0
	var windy: float = 0.0
	match planet.surface:
		Planet.Surface.OCEAN:
			cloudy = clampf(0.3 + 0.2 * planet.water + (planet.heat - 280.0) / 110.0, 0.2, 0.9)
			windy = clampf(0.25 + (planet.heat - 285.0) / 90.0, 0.1, 0.7)
		Planet.Surface.FROZEN:
			cloudy = minf(0.15, planet.air * 0.15)
			windy = minf(0.2, planet.air * 0.2)
		Planet.Surface.STEAM:
			cloudy = 1.0
			windy = 0.6
		Planet.Surface.DRY:
			windy = minf(0.3, planet.air * 0.3)
	var luck: Dice = Dice.new(universe.seed ^ (planet.id * 49979687 + universe.clock.step))
	if cloudy > 0.0:
		cloudy += luck.between(-0.5, 0.5) * cloudy
	if windy > 0.0:
		windy += luck.between(-0.5, 0.5) * windy
	planet.clouds = clampf(planet.clouds + (cloudy - planet.clouds) * 0.06, 0.0, 1.0)
	planet.weather = clampf(planet.weather + (windy - planet.weather) * 0.03, 0.0, 1.0)


func _colour_air(planet: Planet) -> void:
	var stage: Biosphere.Stage = planet.biosphere.stage
	var hazy: float = 0.0
	if planet.surface == Planet.Surface.OCEAN and stage < Biosphere.Stage.OXYGEN:
		hazy = 0.75 if stage == Biosphere.Stage.MICROBES else 0.4
	planet.haze += (hazy - planet.haze) * 0.02
	if stage >= Biosphere.Stage.OXYGEN:
		planet.oxygen += (1.0 - planet.oxygen) * 0.015
		planet.haze *= 1.0 - 0.03 * planet.oxygen
	else:
		# With nothing left to make it, it rusts away.
		planet.oxygen *= 0.99
