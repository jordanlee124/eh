## Turns what the rules recorded into sentences. Names come out as [url=id] so they can be tapped.
## The same universe is always told the same way.
class_name Teller
extends RefCounted

## Causes so old and general that naming them explains nothing.
const FAINT: Array[String] = ["cloud_gathers", "star_lights", "first_clump", "disc_clears", "system_settles"]

var universe: Universe
## How many entries of the same kind came before each one, by entry id.
var _nth: Dictionary[int, int] = {}
var _counts: Dictionary[String, int] = {}
## The same, counting only those that share its how, why or by. Wordings take turns within these.
var _turn: Dictionary[int, int] = {}
var _turns: Dictionary[String, int] = {}
var _read_to: int = 0
## Ids of the entries that each entry led to.
var _led_to: Dictionary[int, Array] = {}


func _init(of: Universe) -> void:
	universe = of


# --- One entry --------------------------------------------------------------

func tell(entry: LogEntry) -> String:
	_read_on()
	return capital(LifeTeller.words(self, entry) if LifeTeller.KINDS.has(entry.kind) else _words(entry))


## A sentence may start inside a link.
static func capital(words: String) -> String:
	var at: int = words.find("]") + 1 if words.begins_with("[url") else 0
	return words.left(at) + words.substr(at, 1).to_upper() + words.substr(at + 1)


func plain(entry: LogEntry) -> String:
	return without_links(tell(entry))


static func without_links(words: String) -> String:
	var tags: RegEx = RegEx.create_from_string("\\[/?url[^\\]]*\\]")
	return tags.sub(words, "", true)


