## Saves must come back exactly, survive damage, and never cost the last good copy.
## godot --headless --path . --script res://tests/save_test.gd
extends SceneTree

const FOLDER: String = "user://save_test"

var _failures: int = 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	_empty()
	_check_universe()
	_empty()
	_check_damage()
	_empty()
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


func _check_universe() -> void:
	var saves: SaveGame = SaveGame.new(FOLDER)
	_expect(saves.load_universe() == null, "an empty folder held a universe")
	var universe: Universe = Universe.begin(7)
	universe.jump(1000)
	universe.rename(1, "Marrow")
	_expect(saves.steps_due(universe) == 0, "a fresh universe is already behind")
	_expect(saves.save(universe), "could not save")
	var later: SaveGame = SaveGame.new(FOLDER)
	var again: Universe = later.load_universe()
	_expect(again.digest() == universe.digest(), "a loaded universe differs")
	_expect(again.name_of(1) == "Marrow", "a name was lost")
	# Pretend the last visit was a day ago.
	later._began -= 86400.0
	var due: int = later.steps_due(again)
	_expect(absi(due - Clock.STEPS_PER_DAY) <= 1, "a day away is %d steps" % due)
	var catch_up: CatchUp = CatchUp.new(again, due)
	var frames: int = 1
	var started: int = Time.get_ticks_msec()
	while not catch_up.work():
		frames += 1
	print("a day away: %d ms over %d frames" % [Time.get_ticks_msec() - started, frames])
	universe.jump(due)
	_expect(again.digest() == universe.digest(), "catching up differs from having watched")
	_expect(catch_up.worth_telling() and catch_up.progress() == 1.0, "catching up stopped short")
	_expect(later.steps_due(again) <= 1, "still behind after catching up")
	# A clock that was wrong and got corrected must not freeze the universe.
	later._began += 1.0e6
	_expect(later.steps_due(again) == 0, "ran backwards")
	later._began -= Clock.STEP_SECONDS * 5.0
	_expect(later.steps_due(again) >= 4, "a corrected clock froze the universe")
	var copy: Universe = SaveGame.new(FOLDER).from_text(saves.to_text(universe) + "\n")
	_expect(copy != null and copy.digest() == universe.digest(), "a copy differs")
	_expect(saves.from_text("not a universe") == null, "nonsense was opened")
	print("one save is %d KB" % int(saves.to_text(universe).length() / 1024.0))


func _check_damage() -> void:
	var saves: SaveGame = SaveGame.new(FOLDER)
	var data: Dictionary = {}
	for day: int in 40:
		data["day"] = day
		saves.write(data, day * 86400.0 + 50.0)
	var daily: int = 0
	var weekly: int = 0
	for path: String in saves.copies():
		daily += 1 if path.get_file().begins_with("day") else 0
		weekly += 1 if path.get_file().begins_with("week") else 0
	_expect(daily == SaveGame.DAILY_KEPT and weekly == SaveGame.WEEKLY_KEPT, "kept %d daily and %d weekly copies" % [daily, weekly])
	_spoil("now.save")
	_spoil("now.save.old")
	_expect(saves.read().get("day") == 39 and saves.skipped.size() == 2, "damage was not passed over")
	saves.write(data, 40 * 86400.0)
	DirAccess.rename_absolute(FOLDER + "/now.save", FOLDER + "/now.save.old")
	_expect(saves.read().get("day") == 39, "a crash between renames cost the save")


func _spoil(name: String) -> void:
	var file: FileAccess = FileAccess.open(FOLDER + "/" + name, FileAccess.WRITE)
	file.store_string("EH1.000000000000.damaged")
	file.close()


func _empty() -> void:
	for name: String in DirAccess.get_files_at(FOLDER):
		DirAccess.remove_absolute(FOLDER + "/" + name)


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		printerr("WRONG: " + complaint)
