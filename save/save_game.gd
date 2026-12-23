class_name SaveGame extends RefCounted
## Writes a universe to disk, reads it back, and keeps older copies.
## A save is a plain Dictionary. Anything unreadable is skipped for the next newest copy.

const FORMAT := 1
const DAILY_KEPT := 3
const WEEKLY_KEPT := 4
const MARK := "EH1."

var folder: String
var skipped: Array[String] = []        ## copies that could not be read, for the player to be told

func _init(where := "user://universe") -> void:
	folder = where
	DirAccess.make_dir_recursive_absolute(folder)

## False means nothing was kept, and the last good save is untouched.
func write(data: Dictionary, now: float) -> bool:
	var text := pack(data)
	if not _put(folder + "/now.save", text): return false
	var day := int(now / 86400.0)
	_keep_copy("day", day, DAILY_KEPT, text)
	_keep_copy("week", int(day / 7.0), WEEKLY_KEPT, text)
	return true

## The newest copy that is whole, or empty if there has never been one.
func read() -> Dictionary:
	skipped.clear()
	for path in copies():
		var data := unpack(FileAccess.get_file_as_string(path))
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
		var numbers := _numbers(kind)
		numbers.reverse()
		for n in numbers: found.append("%s/%s-%d.save" % [folder, kind, n])
	return found

## Text that can leave the game, as a file or pasted into a message.
## Values are stored exactly, since JSON would round the random state.
static func pack(data: Dictionary) -> String:
	var kept := data.duplicate()
	kept["format"] = FORMAT
	var body := Marshalls.raw_to_base64(var_to_bytes(kept).compress(FileAccess.COMPRESSION_DEFLATE))
	return MARK + body.sha256_text().left(12) + "." + body

static func unpack(text: String) -> Dictionary:
	var parts := text.strip_edges().split(".")
	if parts.size() != 3 or parts[0] + "." != MARK: return {}
	if parts[2].sha256_text().left(12) != parts[1]: return {}
	var raw := Marshalls.base64_to_raw(parts[2]).decompress_dynamic(64 << 20, FileAccess.COMPRESSION_DEFLATE)
	if raw.is_empty(): return {}
	var data: Variant = bytes_to_var(raw)
	if data is Dictionary and int(data.get("format", 0)) == FORMAT: return data
	return {}

## The first save of each day and week is kept as it was.
func _keep_copy(kind: String, number: int, most: int, text: String) -> void:
	var path := "%s/%s-%d.save" % [folder, kind, number]
	if FileAccess.file_exists(path): return
	if not _put(path, text): return
	var numbers := _numbers(kind)
	while numbers.size() > most:
		DirAccess.remove_absolute("%s/%s-%d.save" % [folder, kind, numbers.pop_front()])

func _numbers(kind: String) -> Array[int]:
	var found: Array[int] = []
	for name in DirAccess.get_files_at(folder):
		if name.begins_with(kind + "-") and name.ends_with(".save"):
			found.append(int(name.trim_prefix(kind + "-").trim_suffix(".save")))
	found.sort()
	return found

## Written beside the old one first, so a crash halfway never costs both.
static func _put(path: String, text: String) -> bool:
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null: return false
	f.store_string(text)
	var fine := f.get_error() == OK
	f.close()
	if not fine or FileAccess.get_file_as_string(path + ".new") != text: return false
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".old"): DirAccess.remove_absolute(path + ".old")
		if DirAccess.rename_absolute(path, path + ".old") != OK: return false
	return DirAccess.rename_absolute(path + ".new", path) == OK