## How the cause brought it about, in one sentence. Empty when nobody could say more than the entry does.
func reason(entry: LogEntry) -> String:
	_read_on()
	if LifeTeller.KINDS.has(entry.kind):
		return LifeTeller.reason(self, entry)
	var who: String = link(entry.body_ids[0])
	var causes: Array[LogEntry] = causes_of(entry)
	var kinds: Array[String] = []
	for cause: LogEntry in causes:
		kinds.append(cause.kind)
	match entry.kind:
		"star_lights":
			return "The cloud kept falling inward until its middle was hot enough to burn."
		"first_clump":
			return "The new star's leftovers were circling close enough together to stick."
		"giant_grows":
			return "It formed far enough out for ice, so it grew fast, and caught the gas before the star blew it away."
		"disc_clears":
			return "The light of the star itself pushed the gas out."
		"clumps_collide", "great_impact":
			var giant: int = entry.facts["stirred_by"]
			if giant >= 0:
				return vary(entry, [
					"%s pulled their paths out of line. Everything near a giant ends up crossing something else." % link(giant),
					"Every time %s went by, it nudged them a little closer together." % link(giant),
					"%s is close, and nothing close to a giant keeps its own path for long." % link(giant),
				])
			return "Their paths ran too close together, and nothing was left to keep them apart."
		"moon_forms":
			if entry.facts["how"] == "impact":
				return "The blow threw molten rock into orbit, and the rock gathered itself together."
			return "%s was still wrapped in a disc of its own, a small copy of the one around the star." % link(entry.body_ids[1])
		"moon_caught":
			if kinds.has("belt_shatters"):
				return "It was a piece of the broken belt, until %s took hold of it." % link(entry.body_ids[1])
			return "It passed too slowly to get away again."
		"moon_breaks":
			return "It had drifted in close enough for %s to pull harder on its near side than its far one." % who
		"rings_fade":
			var origin: LogEntry = first_of(causes, ["moon_breaks"])
			if origin:
				return "The rings were what was left of %s, and a little more fell every year." % link(origin.body_ids[1])
		"world_named":
			return "It had taken in enough of its neighbours to clear a path of its own."
		"crust_cools":
			return "Nothing large had hit it for long enough."
		"comet_comes":
			if entry.facts["sent"]:
				return "You sent it."
			return "The far edge is full of ice left over from the beginning, and some of it still falls."
		"comet_strikes":
			if entry.facts["aimed_at"] != entry.body_ids[0]:
				return "It was heading for %s, and %s pulled it aside." % [link(entry.facts["aimed_at"]), who]
			if entry.facts["sent"]:
				return "You sent it here."
		"oceans_begin":
			var bringer: LogEntry = first_of(causes, ["comet_strikes"])
			if bringer:
				var sent: bool = bringer.facts["sent"]
				return "%s brought the last of the water it needed." % ("The comet you sent" if sent else "A comet")
			if kinds.has("star_brightens"):
				return "%s had grown bright enough to melt what had been frozen there from the start." % link(universe.star.id)
			if kinds.has("volcanoes_wake") or kinds.has("lava_floods"):
				return "Volcanoes had thickened its air until the ice could not last."
			return "The water had been in its rock from the start, and only had to cool."
		"world_freezes":
			if kinds.has("air_clears"):
				return "The brown haze had been its blanket, and the first life there had just cleared it away."
			if kinds.has("ice_advances"):
				return "The ice had been coming for a long time. White ground throws the warmth back, so in the end it won."
			var blow: LogEntry = first_of(causes, ["comet_strikes", "rock_strikes"])
			if blow and entry.step - blow.step < 400:
				if blow.kind == "comet_strikes" and blow.facts["sent"]:
					return "The comet you sent threw up enough dust to hide the star."
				return "Dust from the last strike hid the star, and it had little warmth to spare."
			return "Its air grew thin, and its warmth went with it."
		"world_thaws":
			if kinds.has("volcanoes_wake"):
				return "Volcanoes had thickened the air until it could hold some warmth."
			if kinds.has("star_brightens"):
				return "%s burns brighter than it did when the ice closed." % link(universe.star.id)
			var cold: LogEntry = first_of(causes, ["world_freezes"])
			if cold and first_of(causes_of(cold), ["air_clears", "ice_advances"]):
				return "The cold had run its course, and the light had been wearing at the ice all along."
			return "The dust settled, and the light came back."
		"oceans_boil":
			if kinds.has("volcanoes_wake"):
				return "Volcanoes thickened the air, and the heat could not get out."
			if kinds.has("star_brightens"):
				return "%s has been growing brighter all along." % link(universe.star.id)
		"air_lost":
			return "It was too small to hold on when %s flared." % link(universe.star.id)
		"volcanoes_wake":
			if kinds.has("rock_strikes") or kinds.has("comet_strikes"):
				var sent_one: LogEntry = first_of(causes, ["comet_strikes"])
				if sent_one and sent_one.facts["sent"]:
					return "The crust was cracked where your comet hit."
				return "The crust had been cracked by the last thing that hit it."
			return "It is still hot inside from being made."
		"rock_strikes":
			if kinds.has("belt_shatters"):
				return "It came from the broken belt. Pieces will be falling inward for a while."
		"world_flung":
			return "Each time %s passed, it tugged a little the same way. That was always going to end." % link(entry.body_ids[1])
		"star_brightens", "edge_reached":
			return "Every star burns hotter as it uses itself up."
	return ""


## Earlier entries worth following back to.
func causes_worth_telling(entry: LogEntry) -> Array[LogEntry]:
	var found: Array[LogEntry] = []
	for cause: LogEntry in causes_of(entry):
		if not FAINT.has(cause.kind):
			found.append(cause)
	return found


## Later entries that name this one as a cause, oldest first, leaving out the trivial.
func came_of(entry: LogEntry) -> Array[LogEntry]:
	_read_on()
	var found: Array[LogEntry] = []
	if FAINT.has(entry.kind):
		return found
	for later: LogEntry in led_to(entry):
		var routine: bool = later.kind == "world_named" or (later.kind == "great_impact" and entry.kind != "giant_grows")
		if matter(later) >= 2 and not routine:
			found.append(later)
	return found


## Every later entry that names this one as a cause, oldest first.
func led_to(entry: LogEntry) -> Array[LogEntry]:
	_read_on()
	var found: Array[LogEntry] = []
	for id: int in _led_to.get(entry.id, []):
		found.append(universe.chronicle.entry(id))
	return found


