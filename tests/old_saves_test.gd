## Universes begun under the first rules must play on exactly as they would have, until life is let in.
## The fixtures and the digests were made by phase one's own code.
## godot --headless --path . --script res://tests/old_saves_test.gd
extends SceneTree

const DIGESTS: Dictionary[int, Array] = {
	5: ["322ab22046017fce93b6109291fab82e6f6e41f68231317da36c502bf2ecd5f8", "2463b99a7602cceb24dee172944f28a8c19f40325a436512f5da47590cefb115"],
	7: ["f58c4d59e38072a48212857eedcfc40e13a6856371db48172bc58bae542809f3", "00e96106e24ae646eae706b93d8c791be049c4e3f82b075775ad912823cbcc4f"],
}
const NEW_ON_UNIVERSE: Array[String] = ["life_from", "species", "wildlife", "chosen_names"]
const NEW_ON_PLANET: Array[String] = ["haze", "oxygen", "clouds", "weather", "magnetism", "warmth", "warmth_goal", "biosphere"]

var _failures: int = 0


func _initialize() -> void:
	for seed: int in DIGESTS:
		_check_old(seed)
		_check_let_in(seed)
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


func _check_old(seed: int) -> void:
	var universe: Universe = _open(seed)
	_expect(not universe.has_life() and universe.rules_version == 1, "seed %d changed its rules by itself" % seed)
	universe.jump(3000)
	_expect(_old_digest(universe) == DIGESTS[seed][0], "seed %d drifted after 3,000 steps" % seed)
	universe = Universe.restore(universe.save_state())
	universe.jump(60000)
	_expect(_old_digest(universe) == DIGESTS[seed][1], "seed %d drifted by the edge" % seed)


func _check_let_in(seed: int) -> void:
	var universe: Universe = _open(seed)
	var past: int = universe.chronicle.entries.size()
	var before: PackedByteArray = var_to_bytes(universe.chronicle.save_state())
	universe.let_life_in()
	universe.jump(50000)
	_expect(universe.has_life(), "seed %d refused life" % seed)
	_expect(universe.chronicle.entry(past).kind == "life_let_in", "seed %d did not record letting life in" % seed)
	var kept: Array = (universe.chronicle.save_state()["entries"] as Array).slice(0, past)
	_expect(var_to_bytes({"entries": kept}) == before, "seed %d rewrote its past" % seed)
	var lived: bool = false
	for entry: LogEntry in universe.chronicle.entries:
		lived = lived or entry.kind == "life_begins"
	_expect(lived, "seed %d never came alive after letting life in" % seed)


func _open(seed: int) -> Universe:
	return Universe.restore(SaveGame.unpack(FileAccess.get_file_as_string("res://tests/fixtures/phase_one_%d.save" % seed))["state"])


## The digest as phase one would have worked it out, without what has been added since.
func _old_digest(universe: Universe) -> String:
	var state: Dictionary = universe.save_state()
	for name: String in NEW_ON_UNIVERSE:
		state.erase(name)
	state["plan"].erase("heir_id")
	for planet: Dictionary in state["planets"]:
		for name: String in NEW_ON_PLANET:
			planet.erase(name)
		for scar: Dictionary in planet["scars"]:
			scar.erase("kind")
	var hashing: HashingContext = HashingContext.new()
	hashing.start(HashingContext.HASH_SHA256)
	hashing.update(var_to_bytes(state))
	return hashing.finish().hex_encode()


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		printerr("WRONG: " + complaint)
