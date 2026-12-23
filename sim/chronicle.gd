## Every event and its cause. Feeds the log and "why".
class_name Chronicle
extends Stateful

var entries: Array[LogEntry] = []


func add(entry: LogEntry) -> void:
	entry.id = entries.size()
	entries.append(entry)


func entry(id: int) -> LogEntry:
	return entries[id] if id >= 0 and id < entries.size() else null


## Oldest first. Pass -1 to leave a filter out.
func about(body_id: int = -1, least_weight: int = 1, since_step: int = -1) -> Array[LogEntry]:
	var found: Array[LogEntry] = []
	for one: LogEntry in entries:
		if one.weight >= least_weight and one.step > since_step and (body_id == -1 or one.body_ids.has(body_id)):
			found.append(one)
	return found


## The trail behind an entry, nearest cause first, without the entry itself.
func why(id: int, limit: int = 8) -> Array[LogEntry]:
	var trail: Array[LogEntry] = []
	var ahead: Array[int] = [id]
	var seen: Dictionary[int, bool] = {id: true}
	while not ahead.is_empty() and trail.size() < limit:
		for cause: int in entry(ahead.pop_front()).causes:
			if not seen.has(cause) and trail.size() < limit:
				seen[cause] = true
				trail.append(entry(cause))
				ahead.append(cause)
	return trail


func save_state() -> Dictionary:
	var kept: Array[Dictionary] = []
	for one: LogEntry in entries:
		kept.append(one.save_state())
	return {"entries": kept}


func load_state(state: Dictionary) -> void:
	entries.clear()
	for one: Dictionary in state["entries"]:
		var again: LogEntry = LogEntry.new()
		again.load_state(one)
		entries.append(again)
