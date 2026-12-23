## Invents names for worlds and moons.
class_name Namer
extends RefCounted

const STARTS: Array[String] = ["Ma", "Or", "Vel", "Tu", "Is", "Kar", "Ne", "Sol", "Bri", "Ha", "Ume", "Dor", "Ly", "Pe", "Ash", "Cor", "Ti", "Wen", "Ro", "El", "Ga", "Qua", "Sen", "Ob"]
const MIDDLES: Array[String] = ["", "", "", "ra", "li", "no", "ve", "mi", "da", "the", "lu"]
const ENDS: Array[String] = ["row", "n", "th", "la", "ren", "ss", "mar", "ke", "dun", "ra", "lle", "vi", "m", "tha", "ne", "sk"]


static func name_for(universe_seed: int, body_id: int, taken: Array[String]) -> String:
	var dice: Dice = Dice.new(universe_seed ^ (body_id * 104729 + 17))
	var name: String = ""
	for attempt: int in 50:
		name = _one_of(dice, STARTS) + _one_of(dice, MIDDLES) + _one_of(dice, ENDS)
		if name.length() > 3 and not taken.has(name):
			break
	return name


static func _one_of(dice: Dice, parts: Array[String]) -> String:
	return parts[dice.whole(0, parts.size() - 1)]
