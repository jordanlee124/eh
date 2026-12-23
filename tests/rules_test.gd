## Plays whole universes with no screen, and checks what must always be true.
## godot --headless --path . --script res://tests/rules_test.gd -- [first seed] [how many]
extends SceneTree

var _failures: int = 0


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var from: int = int(options[0]) if options.size() > 0 else 1
	var count: int = int(options[1]) if options.size() > 1 else 12
	for number: int in range(from, from + count):
		_check_life(number, number % 3 == 0)
	_check_same(from)
	_check_nudge(from)
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


func _check_life(seed: int, first: bool) -> void:
	var universe: Universe = Universe.begin(seed, first)
	universe.jump(360)
	var worlds: int = universe.worlds().size()
	_expect(worlds >= 4 and worlds <= 9, "seed %d has %d worlds" % [seed, worlds])
	_expect(worlds == universe.planets.size(), "seed %d has leftover clumps" % seed)
	for one: CelestialBody in universe.about_to_happen():
		_expect(one is Comet, "seed %d still has falls when settled" % seed)
	var started: int = Time.get_ticks_msec()
	universe.jump(Clock.STEPS_PER_DAY)
	var day: int = Time.get_ticks_msec() - started
	_expect(universe.milestones.has("oceans"), "seed %d has no ocean after a day" % seed)
	universe.jump(100000)
	_expect(universe.clock.is_waiting(), "seed %d never reached the edge" % seed)
	var kinds: Dictionary[String, int] = {}
	for entry: LogEntry in universe.chronicle.entries:
		kinds[entry.kind] = kinds.get(entry.kind, 0) + 1
		for cause: int in entry.causes:
			_expect(cause < entry.id, "seed %d entry %d has a later cause" % [seed, entry.id])
	print("seed %d %s: %d worlds, %d entries, a day takes %d ms, %s" % [seed, Star.Kind.keys()[universe.star.kind], worlds, universe.chronicle.entries.size(), day, kinds])


## Straight through, in slices, with signals, and through a save: all must agree.
func _check_same(seed: int) -> void:
	for at: int in [50, 200, 4000]:
		var straight: Universe = Universe.begin(seed)
		straight.jump(at + 700)
		var saved: Universe = Universe.begin(seed)
		for i: int in at:
			saved.step()
		saved.rename(1, "Marrow")
		var bytes: PackedByteArray = var_to_bytes(saved.save_state())
		var again: Universe = Universe.restore(bytes_to_var(bytes))
		_expect(again.digest() == saved.digest(), "a save at %d changes the universe" % at)
		_expect(again.name_of(1) == "Marrow", "a save loses names")
		again.jump(300, false)
		again.jump(400)
		_expect(again.digest() == straight.digest(), "a universe saved at %d grows differently" % at)


func _check_nudge(seed: int) -> void:
	var universe: Universe = Universe.begin(seed)
	_expect(not universe.send(Nudge.comet(1)), "a comet was allowed too early")
	universe.jump(1000)
	var target: Planet = universe.worlds()[0]
	_expect(universe.send(Nudge.comet(target.id)), "a comet was refused")
	_expect(not universe.can_nudge(), "two comets in one day")
	universe.jump(3000)
	var struck: bool = false
	for entry: LogEntry in universe.chronicle.entries:
		struck = struck or (entry.kind == "comet_strikes" and entry.facts["sent"])
	_expect(struck, "the sent comet never arrived")
	var again: Universe = Universe.replay(seed, true, universe.nudges, universe.clock.step)
	_expect(again.digest() == universe.digest(), "a replay differs")


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		printerr("WRONG: " + complaint)
