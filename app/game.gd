## Joins the rules, the picture, the log and the save, and keeps the universe level with the real clock.
class_name Game
extends Node

const VIEW_SCENE: PackedScene = preload("res://view/system_view.tscn")
const PANEL_SCENE: PackedScene = preload("res://ui/log_panel.tscn")
const SAVE_SECONDS: float = 60.0
## Being further behind than this means the machine slept, so catch up without showing each step.
const SLEPT_STEPS: int = 3

var universe: Universe
var saves: SaveGame
var view: SystemView
var panel: LogPanel

var _since_step: float = 0.0
var _since_save: float = 0.0
var _catching_up: bool = false


func _ready() -> void:
	if OS.get_cmdline_user_args().has("--digest"):
		_print_digests()
		return
	saves = SaveGame.new()
	view = VIEW_SCENE.instantiate()
	add_child(view)
	var layer: CanvasLayer = CanvasLayer.new()
	add_child(layer)
	panel = PANEL_SCENE.instantiate()
	panel.save_game = saves
	layer.add_child(panel)
	view.body_tapped.connect(panel.select)
	panel.body_chosen.connect(view.focus_on)
	panel.covered.connect(view.set_covered)
	panel.universe_opened.connect(_switch_to)
	var kept: Universe = _asked_for()
	if kept == null:
		kept = saves.load_universe()
	if kept == null:
		kept = Universe.begin(_new_seed())
		saves.start_from_now(kept)
	_switch_to(kept)


func _process(delta: float) -> void:
	if universe == null:
		return
	if not _catching_up:
		_keep_time(delta)
	view.draw_at(universe.clock.seconds() + clampf(_since_step, 0.0, Clock.STEP_SECONDS))


func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
		_save()


func _keep_time(delta: float) -> void:
	_since_step += delta
	var due: int = saves.steps_due(universe)
	if due > SLEPT_STEPS:
		_catch_up()
		return
	for i: int in due:
		universe.step()
		_since_step = maxf(0.0, _since_step - Clock.STEP_SECONDS)
	_since_save += delta
	if _since_save > SAVE_SECONDS:
		_save()


func _switch_to(other: Universe) -> void:
	universe = other
	_since_step = 0.0
	view.show_universe(universe)
	panel.show_universe(universe)
	_catch_up()


## Works out what was missed, a little each frame, then tells it.
func _catch_up() -> void:
	_catching_up = true
	var owner_of_run: Universe = universe
	var missed: CatchUp = CatchUp.new(universe, saves.steps_due(universe))
	while not missed.work():
		panel.show_progress(missed.progress())
		await get_tree().process_frame
		if universe != owner_of_run:
			return
	panel.show_progress(1.0)
	_since_step = 0.0
	_catching_up = false
	if missed.worth_telling():
		panel.show_away(universe, missed.from_step)
	_save()


## Never in the middle of catching up, when the universe is only part of the way there.
func _save() -> void:
	if universe and not _catching_up:
		_since_save = 0.0
		saves.save(universe)


## For trying things out: "--try 42 5000" starts universe 42 at step 5000, in place of the one saved.
func _asked_for() -> Universe:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var at: int = options.find("--try")
	if at < 0 or options.size() < at + 3:
		return null
	saves = SaveGame.new("user://trial")
	panel.save_game = saves
	var asked: Universe = Universe.begin(int(options[at + 1]))
	asked.jump(int(options[at + 2]))
	saves.start_from_now(asked)
	return asked


func _new_seed() -> int:
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.randomize()
	return random.randi()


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
