## What becomes of the animals: disasters first, then the kinds that leaned on each other, then something new.
class_name SpeciesRule
extends LivingRule

const EVERY: int = 6
## Steps a kind can go on after losing what it lives on.
const GRACE: int = 90
## Steps before a hidden kind is taken to be gone. Nobody notices, so nothing is recorded.
const FORGOTTEN: int = 6000

var _events: Array[WildEvent] = [
	NewKind.new(), NewHunter.new(), CutOff.new(), Hardens.new(), MovesHome.new(), TakesTurns.new(), CrowdedOut.new(),
	HuntedOut.new(), EatsTooMuch.new(), PairsUp.new(), SeenAgain.new(),
]


func step(universe: Universe) -> void:
	for planet: Planet in universe.worlds():
		_meet_disaster(universe, planet)
	if universe.clock.step % EVERY != 0:
		return
	_mourn_lost_worlds(universe)
	for planet: Planet in universe.worlds():
		if not planet.course and not universe.species_of(planet.id, true).is_empty() or planet.biosphere.stage >= Biosphere.Stage.ANIMALS:
			_live(universe, planet)


func _live(universe: Universe, planet: Planet) -> void:
	var wilds: Wilds = Wilds.new(universe, planet)
	var wildlife: Wildlife = universe.wildlife
	for one: Species in universe.species_of(planet.id, true):
		one.numbers += (0.5 - one.numbers) * 0.02
		if one.hidden and wilds.now() - universe.chronicle.entry(one.marks["hidden"]).step > FORGOTTEN:
			Wildlife.forget(universe, one)
	if _lean_on_each_other(wilds):
		return
	# After a great extinction the few that are left only hold on, until there is food for herds again.
	if planet.biosphere.stage < Biosphere.Stage.ANIMALS or wilds.now() < wildlife.next_steps.get(planet.id, 0):
		return
	var weights: Array[float] = []
	for event: WildEvent in _events:
		weights.append(event.fit(wilds) * _rested(wilds, event))
	var choice: int = wilds.dice.pick(weights)
	if choice >= 0:
		wildlife.last_time["%d %s" % [planet.id, _events[choice].name()]] = wilds.now()
		_events[choice].happen(wilds)
	wildlife.next_steps[planet.id] = wilds.now() + wilds.dice.whole(200, 620)


func _rested(wilds: Wilds, event: WildEvent) -> float:
	var last: int = wilds.universe.wildlife.last_time.get("%d %s" % [wilds.planet.id, event.name()], -10000)
	return 0.15 + 0.85 * minf(1.0, float(wilds.now() - last) / 1800.0)


# --- Disasters --------------------------------------------------------------

## In the same step as the disaster, so that they are told together.
func _meet_disaster(universe: Universe, planet: Planet) -> void:
	if not planet.biosphere.is_alive():
		_end_all(universe, planet)
		return
	var wildlife: Wildlife = universe.wildlife
	var dieback: int = planet.marks.get("dieback", -1)
	if dieback <= wildlife.lived_through.get(planet.id, -1):
		return
	wildlife.lived_through[planet.id] = dieback
	var wilds: Wilds = Wilds.new(universe, planet)
	if not wilds.living.is_empty():
		_live_through(wilds, universe.chronicle.entry(dieback))
	wildlife.next_steps[planet.id] = wilds.now() + wilds.dice.whole(120, 300)


func _live_through(wilds: Wilds, disaster: LogEntry) -> void:
	var by: String = disaster.facts["by"]
	var rolls: Dictionary[int, float] = {}
	var luckiest: Species = null
	for one: Species in wilds.living:
		rolls[one.id] = wilds.dice.unit() - _risk(one, by, disaster.facts["lost"], true)
		if wilds.is_frozen() and one.home in [Species.Home.SHORE, Species.Home.LAND]:
			# There is no shore, and nothing grows on the land.
			rolls[one.id] -= 1.0
		if luckiest == null or rolls[one.id] > rolls[luckiest.id]:
			luckiest = one
	var through: Array[Species] = []
	for one: Species in wilds.living.duplicate():
		# The animals as a whole came through, so at least one kind did.
		if rolls[one.id] >= 0.0 or one == luckiest:
			through.append(one)
		elif wilds.dice.chance(0.3):
			one.hidden = true
			one.numbers = 0.02
			wilds.living.erase(one)
			one.marks["hidden"] = wilds.universe.record("species_vanishes", 1, [one.id, wilds.planet.id], [disaster.id], {"by": by})
		else:
			wilds.living.erase(one)
			Wildlife.end(wilds.universe, one, by, 1, [disaster.id])
	# Told last, when it is known whether anything else is left.
	for one: Species in through:
		_endure(wilds, one, disaster, rolls[one.id])
		if wilds.is_frozen() and one.home in [Species.Home.SHORE, Species.Home.LAND]:
			var from: String = Species.home_word(one.home)
			one.home = Species.Home.ICE
			one.marks["home"] = wilds.universe.record("species_moves", 1, [one.id, wilds.planet.id], [wilds.planet.marks["freeze"]], {"from": from, "to": "ice", "why": "ice"})


## The share of such kinds that would be lost.
func _risk(one: Species, by: String, lost: float, with_help: bool) -> float:
	var risk: float = lost + 0.1 - 0.2 * (one.numbers - 0.5)
	if one.has(Species.Gift.HUGE):
		risk += 0.25
	if with_help and _shield(one, by) >= 0:
		risk -= 0.55
	if with_help and one.home == Species.Home.DEEP:
		risk -= 0.3
	return clampf(risk, 0.04, 0.96)


func _shield(one: Species, by: String) -> int:
	for gift: int in Species.SHIELDS.get(by, []):
		if one.gifts.has(gift):
			return gift
	return -1


