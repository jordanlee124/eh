## One world's animals at one moment: what the events look at, and the dice they roll.
class_name Wilds
extends RefCounted

const MOST: int = 6
## Strikes and deaths older than this many steps no longer open anything up.
const FRESH: int = 900

var universe: Universe
var planet: Planet
var living: Array[Species] = []
## Every moment has dice of its own, so animals never change what happens to the rest of the universe.
var dice: Dice


func _init(of: Universe, on_planet: Planet) -> void:
	universe = of
	planet = on_planet
	living = of.species_of(on_planet.id)
	dice = Dice.new(of.seed ^ (of.clock.step * 1000003 + on_planet.id * 7919 + 271))


func now() -> int:
	return universe.clock.step


## Ice well down from the poles, in an age of it.
func is_cold() -> bool:
	return cold_since() >= 0 and planet.ice_cover > 0.2


## The entry in which the present cold began, or -1.
func cold_since() -> int:
	if is_frozen():
		return planet.marks.get("freeze", -1)
	return planet.marks["ice_age"] if ClimateRule.in_ice_age(planet) else -1


func is_frozen() -> bool:
	return planet.surface == Planet.Surface.FROZEN


func has_plants() -> bool:
	return planet.biosphere.stage >= Biosphere.Stage.PLANTS and not is_frozen()


func has_room() -> bool:
	return living.size() < MOST


func pick(among: Array[Species]) -> Species:
	return among[dice.whole(0, among.size() - 1)]


## The hunter that lives on this kind, or null.
func hunter_of(one: Species) -> Species:
	for other: Species in living:
		if other.prey_id == one.id:
			return other
	return null


func neighbours(one: Species) -> Array[Species]:
	return living.filter(func(other: Species) -> bool: return other != one and other.home == one.home)


## Pairs that want the same food in the same place, older first.
func rivals() -> Array[Array]:
	var found: Array[Array] = []
	for i: int in living.size():
		for j: int in range(i + 1, living.size()):
			var a: Species = living[i]
			var b: Species = living[j]
			var leaning: bool = a.partner_id == b.id or b.partner_id == a.id
			if a.home == b.home and not a.hunts() and not b.hunts() and not leaning and not a.at_peace_with.has(b.id):
				found.append([a, b])
	return found


## Homes a kind could spread into from its own.
func ways_from(home: Species.Home) -> Array[int]:
	var found: Array[int] = []
	match home:
		Species.Home.SEA:
			found = [Species.Home.DEEP, Species.Home.SHORE]
			if is_cold():
				found.append(Species.Home.ICE)
		Species.Home.DEEP, Species.Home.ICE:
			found = [Species.Home.SEA]
		Species.Home.SHORE:
			found = [Species.Home.SEA]
			if has_plants():
				found.append(Species.Home.LAND)
		Species.Home.LAND:
			found = [Species.Home.SHORE]
	return found


## The latest end of a kind that left this home, if it was not long ago and nobody has taken it since. Or -1.
func emptied(home: int) -> int:
	for one: Species in living:
		if one.home == home:
			return -1
	return latest("species_ends", {"home": Species.home_word(home)})


## The latest fresh entry of a kind about this world whose facts match, or -1.
func latest(kind: String, wanted: Dictionary = {}) -> int:
	var entries: Array[LogEntry] = universe.chronicle.entries
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: LogEntry = entries[i]
		if now() - entry.step > FRESH:
			break
		if entry.kind != kind or not entry.body_ids.has(planet.id):
			continue
		var fits: bool = true
		for key: String in wanted:
			fits = fits and entry.facts.get(key) == wanted[key]
		if fits:
			return entry.id
	return -1


## A fresh strike that broke up the land or sea floor here and has cut nothing off yet, or -1.
func fresh_strike() -> int:
	var strike: int = maxi(latest("comet_strikes"), latest("rock_strikes"))
	var last: LogEntry = universe.chronicle.entry(latest("species_appears", {"how": "cut_off"}))
	return -1 if last and last.causes.has(strike) else strike


func add(one: Species, how: String, causes: Array[int], other: int = -1) -> int:
	one.planet_id = planet.id
	one.born_step = now()
	universe.add_species(one)
	var ids: Array[int] = [one.id, planet.id]
	for id: int in [one.parent_id, one.prey_id, other]:
		if id >= 0 and not ids.has(id):
			ids.append(id)
	var gifts: Array[String] = []
	for gift: int in one.gifts:
		gifts.append(Species.gift_word(gift))
	var entry: int = universe.record("species_appears", 2, ids, causes, {
		"how": how, "from": one.parent_id, "prey": one.prey_id, "home": Species.home_word(one.home),
		"food": one.food, "shape": Species.shape_word(one.shape), "gifts": gifts,
	})
	one.marks["born"] = entry
	one.marks["home"] = entry
	one.marks["gift"] = entry
	if one.hunts():
		one.marks["prey"] = entry
	living.append(one)
	return entry


## A child that starts as a copy of its parent.
func child_of(parent: Species) -> Species:
	var one: Species = Species.new()
	one.parent_id = parent.id
	one.home = parent.home
	one.food = parent.food
	one.shape = parent.shape
	one.gifts = parent.gifts.duplicate()
	return one


## A gift it lacks, from those wanted, or any at all when none are given. -1 when it has them all.
func new_gift(one: Species, wanted: Array = []) -> int:
	var choices: Array[int] = []
	for gift: int in Species.Gift.values():
		var clashes: bool = (gift == Species.Gift.SMALL and one.has(Species.Gift.HUGE)) or (gift == Species.Gift.HUGE and one.has(Species.Gift.SMALL))
		var out_of_place: bool = gift == Species.Gift.GLOWS and one.home != Species.Home.DEEP
		if (wanted.is_empty() or wanted.has(gift)) and not one.has(gift) and not one.once_had.has(gift) and not clashes and not out_of_place:
			choices.append(gift)
	return choices[dice.whole(0, choices.size() - 1)] if not choices.is_empty() else -1
