## The wording for climate, life and creatures. Teller hands these kinds over, and lends its memory of
## what has been told, so that nothing is worded the same way twice running.
class_name LifeTeller
extends RefCounted

const KINDS: Array[String] = [
	"life_begins", "air_clears", "life_moves_ashore", "animals_appear", "life_dies_back", "life_recovers", "life_ends",
	"land_changes", "ice_advances", "ice_retreats", "lava_floods", "great_storm", "dust_storm", "shield_fails", "life_let_in",
	"species_appears", "species_changes", "species_moves", "species_turns", "species_pairs", "species_endures",
	"species_vanishes", "species_returns", "species_spreads", "species_dwindles", "species_ends",
]
const PLACES: Dictionary[String, String] = {
	"sea": "the open sea", "deep": "the deep water", "shore": "the shore", "land": "dry land", "ice": "the edge of the ice",
}
const AT: Dictionary[String, String] = {
	"sea": "in the open sea", "deep": "in the deep water", "shore": "on the shore", "land": "on dry land", "ice": "at the edge of the ice",
}
## Facts call plants by one word. This is how a sentence says them.
const COVER: Dictionary[String, String] = {
	"none": "nothing", "mats": "mats", "reefs": "reefs", "moss": "moss", "forest": "forest", "grassland": "grass",
}


static func words(t: Teller, entry: LogEntry) -> String:
	if entry.kind.begins_with("species_"):
		return _creature_words(t, entry)
	return _world_words(t, entry)


static func reason(t: Teller, entry: LogEntry) -> String:
	if entry.kind.begins_with("species_"):
		return _creature_reason(t, entry)
	return _world_reason(t, entry)


## Creatures are always "the Hillwings", many at once.
static func the(t: Teller, id: int) -> String:
	return "the " + t.link(id)


static func the_all(t: Teller, ids: Array[int]) -> String:
	var said: Array[String] = []
	for id: int in ids:
		said.append(the(t, id))
	if said.size() < 2:
		return "".join(said)
	return ", ".join(said.slice(0, -1)) + " and " + said[-1]


## "400 million years"
static func years(length: float) -> String:
	if length >= 1.0e9:
		return "%.1f billion years" % (length / 1.0e9)
	if length >= 1.0e6:
		return "%d million years" % roundi(length / 1.0e6)
	return "%d thousand years" % maxi(1, roundi(length / 1000.0))


# --- Worlds -----------------------------------------------------------------

static func _world_words(t: Teller, entry: LogEntry) -> String:
	var who: String = t.link(entry.body_ids[0])
	var facts: Dictionary = entry.facts
	match entry.kind:
		"life_begins":
			return _beginning(t, entry, who)
		"air_clears":
			return t.vary(entry, [
				"the brown haze over %s thins, and one day the sky is blue. Things too small to see did that, by breathing." % who,
				"%s has a blue sky. It took the smallest things in the sea longer than anyone was counting." % who,
				"the air of %s fills with oxygen, and the haze burns off. You can see the ground from here now." % who,
			])
		"life_moves_ashore":
			return _ashore(t, entry, who)
		"animals_appear":
			var among: String = {
				"forest": "between the trees", "grassland": "in the long grass", "moss": "in the moss", "reefs": "among the reefs", "mats": "between the mats",
			}.get(facts["form"], "in the shallows")
			if t.seen_before(entry, true):
				return t.vary(entry, [
					"there are herds on %s again, %s. They look nothing like the last ones." % [who, among],
					"it is loud again on %s, %s." % [who, among],
					"%s has animals to spare once more. They live %s." % [who, among],
				])
			return t.vary(entry, [
				"something moves %s on %s, and it is not the wind." % [among, who],
				"%s has animals. They are small and soft, and they live %s." % [who, among],
				"for the first time, something on %s looks back. It lives %s." % [who, among],
			])
		"life_dies_back":
			return _dying(t, entry, who) + _toll(t, entry)
		"life_recovers":
			return _recovery(t, entry, who)
		"life_ends":
			var end: String = {
				"cold": "the last living thing on %s freezes. The ice keeps the shape of it.",
				"heat": "it grows too hot on %s for anything to go on living. The last to go were the smallest, who had also been the first.",
				"dust": "the dust over %s does not clear in time. Nothing lives there now.",
				"lava": "the ground of %s turns over, and what lived on it is gone.",
				"thin_air": "the air of %s gives out, and everything that needed it. That was everything.",
				"poison_air": "the air of %s turns to poison, and nothing gets used to it in time.",
			}.get(facts["by"], "nothing lives on %s any more.") % who
			return end + _toll(t, entry)
		"land_changes":
			return _new_cover(t, entry, who)
		"ice_advances":
			return t.vary(entry, [
				"the ice on %s starts to come down from the poles. It is in no hurry." % who,
				"%s turns cold. Every winter leaves a little more snow than summer can take away." % who,
				"white spreads over %s from both ends." % who,
				"another long cold on %s. The coasts move out as the ice locks up the sea." % who,
			])
		"ice_retreats":
			return t.vary(entry, [
				"the ice on %s draws back, and leaves lakes where it lay." % who,
				"%s warms. Meltwater cuts new valleys on its way to the sea." % who,
				"the long cold on %s ends. The ground under the ice has not seen the sky in ages." % who,
			])
		"lava_floods":
			return t.vary(entry, [
				"the ground of %s splits, and lava runs out over it for a million years." % who,
				"%s bleeds. A whole country of it is under black rock." % who,
				"lava floods %s from one horizon to the next. You can see the glow from here." % who,
			])
		"great_storm":
			return t.vary(entry, [
				"one storm on %s goes round the world and meets itself." % who,
				"a storm forms over the seas of %s and will not come ashore, and will not end." % who,
				"%s disappears under a single white spiral for a while." % who,
				"it blows on %s until the coast is a different shape." % who,
			])
		"dust_storm":
			return t.vary(entry, [
				"dust rises on %s and covers all of it." % who,
				"%s has lost its face for a while. It is only wind and dust." % who,
				"a storm of red dust closes over %s from pole to pole." % who,
			])
		"shield_fails":
			return t.vary(entry, [
				"the iron heart of %s slows, and its shield goes down. From now on every flare reaches the ground." % who,
				"%s has lost its shield. The star will take its air a little at a time." % who,
				"there are no more lights in the night sky of %s. Whatever held the star off has stopped." % who,
			])
		"life_let_in":
			return "from here on, the worlds of %s may come alive, if they can manage it." % who
	return ""


