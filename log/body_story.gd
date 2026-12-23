## What there is to say about a star, a world or a moon, whether or not it is still there.
class_name BodyStory
extends RefCounted

const SHOWN: int = 6
const TRIFLES: Array[String] = ["star_flares", "comet_comes", "clumps_collide", "storm_rises", "storm_ends"]

var id: int = 0
var title: String = ""
## What it is now.
var state: String = ""
## The one sentence that sums it up. May hold links.
var line: String = ""
## Everything that happened to it, oldest first.
var moments: Array[LogEntry] = []
## The few that made it what it is, oldest first.
var chosen: Array[LogEntry] = []
var unsettled: Array[String] = []
var _teller: Teller


static func of(teller: Teller, body_id: int) -> BodyStory:
	var story: BodyStory = BodyStory.new()
	story._teller = teller
	story.id = body_id
	story._read()
	return story


func _read() -> void:
	var universe: Universe = _teller.universe
	title = universe.name_of(id)
	if title == "":
		title = "A nameless clump"
	for entry: LogEntry in universe.chronicle.about(id):
		# A comet that arrived is told once, by its strike.
		if entry.kind != "comet_comes" or _still_coming(entry):
			moments.append(entry)
	var one: CelestialBody = universe.body(id)
	if one == null:
		_read_lost()
	elif one is Star:
		_read_star(one as Star)
	elif one is Moon:
		_read_moon(one as Moon)
	elif one is Planet:
		_read_planet(one as Planet)
	elif one is Comet:
		title = "Your comet" if (one as Comet).sent else "A comet"
		state = "Falling inward"
		line = "It has been in the dark since the beginning."
	_choose()


func _still_coming(entry: LogEntry) -> bool:
	return _teller.universe.body(entry.body_ids[0]) != null


# --- Who it is --------------------------------------------------------------

func _read_star(star: Star) -> void:
	var universe: Universe = _teller.universe
	state = "%s star, %d%% as bright as our Sun" % [["Red", "Yellow", "White"][star.kind], int(round(star.brightness * 100.0))]
	if not star.lit:
		state = "Not yet a star"
		line = "A cloud with a warm middle."
		return
	line = "It keeps %s worlds, and has swallowed none of them yet." % Teller.number(universe.worlds().size())
	if universe.clock.era() < Clock.Era.SETTLED:
		line = "Everything here was once the cloud that made it."
	var left: float = universe.clock.lifetime - universe.clock.year()
	unsettled.append("It has fuel for about %.1f billion more years. The nearest worlds will feel it first." % (left / 1.0e9))


func _read_moon(moon: Moon) -> void:
	var home: String = _teller.link(moon.parent_id)
	state = "Moon of %s" % _teller.universe.name_of(moon.parent_id)
	match moon.origin:
		Moon.Origin.IMPACT:
			line = "Made from the worst day %s ever had." % home
		Moon.Origin.CAUGHT:
			line = "It was going somewhere else, once. It still circles the wrong way."
		_:
			line = "It has never known anywhere but %s." % home
	var parent: Planet = _teller.universe.body(moon.parent_id) as Planet
	if parent and parent.course:
		unsettled.append("%s is leaving, and taking it along." % home)
	elif parent and not parent.is_rock() and parent.rings < 0.1 and _is_nearest(moon) and _teller.universe.moons_of(parent.id).size() > 1:
		unsettled.append("It is the closest moon to %s. If one is ever pulled apart, it will be this one." % home)


func _is_nearest(moon: Moon) -> bool:
	for other: Moon in _teller.universe.moons_of(moon.parent_id):
		if other.orbit.distance < moon.orbit.distance:
			return false
	return true


func _read_planet(planet: Planet) -> void:
	var universe: Universe = _teller.universe
	unsettled = Forecast.unsettled(universe, planet)
	if not planet.is_world:
		state = "One clump among dozens"
		line = "It may be a world one day, or part of one."
		return
	var kinds: Array[String] = ["Molten world", "Dry world", "Ocean world", "Frozen world", "Steam world", "Gas giant"]
	var bits: Array[String] = ["Ice giant" if planet.kind == Planet.Kind.ICE_GIANT else kinds[planet.surface]]
	if universe.clock.era() >= Clock.Era.SETTLED:
		bits.append(_place_in_line(planet))
	var moon_count: int = universe.moons_of(id).size()
	if moon_count > 0:
		bits.append("%s moon%s" % [Teller.number(moon_count), "" if moon_count == 1 else "s"])
	state = ", ".join(bits)
	line = _sum_up(planet)


func _place_in_line(planet: Planet) -> String:
	const PLACES: Array[String] = ["closest to the star", "second from the star", "third from the star", "fourth from the star", "fifth from the star", "sixth from the star", "seventh from the star", "eighth from the star", "ninth from the star"]
	var nearer: int = 0
	for other: Planet in _teller.universe.worlds():
		if other.orbit.distance < planet.orbit.distance:
			nearer += 1
	if nearer > 1 and nearer == _teller.universe.worlds().size() - 1:
		return "furthest out"
	return PLACES[mini(nearer, PLACES.size() - 1)]