## How much an entry matters to a reader. The rules set a weight, but the tenth volcano is not
## news, and the end of a world with a name always is.
func matter(entry: LogEntry) -> int:
	_read_on()
	match entry.kind:
		"clumps_collide", "great_impact":
			if not _is_nameless(entry.body_ids[1]):
				return 3
		"comet_strikes":
			if entry.facts["sent"]:
				return 3
			if entry.facts["on"] == "gas" and entry.facts["aimed_at"] == entry.body_ids[0]:
				return 1
			return 1 if count_before(entry, true) > 2 else entry.weight
		"volcanoes_wake", "great_storm", "dust_storm", "lava_floods":
			return 1 if seen_before(entry, true) else entry.weight
		"ice_advances", "ice_retreats":
			return 1 if count_before(entry, true) > 1 else entry.weight
		"moon_caught", "rings_fade":
			return 1 if count_before(entry) > 1 else entry.weight
		"belt_shatters":
			return 1 if seen_before(entry) else entry.weight
	return entry.weight


## The latest entries that matter this much, newest first.
func latest(count: int, least: int = 2) -> Array[LogEntry]:
	var found: Array[LogEntry] = []
	var entries: Array[LogEntry] = universe.chronicle.entries
	for i: int in range(entries.size() - 1, -1, -1):
		if found.size() == count:
			break
		if matter(entries[i]) >= least:
			found.append(entries[i])
	return found


## The few things most worth telling since a step, oldest first. What the player sent comes before
## everything, then turning points, then whatever led to something. No kind twice, and no world twice
## until every other has been considered.
func most_telling(since_step: int, count: int = 3) -> Array[LogEntry]:
	var pool: Array[Array] = []
	for entry: LogEntry in universe.chronicle.entries:
		if entry.step <= since_step or matter(entry) < 2:
			continue
		var score: float = matter(entry) * 10.0
		if entry.facts.get("sent", false):
			score += 20.0
		for cause: LogEntry in causes_of(entry):
			if cause.facts.get("sent", false):
				score += 15.0
		if not seen_before(entry):
			score += 6.0
		score += minf(6.0, came_of(entry).size() * 3.0)
		pool.append([score, entry])
	var picked: Array[LogEntry] = []
	var kinds: Dictionary[String, bool] = {}
	var bodies: Dictionary[int, int] = {}
	while picked.size() < count:
		var best: LogEntry = null
		var most: float = -1.0e9
		for pair: Array in pool:
			var entry: LogEntry = pair[1]
			if kinds.has(entry.kind):
				continue
			var score: float = pair[0] - 8.0 * bodies.get(entry.body_ids[0], 0)
			if score >= most:
				most = score
				best = entry
		if best == null:
			break
		picked.append(best)
		kinds[best.kind] = true
		bodies[best.body_ids[0]] = bodies.get(best.body_ids[0], 0) + 1
	picked.sort_custom(func(a: LogEntry, b: LogEntry) -> bool: return a.id < b.id)
	return picked


# --- Dates ------------------------------------------------------------------

static func age(year: float) -> String:
	if year < 1.0:
		return "The beginning"
	if year < 1.0e6:
		return "%d thousand years in" % maxi(1, int(year / 1000.0))
	if year < 1.0e9:
		var millions: float = year / 1.0e6
		return ("%.1f million years in" if millions < 10.0 else "%.0f million years in") % millions
	return "%.2f billion years in" % (year / 1.0e9)


## Real time, for how long ago or how long until.
static func span(steps: int) -> String:
	var minutes: int = int(steps * Clock.STEP_SECONDS / 60.0)
	if minutes < 1:
		return "less than a minute"
	if minutes < 60:
		return "%d minute%s" % [minutes, "" if minutes == 1 else "s"]
	var hours: int = int(minutes / 60.0)
	if hours < 48:
		return "%d hour%s" % [hours, "" if hours == 1 else "s"]
	return "%d days" % int(hours / 24.0)


