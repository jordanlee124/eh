## Everything written over the picture: the date, the latest news, the log, the story of whatever you
## tap, the trail of causes, and today's comet. Reads the universe, and changes it only through
## send and rename.
class_name LogPanel
extends Control

## A name was tapped in the text, or a comet was sent, so the camera should go there.
signal body_chosen(body_id: int)
## A copy was opened. Show this universe instead.
signal universe_opened(universe: Universe)
## The share of the screen a sheet hides, from its right edge or its bottom, 0 to 1.
signal covered(right: float, bottom: float)

const NEWS_SECONDS: float = 12.0
const IDLE_SECONDS: float = 20.0
const LOG_PAGE: int = 25
const TREMBLE: Color = Color("e8a3b8")

## Which universes have been asked about letting life in, so that nobody is asked twice.
const ASKED_FILE: String = "user://asked.cfg"

## Set by Game. Without it, the buttons for copies don't show.
var save_game: SaveGame

var _universe: Universe
var _teller: Teller
var _date: Label = Look.over_sky(18, Look.INK)
var _news: Button = Look.button("", Look.INK)
var _log_button: Button = Look.button("Log", Look.INK)
var _comet_button: Button = Look.button("Comet", Look.GOLD)
var _waiting: Label = Look.over_sky(24, Look.INK)
var _sheet: Sheet = Sheet.new()
var _headline: LogEntry
## True while a universe begun before there was life is being asked about it for the first time.
var _asking: bool = false
var _queue: Array[LogEntry] = []
var _news_age: float = 0.0
var _idle: float = 0.0
var _covering: Vector2 = Vector2(-1.0, -1.0)
## The key of the story that is open, or empty. See Story.open.
var _open_key: String = ""
## Keys of stories to go back through.
var _trail: Array[String] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_date.autowrap_mode = TextServer.AUTOWRAP_OFF
	_news.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_news.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_news.add_theme_stylebox_override("normal", Look.box(Color(Look.PAPER, 0.75), 16, 14))
	_waiting.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for one: Control in [_date, _news, _log_button, _comet_button, _waiting, _sheet]:
		add_child(one)
		one.visible = false
	for button: Button in [_news, _log_button, _comet_button]:
		button.mouse_filter = Control.MOUSE_FILTER_STOP
	_news.pressed.connect(_open_news)
	_log_button.pressed.connect(func() -> void: _open_log(LOG_PAGE))
	_comet_button.pressed.connect(_open_comet)
	_sheet.closed.connect(close)
	_sheet.minimum_size_changed.connect(_lay_out, CONNECT_DEFERRED)
	_sheet.followed.connect(func(key: String) -> void: _follow(key))
	_sheet.went_back.connect(_go_back)
	get_window().size_changed.connect(_fit)
	_fit()


# --- What Game calls --------------------------------------------------------

func show_universe(universe: Universe) -> void:
	if _universe:
		_universe.recorded.disconnect(_on_recorded)
		_universe.stepped.disconnect(_refresh)
		_universe.jumped.disconnect(_on_jumped)
	_universe = universe
	_teller = Teller.new(universe)
	universe.recorded.connect(_on_recorded)
	universe.stepped.connect(_refresh)
	universe.jumped.connect(_on_jumped)
	close()
	_waiting.visible = false
	_on_jumped()


## Opens the story of a star, world, moon or comet. -1 closes it.
func select(body_id: int) -> void:
	if body_id < 0:
		close()
		return
	_trail.clear()
	_tell_story(str(body_id))


## The two or three things most worth knowing since from_step. Call it after catching up.
func show_away(universe: Universe, from_step: int) -> void:
	if universe != _universe:
		show_universe(universe)
	var gone: int = universe.clock.step - from_step
	var before: Clock = Clock.new()
	before.lifetime = universe.clock.lifetime
	before.step = from_step
	_leave_story()
	_sheet.start("While you were away", "%s here, %s there" % [Teller.span(gone), _years(universe.clock.year() - before.year())])
	var told: Array[LogEntry] = _teller.most_telling(from_step)
	for words: String in LifeTeller.since(_teller, from_step).slice(0, 2):
		_sheet.say(_linked(words), 19, Look.GOLD)
	for entry: LogEntry in told:
		_moment(entry, true, told)
	if told.is_empty():
		_sheet.say("Nothing you would notice from here. It all kept turning.", 18, Look.SOFT)
	if _asking:
		_ask_about_life()
	if universe.can_nudge():
		_sheet.offer("Today's comet is ready", Look.GOLD, _open_comet)
	_sheet.offer("Everything since then", Look.SOFT, func() -> void: _open_log(LOG_PAGE, from_step))
	_fit()


