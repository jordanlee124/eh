## A fixed curve around a parent body, run at a calm, made-up speed.
class_name Orbit
extends Stateful

## From the parent: in AU for anything circling the star, in planet radii for moons.
var distance: float = 1.0
## 0 is a circle.
var stretch: float = 0.0
## Lean of the orbit, in turns. 0.25 is a right angle.
var lean: float = 0.0
## Which way it leans, and where its nearest point is, in turns.
var twist: float = 0.0
## Real seconds for one circuit.
var lap_seconds: float = 240.0
## Where on the circuit it was, in turns, at the real second below.
var phase: float = 0.0
var phase_second: float = 0.0


func phase_at(seconds: float) -> float:
	return fposmod(phase + (seconds - phase_second) / lap_seconds, 1.0)


## Changes the orbit without a visible jump along it.
func move_to(new_distance: float, new_lap: float, seconds: float) -> void:
	phase = phase_at(seconds)
	phase_second = seconds
	distance = new_distance
	lap_seconds = new_lap


## For pictures only: sines differ in the last digit between platforms, so no rule may read this.
func position_at(seconds: float) -> Vector3:
	var angle: float = phase_at(seconds) * TAU
	# Two turns of a series that is close enough to a true ellipse at these small stretches.
	var true_angle: float = angle + 2.0 * stretch * sin(angle)
	var reach: float = distance * (1.0 - stretch * stretch) / (1.0 + stretch * cos(true_angle))
	var flat: Vector3 = Vector3(cos(true_angle) * reach, 0.0, -sin(true_angle) * reach)
	return flat.rotated(Vector3.RIGHT, lean * TAU).rotated(Vector3.UP, twist * TAU)
