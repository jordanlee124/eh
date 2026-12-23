## The story of one part of a world: its seas, its ice, or what lives there.
class_name PartStory
extends Story

const SEAS: String = "seas"
const ICE: String = "ice"
const LIFE: String = "life"
const MOMENTS: Dictionary[String, Array] = {
	SEAS: ["comet_strikes", "oceans_begin", "world_freezes", "world_thaws", "oceans_boil", "life_begins", "great_storm", "air_lost"],
	ICE: ["world_freezes", "world_thaws", "ice_advances", "ice_retreats", "oceans_boil"],
	LIFE: ["life_begins", "air_clears", "life_moves_ashore", "animals_appear", "life_dies_back", "life_recovers", "life_ends"],
}

var _part: String


func _init(part: String) -> void:
	_part = part


## The parts worth opening on a world, each with the words for its button.
static func of_world(teller: Teller, planet_id: int) -> Dictionary[String, String]:
	var seen: Dictionary[String, bool] = {}
	for entry: LogEntry in teller.universe.chronicle.about(planet_id):
		if entry.body_ids[0] == planet_id:
			seen[entry.kind] = true
	var found: Dictionary[String, String] = {}
	if seen.has("life_begins"):
		found["%d:%s" % [planet_id, LIFE]] = "What lives there" if (teller.universe.body(planet_id) as Planet).biosphere.is_alive() else "What lived there"
	if seen.has("oceans_begin"):
		found["%d:%s" % [planet_id, SEAS]] = "Its seas"
	if seen.has("world_freezes") or seen.has("ice_advances"):
		found["%d:%s" % [planet_id, ICE]] = "Its ice"
	return found


func _read() -> void:
	var world: String = _teller.universe.name_of(id)
	for entry: LogEntry in _teller.universe.chronicle.about(id):
		if _belongs(entry):
			moments.append(entry)
	var planet: Planet = _teller.universe.body(id) as Planet
	match _part:
		SEAS:
			title = "The seas of %s" % world
			_read_seas(planet)
		ICE:
			title = "The ice of %s" % world
			_read_ice(planet)
		_:
			title = "Life on %s" % world
			_read_life(planet)
	_choose()


func _belongs(entry: LogEntry) -> bool:
	if entry.body_ids[0] != id:
		if entry.kind == "species_appears" and _part == LIFE:
			return entry.facts["how"] in ["first", "cut_off"]
		if entry.kind == "species_changes" and _part == ICE:
			return entry.facts["why"] == "cold"
		if entry.kind == "species_moves":
			return _part == ICE and entry.facts["why"] == "ice"
		return false
	if entry.kind == "comet_strikes":
		return entry.facts["water_after"] > entry.facts["water_before"]
	if entry.kind == "life_dies_back" and _part == ICE:
		return entry.facts["by"] == "cold"
	return MOMENTS[_part].has(entry.kind)


# --- Seas -------------------------------------------------------------------

func _read_seas(planet: Planet) -> void:
	if planet == null:
		state = "Gone, with the world"
		line = "Wherever they are now, they are frozen."
		return
	state = {
		Planet.Surface.OCEAN: "Shallow" if planet.water < 0.35 else ("Deep, with little land" if planet.water > 0.75 else "Wide"),
		Planet.Surface.FROZEN: "Under the ice",
		Planet.Surface.STEAM: "In the sky, as steam",
	}.get(planet.surface, "Gone")
	line = _what_filled_them()
	var here: Array[int] = _creatures_in([Species.Home.SEA, Species.Home.DEEP])
	if not here.is_empty():
		notes.append("In them now: " + _links(here))
	unsettled = Forecast.of_heat(planet)


## Counts the comets that fell before the seas first formed.
func _what_filled_them() -> String:
	var fell: int = 0
	var yours: int = 0
	for entry: LogEntry in moments:
		if entry.kind == "oceans_begin":
			break
		if entry.kind == "comet_strikes":
			fell += 1
			yours += 1 if entry.facts["sent"] else 0
	if fell == 0:
		return "The water was in the rock from the start, and came out as rain."
	var said: String = "One comet fell here before there was a sea." if fell == 1 else "%s comets fell here before there was a sea." % Teller.number(fell).capitalize()
	if yours == 1:
		said += " It was yours." if fell == 1 else " One was yours."
	elif yours > 1:
		said += " %s were yours." % ("All" if yours == fell else Teller.number(yours).capitalize())
	return said


# --- Ice --------------------------------------------------------------------

