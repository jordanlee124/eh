## Prints a universe as the player would read it, for judging the writing.
## godot --headless --path . --script res://tests/read_log.gd -- [seed] [steps]
extends SceneTree


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var universe: Universe = Universe.begin(int(options[0]) if options.size() > 0 else 5)
	universe.jump(int(options[1]) if options.size() > 1 else 9000)
	var teller: Teller = Teller.new(universe)
	print("--- THE LOG ---")
	for entry: LogEntry in universe.chronicle.entries:
		if teller.matter(entry) < 2:
			continue
		print("%s: %s  (%s)" % [Teller.age(entry.year), teller.plain(entry), Teller.without_links(teller.reason(entry))])
	print("\n--- WHILE YOU WERE AWAY, FROM THE FIRST HOUR ---")
	for entry: LogEntry in teller.most_telling(360):
		print(teller.plain(entry))
	for words: String in LifeTeller.since(teller, universe.clock.step - 4000):
		print("* ", Teller.without_links(words))
	print("\n--- THE STORIES ---")
	for id: int in universe.born_names:
		var story: Story = Story.open(teller, str(id))
		_print_story(teller, story)
		for part: String in story.parts:
			_print_story(teller, Story.open(teller, part))
		if universe.body(id) is Planet:
			print("  comet: ", Forecast.of_comet(universe.body(id) as Planet))
	quit()


func _print_story(teller: Teller, story: Story) -> void:
	print("\n%s | %s\n  %s" % [story.title, story.state, Teller.without_links(story.line)])
	for note: String in story.notes:
		print("  . ", Teller.without_links(note))
	for entry: LogEntry in story.chosen:
		print("  - ", teller.plain(entry))
		for later: LogEntry in teller.came_of(entry).slice(0, 2):
			print("      led to: ", teller.plain(later))
	for open: String in story.unsettled:
		print("  ? ", Teller.without_links(open))