static func _new_cover(t: Teller, entry: LogEntry, who: String) -> String:
	if entry.facts["form"] == "forest":
		if entry.facts["before"] == "moss":
			return t.vary(entry, ["the moss on %s has been growing taller. Now there are trees." % who, "%s has forests. It is dark under them, for the first time." % who])
		return t.vary(entry, ["trees close over the plains of %s." % who, "the grass of %s goes under the trees, a little further each year." % who])
	if entry.facts["before"] == "moss":
		return "grass comes up through the moss on %s, and runs to the horizon." % who
	return t.vary(entry, ["the forests of %s break up, and there is grass between them, and then only grass." % who, "%s is losing its trees. The wind can cross it now." % who])


static func _beginning(t: Teller, entry: LogEntry, who: String) -> String:
	var coasts: String = {"rust": " Its coasts will turn the colour of rust.", "violet": " Its coasts will turn violet.", "green": " Its coasts will turn green."}.get(entry.facts["tint"], "")
	if t.seen_before(entry, true):
		return "life begins on %s a second time, from nothing. It knows nothing of what was there before.%s" % [who, coasts] if t.count_before(entry, true) == 1 else "%s comes alive once more. It does not give up easily.%s" % [who, coasts]
	var said: String = ""
	match entry.facts["where"]:
		"rock":
			said = "a stone that was knocked off %s falls on %s. Something inside it is still alive." % [t.link(entry.body_ids[1]) if entry.body_ids.size() > 1 else "another world", who]
		"comet":
			said = "in the water a comet brought to %s, something has begun to copy itself." % who
		"vent":
			said = t.vary(entry, [
				"far down in the dark, beside a hot crack in the sea floor of %s, something has begun to copy itself." % who,
				"something is alive on %s, in the one warm place at the bottom of the sea." % who,
			])
		"shore":
			said = t.vary(entry, [
				"in a warm pool on %s that the sea keeps filling and leaving, something has begun to copy itself." % who,
				"there is a scum on the rock pools of %s. It is alive." % who,
			])
		"ice":
			said = "in the thin water between the ice and the rock on %s, something is alive." % who
		_:
			said = "something on %s is alive." % who
	if t.seen_before(entry):
		said += " That makes %s worlds here that have known it." % Teller.number(t.bodies_before(entry) + 1)
	return said + coasts


static func _ashore(t: Teller, entry: LogEntry, who: String) -> String:
	if t.seen_before(entry, true):
		return "green creeps up out of the water on %s, as it did once before." % who
	if entry.facts["tides"]:
		return t.vary(entry, [
			"the tides of %s have been leaving things on the rocks for ages. Now one of them has stayed there, and grown." % who,
			"twice a day the sea on %s goes a long way out. Something has learned to wait for it, and then not to need it." % who,
		])
	return t.vary(entry, [
		"something on %s climbs out of the water and holds on to the rock. The land will not be bare again for a while." % who,
		"a line of colour follows the rivers of %s inland." % who,
		"the bare ground of %s has its first plants. They are no taller than a fingernail." % who,
	])


