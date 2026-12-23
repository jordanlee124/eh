extends SceneTree
## Saves must come back exactly, survive damage, and never cost the last good copy.
var bad := 0

func _init() -> void:
	var where := "user://save_test"
	_empty(where)
	var s := SaveGame.new(where)
	check(s.read().is_empty(), "an empty folder reads as no save")
	var data := {"seed": 9007199254740993, "state": {"x": 0.1 + 0.2, "rng": -8123456789012345678}, "names": {3: "Marrow"}}
	check(s.write(data, 0.0), "writes")
	var back := s.read()
	check(back["seed"] == data["seed"] and back["state"]["rng"] == data["state"]["rng"] and back["state"]["x"] == data["state"]["x"], "every number comes back exactly")
	check(back["names"][3] == "Marrow", "names come back")
	for day in 40:
		data["day"] = day
		s.write(data, day * 86400.0 + 50.0)
	var kinds := s.copies().map(func(p: String) -> String: return p.get_file())
	check(kinds.filter(func(p: String) -> bool: return p.begins_with("day")).size() == SaveGame.DAILY_KEPT, "keeps a few daily copies")
	check(kinds.filter(func(p: String) -> bool: return p.begins_with("week")).size() == SaveGame.WEEKLY_KEPT, "keeps a few weekly copies")
	_spoil(where + "/now.save")
	_spoil(where + "/now.save.old")
	check(int(s.read()["day"]) == 39 and s.skipped.size() == 2, "a damaged save falls back to the newest whole copy")
	s.write(data, 40 * 86400.0)
	DirAccess.rename_absolute(where + "/now.save", where + "/now.save.old")
	check(int(s.read()["day"]) == 39, "a crash between renames loses nothing")
	check(SaveGame.unpack("hello").is_empty() and SaveGame.unpack("").is_empty() and SaveGame.unpack("EH1.a.b").is_empty(), "nonsense is refused")
	_empty(where)

	var a := Names.new(42)
	var b := Names.new(42)
	b.of(500)
	var seen := {}
	for i in 500:
		check(a.of(i) == b.of(i), "names do not depend on the order they are asked for")
		check(not seen.has(a.of(i)), "names are never shared")
		seen[a.of(i)] = true
	print("some names: ", ", ".join(range(1, 25).map(func(i: int) -> String: return a.of(i))))
	var first := a.of(3)
	check(a.rename(3, "  [b]Marrow[/b] ") == "bMarrow/b", "markup cannot be typed into a name")
	check(a.rename(3, " ") == first, "an empty name brings back the first one")
	print("save_test: ", "all good" if bad == 0 else "%d failed" % bad)
	quit(1 if bad > 0 else 0)

func check(ok: bool, what: String) -> void:
	if ok: return
	bad += 1
	print("FAILED: ", what)

func _spoil(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("EH1.000000000000.damaged")
	f.close()

func _empty(where: String) -> void:
	for name in DirAccess.get_files_at(where): DirAccess.remove_absolute(where + "/" + name)
