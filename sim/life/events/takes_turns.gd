## Two kinds that want the same food find a way for both to have it.
class_name TakesTurns
extends WildEvent


func name() -> String:
	return "takes_turns"


func fit(wilds: Wilds) -> float:
	return 0.0 if wilds.rivals().is_empty() else 1.0


func happen(wilds: Wilds) -> void:
	var pairs: Array[Array] = wilds.rivals()
	var pair: Array = pairs[wilds.dice.whole(0, pairs.size() - 1)]
	var older: Species = pair[0]
	var newer: Species = pair[1]
	older.at_peace_with.append(newer.id)
	newer.at_peace_with.append(older.id)
	wilds.universe.record("species_pairs", 2, [newer.id, wilds.planet.id, older.id], [newer.marks["home"], older.marks["home"]], {"how": "shares"})