static func _dying(t: Teller, entry: LogEntry, who: String) -> String:
	var facts: Dictionary = entry.facts
	var lost: float = facts["lost"]
	var strike: LogEntry = t.first_of(t.causes_of(entry), ["comet_strikes", "rock_strikes"])
	var said: String = ""
	match facts["by"]:
		"cold":
			said = t.vary(entry, ["the cold takes %s of everything alive on %s." % [_share(lost), who], "winter on %s goes on too long. It takes %s of what lived there." % [who, _share(lost)]])
		"heat":
			said = t.vary(entry, ["it is too hot on %s, for too long. That is the end of %s of what lived there." % [who, _share(lost)], "the shallows of %s go sour in the heat, and take %s of the life with them." % [who, _share(lost)]])
		"dust":
			if strike:
				said = t.vary(entry, [
					"the sky over %s stays dark long after the strike. It costs %s of the life there." % [who, _share(lost)],
					"nothing grows on %s in the dark. %s of what lived there starves." % [who, _share(lost).capitalize()],
					"dust hides the star from %s, and %s of its life dies waiting for morning." % [who, _share(lost)],
				])
			else:
				said = "dust shuts out the light on %s, and %s of its life goes with it." % [who, _share(lost)]
		"lava":
			said = t.vary(entry, ["what the lava on %s does not bury, its smoke does. %s of the life there is gone." % [who, _share(lost).capitalize()], "the rain on %s turns to acid, and %s of what lived there is lost." % [who, _share(lost)]])
		"thin_air":
			said = "there is less to breathe on %s every year. %s of its life runs out of it." % [who, _share(lost).capitalize()]
		"poison_air":
			said = t.vary(entry, ["the smoke of %s does not blow away. It settles in the low places, and %s of the life there goes quiet." % [who, _share(lost)], "the volcanoes have given %s new air, and it is poison. %s of what lived there is dead of it." % [who, _share(lost).capitalize()], "what comes out of the ground on %s is not fit to breathe. %s of everything there stops breathing." % [who, _share(lost).capitalize()]])
		_:
			said = "%s loses %s of everything alive." % [who, _share(lost)]
	return said + _refuge(facts["left"], lost)


## Where life held on.
static func _refuge(left: String, lost: float) -> String:
	if lost < 0.5:
		return ""
	return {
		"seas": " In the open sea it goes on.", "deep": " Only the deep water hardly notices.", "shore": " A thin line of it holds on along the shore.",
		"land": " What is left is on the land, a long way from anything.", "ice": " What is left is under the ice.",
	}.get(left, "")


## A bare share, so it can stand at either end of a sentence.
static func _share(lost: float) -> String:
	if lost > 0.93: return "nearly all"
	if lost > 0.8: return "nine tenths" if lost > 0.87 else "five sixths"
	if lost > 0.7: return "three quarters"
	if lost > 0.58: return "two thirds"
	if lost > 0.42: return "half"
	if lost > 0.28: return "a third"
	return "a part"


## The creatures it took, and one that came through, told with the disaster and not after it.
static func _toll(t: Teller, entry: LogEntry) -> String:
	var dead: Array[int] = []
	var lived: LogEntry = null
	for later: LogEntry in t.led_to(entry):
		if later.kind in ["species_ends", "species_vanishes"]:
			dead.append(later.body_ids[0])
		elif later.kind == "species_endures" and (lived == null or lived.facts["thanks"] == "luck"):
			lived = later
	var said: String = ""
	if dead.size() > 3:
		said = " %s kinds of animal are gone, %s among them." % [Teller.number(dead.size()).capitalize(), the(t, dead[0])]
	elif not dead.is_empty():
		said = " It took %s." % the_all(t, dead)
	if lived:
		said += " " + t.capital(_endurance(t, lived))
	return said


static func _recovery(t: Teller, entry: LogEntry, who: String) -> String:
	var now: String = COVER[entry.facts["form"]]
	var before: String = COVER[entry.facts["before"]]
	if before == now or before == "nothing":
		var there: String = "There are %s in the shallows" % now if now in ["mats", "reefs"] else "There is %s" % now
		return t.vary(entry, [
			"%s is coming back to life. %s again." % [who, there],
			"%s has a colour again. %s, as before." % [who, there],
			"it takes a very long time, but %s fills up. %s once more." % [who, there],
		])
	return t.vary(entry, [
		"%s fills up again, but not with what it had. Where there was %s, there is %s." % [who, before, now],
		"the %s of %s never came back. %s got there first." % [before, who, now.capitalize()],
		"%s is full of life again. It has forgotten %s, and is all %s now." % [who, before, now],
	]).replace("was mats", "were mats").replace("was reefs", "were reefs").replace("is mats", "are mats").replace("is reefs", "are reefs")


