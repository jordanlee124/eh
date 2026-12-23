## Two kinds come to need each other.
class_name PairsUp
extends WildEvent


func name() -> String:
	return "pairs_up"


func fit(wilds: Wilds) -> float:
	return 0.0 if _choices(wilds).is_empty() else 1.2


func happen(wilds: Wilds) -> void:
	var choices: Array[Dictionary] = _choices(wilds)
	var choice: Dictionary = choices[wilds.dice.whole(0, choices.size() - 1)]
	var guest: Species = choice["guest"]
	var host: Species = choice["host"]
	guest.partner_id = host.id
	guest.marks["pair"] = wilds.universe.record("species_pairs", 2, [guest.id, wilds.planet.id, host.id], [host.marks["gift"], guest.marks["home"]], {"how": choice["how"]})


func _choices(wilds: Wilds) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for guest: Species in wilds.living:
		if guest.partner_id >= 0 or guest.hunts():
			continue
		for host: Species in wilds.neighbours(guest):
			if host.partner_id == guest.id or host.hunts():
				continue
			if host.has(Species.Gift.BUILDS):
				found.append({"guest": guest, "host": host, "how": "lodges"})
			elif host.has(Species.Gift.HUGE) and guest.has(Species.Gift.SMALL):
				found.append({"guest": guest, "host": host, "how": "cleans"})
			elif host.has(Species.Gift.WANDERS) and not guest.has(Species.Gift.HUGE):
				found.append({"guest": guest, "host": host, "how": "follows"})
	return found