## Call each frame while catching up, with CatchUp.progress().
func show_progress(done: float) -> void:
	_waiting.visible = done < 1.0
	if _universe:
		if done >= 1.0 and _can_let_life_in() and not _was_asked():
			_asking = true
			_open_life()
		_waiting.text = "Working out what happened\n%s" % Teller.age(_universe.clock.year())
	_fit()


func close() -> void:
	_asking = false
	_leave_story()
	_sheet.visible = false
	_fit()


# --- Keeping up -------------------------------------------------------------

func _on_jumped() -> void:
	_queue.clear()
	var newest: Array[LogEntry] = _teller.latest(1)
	if not newest.is_empty():
		_show_news(newest[0])
	_refresh()


func _on_recorded(entry: LogEntry) -> void:
	if _teller.matter(entry) < 2:
		return
	if _teller.matter(entry) == 3 or _news_age > NEWS_SECONDS:
		_show_news(entry)
	else:
		_queue.append(entry)


func _show_news(entry: LogEntry) -> void:
	_headline = entry
	_news_age = 0.0
	_news.text = _teller.plain(entry)
	_fit()


func _refresh() -> void:
	_date.text = Teller.age(_universe.clock.year())
	var ready_in: int = _universe.steps_until_nudge()
	_comet_button.text = "Comet" if ready_in == 0 else "Comet %s" % _short(ready_in)
	_fit()


func _process(delta: float) -> void:
	if _universe == null:
		return
	_news_age += delta
	if _news_age > NEWS_SECONDS and not _queue.is_empty():
		_show_news(_queue.pop_front())
	# Left alone, the words step back and let the picture have the screen.
	_idle += delta
	var resting: bool = _idle > IDLE_SECONDS and not _sheet.visible
	for button: Button in [_log_button, _comet_button]:
		button.modulate.a = move_toward(button.modulate.a, 0.0 if resting else 1.0, delta)
	_date.modulate.a = move_toward(_date.modulate.a, 0.5 if resting else 1.0, delta)
	_news.modulate.a = move_toward(_news.modulate.a, 0.0 if resting and _news_age > NEWS_SECONDS * 2.0 else 1.0, delta)


func _input(event: InputEvent) -> void:
	if event is InputEventMouse or event is InputEventKey:
		_idle = 0.0


# --- Pages ------------------------------------------------------------------

func _open_news() -> void:
	_leave_story()
	_sheet.start("What happened", "")
	_moment(_headline, true)
	_fit()


func _open_log(count: int, since: int = -1) -> void:
	_leave_story()
	_sheet.start("The log", "Newest first. Tap any name for its story.")
	if save_game:
		var row: BoxContainer = _sheet.group(true)
		_sheet.offer("Keep a copy", Look.SOFT, _keep_copy, row)
		_sheet.offer("Open a copy", Look.SOFT, _open_copy, row)
	if _can_let_life_in():
		_sheet.offer("Let life in", Look.GOLD, _open_life)
	var shown: int = 0
	var entries: Array[LogEntry] = _teller.latest(count + 1)
	for entry: LogEntry in entries:
		if shown == count or entry.step <= since:
			break
		_moment(entry)
		shown += 1
	if entries.size() > count or since >= 0:
		_sheet.offer("Earlier", Look.GOLD, func() -> void: _open_log(count + LOG_PAGE))
	_fit()


## For a universe that began under the first rules. Nothing changes in it without a yes.
func _open_life() -> void:
	_leave_story()
	_sheet.start("Something new is possible", "")
	_ask_about_life()
	_fit()