static func _world_reason(t: Teller, entry: LogEntry) -> String:
	var who: String = t.link(entry.body_ids[0])
	var causes: Array[LogEntry] = t.causes_of(entry)
	var strike: LogEntry = t.first_of(causes, ["comet_strikes", "rock_strikes"])
	var kinds: Array[String] = []
	for cause: LogEntry in causes:
		kinds.append(cause.kind)
	match entry.kind:
		"life_begins":
			if entry.facts["where"] == "rock":
				return "A strike there threw stones into space, and one of them came all this way."
			if strike and strike.facts.get("sent", false):
				return "The water it began in came on the comet you sent."
			if entry.facts["where"] == "comet":
				return "Comets carry more than ice."
			return "It had water, a little warmth, and a very long time."
		"air_clears":
			return "Everything alive there had been letting out oxygen for ages, until the rocks could take in no more."
		"life_moves_ashore":
			if entry.facts["tides"]:
				return "A large moon pulls the sea there a long way up the rocks, and a long way back."
			return "There was enough oxygen by then to soften the light, and nobody else wanted the land."
		"animals_appear":
			return "There was air to burn, and something to eat."
		"life_dies_back", "life_ends":
			if strike:
				if strike.facts.get("sent", false):
					return "It began with the comet you sent."
				return "It began with %s." % ("a comet" if strike.kind == "comet_strikes" else "a rock from the sky")
			if kinds.has("lava_floods") or kinds.has("volcanoes_wake"):
				return "The lava let out more gas than the sky could carry."
			if kinds.has("oceans_boil"):
				return "The seas had gone, and there was nowhere left to be."
			if kinds.has("world_freezes") or kinds.has("ice_advances"):
				return "The ice left very little room."
			if kinds.has("star_brightens"):
				return "%s had grown too bright." % t.link(t.universe.star.id)
			if kinds.has("shield_fails"):
				return "With no shield, the star had been wearing the air away."
		"life_recovers":
			return {
				"seas": "It had to start over from the sea.",
				"deep": "What was left had been waiting in the deep, where nothing much ever changes.",
				"shore": "It came back along the shore, where the last of it had been holding on.",
				"land": "A few patches had come through on high ground, and it spread from those.",
				"ice": "The last of it had been living at the edge of the ice, and followed the melting.",
			}.get(entry.facts["left"], "So much had died that there was room for something else.")
		"land_changes":
			if kinds.has("ice_advances"):
				return "The ice made the air dry, and trees need rain."
			if kinds.has("ice_retreats"):
				return "The ice had gone, and the rain had come back."
			if kinds.has("star_brightens"):
				return "It had grown warm enough for them."
			return "Whatever grew tallest got the light."
		"ice_advances":
			if strike:
				return "Dust from the last strike cooled it enough to start."
			if kinds.has("air_clears"):
				return "The old haze had been keeping it warm."
			if kinds.has("life_moves_ashore"):
				return "Its new plants had drawn the warmth out of the air."
		"ice_retreats":
			if kinds.has("volcanoes_wake") or kinds.has("lava_floods"):
				return "Volcanoes had thickened the air again."
		"lava_floods":
			if strike:
				return "The rock had been cracked by what fell on it."
		"shield_fails":
			return "It was a small world, and its heart had cooled."
		"life_let_in":
			return "You said yes."
	return ""


# --- Creatures --------------------------------------------------------------

static func _creature_words(t: Teller, entry: LogEntry) -> String:
	var facts: Dictionary = entry.facts
	var who: String = the(t, entry.body_ids[0])
	var world: String = t.link(entry.body_ids[1])
	var other: String = the(t, entry.body_ids[2]) if entry.body_ids.size() > 2 else ""
	match entry.kind:
		"species_appears":
			return _arrival(t, entry, who, world)
		"species_changes":
			return _change(t, entry, who, world, other)
		"species_moves":
			return _move(t, entry, who, world, other)
		"species_turns":
			var old: String = the(t, facts["after"])
			return t.vary(entry, [
				"%s can no longer live on %s, so they have started on %s." % [who, old, other],
				"it is %s that %s hunt now. It used to be %s." % [other, who, old],
			])
		"species_pairs":
			return _pairing(t, entry, who, world, other)
		"species_endures":
			return _endurance(t, entry)
		"species_vanishes":
			return t.vary(entry, ["nobody sees %s on %s any more." % [who, world], "%s are not where they used to be, or anywhere else on %s." % [who, world]])
		"species_returns":
			var gone: String = years(entry.year - t.causes_of(entry)[0].year)
			return t.vary(entry, [
				"%s are back. Nothing had seen one on %s for %s." % [who, world, gone],
				"%s were not gone after all. They had been somewhere on %s for %s, being very few." % [who, world, gone],
				"after %s, something steps out of hiding on %s. It is one of %s." % [gone, world, who],
			])
		"species_spreads":
			var without: String = the(t, facts["without"])
			return t.vary(entry, [
				"nothing hunts %s now that %s are gone. They are all over %s." % [who, without, PLACES[facts["home"]]],
				"without %s to thin them out, %s double, and double again." % [without, who],
			])
		"species_dwindles":
			if facts["why"] == "partner":
				return t.vary(entry, ["%s are hard to find without %s. They had forgotten how to live alone." % [who, other], "%s learn to do without %s. Most of them do not learn in time." % [who, other]])
			return t.vary(entry, [
				"%s have eaten %s bare. Now there is nothing on it but %s, and fewer every year." % [who, PLACES[facts["home"]], who],
				"there were too many of %s, and then there was nothing left to eat. A few are still about." % who,
			])
		"species_ends":
			return _ending(t, entry, who, world, other)
	return ""


