class_name Names extends RefCounted
## What every body is called. Each gets an invented name worked out from the seed,
## and any of them can be renamed. The rules never read these.

const LONGEST := 18
const STARTS: Array[String] = ["B", "Br", "C", "D", "Dr", "F", "G", "H", "J", "K", "L", "M", "N", "Or", "P", "Qu", "R", "S", "Sk", "T", "Th", "Tr", "V", "W", "Y", "", "", ""]
const MIDDLES: Array[String] = ["a", "e", "i", "o", "u", "ae", "ei", "au", "ou"]
const JOINS: Array[String] = ["l", "ll", "r", "rr", "n", "m", "th", "v", "s", "d", "nd", "rn", "lm", "sk", "g", "b"]
const ENDS: Array[String] = ["a", "en", "is", "o", "ow", "ey", "un", "eth", "ar", "ine", "ock", "ade", "el", "us", "im", "ay"]

var seed_value: int
var given := {}            ## body id -> the name the player chose
var _made := {}            ## body id -> invented name
var _taken := {}           ## lower case invented name -> body id

func _init(universe_seed: int, chosen := {}) -> void:
	seed_value = universe_seed
	for id: Variant in chosen: given[int(id)] = str(chosen[id])

func of(id: int) -> String:
	if given.has(id): return given[id]
	## Made in order of id, so a clash is settled the same way every time.
	for i in range(_made.size(), id + 1): _made[i] = _invent(i)
	return _made[id]

func is_given(id: int) -> bool:
	return given.has(id)

## Returns the name as it was kept. An empty one goes back to the invented name.
func rename(id: int, wanted: String) -> String:
	var clean := tidy(wanted)
	if clean == "": given.erase(id)
	else: given[id] = clean
	return of(id)

static func tidy(wanted: String) -> String:
	var kept := ""
	for c in wanted.strip_edges():
		if c.unicode_at(0) >= 32 and not c in "[]{}": kept += c
	return kept.left(LONGEST).strip_edges()

func _invent(id: int) -> String:
	for attempt in 50:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, id, attempt])
		var word := _pick(rng, STARTS) + _pick(rng, MIDDLES) + _pick(rng, JOINS) + _pick(rng, ENDS)
		word = word[0].to_upper() + word.substr(1)
		if not _taken.has(word.to_lower()):
			_taken[word.to_lower()] = id
			return word
	return "Number %d" % id

static func _pick(rng: RandomNumberGenerator, from: Array[String]) -> String:
	return from[rng.randi_range(0, from.size() - 1)]