static func times(n: int) -> String:
	return "once" if n == 1 else ("twice" if n == 2 else "%s times" % number(n))


static func number(n: int) -> String:
	const WORDS: Array[String] = ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"]
	return WORDS[n] if n >= 0 and n < WORDS.size() else str(n)


# --- The words --------------------------------------------------------------

func _words(entry: LogEntry) -> String:
	var ids: Array[int] = entry.body_ids
	var who: String = link(ids[0])
	var other: String = link(ids[1]) if ids.size() > 1 else ""
	var facts: Dictionary = entry.facts
	match entry.kind:
		"cloud_gathers":
			return "a cold cloud, drifting for longer than anything can remember, begins to fall in on itself."
		"star_lights":
			var light: String = {"red": "small and red, and in no hurry", "yellow": "yellow and steady", "white": "white and fierce, and it will not last as long as most"}[facts["star"]]
			return "%s lights. It is %s." % [who, light]
		"first_clump":
			return "two grains of dust touch, and stay together. Everything solid here starts this way."
		"giant_grows":
			if facts["kind"] == "gas":
				return vary(entry, [
					"%s swallows gas faster than it can cool, and is a giant before the rest are more than rubble." % who,
					"a second giant. %s will be pulling on everything near it from now on." % who if seen_before(entry) else "%s becomes a giant. Everything near it will have to answer to it." % who,
				])
			return "%s grows huge, blue and cold, too late to catch the best of the gas." % who
		"disc_clears":
			return "the last of the gas blows away. Now nothing slows the clumps down, and they begin to hit each other."
		"clumps_collide":
			if not _is_nameless(ids[1]):
				return vary(entry, [
					"%s falls into %s, and %s hardly notices." % [other, who, who],
					"%s is gone. It came too close to %s." % [other, who],
				]) + _taken_along(entry)
			if _is_nameless(ids[0]):
				return vary(entry, ["two nameless clumps meet, and one goes on.", "one clump swallows another. Neither had a name yet."])
			return vary(entry, [
				"%s takes in %s." % [who, _small(ids[1])],
				"%s falls onto %s, and is gone." % [_small(ids[1]), who],
				"%s and %s meet. Only %s goes on." % [who, _small(ids[1]), who],
			])
		"great_impact":
			return _impact(entry, who)
		"moon_forms":
			if facts["how"] == "impact":
				return vary(entry, [
					"what was thrown up comes together again, and %s has a moon: %s." % [other, who],
					"the wreckage around %s gathers into %s. It will be there every night from now on." % [other, who],
					"%s is made from pieces of %s and of the thing that hit it." % [who, other],
				])
			return vary(entry, ["%s grows beside %s." % [who, other], "%s gains a moon, %s." % [other, who], "another moon settles around %s: %s." % [other, who]])
		"world_named":
			return {
				"hot": "%s is a world now, though a scorched one. It sits too close to the star for rain.",
				"mild": "%s is a world now, and in a good place: neither so near nor so far that water could not stay.",
				"cold": "%s is a world now, out where the light is thin.",
			}[facts["place"]] % who
		"system_settles":
			return "the falling stops. %s worlds are left, on paths that will hold." % number(facts["worlds"]).capitalize()
		"crust_cools":
			return vary(entry, ["the last glowing crack on %s closes. There is ground to stand on." % who, "%s goes dark. For the first time it has a surface." % who, "a crust forms over %s, thin at first." % who])
		"comet_comes":
			if facts["sent"]:
				return "the comet you sent has turned toward %s." % other
			return vary(entry, ["a comet is falling toward %s." % other, "something bright comes out of the dark, heading for %s." % other])
		"comet_strikes":
			return _strike(entry, who)
		"comet_passes":
			return vary(entry, ["a comet rounds the star, hits nothing, and leaves.", "a comet comes, shines for a while, and goes back to the dark.", "a stranger passes through, all tail."])
		"oceans_begin":
			if seen_before(entry, true):
				return "it rains on %s again, and the seas fill a second time." % who if count_before(entry, true) == 1 else "the seas of %s come back once more." % who
			if _was_ice(entry):
				return "the ice on %s melts for the first time since there was a %s. Under it there was a sea, all along." % [who, who]
			if seen_before(entry):
				return "%s has seas as well. That makes %s worlds here that have known rain." % [who, number(bodies_before(entry) + 1)]
			return "it rains on %s, and does not stop for a thousand years. When the sky clears there is a sea." % who
		"world_freezes":
			if seen_before(entry, true):
				return "the ice closes over %s again. That is %s now." % [who, times(count_before(entry, true) + 1)]
			return "the ice comes down from the poles of %s and meets in the middle. The seas are still there, underneath." % who
		"world_thaws":
			if seen_before(entry, true):
				return "%s thaws again." % who
			return "the ice on %s cracks from coast to coast, and there is open water." % who
		"oceans_boil":
			return "the seas of %s go up as steam. The steam holds the heat in, so there is no way back." % who
		"air_lost":
			return "the last of the air over %s is blown off into space. Its sky is black at noon." % who
		"volcanoes_wake":
			return vary(entry, [
				"%s opens along its old scars, and the sky fills with ash." % who if _was_hit(entry) else "volcanoes wake on %s, and its air thickens." % who,
				"%s is erupting. Its air grows heavier by the year." % who,
				"fire on %s, seen from everywhere on the night side." % who,
			])
		"rock_strikes":
			var size: float = facts["size"]
			if size > 0.6:
				return _vary_on(entry, "large", [
					"a rock as wide as a country hits %s. Some of the hole is still there." % who,
					"%s shakes all the way through. The rock that did it was as wide as a country." % who,
					"something enormous comes down on %s, and the far side of the world bulges." % who,
					"the ground of %s runs like water around the place where the rock came down." % who,
				])
			if size > 0.35:
				return vary(entry, ["a large rock comes down on %s and leaves a scar you can see from here." % who, "%s is hit, hard. Dust goes all the way round." % who, "a rock takes a bite out of %s." % who, "%s has a new hole in it, with a mountain in the middle." % who, "a falling rock turns night into day on one side of %s." % who])
			return vary(entry, ["a stray rock hits %s." % who, "something small comes down on %s." % who, "%s gains a crater." % who])
		"moon_caught":
			return vary(entry, [
				"%s catches a passing stone and keeps it. %s circles the wrong way round." % [other, who],
				"%s was only passing through. Now it belongs to %s, and goes round backwards." % [who, other],
				"%s has a new moon, small and crooked: %s. Nobody would call it round." % [other, who],
				"%s comes too close to %s, slows, and stays." % [who, other],
				"a stray stone, %s, takes up with %s. It goes round against the traffic." % [who, other],
			])
		"moon_breaks":
			return vary(entry, ["%s comes too close to %s and is pulled to pieces. The pieces spread into rings." % [other, who], "%s is gone. %s wears what is left of it as rings." % [other, who], "%s cracks, and then comes apart, one night over %s. By the end there is a ring." % [other, who], "%s had been getting nearer to %s for as long as it had been there. Now it is a band of light." % [other, who]])
		"rings_fade":
			return vary(entry, [
				"the last of the rings rain down on %s." % who,
				"%s has no rings any more. They fell, a grain at a time." % who,
				"there is nothing round %s now but a little dust, and then not even that." % who,
				"the rings of %s have thinned until the stars show through, and then there are only the stars." % who,
			])
		"world_flung":
			return "%s is thrown out by %s. It leaves with whatever it had, and will not see light again." % [who, other]
		"star_flares":
			return vary(entry, ["%s flares. %s, closest in, takes the worst of it." % [who, other], "%s throws off a storm of light, and %s is in the way." % [who, other], "a flare on %s. There are lights in the skies of every world with air." % who])
		"storm_rises":
			return vary(entry, ["a storm opens on %s, wide enough to lose a world in." % who, "%s has a new storm. Ones like it can outlast mountains." % who])
		"storm_ends":
			return vary(entry, ["the great storm on %s blows itself out." % who, "the storm on %s closes like an eye." % who])
		"belt_shatters":
			return vary(entry, ["two big rocks in the belt hit each other. The pieces have to go somewhere.", "the belt breaks up a little more, and stones begin to fall inward."])
		"star_brightens":
			return vary(entry, [
				"%s is noticeably brighter than it was. Every world here feels it." % who,
				"%s has grown brighter again. Noon is hotter everywhere." % who,
				"%s is more than twice as bright as when it lit. There is less time left than there was." % who,
			])
		"edge_reached":
			return "%s has burned nearly all it had. What comes next is the end of it." % who
	return ""