static func _arrival(t: Teller, entry: LogEntry, who: String, world: String) -> String:
	var facts: Dictionary = entry.facts
	var parent: String = the(t, facts["from"]) if facts["from"] >= 0 else ""
	match facts["how"]:
		"first":
			if t.seen_before(entry):
				return "of everything that crawls or swims on %s, %s are the first to be worth a name. %s" % [world, who, _looks(facts)]
			return "%s are the first animals on %s to be worth a name. %s" % [who, world, _looks(facts)]
		"heir":
			var gone: String = the(t, entry.body_ids[-1])
			return t.vary(entry, [
				"nobody on %s has lived %s since %s. Some of %s move in, and turn into something new: %s." % [world, AT[facts["home"]], gone, parent, who],
				"%s take the place that %s left. They are what became of %s that went looking." % [who, gone, parent],
			])
		"hunter":
			var prey: String = the(t, facts["prey"])
			if facts["from"] == facts["prey"]:
				return "some of %s have started eating the rest. They are %s now." % [prey, who]
			if _hunted_before(t, entry):
				return t.vary(entry, ["there is something new after %s: %s, out of %s." % [prey, who, parent], "%s have come for %s. It is not the first time something has." % [who, prey]])
			return t.vary(entry, [
				"one branch of %s has found out that %s can be eaten. They are called %s." % [parent, prey, who],
				"%s come out of %s, and they do not graze. They are after %s, who have never had to run before." % [who, parent, prey],
				"%s on %s look up from eating for the first time. %s have arrived." % [prey, world, t.capital(who)],
			])
		"cut_off":
			var strike: LogEntry = t.first_of(t.causes_of(entry), ["comet_strikes", "rock_strikes"])
			var cause: String = "your comet" if strike and strike.facts.get("sent", false) else "the strike"
			if facts["home"] == "land":
				return t.vary(entry, [
					"when the dust settles after %s, a few of %s are inside the crater, and cannot get out. Ages later they are something else: %s." % [cause, parent, who],
					"the wall that %s threw up on %s has %s on one side and %s on the other. They used to be the same." % [cause, world, parent, who],
				])
			return t.vary(entry, [
				"%s closed off a piece of the sea on %s, with some of %s inside. It has made %s of them." % [cause, world, parent, who],
				"a round bay on %s, left by %s. %s live there and nowhere else. They were %s once." % [world, cause, t.capital(who), parent],
			])
	var from: String = _home_before(t, entry)
	if from != facts["home"]:
		return _new_home(t, entry, who, world, parent, from)
	var newest: String = facts["gifts"][-1]
	var began: String = {
		"sleeps": "some of %s begin to sleep through the bad years. They wake up as %s.",
		"burrows": "some of %s take to digging, and hardly come up again. They are %s now.",
		"armour": "some of %s are born with plates on their backs. They do well, and become %s.",
		"warm": "some of %s learn to make their own heat. They become %s, and are always hungry.",
		"small": "some of %s get smaller with every age, until they are %s.",
		"huge": "some of %s grow, and go on growing. By the time they stop they are %s.",
		"wanders": "some of %s follow the seasons one year and do not come home. They are %s now.",
		"builds": "some of %s begin to pile up walls and live behind them. They become %s.",
		"glows": "some of %s begin to make their own light. They become %s.",
	}[newest]
	return t.vary(entry, [
		began % [parent, who],
		"%s and %s were one kind, not long ago. %s" % [parent, who, _gift_sentence(newest)],
		began % [parent, who],
	])


static func _new_home(t: Teller, entry: LogEntry, who: String, world: String, parent: String, from: String) -> String:
	match entry.facts["home"]:
		"deep":
			return t.vary(entry, [
				"some of %s sink out of the light and stay down there. They become %s." % [parent, who],
				"there is something in the deep water of %s now. %s went down after what falls from above, and are what is left of some of %s." % [world, t.capital(who), parent],
			])
		"shore":
			if from == "land":
				return "some of %s come down to the water and stay beside it. They are %s now." % [parent, who]
			return t.vary(entry, [
				"the tide goes out on %s and leaves some of %s behind. They get used to it, and become %s." % [world, parent, who],
				"%s live half in the water and half out of it. Nothing on %s had tried that before %s came to it." % [who, world, parent] if not _lived_in_before(t, entry) else "%s come up on to the rocks of %s. They were %s, before." % [who, world, parent],
			])
		"land":
			return t.vary(entry, [
				"some of %s follow the rain inland and do not go back to the water. They are %s now." % [parent, who],
				"%s walk on dry land on %s. Their parents, %s, only visited it." % [who, world, parent],
			]).replace("walk on", "live on")
		"ice":
			return "some of %s live along the edge of the ice on %s now, where the melting feeds them. They have become %s." % [parent, world, who]
	if from == "deep":
		return "some of %s come up into the light, and find that they like it. They become %s." % [parent, who]
	if from == "ice":
		return "some of %s let go of the ice and swim off into open water. They are %s now." % [parent, who]
	return "some of %s go back into the sea and forget the shore. They become %s." % [parent, who]


