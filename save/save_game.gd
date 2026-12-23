## Writes the universe to disk, reads it back, and keeps older copies.
## Anything unreadable is passed over for the next newest copy.
class_name SaveGame
extends RefCounted

const FORMAT: int = 1
const DAILY_KEPT: int = 3
const WEEKLY_KEPT: int = 4
const MARK: String = "EH1"
## Clocks get corrected. Being ahead by more than this many steps means the wall clock moved, not us.
const SLACK_STEPS: int = 3

var folder: String
## Copies that could not be read last time, by file name.
var skipped: Array[String] = []
## The wall-clock second at which the universe began. Steps due are counted from here, so nothing is
## lost to rounding between visits.
var _began: float = 0.0


func _init(where: String = "user://universe") -> void:
	folder = where
	DirAccess.make_dir_recursive_absolute(folder)


# --- What Game uses ---------------------------------------------------------

## Null when there is none.
func load_universe() -> Universe:
	return _open(read())


## False means nothing was written, and the last good save is untouched.
func save(universe: Universe) -> bool:
	if _began == 0.0:
		_anchor(universe)
	return write(_to_data(universe), Time.get_unix_time_from_system())


## Steps the universe is behind the wall clock. Ask while playing too: after a phone or a laptop
## has slept, this is what was missed.
func steps_due(universe: Universe) -> int:
	if universe.clock.is_waiting():
		return 0
	if _began == 0.0:
		_anchor(universe)
	var due: int = floori((Time.get_unix_time_from_system() - _began) / Clock.STEP_SECONDS) - universe.clock.step
	if due < -SLACK_STEPS:
		_anchor(universe)
	return maxi(0, due)


## Call when a new universe begins, or after running one ahead on purpose.
func start_from_now(universe: Universe) -> void:
	_anchor(universe)


# --- Copies that leave the game ---------------------------------------------

func to_text(universe: Universe) -> String:
	if _began == 0.0:
		_anchor(universe)
	return pack(_to_data(universe))


## Null when the text is not a whole save. Time since the copy was made counts as time away.
func from_text(text: String) -> Universe:
	return _open(unpack(text))


# --- Files ------------------------------------------------------------------

func _to_data(universe: Universe) -> Dictionary:
	return {
		"began": _began, "state": universe.save_state(),
		# Enough to build it again by Universe.replay, should the state ever be unreadable.
		"seed": universe.seed, "first": universe.first, "step": universe.clock.step, "rules": universe.rules_version,
		"life_from": universe.life_from,
	}


func _open(data: Dictionary) -> Universe:
	if data.is_empty():
		return null
	_began = data["began"]
	return Universe.restore(data["state"])


func _anchor(universe: Universe) -> void:
	_began = Time.get_unix_time_from_system() - universe.clock.seconds()


## False means nothing was kept, and the last good save is untouched.
func write(data: Dictionary, now: float) -> bool:
	var text: String = pack(data)
	if not _put(folder + "/now.save", text): return false
	var day: int = int(now / 86400.0)
	_keep_copy("day", day, DAILY_KEPT, text)
	_keep_copy("week", int(day / 7.0), WEEKLY_KEPT, text)
	return true


## The newest copy that is whole, or empty if there has never been one.
func read() -> Dictionary:
	skipped.clear()
	for path: String in copies():
		var data: Dictionary = unpack(FileAccess.get_file_as_string(path))
		if not data.is_empty(): return data
		skipped.append(path.get_file())
	return {}


## Every copy on disk, the one in use first, then newest to oldest.
func copies() -> Array[String]:
	var found: Array[String] = []
	## A crash between the two renames below can leave only these.
	for name: String in ["now.save", "now.save.new", "now.save.old"]:
		if FileAccess.file_exists(folder + "/" + name): found.append(folder + "/" + name)
	for kind: String in ["day", "week"]:
		var numbers: Array[int] = _numbers(kind)
		numbers.reverse()
		for n: int in numbers: found.append("%s/%s-%d.save" % [folder, kind, n])
	return found


## Text that can leave the game, as a file or pasted into a message.
## Values are stored exactly, since JSON would round the random state.
static func pack(data: Dictionary) -> String:
	var kept: Dictionary = data.duplicate()
	kept["format"] = FORMAT
	var body: String = Marshalls.raw_to_base64(var_to_bytes(kept).compress(FileAccess.COMPRESSION_DEFLATE))
	return MARK + "." + body.sha256_text().left(12) + "." + body


static func unpack(text: String) -> Dictionary:
	var parts: PackedStringArray = text.strip_edges().split(".")
	if parts.size() != 3 or parts[0] != MARK: return {}
	if parts[2].sha256_text().left(12) != parts[1]: return {}
	var raw: PackedByteArray = Marshalls.base64_to_raw(parts[2]).decompress_dynamic(64 << 20, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty(): return {}
	var data: Variant = bytes_to_var(raw)
	if data is Dictionary and int(data.get("format", 0)) == FORMAT: return data
	return {}


## The first save of each day and week is kept as it was.
func _keep_copy(kind: String, number: int, most: int, text: String) -> void:
	var path: String = "%s/%s-%d.save" % [folder, kind, number]
	if FileAccess.file_exists(path): return
	if not _put(path, text): return
	var numbers: Array[int] = _numbers(kind)
	while numbers.size() > most:
		DirAccess.remove_absolute("%s/%s-%d.save" % [folder, kind, numbers.pop_front()])


func _numbers(kind: String) -> Array[int]:
	var found: Array[int] = []
	for name: String in DirAccess.get_files_at(folder):
		if name.begins_with(kind + "-") and name.ends_with(".save"):
			found.append(int(name.trim_prefix(kind + "-").trim_suffix(".save")))
	found.sort()
	return found


## Written beside the old one first, so a crash halfway never costs both.
static func _put(path: String, text: String) -> bool:
	var file: FileAccess = FileAccess.open(path + ".new", FileAccess.WRITE)
	if file == null: return false
	file.store_string(text)
	var fine: bool = file.get_error() == OK
	file.close()
	if not fine or FileAccess.get_file_as_string(path + ".new") != text: return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".old"): DirAccess.remove_absolute(path + ".old")
		if DirAccess.rename_absolute(path, path + ".old") != OK: return false
	return DirAccess.rename_absolute(path + ".new", path) == OK