func _ask_about_life() -> void:
	_sheet.say("This universe began before worlds could come alive. If you like, they can from now on.", 19)
	_sheet.say("Everything that has happened stays as it was. It cannot be undone, and a copy from the log would keep things as they are now.", 16, Look.SOFT)
	_sheet.offer("Let life in", Look.GOLD, _let_life_in)
	_sheet.offer("Leave it as it is", Look.SOFT, close)
	_sheet.say("You can still say yes later, from the log.", 15, Look.SOFT)
	var asked: ConfigFile = ConfigFile.new()
	asked.load(ASKED_FILE)
	asked.set_value("life", str(_universe.seed), true)
	asked.save(ASKED_FILE)


func _can_let_life_in() -> bool:
	return _universe != null and _universe.life_from < 0 and not _universe.clock.is_waiting()


func _was_asked() -> bool:
	var asked: ConfigFile = ConfigFile.new()
	return asked.load(ASKED_FILE) == OK and asked.get_value("life", str(_universe.seed), false)


func _let_life_in() -> void:
	_universe.let_life_in()
	if save_game:
		save_game.save(_universe)
	close()


func _open_comet() -> void:
	_leave_story()
	_sheet.start("Send a comet", "One a day. It cannot be called back.")
	var ready_in: int = _universe.steps_until_nudge()
	if _universe.clock.is_waiting():
		_sheet.say("There is nothing left out there to send.", 18, Look.SOFT)
	elif _universe.clock.era() < Clock.Era.SETTLED:
		_sheet.say("The worlds are still falling into each other. You can send one in %s." % Teller.span(ready_in), 18, Look.SOFT)
	elif ready_in > 0:
		_sheet.say("The next one is ready in %s." % Teller.span(ready_in), 18, Look.SOFT)
	else:
		for planet: Planet in _by_distance():
			var row: BoxContainer = _sheet.group()
			_sheet.say(_linked(_teller.link(planet.id)), 19, Look.INK, row)
			_sheet.say(Forecast.of_comet(planet), 16, Look.SOFT, row)
			var giant: int = Forecast.catcher(_universe, planet)
			if giant >= 0:
				_sheet.say(_linked("%s might catch it on the way." % _teller.link(giant)), 15, Look.SOFT, row)
			_sheet.offer("Send it here", Look.GOLD, _send.bind(planet.id), row)
	var sent: Array[LogEntry] = []
	for entry: LogEntry in _universe.chronicle.entries:
		if entry.kind == "comet_strikes" and entry.facts["sent"]:
			sent.push_front(entry)
	if not sent.is_empty():
		_sheet.say("What yours have done", 19, Look.GOLD)
		for entry: LogEntry in sent:
			_moment(entry, true)
	_fit()


func _send(planet_id: int) -> void:
	if not _universe.send(Nudge.comet(planet_id)):
		_sheet.say("It could not be sent just now.", 16, TREMBLE)
		return
	close()
	_queue.clear()
	_headline = null
	_news_age = 0.0
	_news.text = "Your comet is on its way to %s. It lands in about a minute." % _universe.name_of(planet_id)
	if save_game:
		save_game.save(_universe)
	_refresh()
	body_chosen.emit(planet_id)


func _tell_story(key: String, whole: bool = false) -> void:
	_open_key = key
	var story: Story = Story.open(_teller, key)
	_sheet.start(story.title, story.state, not _trail.is_empty())
	_sheet.say(_linked(story.line), 21, Look.GOLD)
	for note: String in story.notes:
		_sheet.say(_linked(note), 16, Look.SOFT)
	if not story.parts.is_empty() and not whole:
		var row: BoxContainer = _sheet.group(true)
		for part: String in story.parts:
			_sheet.offer(story.parts[part], Look.GOLD, _follow.bind(part), row)
	_write_moments(story.moments if whole else story.chosen)
	for open: String in story.unsettled:
		_sheet.say("Not settled yet: " + _linked(open), 16, TREMBLE)
	var more: int = story.moments.size() - story.chosen.size()
	if more > 0 and not whole:
		_sheet.offer("The whole story, %d more moment%s" % [more, "" if more == 1 else "s"], Look.GOLD, _tell_story.bind(key, true))
	if not key.contains(":") and _universe.name_of(story.id) != "":
		_sheet.offer("Rename", Look.SOFT, _ask_name.bind(story.id))
	_fit()