static func _change(t: Teller, entry: LogEntry, who: String, world: String, other: String) -> String:
	var gift: String = entry.facts["gift"]
	match entry.facts["why"]:
		"hunted":
			return {
				"armour": t.vary(entry, ["%s have grown plates, and %s break their teeth on them." % [who, other], "%s are harder to bite than they were. %s will have noticed." % [who, t.capital(other)]]),
				"burrows": t.vary(entry, ["%s have learned to dig. %s wait at the holes, and go hungry." % [who, t.capital(other)], "by day there is not one of %s to be seen. They are under the ground, where %s cannot follow." % [who, other]]),
				"huge": "%s have grown so big that %s keep their distance." % [who, other],
			}[gift]
		"cold":
			if gift == "warm":
				return t.vary(entry, ["%s have learned to keep warm. On %s, now, nothing else matters as much." % [who, world], "%s carry their own summer about with them, under thick coats." % who])
			return t.vary(entry, ["%s sleep through the worst of the cold on %s, a little longer each age." % [who, world], "%s have stopped fighting the winter. They sleep until it is over." % who])
		"dark":
			return t.vary(entry, [
				"%s have begun to glow. Where they live, it is the only light there is." % who,
				"there are lights in the deep water of %s. They are %s, looking for each other." % [world, who],
				"%s have made themselves lamps." % who,
			])
		"hunger":
			if gift == "small":
				return t.vary(entry, ["%s are half the size they were. Small things need less." % who, "hunger has made %s little. It has also kept them alive." % who])
			return t.vary(entry, ["%s no longer stay anywhere long. There is never enough in one place." % who, "%s have become travellers, because they had to." % who])
		"chase":
			if gift == "burrows":
				return t.vary(entry, ["%s have learned to dig as well. %s are not safe down there any more." % [who, t.capital(other)], "%s went under the ground, and now %s have followed them." % [other, who]])
			return t.vary(entry, ["%s have grown as big as what they hunt. %s are not too large for them now." % [who, t.capital(other)], "%s grew, so %s have grown too." % [other, who]])
		"grass":
			if gift == "huge":
				return t.vary(entry, ["%s came out of the trees, and in the open they have grown huge." % who, "there is grass as far as %s can see. They eat it, and grow." % who])
			return t.vary(entry, ["the forest is gone, so %s have learned to walk. They follow the rain." % who, "%s cross %s from one end to the other now, after the grass." % [who, world]])
		"room":
			var gone: String = the(t, t.causes_of(entry)[0].body_ids[0])
			return t.vary(entry, [
				"with %s out of the way, %s have grown enormous." % [gone, who],
				"%s used to live around %s. Now they are the biggest thing in sight, and still growing." % [who, gone],
			])
	return ""


static func _move(t: Teller, entry: LogEntry, who: String, world: String, other: String) -> String:
	var facts: Dictionary = entry.facts
	var to: String = PLACES[facts["to"]]
	var went: String = {
		"sea": "swim out into open water", "deep": "go down where it is dark", "shore": "make for the shore", "land": "leave the water behind", "ice": "follow the edge of the ice",
	}[facts["to"]]
	if facts["to"] == "shore" and facts["from"] == "land":
		went = "come down to the shore"
	match facts["why"]:
		"thaw":
			return "the ice that %s lived on has melted. They have taken to open water." % who
		"ice":
			return "the ice has come to %s, and %s have gone to meet it. They feed along its edge." % [world, who]
		"empty":
			return t.vary(entry, [
				"%s have moved to %s, where %s used to be." % [who, to, other],
				"%s on %s was empty after %s. It belongs to %s now." % [to, world, other, who],
			])
		"hunted":
			return t.vary(entry, [
				"%s %s, to get away from %s." % [who, went, other],
				"%s are tired of being eaten. They %s, and %s do not follow." % [who, went, other],
			])
	return t.vary(entry, [
		"there is not enough for both, so %s leave the place to %s, and %s." % [who, other, went],
		"%s %s. There were too many of %s where they came from." % [who, went, other],
		"%s have been pushed out by %s. They try %s instead." % [who, other, to],
	])


static func _pairing(t: Teller, entry: LogEntry, who: String, world: String, other: String) -> String:
	match entry.facts["how"]:
		"shares":
			return t.vary(entry, [
				"%s and %s have stopped fighting over food. One kind eats by day now, and the other by night." % [who, other],
				"%s take what grows high, and %s take what grows low. It has been quieter since." % [who, other],
				"there turns out to be enough on %s for %s and %s, if neither of them is greedy." % [world, who, other],
				"%s and %s eat side by side, and take no notice of each other." % [who, other],
			])
		"cleans":
			return t.vary(entry, ["%s ride on the backs of %s, and pick them clean." % [who, other], "%s stand still for %s and nothing else. It is how they stay clean." % [other, who]])
		"follows":
			return t.vary(entry, ["wherever %s go, %s go too, and eat what they stir up." % [other, who], "%s have stopped looking for food. They look for %s." % [who, other]])
	return t.vary(entry, [
		"%s have moved in behind the walls that %s build. %s do not seem to mind." % [who, other, t.capital(other)],
		"%s sleep in the walls of %s now, and would not last a night outside them." % [who, other],
		"on %s, what %s build, %s fill." % [world, other, who],
	])