func _impact(entry: LogEntry, who: String) -> String:
	var lost: int = entry.body_ids[1]
	var share: float = entry.facts["share"]
	var size: String = "nearly as big as itself" if share > 0.75 else ("half its size" if share > 0.42 else "a third its size")
	if _is_nameless(lost):
		return vary(entry, [
			"%s is hit by another young world, %s. Both melt, and one is left." % [who, size],
			"a world %s runs into %s. It never had a name." % [size, who],
			"%s and a rival %s meet head on. %s keeps the orbit." % [who, size, who],
		])
	var words: String = "%s falls into %s. It had a name and a sky, and now it is part of something else." % [link(lost), who]
	return words + _taken_along(entry)


## The moons that went with a lost world.
func _taken_along(entry: LogEntry) -> String:
	var gone: Array[String] = []
	for id: int in universe.fates:
		if id != entry.body_ids[1] and universe.fates[id]["entry"] == entry.id:
			gone.append(link(id))
	return "" if gone.is_empty() else " %s went with it." % " and ".join(gone)


func _strike(entry: LogEntry, who: String) -> String:
	var facts: Dictionary = entry.facts
	var comet: String = "your comet" if facts["sent"] else "a comet"
	if facts["aimed_at"] != entry.body_ids[0]:
		return "%s never reaches %s. %s catches it on the way in, and wears the bruise for a while." % [comet, link(facts["aimed_at"]), who]
	var before: float = facts["water_before"]
	match facts["on"]:
		"molten":
			return "%s falls into %s while the ground is still liquid. The water goes up as steam, and waits." % [comet, who]
		"dry":
			if before < 0.05 and seen_before(entry, true):
				return _vary_on(entry, "dried", [
					"%s hits %s, which had dried out again." % [comet, who],
					"%s wets the ground on %s, as one did before. The last lot did not stay." % [comet, who],
					"rain on %s, from %s, for the length of one season." % [who, comet],
				])
			if before < 0.05:
				return _vary_on(entry, "dried", [
					"%s breaks open on %s, which had never had water before." % [comet, who],
					"the first water %s ever had comes down all at once, inside %s." % [who, comet],
					"%s leaves a lake on %s, which had been dry since it was made." % [comet, who],
				])
			return "%s hits %s, and there is a little more water in the dust." % [comet, who]
		"ocean":
			return vary(entry, ["%s comes down in the sea on %s. The wave goes round twice." % [comet, who], "%s hits the water on %s, and the sky goes brown." % [comet, who], "the sea on %s stands up where %s went in, and takes days to lie down." % [who, comet], "%s falls into the sea on %s. The far coast hears it before it sees it." % [comet, who]])
		"frozen":
			return _vary_on(entry, "frozen", [
				"%s hits the ice on %s, and the hole freezes over." % [comet, who],
				"%s breaks through the ice on %s. For a day there is open water, and steam." % [comet, who],
				"ice falls on ice. %s has a new white star on it, with long cracks for arms." % who,
				"%s comes down on %s and is ice again by morning." % [comet, who],
				"the ice of %s rings like a bell when %s lands. Then it is quiet." % [who, comet],
			])
		"steam":
			return _vary_on(entry, "steam", [
				"%s boils away in the sky of %s before it lands." % [comet, who],
				"%s goes into the clouds of %s and does not come out." % [comet, who],
				"%s adds a little more steam to %s, which had enough." % [comet, who],
			])
	return vary(entry, ["%s disappears into %s, leaving a dark mark on the clouds." % [comet, who], "%s swallows %s without slowing down." % [who, comet]])


