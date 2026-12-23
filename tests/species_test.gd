## Follows every creature through whole universes, and checks that nothing told about one is untrue.
## godot --headless --path . --script res://tests/species_test.gd -- [first seed] [how many]
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var from: int = int(options[0]) if options.size() > 0 else 1
	var count: int = int(options[1]) if options.size() > 1 else 6
	var met: Dictionary[String, int] = {}
	for number: int in range(from, from + count):
		_follow(number, met)
	print("met: ", met)
	_check_save(from)
	_check_apart(from)
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


func _follow(seed: int, met: Dictionary[String, int]) -> void:
	var universe: Universe = Universe.begin(seed)
	universe.jump(70000)
	var alive: Dictionary[int, LogEntry] = {}
	var hidden: Dictionary[int, bool] = {}
	var ended: Dictionary[int, bool] = {}
	var where: Dictionary[int, String] = {}
	for entry: LogEntry in universe.chronicle.entries:
		if not entry.kind.begins_with("species_"):
			continue
		met[entry.kind] = met.get(entry.kind, 0) + 1
		var id: int = entry.body_ids[0]
		var what: String = "seed %d entry %d, %s of %s: " % [seed, entry.id, entry.kind, universe.name_of(id)]
		_expect(not entry.causes.is_empty(), what + "no cause")
		for cause: int in entry.causes:
			_expect(cause < entry.id, what + "a later cause")
		if entry.kind == "species_appears":
			_expect(not alive.has(id) and not ended.has(id), what + "appeared twice")
			if entry.facts["from"] >= 0:
				_expect(alive.has(entry.facts["from"]), what + "came from something already gone")
			if entry.facts["prey"] >= 0:
				_expect(alive.has(entry.facts["prey"]) and where[entry.facts["prey"]] == entry.facts["home"], what + "hunts something that is not there")
			alive[id] = entry
			where[id] = entry.facts["home"]
			continue
		_expect(alive.has(id), what + "it was not alive")
		_expect(not hidden.has(id) or entry.kind in ["species_returns", "species_ends"], what + "nobody could have seen it")
		match entry.kind:
			"species_moves":
				_expect(entry.facts["from"] == where[id], what + "it did not live there")
				where[id] = entry.facts["to"]
			"species_turns":
				_expect(alive.has(entry.facts["to"]), what + "hunts the dead")
				where[id] = where[entry.facts["to"]]
			"species_vanishes":
				hidden[id] = true
			"species_returns":
				hidden.erase(id)
			"species_pairs":
				_expect(alive.has(entry.body_ids[2]) and where[entry.body_ids[2]] == where[id], what + "they never met")
			"species_ends":
				if entry.facts["by"] in ["hunted", "crowded", "changed"]:
					_expect(alive.has(entry.body_ids[2]), what + "killed by the dead")
				_expect(universe.fates.has(id), what + "no fate")
				alive.erase(id)
				ended[id] = true
	for one: Species in universe.species:
		_expect(alive.has(one.id) and where[one.id] == Species.home_word(one.home), "seed %d: %s is not where the log left it" % [seed, one.born_name])


func _check_save(seed: int) -> void:
	var straight: Universe = Universe.begin(seed)
	straight.jump(34000)
	var bytes: PackedByteArray = var_to_bytes(straight.save_state())
	_expect(not straight.species.is_empty(), "nothing alive to save")
	var again: Universe = Universe.restore(bytes_to_var(bytes))
	straight.jump(5000)
	again.jump(5000)
	_expect(again.digest() == straight.digest(), "creatures come back different from a save")


## What the species rule does must never move the climate or the life it lives on.
func _check_apart(seed: int) -> void:
	var with: Universe = Universe.begin(seed)
	var without: Universe = Universe.begin(seed)
	without._rules = without._rules.filter(func(rule: Rule) -> bool: return not rule is SpeciesRule)
	with.jump(45000)
	without.jump(45000)
	_expect(_history(with) == _history(without), "creatures changed what happened to the worlds")


func _history(universe: Universe) -> Array[String]:
	var told: Array[String] = []
	for entry: LogEntry in universe.chronicle.entries:
		if not entry.kind.begins_with("species_"):
			told.append("%d %s" % [entry.step, entry.kind])
	return told


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		if _failures < 20:
			printerr("WRONG: " + complaint)
