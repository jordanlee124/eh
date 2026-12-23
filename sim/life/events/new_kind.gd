## A new kind splits from an old one, or takes a place that another left empty.
class_name NewKind
extends WildEvent


func name() -> String:
	return "new_kind"


func fit(wilds: Wilds) -> float:
	if wilds.living.is_empty():
		return 50.0
	if not wilds.has_room() or _parents(wilds).is_empty():
		return 0.0
	var wanted: float = [0.0, 6.0, 3.0, 2.0, 1.4, 1.0][wilds.living.size()]
	for parent: Species in _parents(wilds):
		if not _open_ways(wilds, parent).is_empty():
			return wanted
	return wanted * 0.4


func happen(wilds: Wilds) -> void:
	if wilds.living.is_empty():
		_first(wilds)
		return
	var parent: Species = wilds.pick(_parents(wilds))
	var one: Species = wilds.child_of(parent)
	var how: String = "split"
	var causes: Array[int] = [parent.marks["born"]]
	var other: int = -1
	for home: int in wilds.ways_from(parent.home):
		var emptied: int = wilds.emptied(home)
		if emptied >= 0:
			one.home = home as Species.Home
			how = "heir"
			causes.push_front(emptied)
			other = wilds.universe.chronicle.entry(emptied).body_ids[0]
			break
	var ways: Array[int] = _open_ways(wilds, parent)
	if how == "split" and not ways.is_empty():
		one.home = ways[wilds.dice.whole(0, ways.size() - 1)] as Species.Home
	var gift: int = wilds.new_gift(one)
	if gift >= 0:
		one.gain(gift as Species.Gift)
	if wilds.dice.chance(0.35):
		one.shape = wilds.dice.whole(0, Species.Shape.size() - 1) as Species.Shape
	wilds.add(one, how, causes, other)


func _first(wilds: Wilds) -> void:
	var one: Species = Species.new()
	one.home = Species.Home.SHORE if wilds.dice.chance(0.4) else Species.Home.SEA
	if wilds.planet.surface == Planet.Surface.FROZEN:
		one.home = Species.Home.DEEP
	one.shape = wilds.dice.whole(0, Species.Shape.size() - 1) as Species.Shape
	one.gain(wilds.new_gift(one) as Species.Gift)
	one.numbers = 0.6
	wilds.add(one, "first", [wilds.planet.marks.get("animals", -1)])


## Homes within its reach that nothing followed lives in.
func _open_ways(wilds: Wilds, parent: Species) -> Array[int]:
	return wilds.ways_from(parent.home).filter(func(home: int) -> bool:
		return not wilds.living.any(func(one: Species) -> bool: return one.home == home))


func _parents(wilds: Wilds) -> Array[Species]:
	return wilds.living.filter(func(one: Species) -> bool: return not one.hunts() and one.numbers > 0.25)
