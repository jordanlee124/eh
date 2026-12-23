## Something learns to eat its neighbours.
class_name NewHunter
extends WildEvent


func name() -> String:
	return "new_hunter"


func fit(wilds: Wilds) -> float:
	return 0.0 if not wilds.has_room() or wilds.living.size() < 2 or _hunters(wilds) > 1 or _prey(wilds).is_empty() else 4.0


func happen(wilds: Wilds) -> void:
	var prey: Species = wilds.pick(_prey(wilds))
	var parents: Array[Species] = wilds.living.filter(func(one: Species) -> bool: return one != prey)
	var parent: Species = wilds.pick(parents)
	var one: Species = wilds.child_of(parent)
	one.food = Species.Food.HUNTS
	one.home = prey.home
	one.prey_id = prey.id
	var gift: int = wilds.new_gift(one, [Species.Gift.HUGE, Species.Gift.SMALL, Species.Gift.WANDERS, Species.Gift.GLOWS, Species.Gift.WARM])
	if gift >= 0:
		one.gain(gift as Species.Gift)
	wilds.add(one, "hunter", [prey.marks["born"], parent.marks["born"]])


## Kinds with nothing to stop a hunter and no hunter yet.
func _prey(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool:
		return not one.hunts() and one.can_be_caught() and wilds.hunter_of(one) == null)


func _hunters(wilds: Wilds) -> int:
	return wilds.living.filter(func(one: Species) -> bool: return one.hunts()).size()
