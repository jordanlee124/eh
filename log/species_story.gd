## The story of one kind of creature, living or lost: where it came from, what it lived through, and what came of it.
class_name SpeciesStory
extends Story

var _birth: LogEntry
var _end: LogEntry
## The kinds that came from it, oldest first.
var _children: Array[int] = []


static func is_creature(universe: Universe, id: int) -> bool:
	return birth_of(universe, id) != null


static func birth_of(universe: Universe, id: int) -> LogEntry:
	for entry: LogEntry in universe.chronicle.entries:
		if entry.kind == "species_appears" and entry.body_ids[0] == id:
			return entry
	return null


## The world it lives on, or lived on. -1 when the id isn't a creature's.
static func world_of(universe: Universe, id: int) -> int:
	var birth: LogEntry = birth_of(universe, id)
	return birth.body_ids[1] if birth else -1


## Where it lived just before an entry was written.
static func home_at(universe: Universe, id: int, before_entry: int) -> String:
	var home: String = ""
	for entry: LogEntry in universe.chronicle.about(id):
		if entry.id >= before_entry:
			break
		if entry.body_ids[0] == id:
			if entry.kind == "species_appears":
				home = entry.facts["home"]
			elif entry.kind == "species_moves":
				home = entry.facts["to"]
			elif entry.kind == "species_turns":
				home = entry.facts.get("home", home)
	return home


func _read() -> void:
	var universe: Universe = _teller.universe
	title = universe.name_of(id)
	for entry: LogEntry in universe.chronicle.about(id):
		var mine: bool = entry.body_ids[0] == id
		if mine and entry.kind == "species_appears":
			_birth = entry
		if mine and entry.kind == "species_ends":
			_end = entry
		if entry.kind == "species_appears" and entry.facts["from"] == id:
			_children.append(entry.body_ids[0])
		# What only names it in passing is part of someone else's story.
		if mine or entry.kind in ["species_appears", "species_pairs", "species_turns", "species_changes", "species_spreads"] or (entry.kind == "species_ends" and entry.facts["prey"] == id):
			moments.append(entry)
	var one: Species = universe.find_species(id)
	state = _state(one)
	line = _sum_up(one)
	_describe(one)
	if one and not one.hidden:
		_look_ahead(one)
	_choose()


func _state(one: Species) -> String:
	var world: String = _teller.universe.name_of(_birth.body_ids[1])
	if _end:
		return "%s, %s. Died out after %s" % [world, Teller.age(_end.year).to_lower(), LifeTeller.years(_end.year - _birth.year)]
	if one == null or one.hidden:
		return "%s. Not seen for %s" % [world, LifeTeller.years(_teller.universe.clock.year() - _hidden_entry().year)]
	return "%s %s, %s" % ["Hunters" if one.hunts() else "Grazers", LifeTeller.AT[Species.home_word(one.home)], world]


func _hidden_entry() -> LogEntry:
	return _last("species_vanishes")


## The first of these that is true, so the rarest come first.
func _sum_up(one: Species) -> String:
	var universe: Universe = _teller.universe
	var world: String = _teller.link(_birth.body_ids[1])
	var strike: LogEntry = _teller.first_of(_teller.causes_of(_birth), ["comet_strikes"])
	var tense: String = "There are" if _end == null else "There were"
	if strike and strike.facts["sent"]:
		return "%s such things on %s because you sent one comet." % [tense, world]
	if _count("species_returns") > 0:
		var back: LogEntry = _last("species_returns")
		if _end == null or _end.id > back.id:
			return "Everyone took them for gone once. They were only hiding."
	var others: Array[Species] = universe.species_of(_birth.body_ids[1])
	if one and not one.hidden and others.size() == 1:
		return "They are the only creatures on %s that anyone has a name for." % world
	if others.size() > 2 and _all_descend(others):
		return "Everything with a name on %s now came from them." % world
	var through: int = _count("species_endures")
	if through > 1:
		return "They %s %s disasters, and %s." % ["have come through" if _end == null else "came through", Teller.number(through), "are still here" if _end == null else "then met something quieter" if not _teller.causes_of(_end)[0].kind.begins_with("life_") else "not the last one"]
	if _end:
		var killer: LogEntry = _teller.causes_of(_end)[0]
		if _end.facts["by"] == "starved":
			return "They were so good at hunting one thing that they never learned another."
		if _end.facts["by"] == "hunted":
			return "They never found a way to be left alone."
		if _end.facts["by"] == "changed":
			return "They did not die out so much as turn into something else."
		if killer.kind == "life_dies_back" or killer.kind == "life_ends":
			var hit: LogEntry = _teller.first_of(_teller.causes_of(killer), ["comet_strikes"])
			if hit and hit.facts["sent"]:
				return "They were on %s when your comet came." % world
		if not _children.is_empty():
			return "They are gone, but not all of them: %s came from them." % LifeTeller.the_all(_teller, _children.slice(0, 3))
	if _count("species_spreads") > 0:
		return "They had everything to themselves once, and ate it."
	if _birth.facts["how"] == "heir":
		return "They live in a place that something else had to leave first." if _end == null else "They lived in a place that something else had to leave first."
	if _count("species_moves") > 1:
		return "They have never lived anywhere for good."
	if one and one.hunts():
		return "They live on %s, and on nothing else." % LifeTeller.the(_teller, one.prey_id)
	if _birth.facts["how"] == "first":
		return "They were here before any of the others."
	if _birth.facts["from"] >= 0:
		return "They were %s once, a long time ago." % LifeTeller.the(_teller, _birth.facts["from"])
	return "Nobody would have picked them out, to begin with."


