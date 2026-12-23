## Crust, air, water and ice of each world, worked out once a minute.
class_name WorldRule
extends Rule

const EVERY: int = 6
const WET: float = 0.15
## Water freezes below the first and thaws above the second, so that worlds don't flicker between the two.
const FREEZES: float = 254.0
const THAWS: float = 264.0
const BOILS: float = 338.0
const CONDENSES: float = 325.0


func step(universe: Universe) -> void:
	if universe.clock.step % EVERY != 0 or not universe.star.lit:
		return
	# Heat falls with the fourth root of the light and the square root of the distance.
	var glow: float = 255.0 * sqrt(sqrt(universe.star.brightness))
	for planet: Planet in universe.planets:
		planet.dust = maxf(0.0, planet.dust * 0.94 - 0.002)
		planet.volcanoes = maxf(0.0, planet.volcanoes * 0.985 - 0.001)
		var sunlit: float = glow / sqrt(planet.orbit.distance)
		if planet.is_rock():
			_change(universe, planet, sunlit)
		else:
			planet.heat = sunlit


func _change(universe: Universe, planet: Planet, sunlit: float) -> void:
	planet.molten = maxf(0.0, planet.molten - 0.03 / (0.35 + planet.mass))
	planet.air += (planet.usual_air - planet.air) * 0.02
	planet.heat = sunlit + 33.0 * sqrt(planet.air) - 30.0 * planet.dust + 700.0 * planet.molten + planet.warmth
	if planet.air < 0.05 and planet.heat > THAWS:
		# With no air to hold it, water is lost to space.
		planet.water = maxf(0.0, planet.water - 0.002)
	if planet.surface == Planet.Surface.MOLTEN:
		if planet.molten < 0.12 and planet.is_world:
			_cool(universe, planet, sunlit)
	else:
		_settle_water(universe, planet)
	var goal: float = 0.0
	if planet.surface == Planet.Surface.FROZEN:
		goal = 1.0
	elif planet.surface == Planet.Surface.OCEAN:
		goal = clampf((292.0 - planet.heat) / 45.0, 0.0, 0.6)
	elif planet.surface == Planet.Surface.DRY and planet.heat < THAWS:
		goal = minf(0.3, planet.water * 2.0)
	planet.ice_cover += (goal - planet.ice_cover) * 0.08


func _cool(universe: Universe, planet: Planet, sunlit: float) -> void:
	planet.usual_air = _breath(universe, planet, sunlit)
	planet.water = minf(1.0, planet.water + planet.iciness)
	planet.surface = Planet.Surface.DRY
	planet.marks["crust"] = universe.record("crust_cools", 1, [planet.id], [planet.marks.get("impact", planet.marks["named"])])


## Volcanoes give a cooling world its air. Small worlds can't hold it.
func _breath(universe: Universe, planet: Planet, sunlit: float) -> float:
	if planet.id == universe.plan.cradle_id:
		return universe.dice.between(1.6, 2.6)
	if planet.id == universe.plan.heir_id:
		return universe.dice.between(2.6, 3.6)
	if planet.mass < 0.15:
		return 0.0
	if planet.mass < 0.4:
		return universe.dice.between(0.02, 0.3)
	if sunlit > 280.0:
		return universe.dice.between(20.0, 80.0)
	return universe.dice.between(0.4, 3.0)


func _settle_water(universe: Universe, planet: Planet) -> void:
	var brighter: int = universe.milestones.get("brighter", -1)
	# A cause counts only while its effect is still there.
	var air: int = planet.marks.get("air", -1) if planet.air > planet.usual_air + 0.1 or planet.usual_air == 0.0 else -1
	var dust: int = planet.marks.get("dust", -1) if planet.dust > 0.05 else -1
	var chill: int = planet.marks.get("chill", -1) if planet.warmth < -3.0 else -1
	var heat: float = planet.heat
	match planet.surface:
		Planet.Surface.DRY:
			if planet.water < WET:
				return
			if heat > BOILS:
				planet.surface = Planet.Surface.STEAM
			elif heat < FREEZES:
				planet.surface = Planet.Surface.FROZEN
			elif heat > THAWS and planet.air > 0.05:
				_begin_oceans(universe, planet)
		Planet.Surface.FROZEN:
			if heat > THAWS and planet.air > 0.05 and not planet.marks.has("oceans"):
				_begin_oceans(universe, planet)
			elif heat > THAWS and planet.air > 0.05:
				planet.surface = Planet.Surface.OCEAN
				planet.marks["thaw"] = universe.record("world_thaws", 3, [planet.id], [air, brighter, planet.marks.get("freeze", -1)])
		Planet.Surface.OCEAN:
			if heat < FREEZES:
				planet.surface = Planet.Surface.FROZEN
				planet.marks["freeze"] = universe.record("world_freezes", 3, [planet.id], [chill, dust, air, planet.marks.get("oceans", -1)])
			elif heat > BOILS:
				planet.surface = Planet.Surface.STEAM
				# Steam traps heat, so there is no way back.
				planet.usual_air += 30.0
				planet.marks["boil"] = universe.record("oceans_boil", 3, [planet.id], [brighter, air, planet.marks.get("oceans", -1)])
		Planet.Surface.STEAM:
			planet.water = maxf(0.0, planet.water - 0.0004)
			if planet.water < 0.05:
				planet.surface = Planet.Surface.DRY
			elif heat < CONDENSES:
				_begin_oceans(universe, planet)


func _begin_oceans(universe: Universe, planet: Planet) -> void:
	var causes: Array[int] = [planet.marks.get("water", -1), planet.marks["crust"]]
	if universe.has_life() and planet.surface == Planet.Surface.FROZEN:
		# The water was there all along. It was warmth that it waited for.
		var air: int = planet.marks.get("air", -1) if planet.air > planet.usual_air + 0.1 else -1
		causes = [air, universe.milestones.get("brighter", -1), planet.marks["crust"]]
	planet.surface = Planet.Surface.OCEAN
	planet.marks["oceans"] = universe.record("oceans_begin", 3, [planet.id], causes)
	if not universe.milestones.has("oceans"):
		universe.milestones["oceans"] = planet.marks["oceans"]
