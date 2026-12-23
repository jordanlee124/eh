## A strike leaves a crater, and whatever lives cut off inside it goes its own way.
class_name CutOff
extends WildEvent


func name() -> String:
	return "cut_off"


func fit(wilds: Wilds) -> float:
	return 0.0 if not wilds.has_room() or wilds.fresh_strike() < 0 or _parents(wilds).is_empty() else 4.0


func happen(wilds: Wilds) -> void:
	var parent: Species = wilds.pick(_parents(wilds))
	var one: Species = wilds.child_of(parent)
	var gift: int = wilds.new_gift(one)
	if gift >= 0:
		one.gain(gift as Species.Gift)
	wilds.add(one, "cut_off", [wilds.fresh_strike(), parent.marks["born"]])


func _parents(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool:
		return not one.hunts() and one.home in [Species.Home.LAND, Species.Home.SHORE, Species.Home.SEA])
