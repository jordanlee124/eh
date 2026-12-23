## Something learns to eat its neighbours.
class_name NewHunter
extends WildEvent


func name() -> String:
	return "new_hunter"


func fit(wilds: Wilds) -> float:
	return 0.0 if not wilds.has_room() or wilds.living.size() < 2 or _hunters(wilds) > 1 or _prey(wilds).is_empty() else 4.0


func happen(wilds: Wilds) -> void:
	var prey: Species = wilds.pick(_prey(wilds))
	var parent: Species = wilds.pick(_parents(wilds, prey))
	var one: Species = wilds.child_of(parent)
	one.food = Species.Food.HUNTS
	one.home = prey.home
	one.prey_id = prey.id
	# It keeps whatever lets it reach this prey.
	var gift: int = wilds.new_gift(one, [Species.Gift.HUGE, Species.Gift.SMALL, Species.Gift.WANDERS, Species.Gift.GLOWS, Species.Gift.WARM])
	if gift >= 0 and one.gifts.size() < Species.GIFTS_KEPT:
		one.gain(gift as Species.Gift)
	wilds.add(one, "hunter", [prey.marks["born"], parent.marks["born"]])


## Kinds with no hunter yet that some neighbour could learn to catch.
func _prey(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool:
		return not one.hunts() and wilds.hunter_of(one) == null and not _parents(wilds, one).is_empty())


func _parents(wilds: Wilds, prey: Species) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool: return one != prey and one.partner_id != prey.id and prey.can_be_caught(one))


func _hunters(wilds: Wilds) -> int:
	return wilds.living.filter(func(one: Species) -> bool: return one.hunts()).size()