static func _endurance(t: Teller, entry: LogEntry) -> String:
	var who: String = the(t, entry.body_ids[0])
	var said: String = ""
	match entry.facts["thanks"]:
		"sleeps": said = t.vary(entry, ["%s slept through it.", "%s had shut their eyes before it began, and opened them after it was over."]) % who
		"burrows": said = t.vary(entry, ["%s were under the ground, and stayed there.", "%s felt it through the walls of their burrows, and waited."]) % who
		"small": said = t.vary(entry, ["%s needed so little that there was still enough.", "%s lived on what the others left behind."]) % who
		"warm": said = t.vary(entry, ["%s kept each other warm.", "%s had their own heat, and it was enough."]) % who
		"wanders": said = t.vary(entry, ["%s walked away from it.", "%s kept moving until there was somewhere to stop."]) % who
		"deep": said = t.vary(entry, ["%s live too far down to have noticed.", "it never reached %s, in the deep."]) % who
		_: said = t.vary(entry, ["a few of %s are left. It could as easily have been none.", "%s came through it by luck.", "some of %s happened to be in the right place."]) % who
	if entry.facts["alone"]:
		said += " No other kind with a name did."
	return said


static func _ending(t: Teller, entry: LogEntry, who: String, world: String, other: String) -> String:
	var facts: Dictionary = entry.facts
	match facts["by"]:
		"crowded":
			return t.vary(entry, [
				"%s and %s wanted the same food. %s were better at finding it, and %s are gone." % [who, other, t.capital(other), who],
				"the last of %s dies on %s, with %s eating all around it." % [who, world, other],
				"%s are one kind too many. %s stay, and they do not." % [who, t.capital(other)],
				"%s used to be everywhere on %s. So are %s, now, instead." % [who, world, other],
				"%s do not die of anything. There is just a little less for them each age, and a little more for %s." % [who, other],
				"there is no room left on %s for %s. %s have it all." % [world, who, t.capital(other)],
			])
		"changed":
			return t.vary(entry, [
				"there are no more of %s, only their children, %s." % [who, other],
				"%s have outlived the kind they came from. %s are gone." % [other, t.capital(who)],
			])
		"hunted":
			return t.vary(entry, [
				"%s catch the last of %s. There will not be another." % [other, who],
				"%s never learned to hide. %s have finished them." % [who, t.capital(other)],
				"one evening on %s, %s go out to hunt %s, and find none." % [world, other, who],
			])
		"starved":
			var why: LogEntry = t.causes_of(entry)[0]
			if why.kind == "species_changes":
				return t.vary(entry, [
					"%s could not get through what %s have become, and there was nothing else they knew how to eat. They are gone." % [who, other],
					"%s have won. It took ages, but %s have starved in front of them." % [other, who],
					"%s went on trying to catch %s the old way until there were none of them left to try." % [who, other],
				])
			if why.kind == "species_moves":
				return "%s went where %s could not follow. %s waited for them, and starved." % [other, who, t.capital(who)]
			return t.vary(entry, [
				"%s ate nothing but %s. Now that those are gone, so are they." % [who, other],
				"the last of %s goes looking for %s, and keeps looking." % [who, other],
				"nobody told %s that there were no more of %s. It took them a while to be sure." % [who, other],
				"%s outlast %s by a little while, getting thinner." % [who, other],
			])
		"partner":
			return t.vary(entry, ["%s do not last long without %s." % [who, other], "%s needed %s more than anyone had noticed. They are gone too." % [who, other]])
		"lost_world":
			return "%s went out into the dark with %s." % [who, world]
	return t.vary(entry, [
		"%s do not come through it." % who,
		"the last of %s dies with nobody to notice." % who,
		"that is the end of %s." % who,
	])


static func _creature_reason(t: Teller, entry: LogEntry) -> String:
	var facts: Dictionary = entry.facts
	var causes: Array[LogEntry] = t.causes_of(entry)
	var other: String = the(t, entry.body_ids[2]) if entry.body_ids.size() > 2 else ""
	match entry.kind:
		"species_appears":
			match facts["how"]:
				"heir":
					return "The place had been empty since %s, and there was nobody to keep them out." % the(t, entry.body_ids[-1])
				"hunter":
					return "%s had no armour, no burrow and no great size. Sooner or later something was going to notice." % t.capital(the(t, facts["prey"]))
				"cut_off":
					return "Two halves of a kind that cannot meet stop being one kind."
				"split":
					if _home_before(t, entry) != facts["home"]:
						return "Nothing with a name was living there, so nothing stopped them."
					return "Small differences, added up for long enough."
		"species_changes":
			match facts["why"]:
				"hunted":
					return "%s caught the ones who were not like that." % t.capital(other)
				"cold":
					return "The ice had come, and those who could not bear it did not have children."
				"dark":
					return "No light reaches that far down."
				"hunger":
					return "There had been too little of everything, for too long."
				"chase":
					return "It was that or starve."
				"grass":
					return "The forest had opened, and there was nowhere left to hide and a long way to go."
				"room":
					return "They had the place to themselves."
		"species_moves":
			if facts["why"] == "empty":
				return "Nobody had taken it."
			if facts["why"] == "ice":
				return "Everywhere else was colder, or already taken by the ice."
		"species_spreads":
			return "%s had been the only thing keeping their numbers down." % t.capital(the(t, facts["without"]))
		"species_dwindles":
			if facts["why"] == "hunger":
				return "Nothing was left to stop them eating, so nothing did."
		"species_returns":
			return "A few had been left, too few for anyone to find."
		"species_ends":
			match facts["by"]:
				"hunted":
					return "They had nothing to protect them, and %s wanted nothing else." % other
				"partner":
					return "They had leaned on %s for so long that they could not stand up alone." % other
	if entry.kind in ["species_endures", "species_vanishes"] or (entry.kind == "species_ends" and not causes.is_empty() and causes[0].kind.begins_with("life_")):
		return t.reason(causes[0])
	return ""


