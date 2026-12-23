## Two kinds want the same food in the same place, and there is only enough for one.
class_name CrowdedOut
extends WildEvent

const LONG_ENOUGH: int = 500


func name() -> String:
	return "crowded_out"


func fit(wilds: Wilds) -> float:
	return 0.0 if _settled_rivals(wilds).is_empty() else 0.4 + 0.25 * wilds.living.size()


func happen(wilds: Wilds) -> void:
	var pairs: Array[Array] = _settled_rivals(wilds)
	var pair: Array = pairs[wilds.dice.whole(0, pairs.size() - 1)]
	var weaker: Species = pair[0]
	var stronger: Species = pair[1]
	if weaker.numbers + 0.1 * weaker.gifts.size() > stronger.numbers + 0.1 * stronger.gifts.size():
		weaker = pair[1]
		stronger = pair[0]
	var by: String = "crowded"
	# Being replaced by its own children is a different sort of end.
	if stronger.parent_id == weaker.id:
		by = "changed"
	wilds.living.erase(weaker)
	Wildlife.end(wilds.universe, weaker, by, 2, [stronger.marks["home"]], stronger.id)
	stronger.numbers = minf(1.0, stronger.numbers + 0.3)


## It takes a while for one to lose.
func _settled_rivals(wilds: Wilds) -> Array[Array]:
	return wilds.rivals().filter(func(pair: Array) -> bool:
		return wilds.now() - (pair[1] as Species).born_step > LONG_ENOUGH)
