## Names a kind of animal after what sets it apart, so that the name already says something.
class_name SpeciesNamer
extends RefCounted

const GIFTS: Array[Array] = [
	["Winter", "Still", "Long", "Slow"], ["Under", "Root", "Mud", "Hollow"], ["Plate", "Stone", "Iron", "Shield"],
	["Ember", "Down", "Warm", "Fur"], ["Thimble", "Mote", "Seed", "Pin"], ["Hill", "Great", "Tower", "Thunder"],
	["Far", "Road", "Tide", "Wind"], ["Wall", "Nest", "Weaver", "Mound"], ["Lantern", "Moon", "Star", "Pale"],
]
const SHAPES: Array[Array] = [
	["striders", "walkers", "steppers", "hoppers"], ["backs", "shells", "domes", "creepers"], ["bells", "drifters", "veils", "floats"],
	["ribbons", "eels", "tails", "coils"], ["wings", "kites", "gliders", "sails"], ["quills", "thorns", "combs", "crests"],
]
const HUNTERS: Array[String] = ["jaws", "snatchers", "stalkers", "hooks", "grins", "claws"]


static func name_for(universe_seed: int, species: Species, taken: Array[String]) -> String:
	var dice: Dice = Dice.new(universe_seed ^ (species.id * 104729 + 31))
	var name: String = ""
	for attempt: int in 50:
		var first: Array = GIFTS[species.gifts[-1]]
		# After many of one sort, borrow from another rather than repeat.
		if attempt > 24:
			first = GIFTS[dice.whole(0, GIFTS.size() - 1)]
		var last: Array = SHAPES[species.shape]
		if species.hunts() and dice.chance(0.7):
			last = HUNTERS
		name = first[dice.whole(0, first.size() - 1)] + last[dice.whole(0, last.size() - 1)]
		if not taken.has(name):
			break
	return name
