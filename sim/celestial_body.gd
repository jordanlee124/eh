## What stars, planets, moons and comets share.
class_name CelestialBody
extends Stateful

## Never reused, so a log entry can point at a body that is gone.
var id: int = 0
## Given by the universe. Read the shown name with Universe.name_of(id), which knows about renaming.
var born_name: String = ""
## In Earth masses.
var mass: float = 0.0
## In Earth radii.
var radius: float = 0.0
## The body it circles, or -1.
var parent_id: int = -1
var born_step: int = 0
## Lets a view vary the look of each body without affecting the rules.
var look_seed: int = 0
var orbit: Orbit = Orbit.new()
## Empty in ordinary life. Set while falling or leaving.
var course: Course = null


func save_state() -> Dictionary:
	var state: Dictionary = super()
	state["course"] = course.save_state() if course else {}
	return state


func load_state(state: Dictionary) -> void:
	var rest: Dictionary = state.duplicate()
	var on_course: Dictionary = rest["course"]
	rest.erase("course")
	super(rest)
	course = null
	if not on_course.is_empty():
		course = Course.new()
		course.load_state(on_course)
