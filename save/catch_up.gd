## Runs the steps missed while the game was closed, in short bursts so that the screen never freezes.
##
##     var catch_up: CatchUp = CatchUp.new(universe, save_game.steps_due(universe))
##     while not catch_up.work():
##         await get_tree().process_frame
class_name CatchUp
extends RefCounted

## Fewer than this is a blink, and isn't worth a "while you were away".
const WORTH_TELLING: int = 30
const SLICE: int = 40
const BURST_MSEC: int = 20

var universe: Universe
var from_step: int = 0
var goal: int = 0


func _init(of: Universe, steps: int) -> void:
	universe = of
	from_step = of.clock.step
	goal = from_step + steps


## One frame's worth. True when it has arrived, and the universe has sent "jumped".
func work() -> bool:
	var until: int = Time.get_ticks_msec() + BURST_MSEC
	while universe.clock.step < goal and not universe.clock.is_waiting():
		if Time.get_ticks_msec() >= until:
			return false
		universe.jump(mini(SLICE, goal - universe.clock.step), false)
	universe.jump(0)
	return true


## 0 to 1.
func progress() -> float:
	return 1.0 if goal == from_step else float(universe.clock.step - from_step) / float(goal - from_step)


func worth_telling() -> bool:
	return universe.clock.step - from_step >= WORTH_TELLING