func _all_descend(others: Array[Species]) -> bool:
	for other: Species in others:
		var from: int = other.id
		while from >= 0 and from != id:
			var birth: LogEntry = birth_of(_teller.universe, from)
			from = birth.facts["from"] if birth else -1
		if from != id:
			return false
	return true


func _describe(one: Species) -> void:
	var gifts: Array = _birth.facts["gifts"].duplicate()
	for entry: LogEntry in moments:
		if entry.kind == "species_changes" and entry.body_ids[0] == id:
			gifts.append(entry.facts["gift"])
	if one:
		gifts = one.gifts.map(func(gift: int) -> String: return Species.gift_word(gift))
	var looks: String = LifeTeller.looks_and_gifts(_birth.facts, gifts.slice(-Species.GIFTS_KEPT))
	notes.append(looks if _end == null else _in_the_past(looks))
	if _birth.facts["from"] >= 0:
		notes.append("Came from: " + _teller.link(_birth.facts["from"]))
	if not _children.is_empty():
		notes.append("Became: " + _links(_children))
	if one == null or one.hidden:
		return
	if one.hunts():
		notes.append("Live on: " + _teller.link(one.prey_id))
	var hunters: Array[int] = []
	var guests: Array[int] = []
	for other: Species in _teller.universe.species_of(one.planet_id):
		if other.prey_id == id:
			hunters.append(other.id)
		if other.partner_id == id:
			guests.append(other.id)
	if not hunters.is_empty():
		notes.append("Hunted by: " + _links(hunters))
	if one.partner_id >= 0:
		notes.append("Lean on: " + _teller.link(one.partner_id))
	if not guests.is_empty():
		notes.append("Leaned on by: " + _links(guests))


func _links(ids: Array[int]) -> String:
	var said: Array[String] = []
	for one: int in ids:
		said.append(_teller.link(one))
	return ", ".join(said)


static func _in_the_past(words: String) -> String:
	for pair: Array in [["They have ", "They had "], ["They are ", "They were "], ["They can ", "They could "], ["They live ", "They lived "],
			["They make ", "They made "], ["They build ", "They built "], ["They carry ", "They carried "], ["They never stay", "They never stayed"], [" and have no", " and had no"], ["than they need.", "than they needed."]]:
		words = words.replace(pair[0], pair[1])
	return words


## What is open, by the rules' own reckoning.
func _look_ahead(one: Species) -> void:
	var universe: Universe = _teller.universe
	var living: Array[Species] = universe.species_of(one.planet_id)
	if one.marks.has("spread"):
		unsettled.append("They are eating faster than it can grow back.")
	if one.hunts():
		var prey: Species = universe.find_species(one.prey_id)
		if prey == null or prey.hidden:
			unsettled.append("What they lived on is gone, and they have not found anything else.")
		elif not prey.can_be_caught(one) or prey.home != one.home:
			unsettled.append("%s are out of their reach now. They will have to find something else." % Teller.capital(LifeTeller.the(_teller, prey.id)))
	for other: Species in living:
		if other.prey_id == id and one.can_be_caught(other):
			unsettled.append("Nothing protects them from %s yet." % LifeTeller.the(_teller, other.id))
		if other != one and other.home == one.home and not other.hunts() and not one.hunts() and other.partner_id != id and one.partner_id != other.id and not one.at_peace_with.has(other.id):
			unsettled.append("They and %s want the same food, and there may not be enough for both." % LifeTeller.the(_teller, other.id))
	if one.numbers < 0.3:
		unsettled.append("There are not many of them. The next bad time could be the last.")
	unsettled = unsettled.slice(0, 2)