func _read_ice(planet: Planet) -> void:
	if planet == null:
		state = "Everywhere, now"
		line = "It left with the world, and there is no star to melt it."
		return
	var cover: float = planet.ice_cover
	state = "From pole to pole" if cover > 0.9 else ("Most of the world" if cover > 0.55 else ("Far down from the poles" if cover > 0.3 else ("At the poles" if cover > 0.04 else "None left")))
	var closed: int = _count("world_freezes")
	var came: int = _count("ice_advances")
	if closed == 0:
		line = "It has come down from the poles %s, and has never met in the middle." % _times(came)
	elif planet.surface == Planet.Surface.FROZEN:
		line = "It has closed over everything%s. The sea is still under it." % ("" if closed == 1 else " " + _times(closed))
	else:
		line = "It has closed over everything %s, and let go again." % _times(closed)
	var here: Array[int] = _creatures_in([Species.Home.ICE])
	if not here.is_empty():
		notes.append("Along its edge: " + _links(here))
	unsettled = Forecast.of_heat(planet)


static func _times(count: int) -> String:
	return ["never", "once", "twice"][count] if count < 3 else "%s times" % Teller.number(count)


# --- Life -------------------------------------------------------------------

func _read_life(planet: Planet) -> void:
	var universe: Universe = _teller.universe
	var births: Array[int] = []
	var lost: Array[int] = []
	for entry: LogEntry in universe.chronicle.about(id):
		if entry.kind == "species_appears":
			births.append(entry.body_ids[0])
		elif entry.kind == "species_ends":
			lost.append(entry.body_ids[0])
	var living: Array[int] = []
	for one: Species in universe.species_of(id):
		living.append(one.id)
	if planet == null:
		state = "Lost with the world"
	elif not planet.biosphere.is_alive():
		state = "None"
	else:
		state = {
			Biosphere.Stage.MICROBES: "Too small to see, except as a stain on the coasts",
			Biosphere.Stage.OXYGEN: "Small things in the sea, under a blue sky",
			Biosphere.Stage.PLANTS: "Plants on land, mostly %s" % LifeTeller.COVER[planet.biosphere.form_name()],
			Biosphere.Stage.ANIMALS: "%s, and animals" % LifeTeller.COVER[planet.biosphere.form_name()].capitalize(),
		}[planet.biosphere.stage]
	line = _sum_up_life(planet, births.size(), lost.size())
	if not living.is_empty():
		notes.append("Here now: " + _links(living))
	if not lost.is_empty():
		var longest: int = _longest(lost)
		notes.append("Lost: " + _links(lost.slice(-5)) + (", and %s before them" % Teller.number(lost.size() - 5) if lost.size() > 5 else ""))
		if lost.size() > 2:
			notes.append("Of those, %s lasted longest." % LifeTeller.the(_teller, longest))
	if planet and planet.biosphere.is_alive():
		unsettled = Forecast.of_life(universe, planet)


func _sum_up_life(planet: Planet, known: int, lost: int) -> String:
	var starts: int = _count("life_begins")
	if planet and not planet.biosphere.is_alive():
		return "It lived for %s. Nothing there remembers it." % LifeTeller.years(_last("life_ends").year - _last("life_begins").year) if _last("life_ends") else "It is quiet now."
	if starts > 1:
		return "It has had to begin %s." % _times(starts)
	var died: int = _great_deaths()
	if died > 1:
		return "It has nearly ended %s, and come back different each time." % _times(died) if _count("life_recovers") >= died else "It has nearly ended %s." % _times(died)
	if known > 3:
		return "%s kinds of animal have had a name here. %s still about." % [Teller.number(known).capitalize(), "%s %s" % [Teller.number(known - lost).capitalize(), "is" if known - lost == 1 else "are"]]
	if died == 1:
		return "It nearly ended once."
	var first: LogEntry = _last("life_begins")
	return "It has been going for %s without a break." % LifeTeller.years(_teller.universe.clock.year() - first.year)


func _great_deaths() -> int:
	var count: int = 0
	for entry: LogEntry in moments:
		if entry.kind == "life_dies_back" and entry.facts["lost"] > 0.6:
			count += 1
	return count


func _longest(lost: Array[int]) -> int:
	var best: int = lost[0]
	var most: int = -1
	for entry: LogEntry in _teller.universe.chronicle.about(id):
		if entry.kind == "species_ends" and int(entry.facts["lasted"]) > most:
			most = entry.facts["lasted"]
			best = entry.body_ids[0]
	return best


# --- Small things -----------------------------------------------------------

func _creatures_in(homes: Array[int]) -> Array[int]:
	var found: Array[int] = []
	for one: Species in _teller.universe.species_of(id):
		if homes.has(one.home):
			found.append(one.id)
	return found


func _links(ids: Array[int]) -> String:
	var said: Array[String] = []
	for one: int in ids:
		said.append(_teller.link(one))
	return ", ".join(said)