func _endure(wilds: Wilds, one: Species, disaster: LogEntry, spare: float) -> void:
	var by: String = disaster.facts["by"]
	var lost: float = disaster.facts["lost"]
	# Credit goes to a gift or the deep only when it would have been lost without them.
	var roll: float = spare + _risk(one, by, lost, true)
	var thanks: String = "luck"
	if roll < _risk(one, by, lost, false) and spare >= 0.0:
		thanks = Species.gift_word(_shield(one, by)) if _shield(one, by) >= 0 else "deep"
	one.numbers *= 0.4
	one.marks["low"] = wilds.universe.record("species_endures", 1, [one.id, wilds.planet.id], [disaster.id, one.marks["gift"] if _shield(one, by) >= 0 and thanks != "luck" else -1], {
		"by": by, "thanks": thanks, "alone": wilds.living.size() == 1,
	})


func _end_all(universe: Universe, planet: Planet) -> void:
	for one: Species in universe.species_of(planet.id, true):
		var cause: LogEntry = _latest_disaster(universe, planet)
		if one.hidden:
			Wildlife.forget(universe, one)
		else:
			Wildlife.end(universe, one, cause.facts["by"] if cause else "alone", 1, [cause.id if cause else -1])
	universe.wildlife.next_steps.erase(planet.id)


func _latest_disaster(universe: Universe, planet: Planet) -> LogEntry:
	var entries: Array[LogEntry] = universe.chronicle.entries
	for i: int in range(entries.size() - 1, -1, -1):
		if universe.clock.step - entries[i].step > EVERY:
			break
		if entries[i].kind == "life_ends" and entries[i].body_ids[0] == planet.id:
			return entries[i]
	return null


func _mourn_lost_worlds(universe: Universe) -> void:
	for one: Species in universe.species.duplicate():
		if universe.body(one.planet_id) == null:
			Wildlife.end(universe, one, "lost_world", 1, [universe.fates[one.planet_id]["entry"]])


# --- Leaning on each other --------------------------------------------------

## A hunter whose prey is gone, or a kind whose partner is. True when something came of it.
func _lean_on_each_other(wilds: Wilds) -> bool:
	for one: Species in wilds.living:
		if one.hunts() and wilds.now() - _out_of_reach_since(wilds, one) > GRACE:
			_lose_prey(wilds, one)
			return true
		if one.partner_id >= 0 and _has_waited(wilds, one.partner_id):
			_lose_partner(wilds, one)
			return true
	return false


## The step on which its prey died out, vanished, moved away or learned to keep it off. Now, when none of these is so.
func _out_of_reach_since(wilds: Wilds, hunter: Species) -> int:
	var entry: int = _why_out_of_reach(wilds, hunter)
	return wilds.universe.chronicle.entry(entry).step if entry >= 0 else wilds.now()


func _why_out_of_reach(wilds: Wilds, hunter: Species) -> int:
	var prey: Species = wilds.universe.find_species(hunter.prey_id)
	if prey == null or prey.hidden:
		return _why_gone(wilds, hunter.prey_id)
	if not prey.can_be_caught(hunter):
		return prey.marks["gift"]
	return prey.marks["home"] if prey.home != hunter.home else -1


func _has_waited(wilds: Wilds, lost_id: int) -> bool:
	var lost: Species = wilds.universe.find_species(lost_id)
	if lost:
		return lost.hidden and wilds.now() - wilds.universe.chronicle.entry(lost.marks["hidden"]).step > GRACE
	return wilds.now() - int(wilds.universe.fates[lost_id]["step"]) > GRACE


func _why_gone(wilds: Wilds, lost_id: int) -> int:
	var lost: Species = wilds.universe.find_species(lost_id)
	return lost.marks["hidden"] if lost else wilds.universe.fates[lost_id]["entry"]


func _lose_prey(wilds: Wilds, one: Species) -> void:
	var gone: int = one.prey_id
	var why: int = _why_out_of_reach(wilds, one)
	var prey: Species = wilds.universe.find_species(gone)
	if prey and not prey.hidden:
		var in_the_way: int = prey.keeps_off_with(one)
		if in_the_way >= 0 and in_the_way != Species.Gift.ARMOUR and wilds.dice.chance(0.4):
			one.gain(in_the_way as Species.Gift)
			one.marks["gift"] = wilds.universe.record("species_changes", 2, [one.id, wilds.planet.id, gone], [why], {"gift": Species.gift_word(in_the_way), "why": "chase"})
			return
	var others: Array[Species] = wilds.living.filter(func(other: Species) -> bool:
		return other != one and other.id != gone and not other.hunts() and other.can_be_caught(one) and wilds.hunter_of(other) == null)
	if not others.is_empty() and wilds.dice.chance(0.45):
		var next: Species = wilds.pick(others)
		one.prey_id = next.id
		one.home = next.home
		one.marks["prey"] = wilds.universe.record("species_turns", 2, [one.id, wilds.planet.id, next.id, gone], [why], {"to": next.id, "after": gone})
	else:
		Wildlife.end(wilds.universe, one, "starved", 2, [why, one.marks["prey"]], gone)


func _lose_partner(wilds: Wilds, one: Species) -> void:
	var gone: int = one.partner_id
	var why: int = _why_gone(wilds, gone)
	one.partner_id = -1
	if wilds.dice.chance(0.5):
		Wildlife.end(wilds.universe, one, "partner", 2, [why, one.marks["pair"]], gone)
	else:
		one.numbers *= 0.5
		one.marks["low"] = wilds.universe.record("species_dwindles", 1, [one.id, wilds.planet.id, gone], [why, one.marks["pair"]], {"why": "partner"})