# --- What a creature is like ------------------------------------------------

static func _looks(facts: Dictionary) -> String:
	return {
		"legs": "They have more legs than they need.", "shell": "They carry their houses with them.", "bell": "They are mostly a bell with something hungry inside.",
		"ribbon": "They are long and flat, and have no bones.", "wing": "They have fins as wide as wings.", "spines": "They are all spines, and very slow.",
	}[facts["shape"]]


static func looks_and_gifts(facts: Dictionary, gifts: Array) -> String:
	var said: String = _looks(facts)
	for gift: String in gifts:
		said += " " + _gift_sentence(gift)
	return said


static func _gift_sentence(gift: String) -> String:
	return {
		"sleeps": "They can sleep for years.", "burrows": "They live in burrows.", "armour": "They are covered in plates.", "warm": "They make their own heat.",
		"small": "They are very small.", "huge": "They are enormous.", "wanders": "They never stay long in one place.", "builds": "They build walls.", "glows": "They make their own light.",
	}[gift]


static func _home_before(t: Teller, entry: LogEntry) -> String:
	return SpeciesStory.home_at(t.universe, entry.facts["from"], entry.id)


static func _hunted_before(t: Teller, entry: LogEntry) -> bool:
	for one: LogEntry in t.universe.chronicle.about(entry.facts["prey"]):
		if one.id < entry.id and ((one.kind == "species_appears" and one.facts["prey"] == entry.facts["prey"]) or (one.kind == "species_turns" and one.facts["to"] == entry.facts["prey"])):
			return true
	return false


static func _lived_in_before(t: Teller, entry: LogEntry) -> bool:
	for one: LogEntry in t.universe.chronicle.about(entry.body_ids[1]):
		if one.id < entry.id and (one.facts.get("home", "") == entry.facts["home"] or one.facts.get("to", "") is String and one.facts.get("to", "") == entry.facts["home"]):
			return true
	return false


# --- While you were away ----------------------------------------------------

## What has become of each living world since a step, one or two sentences each, against how it was then.
static func since(t: Teller, step: int) -> Array[String]:
	var found: Array[String] = []
	for planet: Planet in t.universe.worlds():
		var came: Array[int] = []
		var left: Array[int] = []
		var stayed: Array[int] = []
		for entry: LogEntry in t.universe.chronicle.about(planet.id):
			var id: int = entry.body_ids[0]
			if entry.kind == "species_appears":
				if t.universe.find_species(id) and not t.universe.find_species(id).hidden:
					if entry.step > step:
						came.append(id)
					else:
						stayed.append(id)
			elif entry.kind == "species_ends" and entry.step > step and _born(t, id) <= step:
				left.append(id)
		if came.is_empty() and left.is_empty():
			continue
		var name: String = t.link(planet.id)
		var known: int = left.size() + stayed.size()
		if known == 0:
			found.append("%s had no creature worth a name when you left. Now it has %s: %s." % [name, Teller.number(came.size()), the_all(t, came.slice(-3))] if came.size() <= 3 else "%s had no creature worth a name when you left. Now it has %s." % [name, Teller.number(came.size())])
		elif stayed.is_empty() and came.is_empty():
			found.append("Every kind of animal you knew on %s is gone." % name)
		elif stayed.is_empty():
			found.append("Every kind of animal you knew on %s is gone. Others live there now, %s among them." % [name, the(t, came[-1])])
		elif not left.is_empty():
			var changed: String = "%s lost %s while you were gone" % [name, the_all(t, left) if left.size() < 3 else "%s kinds of animal" % Teller.number(left.size())]
			changed += "." if came.is_empty() else ", and gained %s." % (the_all(t, came) if came.size() < 3 else "%s new ones" % Teller.number(came.size()))
			if stayed.size() == 1:
				changed += " Only %s were there both times." % the(t, stayed[0])
			found.append(changed)
		else:
			found.append("%s has gained %s since you left. Nothing with a name was lost." % [name, the_all(t, came) if came.size() < 4 else "%s kinds of animal" % Teller.number(came.size())])
	return found


static func _born(t: Teller, id: int) -> int:
	for entry: LogEntry in t.universe.chronicle.about(id):
		if entry.kind == "species_appears" and entry.body_ids[0] == id:
			return entry.step
	return 0