func _write_moments(list: Array[LogEntry]) -> void:
	for entry: LogEntry in list:
		_moment(entry, false, list)


## One entry: when, what, and on asking, why. came_of also shows what it led to, unless that is in
## the same list anyway.
func _moment(entry: LogEntry, always_led: bool = false, beside: Array[LogEntry] = []) -> void:
	var box: BoxContainer = _sheet.group()
	_write_entry(entry, box, 18)
	if not always_led and beside.is_empty():
		return
	for later: LogEntry in _teller.came_of(entry).slice(0, 2):
		if later not in beside:
			_sheet.say("This led to more: " + _linked(_teller.tell(later)), 16, Look.SOFT, box)


func _write_entry(entry: LogEntry, box: BoxContainer, size: int) -> void:
	var top: HBoxContainer = HBoxContainer.new()
	box.add_child(top)
	var ago: int = _universe.clock.step - entry.step
	var when: Label = Look.label(14, Look.SOFT)
	when.text = "%s, %s ago" % [Teller.age(entry.year), Teller.span(ago)] if ago >= 6 else "Just now"
	top.add_child(when)
	var reason: String = _teller.reason(entry)
	var causes: Array[LogEntry] = _teller.causes_worth_telling(entry)
	_sheet.say(_linked(_teller.tell(entry)), size, Look.INK, box)
	if reason == "" and causes.is_empty():
		return
	_sheet.offer("Why?", Look.SOFT, func() -> void:
		if reason != "":
			_sheet.say(_linked(reason), 17, Look.GOLD, box)
		for cause: LogEntry in causes.slice(0, 2):
			var indent: MarginContainer = MarginContainer.new()
			indent.add_theme_constant_override("margin_left", 14)
			var inner: VBoxContainer = VBoxContainer.new()
			indent.add_child(inner)
			box.add_child(indent)
			_write_entry(cause, inner, 16), top, true)


# --- Moving between stories -------------------------------------------------

func _follow(key: String) -> void:
	if key == _open_key:
		return
	if _open_key != "":
		_trail.append(_open_key)
	_tell_story(key)
	_look_at(key)


func _go_back() -> void:
	if _trail.is_empty():
		return
	var key: String = _trail.pop_back()
	_tell_story(key)
	_look_at(key)


## The camera can't find a creature, so it goes to the creature's world.
func _look_at(key: String) -> void:
	var body_id: int = Story.id_in(key)
	if _universe.body(body_id) == null:
		var world: int = SpeciesStory.world_of(_universe, body_id)
		if world < 0 or _universe.body(world) == null:
			return
		body_id = world
	body_chosen.emit(body_id)


func _leave_story() -> void:
	_open_key = ""
	_trail.clear()


# --- Names and copies -------------------------------------------------------

func _ask_name(body_id: int) -> void:
	_sheet.start("Rename %s" % _universe.name_of(body_id), "Leave it empty to bring back the name it was born with.", true)
	_trail.append(str(body_id))
	var line: LineEdit = LineEdit.new()
	line.max_length = 18
	line.text = _universe.chosen_names.get(body_id, "")
	line.placeholder_text = _universe.born_names.get(body_id, "")
	line.custom_minimum_size = Vector2(0, 48)
	line.add_theme_font_size_override("font_size", 20)
	_sheet.group().add_child(line)
	var keep: Callable = func() -> void:
		_universe.rename(body_id, tidy(line.text))
		if save_game:
			save_game.save(_universe)
		_trail.pop_back()
		_tell_story(str(body_id))
		if _headline:
			_news.text = _teller.plain(_headline)
	line.text_submitted.connect(func(_text: String) -> void: keep.call())
	_sheet.offer("Keep this name", Look.GOLD, keep)
	line.grab_focus()
	_fit()


