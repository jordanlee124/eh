class_name ScreenKeeper
extends CanvasLayer
## Always-on mode: keeps the screen awake and cool, dims it at night, and says when to hide words.

signal resting_changed(resting: bool) ## true once nobody has touched it for a while

const REST_SECONDS := 10.0
const FRAMES := 30

var night_dim: bool = true
var night_from: int = 22 ## hour of the day, 0 to 23
var night_to: int = 7
var night_level: float = 0.35 ## brightness left at night, 0 to 1
var resting: bool = false

var _idle: float = 0.0
var _shade: ColorRect = ColorRect.new()
var _level: float = -1.0
var _awake: bool = false


func _ready() -> void:
	layer = 100
	Engine.max_fps = FRAMES
	_shade.color = Color(0, 0, 0, 0)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	stay_awake(true)


func stay_awake(on: bool) -> void:
	DisplayServer.screen_set_keep_on(on)
	_awake = on
	if on:
		_ask_browser()


## Godot's web version can't keep a phone awake by itself, so ask the browser.
## Browsers drop the promise whenever the page is hidden, so it is asked for again.
func _ask_browser() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("""
		(function () {
			if (!('wakeLock' in navigator) || (window.__wake && !window.__wake.released)) return;
			navigator.wakeLock.request('screen').then(function (l) { window.__wake = l; }).catch(function () {});
		})();
	""", true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_IN and _awake:
		_ask_browser()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.relative.length() < 1.0:
		return
	_idle = 0.0
	if event is InputEventScreenTouch and event.pressed and _awake:
		_ask_browser() # some browsers only agree right after a touch
	if resting:
		_set_resting(false)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F:
		toggle_fullscreen()


func toggle_fullscreen() -> void:
	var full: bool = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _process(delta: float) -> void:
	_idle += delta
	if not resting and _idle > REST_SECONDS:
		_set_resting(true)
	var now: Dictionary = Time.get_time_dict_from_system()
	var wanted: float = night_level if night_dim and is_night(now.hour) else 1.0
	# A touch at night brings it halfway back, enough to read by.
	if wanted < 1.0 and not resting:
		wanted = lerpf(wanted, 1.0, 0.5)
	_level = wanted if _level < 0.0 else move_toward(_level, wanted, delta / (2.0 if not resting else 20.0))
	_shade.color.a = 1.0 - _level
	_shade.visible = _level < 0.999


func is_night(hour: int) -> bool:
	if night_from == night_to:
		return false
	if night_from < night_to:
		return hour >= night_from and hour < night_to
	return hour >= night_from or hour < night_to


func _set_resting(on: bool) -> void:
	resting = on
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if on else Input.MOUSE_MODE_VISIBLE
	resting_changed.emit(on)
