## Something that can happen among the animals of one world. SpeciesRule chooses among these.
class_name WildEvent
extends RefCounted


func name() -> String:
	return ""


## How fitting it is now. 0 means that what it needs is not true.
func fit(_wilds: Wilds) -> float:
	return 0.0


func happen(_wilds: Wilds) -> void:
	pass
