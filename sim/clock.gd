## One clock for the whole universe. The era sets the speed, and the camera never does.
class_name Clock
extends Stateful

enum Era { CLOUD, DISC, COLLISIONS, SETTLED, EDGE }

## Real seconds in one step of the rules.
const STEP_SECONDS: float = 10.0
const STEPS_PER_DAY: int = 8640
## The step on which each era begins: 3 minutes, 15 minutes, 1 hour, then 7 days.
const ERA_STARTS: Array[int] = [0, 18, 90, 360, 60480]
## The year on which each era begins. The last one is the star's lifetime, so it is filled in per star.
const ERA_YEARS: Array[float] = [0.0, 1.0e6, 1.0e7, 1.0e8]

var step: int = 0
## Years this star lives before the edge of its death.
var lifetime: float = 1.0e10


func era() -> Era:
	for i: int in range(ERA_STARTS.size() - 1, 0, -1):
		if step >= ERA_STARTS[i]:
			return i as Era
	return Era.CLOUD


## How far through the current era, from 0 to 1.
func era_progress() -> float:
	var now: int = era()
	if now == Era.EDGE:
		return 1.0
	return float(step - ERA_STARTS[now]) / float(ERA_STARTS[now + 1] - ERA_STARTS[now])


func year() -> float:
	var now: int = era()
	if now == Era.EDGE:
		return lifetime
	var from: float = ERA_YEARS[now]
	var to: float = lifetime if now == Era.SETTLED else ERA_YEARS[now + 1]
	return from + (to - from) * era_progress()


## Real seconds since the universe began, at the start of the current step.
func seconds() -> float:
	return float(step) * STEP_SECONDS


## At the edge of the star's death the universe waits. Star death itself is a later phase.
func is_waiting() -> bool:
	return step >= ERA_STARTS[Era.EDGE]
