## With its hunter gone, a kind spreads everywhere. Later there is nothing left for it to eat.
class_name EatsTooMuch
extends WildEvent


func name() -> String:
	return "eats_too_much"


func fit(wilds: Wilds) -> float:
	return 0.0 if _freed(wilds).is_empty() and _swarming(wilds).is_empty() else 3.0


func happen(wilds: Wilds) -> void:
	var swarming: Array[Species] = _swarming(wilds)
	if not swarming.is_empty():
		var one: Species = wilds.pick(swarming)
		var spread: int = one.marks["spread"]
		one.marks.erase("spread")
		one.numbers = 0.12
		one.marks["low"] = wilds.universe.record("species_dwindles", 2, [one.id, wilds.planet.id], [spread], {"why": "hunger", "home": Species.home_word(one.home)})
		return
	var freed: Species = wilds.pick(_freed(wilds))
	var end: int = _hunter_gone(wilds, freed)
	var hunter: int = wilds.universe.chronicle.entry(end).body_ids[0]
	freed.numbers = 1.0
	freed.marks["spread"] = wilds.universe.record("species_spreads", 2, [freed.id, wilds.planet.id, hunter], [end], {"without": hunter, "home": Species.home_word(freed.home)})


func _swarming(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool: return one.marks.has("spread"))


func _freed(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool: return not one.hunts() and _hunter_gone(wilds, one) >= 0)


## The fresh end of whatever lived on this kind, or -1.
func _hunter_gone(wilds: Wilds, one: Species) -> int:
	var entries: Array[LogEntry] = wilds.universe.chronicle.entries
	for i: int in range(entries.size() - 1, -1, -1):
		var entry: LogEntry = entries[i]
		if wilds.now() - entry.step > Wilds.FRESH:
			break
		if entry.kind == "species_spreads" and entry.body_ids[0] == one.id:
			break
		if entry.kind == "species_ends" and entry.facts["prey"] == one.id:
			return entry.id
	return -1
