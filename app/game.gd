## Joins the rules, the picture, the log and the save, and keeps the universe level with the real clock.
class_name Game
extends Node

const VIEW_SCENE: String = "res://view/system_view.tscn"
const LOG_SCENE: String = "res://ui/log_panel.tscn"

var universe: Universe
## Real seconds since the universe began, for drawing.
var seconds: float = 0.0


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--digest"):
		_print_digests()
		return
	universe = Universe.begin(randi())
	seconds = universe.clock.seconds()


## Prints fingerprints of whole universes, to compare one platform with another.
func _print_digests() -> void:
	for number: int in [1, 5, 7, 104]:
		var one: Universe = Universe.begin(number, number == 1)
		var started: int = Time.get_ticks_msec()
		for at: int in [360, 8640, 51480]:
			one.jump(at)
			print("digest %d %d %s" % [number, one.clock.step, one.digest()])
		print("took %d ms" % (Time.get_ticks_msec() - started))
	get_tree().quit()