## The first of these that is true, so the rarest come first.
func _sum_up(planet: Planet) -> String:
	var universe: Universe = _teller.universe
	var star: String = _teller.link(universe.star.id)
	if planet.course:
		return "It was one of ours. It is leaving now."
	var seas: LogEntry = _last("oceans_begin")
	if seas:
		for cause: int in seas.causes:
			var bringer: LogEntry = universe.chronicle.entry(cause)
			if bringer.kind == "comet_strikes" and bringer.facts["sent"]:
				return "There %s sea here because you sent one comet." % ("is a" if planet.surface == Planet.Surface.OCEAN else "was a")
	if _count("oceans_boil") > 0:
		return "It had seas once. Now they are its sky."
	var frozen: int = _count("world_freezes")
	if frozen > 1:
		return "It cannot make up its mind. It has frozen over %s times." % Teller.number(frozen)
	if planet.surface == Planet.Surface.FROZEN:
		return "It had a sea and the sea is still there, under the ice." if frozen == 1 else "Whatever water it has, it has as stone."
	var eaten: Array[String] = _named_worlds_taken()
	if not eaten.is_empty():
		return "It is made partly of %s, which used to be %s." % [" and ".join(eaten), "a world of its own" if eaten.size() == 1 else "worlds of their own"]
	if planet.surface == Planet.Surface.OCEAN:
		return "One of the few places here where it rains." if _wet_worlds() > 1 else "The only place here where it rains."
	if _count("air_lost") > 0:
		return "It had air, until %s took it." % star
	if not planet.is_rock():
		var thrown: LogEntry = _last("world_flung")
		if thrown:
			return "It threw %s into the dark, and shows no sign of it." % _teller.link(thrown.body_ids[0])
		var stirred: int = _stirred()
		if stirred > 2:
			return "%s collisions among its neighbours were its doing." % Teller.number(stirred).capitalize()
		return "It was here before the others were finished, and it does not hurry."
	if _count("great_impact") > 1:
		return "It took %s great blows to make it, and it kept its place through all of them." % Teller.number(_count("great_impact"))
	if planet.surface == Planet.Surface.MOLTEN:
		return "Still too hot to have a surface."
	return "Bare rock, and quiet. Nothing has happened here that could not happen again."


func _read_lost() -> void:
	var universe: Universe = _teller.universe
	var fate: Dictionary = universe.fates.get(id, {})
	if fate.is_empty():
		return
	var by: String = _teller.link(fate["by"]) if fate["by"] >= 0 else "the dark"
	var entry: LogEntry = universe.chronicle.entry(fate["entry"])
	var when: String = Teller.age(entry.year).to_lower()
	if entry not in moments:
		moments.append(entry)
	match fate["how"]:
		"absorbed":
			state = "Gone, %s" % when
			line = "It is part of %s now." % by
		"broken":
			state = "Pulled apart, %s" % when
			var planet: Planet = universe.body(fate["by"]) as Planet
			line = "You can still see it, as the rings of %s." % by if planet and planet.rings > 0.0 else "It was the rings of %s, for a while." % by
		"left":
			state = "Thrown out, %s" % when
			line = "It is still out there, dark, going the same way."
		"struck":
			title = "Your comet" if entry.facts.get("sent", false) else "A comet"
			state = "Struck %s, %s" % [Teller.without_links(by), when]
			line = "What it carried is part of %s now." % by


# --- What matters -----------------------------------------------------------

## The beginning, the turning points and the latest thing.
func _choose() -> void:
	if moments.size() <= SHOWN:
		chosen = moments.duplicate()
		return
	var scores: Array[Array] = []
	for i: int in moments.size():
		var entry: LogEntry = moments[i]
		var score: float = _teller.matter(entry) * 10.0 + 3.0 * float(i) / float(moments.size())
		if entry.body_ids[0] != id:
			score -= 4.0
		if entry.facts.get("sent", false):
			score += 14.0
		if not _teller.came_of(entry).is_empty():
			score += 5.0
		if entry.kind == "great_impact" and _teller.universe.name_of(entry.body_ids[1]) != "":
			score += 12.0
		if TRIFLES.has(entry.kind):
			score -= 9.0
		if i == 0:
			score += 9.0
		if i == moments.size() - 1:
			score += 9.0
		scores.append([score, i])
	scores.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var kept: Array[int] = []
	var kinds: Dictionary[String, int] = {}
	for pair: Array in scores:
		var kind: String = moments[pair[1]].kind
		if kept.size() < SHOWN and kinds.get(kind, 0) < 2:
			kept.append(pair[1])
			kinds[kind] = kinds.get(kind, 0) + 1
	kept.sort()
	for i: int in kept:
		chosen.append(moments[i])


func _count(kind: String) -> int:
	var count: int = 0
	for entry: LogEntry in moments:
		if entry.kind == kind and entry.body_ids[0] == id:
			count += 1
	return count


func _last(kind: String) -> LogEntry:
	for i: int in range(moments.size() - 1, -1, -1):
		if moments[i].kind == kind:
			return moments[i]
	return null


func _named_worlds_taken() -> Array[String]:
	var found: Array[String] = []
	for entry: LogEntry in moments:
		if (entry.kind == "great_impact" or entry.kind == "clumps_collide") and entry.body_ids[0] == id:
			if _teller.universe.name_of(entry.body_ids[1]) != "":
				found.append(_teller.link(entry.body_ids[1]))
	return found


func _wet_worlds() -> int:
	var count: int = 0
	for planet: Planet in _teller.universe.worlds():
		if planet.surface == Planet.Surface.OCEAN:
			count += 1
	return count


func _stirred() -> int:
	var count: int = 0
	for entry: LogEntry in _teller.universe.chronicle.entries:
		if entry.facts.get("stirred_by", -1) == id:
			count += 1
	return count
