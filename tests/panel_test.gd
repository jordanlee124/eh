## Taps through every page of the panel, wide and phone-shaped, and keeps a picture of each.
## Needs a screen: xvfb-run godot --path . --rendering-driver opengl3 --script res://tests/panel_test.gd -- [folder for pictures]
extends SceneTree

const FOLDER: String = "user://panel_test"

var _failures: int = 0
var _panel: LogPanel
var _universe: Universe
var _chosen: Array[int] = []
var _covered: Vector2 = Vector2.ZERO
var _pictures: String = ""


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	_pictures = options[0] if options.size() > 0 else ""
	_play.call_deferred()


func _play() -> void:
	for shape: Vector2i in [Vector2i(1280, 720), Vector2i(390, 844)]:
		root.size = shape
		var name: String = "wide" if shape.x > shape.y else "phone"
		await _old_universe(name)
		await _living_world(name)
		await _pages(name)
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


## A universe from before there was life asks once, and changes only on a yes.
func _old_universe(shape: String) -> void:
	DirAccess.remove_absolute(LogPanel.ASKED_FILE)
	_universe = Universe.restore(SaveGame.unpack(FileAccess.get_file_as_string("res://tests/fixtures/phase_one_5.save"))["state"])
	_panel = load("res://ui/log_panel.tscn").instantiate()
	_panel.save_game = SaveGame.new(FOLDER)
	root.add_child(_panel)
	_panel.show_universe(_universe)
	_panel.show_progress(1.0)
	await _picture(shape + "-0-asks")
	await _press("Leave it as it is")
	_expect(_universe.life_from < 0 and not _panel._sheet.visible, "a no was not taken")
	_panel.show_progress(1.0)
	_expect(not _panel._sheet.visible, "it asked twice")
	await _press("Log")
	await _press("Let life in")
	_expect(_universe.life_from < 0, "life came in before the yes")
	await _press("Let life in")
	_expect(_universe.life_from == _universe.clock.step + 1, "a yes was not taken")
	_expect(_panel.save_game.load_universe().life_from >= 0, "the yes was not saved")
	_panel.queue_free()
	await process_frame


## A world with creatures: its parts, and a creature's own story.
func _living_world(shape: String) -> void:
	_chosen.clear()
	_universe = Universe.begin(5)
	_universe.jump(36000)
	_panel = load("res://ui/log_panel.tscn").instantiate()
	_panel.save_game = SaveGame.new(FOLDER)
	_panel.body_chosen.connect(func(id: int) -> void: _chosen.append(id))
	root.add_child(_panel)
	_panel.show_universe(_universe)
	_panel.show_away(_universe, 30000)
	await _picture(shape + "-10-away-living")
	var creature: Species = _universe.species[-1]
	_panel.select(creature.planet_id)
	await _picture(shape + "-11-living-world")
	await _press("What lives there")
	await _picture(shape + "-12-life")
	_panel._sheet.followed.emit(str(creature.id))
	_expect(_chosen[-1] == creature.planet_id, "a creature's name did not lead to its world")
	await _picture(shape + "-13-creature")
	await _press("Back")
	await _press("Back")
	await _press("Its seas")
	await _picture(shape + "-14-seas")
	_panel.queue_free()
	await process_frame


