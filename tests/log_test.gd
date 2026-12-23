## Reads whole universes and looks for sentences that are broken, missing or untrue.
## godot --headless --path . --script res://tests/log_test.gd -- [first seed] [how many]
extends SceneTree

var _failures: int = 0
var _kinds: Dictionary[String, int] = {}


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var from: int = int(options[0]) if options.size() > 0 else 1
	var count: int = int(options[1]) if options.size() > 1 else 6
	for number: int in range(from, from + count):
		var universe: Universe = Universe.begin(number, number % 3 == 0)
		for stop: int in [10, 60, 200, 400, 1500, 9000, 70000]:
			universe.jump(stop - universe.clock.step)
			if universe.can_nudge():
				var worlds: Array[Planet] = universe.worlds()
				universe.send(Nudge.comet(worlds[stop % worlds.size()].id))
			_read(universe)
	# One that began before there was life, before and after a yes.
	var old: Universe = Universe.restore(SaveGame.unpack(FileAccess.get_file_as_string("res://tests/fixtures/phase_one_5.save"))["state"])
	_read(old)
	old.let_life_in()
	old.jump(30000)
	_read(old)
	var unseen: Array[String] = []
	for kind: String in LogEntry.KINDS:
		if not _kinds.has(kind):
			unseen.append(kind)
	print("kinds never met: ", unseen)
	print("FAILED %d" % _failures if _failures else "All good")
	quit(1 if _failures else 0)


func _read(universe: Universe) -> void:
	var teller: Teller = Teller.new(universe)
	var last: Dictionary[String, String] = {}
	for entry: LogEntry in universe.chronicle.entries:
		_kinds[entry.kind] = 1
		var words: String = teller.tell(entry)
		_check(universe, words, entry.kind)
		_check(universe, teller.reason(entry), entry.kind + " reason", true)
		last[entry.kind] = words
		for later: LogEntry in teller.came_of(entry):
			_expect(later.id > entry.id, "%s led to something earlier" % entry.kind)
	for id: int in universe.next_id:
		var is_body: bool = universe.body(id) != null or universe.fates.has(id) or universe.find_species(id) != null
		if not is_body:
			continue
		var story: Story = Story.open(teller, str(id))
		_check_story(universe, story)
		for part: String in story.parts:
			_check_story(universe, Story.open(teller, part))
	for words: String in LifeTeller.since(teller, universe.clock.step - 2000):
		_check(universe, words, "since")
	for since: int in [0, 360, universe.clock.step - 500]:
		var told: Array[LogEntry] = teller.most_telling(since)
		_expect(told.size() <= 3, "too much to tell")
		for entry: LogEntry in told:
			_expect(entry.step > since, "told something old")


func _check_story(universe: Universe, story: Story) -> void:
	_check(universe, story.title, "title")
	_check(universe, story.state, "state of %s at %d" % [story.title, universe.clock.step])
	_check(universe, story.line, "line of %s at %d" % [story.title, universe.clock.step])
	for one: String in story.unsettled + story.notes:
		_check(universe, one, "unsettled or note")


func _check(universe: Universe, words: String, what: String, may_be_empty: bool = false) -> void:
	if words == "":
		_expect(may_be_empty, "seed %d: nothing to say for %s" % [universe.seed, what])
		return
	var bare: String = Teller.without_links(words)
	for bad: String in ["%", "{", "[", "<null>", "  ", "a a ", " .", "nameless clump and a", "one worlds", "one times", "the the ", "the a "]:
		if bad == "%" and what.begins_with("state"):
			continue
		_expect(not bare.contains(bad), "seed %d %s: %s" % [universe.seed, what, bare])
	_expect(bare[0] == bare[0].to_upper(), "small first letter: " + bare)
	for part: String in words.split("[url=").slice(1):
		_expect(universe.name_of(int(part.get_slice("]", 0))) != "", "a link to nothing: " + bare)


func _expect(truth: bool, complaint: String) -> void:
	if not truth:
		_failures += 1
		if _failures < 20:
			printerr("WRONG: " + complaint)
