## A body that has left its orbit: it is falling toward another body, or leaving for good.
class_name Course
extends Stateful

enum End { STRIKE, LEAVE }

var end: End = End.STRIKE
## The body it will hit, or the one that flung it (-1 for none).
var target_id: int = -1
var from_step: int = 0
var to_step: int = 0
## Leaving bodies, and comets arriving from the dark, use this heading, in turns, and distance in AU.
var heading: float = 0.0
var climb: float = 0.0
var far: float = 60.0
## True when it starts from the dark and not from an orbit.
var from_dark: bool = false


func progress_at(seconds: float) -> float:
	var from: float = float(from_step) * Clock.STEP_SECONDS
	var to: float = float(to_step) * Clock.STEP_SECONDS
	return clampf((seconds - from) / maxf(to - from, 0.001), 0.0, 1.0)


## For pictures only.
func dark_point() -> Vector3:
	return Vector3(cos(heading * TAU), climb, -sin(heading * TAU)) * far
