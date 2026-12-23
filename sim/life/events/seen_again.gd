## A kind that everyone took for lost turns up again.
class_name SeenAgain
extends WildEvent


func name() -> String:
	return "seen_again"


func fit(wilds: Wilds) -> float:
	return 0.0 if _hidden(wilds).is_empty() else 1.6


func happen(wilds: Wilds) -> void:
	var one: Species = wilds.pick(_hidden(wilds))
	var since: int = one.marks["hidden"]
	one.hidden = false
	one.numbers = 0.3
	one.marks.erase("hidden")
	wilds.living.append(one)
	wilds.universe.record("species_returns", 2, [one.id, wilds.planet.id], [since], {
		"away": wilds.now() - wilds.universe.chronicle.entry(since).step, "home": Species.home_word(one.home),
	})


func _hidden(wilds: Wilds) -> Array[Species]:
	return wilds.universe.species_of(wilds.planet.id, true).filter(func(one: Species) -> bool:
		return one.hidden and wilds.now() - wilds.universe.chronicle.entry(one.marks["hidden"]).step > 500)
