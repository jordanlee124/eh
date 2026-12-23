## Something that can happen once a system has settled. The Director chooses among these.
class_name StoryEvent
extends RefCounted


func name() -> String:
	return ""


## How fitting it is now. 0 means that what it needs is not true.
func fit(_universe: Universe) -> float:
	return 0.0


func happen(_universe: Universe) -> void:
	pass
