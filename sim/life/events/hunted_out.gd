## A hunter takes the last of a kind that never learned to hide.
class_name HuntedOut
extends WildEvent


func name() -> String:
	return "hunted_out"


func fit(wilds: Wilds) -> float:
	return 0.0 if _victims(wilds).is_empty() else 1.2


func happen(wilds: Wilds) -> void:
	var victim: Species = wilds.pick(_victims(wilds))
	var hunter: Species = wilds.hunter_of(victim)
	wilds.living.erase(victim)
	Wildlife.end(wilds.universe, victim, "hunted", 2, [hunter.marks["prey"]], hunter.id)


func _victims(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool: return wilds.hunter_of(one) != null and one.can_be_caught(wilds.hunter_of(one)))
