## A kind leaves the place it began for another.
class_name MovesHome
extends WildEvent


func name() -> String:
	return "moves_home"


func fit(wilds: Wilds) -> float:
	return 0.0 if _choices(wilds).is_empty() else 0.9


func happen(wilds: Wilds) -> void:
	var choices: Array[Dictionary] = _choices(wilds)
	var choice: Dictionary = choices[wilds.dice.whole(0, choices.size() - 1)]
	var one: Species = choice["who"]
	var from: String = Species.home_word(one.home)
	one.home = choice["to"]
	var ids: Array[int] = [one.id, wilds.planet.id]
	if choice["other"] >= 0:
		ids.append(choice["other"])
	one.marks["home"] = wilds.universe.record("species_moves", 2, ids, [choice["cause"]], {
		"from": from, "to": Species.home_word(one.home), "why": choice["why"],
	})


func _choices(wilds: Wilds) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for one: Species in wilds.living:
		if one.hunts() or one.partner_id >= 0 or _is_host(wilds, one) or wilds.now() - wilds.universe.chronicle.entry(one.marks["home"]).step < 600:
			continue
		var hunter: Species = wilds.hunter_of(one)
		var rivals: Array[Species] = wilds.neighbours(one).filter(func(other: Species) -> bool: return not other.hunts() and not one.at_peace_with.has(other.id))
		if one.home == Species.Home.ICE:
			var thaw: int = maxi(wilds.latest("world_thaws"), wilds.latest("ice_retreats"))
			if thaw >= 0:
				found.append({"who": one, "to": Species.Home.SEA, "other": -1, "why": "thaw", "cause": thaw})
			continue
		for to: int in wilds.ways_from(one.home):
			var way: Dictionary = {"who": one, "to": to as Species.Home, "other": -1}
			var emptied: int = wilds.emptied(to)
			if to == Species.Home.ICE:
				way.merge({"why": "ice", "cause": wilds.cold_since()})
			elif emptied >= 0:
				way.merge({"why": "empty", "cause": emptied}, true)
				way["other"] = wilds.universe.chronicle.entry(emptied).body_ids[0]
			elif hunter:
				way.merge({"why": "hunted", "cause": hunter.marks["prey"]}, true)
				way["other"] = hunter.id
			elif not rivals.is_empty():
				way.merge({"why": "crowded", "cause": rivals[0].marks["home"]}, true)
				way["other"] = rivals[0].id
			else:
				continue
			found.append(way)
	return found


func _is_host(wilds: Wilds, one: Species) -> bool:
	return wilds.living.any(func(other: Species) -> bool: return other.partner_id == one.id)