## Brackets would be read as markup in the log.
static func tidy(wanted: String) -> String:
	var kept: String = ""
	for letter: String in wanted:
		if letter.unicode_at(0) >= 32 and not letter in "[]{}":
			kept += letter
	return kept.strip_edges()


func _keep_copy() -> void:
	CopyFile.offer(self, save_game.to_text(_universe), "%s.universe" % _universe.name_of(_universe.star.id))


func _open_copy() -> void:
	CopyFile.ask(self, func(text: String) -> bool:
		var opened: Universe = save_game.from_text(text)
		if opened == null:
			_sheet.start("Open a copy", "")
			_sheet.say("That isn't a whole universe. Nothing has changed.", 18, TREMBLE)
			return false
		universe_opened.emit(opened)
		return true)


# --- Small things -----------------------------------------------------------

func _by_distance() -> Array[Planet]:
	var found: Array[Planet] = []
	for planet: Planet in _universe.worlds():
		if planet.course == null:
			found.append(planet)
	found.sort_custom(func(a: Planet, b: Planet) -> bool: return a.orbit.distance < b.orbit.distance)
	return found


static func _linked(words: String) -> String:
	return words.replace("[url", "[color=#%s][url" % Look.LINK).replace("[/url]", "[/url][/color]")


## Has to fit beside the date on a phone.
static func _short(steps: int) -> String:
	var minutes: int = ceili(steps * Clock.STEP_SECONDS / 60.0)
	return "%dm" % minutes if minutes < 60 else "%dh" % roundi(minutes / 60.0)


static func _years(years: float) -> String:
	if years >= 1.0e9:
		return "%.1f billion years" % (years / 1.0e9)
	if years >= 1.0e6:
		return "%d million years" % int(years / 1.0e6)
	return "%d years" % int(years)


## Text keeps the size it would have on a web page, and grows on a large screen seen from across a room.
func _fit() -> void:
	_lay_out()
	# Wrapped text only knows its height once it has been given a width.
	_lay_out.call_deferred()


func _lay_out() -> void:
	var window: Window = get_window()
	var density: float = DisplayServer.screen_get_scale()
	if OS.has_feature("web"):
		density = float(JavaScriptBridge.eval("window.devicePixelRatio || 1", true))
	var pixels: Vector2 = Vector2(window.size)
	var grown: float = maxf(density, minf(pixels.x / 1280.0, pixels.y / 720.0))
	var wanted: Vector2i = Vector2i(pixels / grown)
	if window.content_scale_size != wanted:
		window.content_scale_size = wanted
	var room: Vector2 = Vector2(wanted)
	var wide: bool = room.x > room.y
	var column: float = minf(room.x, 440.0)
	var alive: bool = _universe != null and not _waiting.visible
	_date.visible = alive
	_date.position = Vector2(16, 22)
	_log_button.visible = alive
	_log_button.size = Vector2(64, 44)
	_log_button.position = Vector2(room.x - 76, 14)
	_comet_button.visible = alive
	_comet_button.size = Vector2(_comet_button.get_combined_minimum_size().x, 44)
	_comet_button.position = Vector2(room.x - 84 - _comet_button.size.x, 14)
	_waiting.position = Vector2(0, room.y * 0.42)
	_waiting.size = Vector2(room.x, 80)
	_news.visible = alive and _news.text != "" and (room.x >= column * 2.0 or not _sheet.visible)
	_news.size = Vector2(column - 24, 0)
	_news.size = Vector2(column - 24, _news.get_combined_minimum_size().y)
	_news.position = Vector2(12, room.y - _news.size.y - 14)
	if wide:
		_sheet.position = Vector2(room.x - column - 12, 70)
		_sheet.size = Vector2(column, room.y - 84)
	else:
		_sheet.position = Vector2(0, room.y * 0.42)
		_sheet.size = Vector2(room.x, room.y * 0.58)
	var covering: Vector2 = Vector2.ZERO
	if _sheet.visible:
		covering = Vector2((column + 12.0) / room.x, 0.0) if wide else Vector2(0.0, 0.58)
	if covering != _covering:
		_covering = covering
		covered.emit(covering.x, covering.y)
