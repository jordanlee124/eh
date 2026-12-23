## What a world is close to, and what a comet would do to it. Worked out from the rules' own limits.
class_name Forecast
extends RefCounted

## Dust from a comet cools a world by this many degrees at first (WorldRule and CourseRule).
const COMET_CHILL: float = 13.5
## The least water a comet carries.
const COMET_WATER: float = 0.16


## Things left unsettled on a world, the most pressing first.
static func unsettled(universe: Universe, planet: Planet) -> Array[String]:
	var found: Array[String] = []
	for one: CelestialBody in universe.about_to_happen():
		if one is Comet and one.course.end == Course.End.STRIKE and one.course.target_id == planet.id:
			found.append("%s is about to hit it." % ("Your comet" if (one as Comet).sent else "A comet"))
	if planet.course and planet.course.end == Course.End.LEAVE:
		found.append("It is on its way out, and nothing here can stop it.")
		return found
	if planet.rings > 0.0:
		found.append("Rings do not last. These are thinning already.")
	if not planet.is_rock():
		if planet.storm > 0.0:
			found.append("The storm is still turning.")
		return found
	var heat: float = planet.heat
	match planet.surface:
		Planet.Surface.MOLTEN:
			found.append("Nothing can settle until the ground does.")
		Planet.Surface.OCEAN:
			if heat - WorldRule.FREEZES < 15.0:
				found.append("Its seas are %s from freezing over. Enough dust would do it." % _degrees(heat - WorldRule.FREEZES))
			elif WorldRule.BOILS - heat < 25.0:
				found.append("Its seas are %s from boiling, and the star is not getting any cooler." % _degrees(WorldRule.BOILS - heat))
		Planet.Surface.FROZEN:
			if WorldRule.THAWS - heat < 20.0:
				found.append("It is %s from thawing." % _degrees(WorldRule.THAWS - heat))
			else:
				found.append("There is a sea under the ice. It would take thicker air, or a brighter star, to reach it.")
		Planet.Surface.STEAM:
			found.append("It is losing its water, a little at a time.")
		Planet.Surface.DRY:
			if planet.air <= 0.05:
				found.append("With no air to hold it down, water could never stay here.")
			elif planet.water < WorldRule.WET and heat > WorldRule.THAWS and heat < WorldRule.BOILS:
				found.append("It is warm enough for seas. All it lacks is water.")
	return found


## What today's comet would do here, honestly.
static func of_comet(planet: Planet) -> String:
	if not planet.is_rock():
		return "It would leave a bruise on the clouds, and that is all."
	var wet: bool = planet.water + COMET_WATER >= WorldRule.WET
	var heat: float = planet.heat
	match planet.surface:
		Planet.Surface.MOLTEN:
			return "Still molten. The water would wait as steam until the ground hardens."
		Planet.Surface.OCEAN:
			if heat - COMET_CHILL < WorldRule.FREEZES:
				return "It has seas, but only just. The dust could freeze them."
			return "It has seas already. This would deepen them, and darken the sky for a while."
		Planet.Surface.FROZEN:
			return "It would add ice to ice. Water is not what this world is short of."
		Planet.Surface.STEAM:
			return "Too hot. It would only feed the steam."
	if planet.air <= 0.05:
		return "There is no air to keep the water. It would stay as frost and stains."
	if heat > WorldRule.BOILS and wet:
		return "Too hot for seas. The water would hang in the air as steam."
	if heat < WorldRule.FREEZES and wet:
		return "Cold and dry. The water would freeze where it fell."
	if wet:
		return "Warm, and dry. This could be enough to start a sea."
	return "Dry. It would take more than one."


## The giant that might take the comet first, or -1.
static func catcher(universe: Universe, planet: Planet) -> int:
	if planet.is_rock():
		for other: Planet in universe.planets:
			if other.kind == Planet.Kind.GAS_GIANT and other.orbit.distance > planet.orbit.distance and not other.course:
				return other.id
	return -1


static func _degrees(gap: float) -> String:
	var whole: int = maxi(1, int(round(gap)))
	return "%s degree%s" % [Teller.number(whole), "" if whole == 1 else "s"]
