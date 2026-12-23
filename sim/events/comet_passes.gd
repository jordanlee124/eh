class_name CometPasses
extends StoryEvent


func name() -> String:
	return "comet_passes"


func fit(_universe: Universe) -> float:
	return 0.9


func happen(universe: Universe) -> void:
	CourseRule.pass_comet(universe)
