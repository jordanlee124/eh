## Plays whole universes and prints how life went in each, then checks what must always be true of it.
## godot --headless --path . --script res://tests/life_test.gd -- [first seed] [how many] [details: 0 or 1]
extends SceneTree

const AMOUNTS: Array[String] = ["haze", "oxygen", "clouds", "weather", "magnetism"]
const LIFE_AMOUNTS: Array[String] = ["vigour", "microbes", "plants", "animals", "withered", "hue"]
const TOLD: Array[String] = [
	"oceans_begin", "world_freezes", "world_thaws", "oceans_boil", "life_begins", "air_clears", "life_moves_ashore",
	"animals_appear", "life_dies_back", "life_recovers", "life_ends", "land_changes", "ice_advances", "ice_retreats",
]

var _failures: int = 0
var _barren: int = 0
var _simple: int = 0
var _rich: int = 0


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var from: int = int(options[0]) if options.size() > 0 else 1
	var count: int = int(options[1]) if options.size() > 1 else 6
	var details: bool = options.size() > 2 and options[2] == "1"
	for number: int in range(from, from + count):
		_play(number, details)
	print("rock worlds: %d never lived, %d stopped at microbes or clear air, %d had plants" % [_barren, _simple, _rich])
	_expect(_barren > _simple + _rich, "too many worlds live")
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


func _play(seed: int, details: bool) -> void:
	var universe: Universe = Universe.begin(seed, seed % 3 == 0)
	var furthest: Dictionary[int, int] = {}
	while not universe.clock.is_waiting():
		universe.jump(60)
		for planet: Planet in universe.planets:
			_check_amounts(universe, planet)
			if planet.is_rock() and planet.is_world:
				furthest[planet.id] = maxi(furthest.get(planet.id, 0), planet.biosphere.stage)
	for id: int in furthest:
		if furthest[id] == Biosphere.Stage.NONE:
			_barren += 1
		elif furthest[id] < Biosphere.Stage.PLANTS:
			_simple += 1
		else:
			_rich += 1
	var cradle: int = universe.plan.cradle_id
	_expect(furthest[cradle] == Biosphere.Stage.ANIMALS, "seed %d: the promised world only reached stage %d" % [seed, furthest[cradle]])
	var kinds: Dictionary[String, int] = {}
	var line: String = ""
	for entry: LogEntry in universe.chronicle.entries:
		kinds[entry.kind] = kinds.get(entry.kind, 0) + 1
		_check_causes(universe, entry)
		if TOLD.has(entry.kind):
			var what: String = entry.kind
			if entry.facts.has("by"):
				what += " by %s %.2f" % [entry.facts["by"], entry.facts.get("lost", 1.0)]
			elif entry.facts.has("form"):
				what += " " + entry.facts["form"]
			line += "\n   %6.1f h  %-9s%s %s %s" % [entry.step / 360.0, universe.name_of(entry.body_ids[0]), "*" if entry.body_ids[0] == cradle else " ", what, entry.causes.map(func(id: int) -> String: return universe.chronicle.entry(id).kind)]
	print("seed %d, stages reached %s, %d entries, %s" % [seed, furthest.values(), universe.chronicle.entries.size(), kinds])
	if details:
		print(line)


func _check_amounts(universe: Universe, planet: Planet) -> void:
	for name: String in AMOUNTS:
		var value: float = planet.get(name)
		_expect(value >= 0.0 and value <= 1.0, "seed %d %s is %f" % [universe.seed, name, value])
	for name: String in LIFE_AMOUNTS:
		var value: float = planet.biosphere.get(name)
		_expect(value >= 0.0 and value <= 1.0, "seed %d %s is %f" % [universe.seed, name, value])
	if planet.biosphere.is_alive():
		_expect(planet.surface == Planet.Surface.OCEAN or planet.surface == Planet.Surface.FROZEN, "seed %d has life on a %s world" % [universe.seed, Planet.Surface.keys()[planet.surface]])
	else:
		_expect(planet.biosphere.form == Biosphere.Form.NONE, "seed %d has plants on a dead world" % universe.seed)


func _check_causes(universe: Universe, entry: LogEntry) -> void:
	for id: int in entry.causes:
		_expect(id < entry.id, "%s has a later cause" % entry.kind)
	if entry.kind in ["life_dies_back", "life_ends", "life_recovers"]:
		_expect(not entry.causes.is_empty(), "seed %d: %s has no cause" % [universe.seed, entry.kind])


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		if _failures < 20:
			printerr("WRONG: " + complaint)
