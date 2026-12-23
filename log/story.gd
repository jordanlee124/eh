## The story of one thing: what it is, one sentence that sums it up, and the moments that made it so.
class_name Story
extends RefCounted

const SHOWN: int = 6
const TRIFLES: Array[String] = ["star_flares", "comet_comes", "clumps_collide", "storm_rises", "storm_ends", "great_storm", "dust_storm"]

var id: int = 0
var title: String = ""
## What it is now.
var state: String = ""
## The one sentence that sums it up. May hold links.
var line: String = ""
## Shorter things worth knowing beside the line: what it is like, whom it came from. May hold links.
var notes: Array[String] = []
## Everything that happened to it, oldest first.
var moments: Array[LogEntry] = []
## The few that made it what it is, oldest first.
var chosen: Array[LogEntry] = []
var unsettled: Array[String] = []
## Parts with a story of their own, by the key that opens them.
var parts: Dictionary[String, String] = {}
var _teller: Teller


## A key is a body's or a creature's id, or an id and a part, such as "12:seas".
static func open(teller: Teller, key: String) -> Story:
	var whose: int = id_in(key)
	var story: Story = BodyStory.new()
	if key.contains(":"):
		story = PartStory.new(key.get_slice(":", 1))
	elif SpeciesStory.is_creature(teller.universe, whose):
		story = SpeciesStory.new()
	story._teller = teller
	story.id = whose
	story._read()
	return story


static func id_in(key: String) -> int:
	return int(key.get_slice(":", 0))


func _read() -> void:
	pass


# --- What matters -----------------------------------------------------------

## The beginning, the turning points and the latest thing.
func _choose() -> void:
	if moments.size() <= SHOWN:
		chosen = moments.duplicate()
		return
	var scores: Array[Array] = []
	for i: int in moments.size():
		var entry: LogEntry = moments[i]
		var score: float = _teller.matter(entry) * 10.0 + 3.0 * float(i) / float(moments.size())
		if entry.body_ids[0] != id:
			score -= 4.0
		if entry.facts.get("sent", false):
			score += 14.0
		if not _teller.came_of(entry).is_empty():
			score += 5.0
		if entry.kind == "great_impact" and _teller.universe.name_of(entry.body_ids[1]) != "":
			score += 12.0
		if TRIFLES.has(entry.kind):
			score -= 9.0
		if i == 0:
			score += 9.0
		if i == moments.size() - 1:
			score += 9.0
		scores.append([score, i])
	scores.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var kept: Array[int] = []
	var kinds: Dictionary[String, int] = {}
	for pair: Array in scores:
		var kind: String = moments[pair[1]].kind
		if kept.size() < SHOWN and kinds.get(kind, 0) < 2:
			kept.append(pair[1])
			kinds[kind] = kinds.get(kind, 0) + 1
	kept.sort()
	for i: int in kept:
		chosen.append(moments[i])


func _count(kind: String) -> int:
	var count: int = 0
	for entry: LogEntry in moments:
		if entry.kind == kind and entry.body_ids[0] == id:
			count += 1
	return count


func _last(kind: String) -> LogEntry:
	for i: int in range(moments.size() - 1, -1, -1):
		if moments[i].kind == kind:
			return moments[i]
	return null
