## Anything whose fields belong in a save.
## Every script variable is saved, except those whose name starts with an underscore.
## Subclasses that hold other Stateful objects override both methods.
class_name Stateful
extends RefCounted


func save_state() -> Dictionary:
	var state: Dictionary = {}
	for name: String in _fields():
		var value: Variant = get(name)
		if value is Stateful:
			value = (value as Stateful).save_state()
		elif value is Array or value is Dictionary:
			value = value.duplicate(true)
		state[name] = value
	return state


func load_state(state: Dictionary) -> void:
	for name: String in _fields():
		if not state.has(name):
			continue
		var mine: Variant = get(name)
		if mine is Stateful:
			(mine as Stateful).load_state(state[name])
		elif mine is Array:
			(mine as Array).assign(state[name])
		elif mine is Dictionary:
			(mine as Dictionary).assign(state[name])
		else:
			set(name, state[name])


func _fields() -> PackedStringArray:
	var names: PackedStringArray = []
	for property: Dictionary in get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not property.name.begins_with("_"):
			names.append(property.name)
	return names