func _pages(shape: String) -> void:
	_chosen.clear()
	_universe = Universe.begin(5)
	_universe.jump(370)
	_panel = load("res://ui/log_panel.tscn").instantiate()
	_panel.save_game = SaveGame.new(FOLDER)
	_panel.body_chosen.connect(func(id: int) -> void: _chosen.append(id))
	_panel.covered.connect(func(right: float, bottom: float) -> void: _covered = Vector2(right, bottom))
	root.add_child(_panel)
	_panel.show_universe(_universe)
	await _picture(shape + "-1-resting")

	await _press("Comet")
	await _picture(shape + "-2-comet")
	_expect((_covered.x > 0.2 and _covered.y == 0.0) if shape == "wide" else (_covered.x == 0.0 and _covered.y > 0.4), "the picture was not told what the sheet covers")
	await _press("Send it here")
	_expect(_universe.nudges.size() == 1, "no comet was sent")
	_expect(_chosen.size() == 1, "the camera was not told")
	await _picture(shape + "-3-sent")
	for i: int in 10:
		_universe.step()
	_expect(_text(_panel).contains("our comet"), "no news of the comet landing")
	_expect(_panel._date.get_global_rect().end.x < _panel._comet_button.position.x, "the date runs under the comet button")
	await _press("Comet")
	_expect(_text(_panel).contains("What yours have done"), "the comet page forgot the last one")
	await _picture(shape + "-4-landed")

	var from: int = _universe.clock.step
	_universe.jump(9000)
	_panel.show_away(_universe, from)
	await _picture(shape + "-5-away")
	await _press("Why?")
	await _picture(shape + "-6-why")
	await _press("Log")
	await _picture(shape + "-7-log")

	var world: int = _universe.plan.cradle_id
	_panel.select(world)
	await _picture(shape + "-8-story")
	await _press("The whole story")
	await _press("Rename")
	var line: LineEdit = _find(_panel, func(one: Node) -> bool: return one is LineEdit) as LineEdit
	line.text = "Mar[row]"
	await _picture(shape + "-9-rename")
	await _press("Keep this name")
	_expect(_universe.name_of(world) == "Marrow", "the name was not kept")
	_expect(_text(_panel).contains("Marrow"), "the story still has the old name")
	var before: int = _chosen.size()
	_panel._sheet.followed.emit(str(_universe.star.id))
	_expect(_chosen.size() == before + 1, "following a name did not move the camera")
	await _press("Back")
	_expect(_chosen[-1] == world, "Back went somewhere else")
	await _press("Close")
	_expect(not _panel._sheet.visible, "Close did not close")
	_expect(_covered == Vector2.ZERO, "the picture still thinks it is covered")
	_expect(_panel.save_game.load_universe().name_of(world) == "Marrow", "the name was not saved")
	_panel.queue_free()
	await process_frame


## Presses with real mouse events, so that anything lying on top of a button is caught.
func _press(words: String) -> void:
	var button: Button = _find(_panel, func(one: Node) -> bool:
		return one is Button and (one as Button).is_visible_in_tree() and (one as Button).text.begins_with(words)) as Button
	if button == null:
		_expect(false, "no button says " + words)
		return
	var sheet: Sheet = _panel._sheet
	if sheet.is_ancestor_of(button):
		for i: int in 60:
			if button.get_global_rect().end.y <= sheet.get_global_rect().end.y - 10.0:
				break
			sheet._slide(60.0)
			await process_frame
	var at: Vector2 = root.get_final_transform() * button.get_global_rect().get_center()
	for down: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = down
		click.position = at
		click.global_position = at
		Input.parse_input_event(click)
		await process_frame
		await process_frame


func _picture(name: String) -> void:
	for i: int in 4:
		await process_frame
	_expect(not _panel._sheet.visible or _panel._sheet.get_global_rect().end.y <= root.get_visible_rect().size.y + 1.0, name + ": the sheet runs off the screen")
	if _pictures != "":
		root.get_texture().get_image().save_png(_pictures.path_join(name + ".png"))


func _find(from: Node, fits: Callable) -> Node:
	for one: Node in from.get_children():
		if not one.is_queued_for_deletion():
			var found: Node = one if fits.call(one) else _find(one, fits)
			if found:
				return found
	return null


func _text(from: Node) -> String:
	var words: String = ""
	if from is RichTextLabel:
		words += (from as RichTextLabel).get_parsed_text() + "\n"
	elif from is Label or from is Button:
		words += str(from.get("text")) + "\n"
	for one: Node in from.get_children():
		words += _text(one)
	return words


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		printerr("WRONG: " + complaint)
