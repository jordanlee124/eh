## A kind changes to meet whatever is pressing on it.
class_name Hardens
extends WildEvent


func name() -> String:
	return "hardens"


func fit(wilds: Wilds) -> float:
	return 0.0 if _choices(wilds).is_empty() else 2.0


func happen(wilds: Wilds) -> void:
	var choices: Array[Dictionary] = _choices(wilds)
	var choice: Dictionary = choices[wilds.dice.whole(0, choices.size() - 1)]
	var one: Species = choice["who"]
	var gift: int = wilds.new_gift(one, choice["gifts"])
	one.gain(gift as Species.Gift)
	var hunter: Species = wilds.hunter_of(one) if choice["why"] == "hunted" else null
	var ids: Array[int] = [one.id, wilds.planet.id]
	if hunter:
		ids.append(hunter.id)
	one.marks["gift"] = wilds.universe.record("species_changes", 2, ids, [choice["cause"]], {"gift": Species.gift_word(gift), "why": choice["why"]})


func _choices(wilds: Wilds) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for one: Species in wilds.living:
		var hunter: Species = wilds.hunter_of(one)
		if hunter and one.can_be_caught(hunter):
			_offer(wilds, found, one, "hunted", Species.DEFENCES.filter(func(gift: Species.Gift) -> bool: return gift == Species.Gift.ARMOUR or not hunter.has(gift)), hunter.marks["prey"])
		if wilds.is_cold() and not one.has(Species.Gift.WARM) and not one.has(Species.Gift.SLEEPS):
			_offer(wilds, found, one, "cold", [Species.Gift.WARM, Species.Gift.SLEEPS], wilds.cold_since())
		if one.home == Species.Home.DEEP and not one.has(Species.Gift.GLOWS):
			_offer(wilds, found, one, "dark", [Species.Gift.GLOWS], one.marks["home"])
		var opened: int = wilds.latest("land_changes", {"form": "grassland"})
		if one.home == Species.Home.LAND and opened >= 0:
			_offer(wilds, found, one, "grass", [Species.Gift.WANDERS, Species.Gift.HUGE], opened)
		if one.numbers < 0.3 and one.marks.has("low"):
			_offer(wilds, found, one, "hunger", [Species.Gift.SMALL, Species.Gift.WANDERS], one.marks["low"])
		var gone: int = _giant_gone(wilds, one)
		if gone >= 0 and not hunter:
			_offer(wilds, found, one, "room", [Species.Gift.HUGE], gone)
	return found


func _offer(wilds: Wilds, found: Array[Dictionary], one: Species, why: String, gifts: Array, cause: int) -> void:
	if wilds.new_gift(one, gifts) >= 0:
		found.append({"who": one, "why": why, "gifts": gifts, "cause": cause})


## The end of whatever else lived here, when it left this kind alone in its home. Or -1.
func _giant_gone(wilds: Wilds, one: Species) -> int:
	if not wilds.neighbours(one).is_empty():
		return -1
	return wilds.latest("species_ends", {"home": Species.home_word(one.home)})