# --- Finding things out -----------------------------------------------------

func link(id: int) -> String:
	var called: String = universe.name_of(id)
	return "[url=%d]%s[/url]" % [id, called] if called != "" else "a nameless clump"


func _small(id: int) -> String:
	return "a smaller clump" if _is_nameless(id) else link(id)


func _is_nameless(id: int) -> bool:
	return universe.name_of(id) == ""


## Takes turns, so the same wording never comes twice running.
func vary(entry: LogEntry, ways: Array[String]) -> String:
	return ways[_turn.get(entry.id, 0) % ways.size()]


## The same for one branch of a kind, counted apart so that its few wordings don't fall in step with the rest.
func _vary_on(entry: LogEntry, branch: String, ways: Array[String]) -> String:
	var before: int = 0
	for one: LogEntry in universe.chronicle.entries:
		if one.id >= entry.id:
			break
		if one.kind == entry.kind and _branch(one) == branch:
			before += 1
	return ways[before % ways.size()]


func _branch(entry: LogEntry) -> String:
	if entry.kind == "rock_strikes":
		return "large" if entry.facts["size"] > 0.6 else "small"
	if entry.facts["on"] == "dry":
		return "dried" if entry.facts["water_before"] < 0.05 else "damp"
	return entry.facts["on"]


func count_before(entry: LogEntry, same_body: bool = false) -> int:
	if not same_body:
		return _nth.get(entry.id, 0)
	var count: int = 0
	for one: LogEntry in universe.chronicle.about(entry.body_ids[0]):
		if one.id < entry.id and one.kind == entry.kind and one.body_ids[0] == entry.body_ids[0]:
			count += 1
	return count


func seen_before(entry: LogEntry, same_body: bool = false) -> bool:
	return count_before(entry, same_body) > 0


## How many different bodies this had happened to already.
func bodies_before(entry: LogEntry) -> int:
	var bodies: Dictionary[int, bool] = {}
	for one: LogEntry in universe.chronicle.entries:
		if one.id < entry.id and one.kind == entry.kind:
			bodies[one.body_ids[0]] = true
	return bodies.size()


## True when the sea came out of ice, and not out of the sky.
func _was_ice(entry: LogEntry) -> bool:
	return first_of(causes_of(entry), ["star_brightens", "volcanoes_wake", "lava_floods"]) != null


func _was_hit(entry: LogEntry) -> bool:
	return first_of(causes_of(entry), ["rock_strikes", "comet_strikes"]) != null


func causes_of(entry: LogEntry) -> Array[LogEntry]:
	var found: Array[LogEntry] = []
	for id: int in entry.causes:
		found.append(universe.chronicle.entry(id))
	return found


func first_of(among: Array[LogEntry], kinds: Array[String]) -> LogEntry:
	for one: LogEntry in among:
		if kinds.has(one.kind):
			return one
	return null


func _read_on() -> void:
	var entries: Array[LogEntry] = universe.chronicle.entries
	while _read_to < entries.size():
		var entry: LogEntry = entries[_read_to]
		_nth[entry.id] = _counts.get(entry.kind, 0)
		_counts[entry.kind] = _nth[entry.id] + 1
		var sort: String = entry.kind
		if LifeTeller.KINDS.has(sort):
			for fact: String in ["how", "why", "by", "thanks", "where"]:
				sort += " %s" % entry.facts.get(fact, "")
		_turn[entry.id] = _turns.get(sort, 0)
		_turns[sort] = _turn[entry.id] + 1
		for cause: int in entry.causes:
			if not _led_to.has(cause):
				_led_to[cause] = []
			_led_to[cause].append(entry.id)
		_read_to += 1
