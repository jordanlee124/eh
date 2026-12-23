## Prints one universe's log as raw facts. -- [seed] [steps] [first: 0 or 1]
extends SceneTree


func _initialize() -> void:
	var options: PackedStringArray = OS.get_cmdline_user_args()
	var universe: Universe = Universe.begin(int(options[0]), options.size() < 3 or options[2] == "1")
	universe.jump(int(options[1]))
	for entry: LogEntry in universe.chronicle.entries:
		var names: Array[String] = []
		for id: int in entry.body_ids:
			names.append(universe.name_of(id) if universe.name_of(id) else "#%d" % id)
		print("%4d  %6.1f min  %-16s %s  %s  because %s" % [entry.id, entry.step / 6.0, entry.kind, ", ".join(names), entry.facts, entry.causes])
	for planet: Planet in universe.planets:
		print("%-9s %5.2f AU  mass %6.2f  %-7s heat %4.0f  water %.2f  air %5.2f  ice %.2f  molten %.2f  rings %.0f  moons %d%s" % [
			universe.name_of(planet.id), planet.orbit.distance, planet.mass, Planet.Surface.keys()[planet.surface], planet.heat, planet.water,
			planet.air, planet.ice_cover, planet.molten, planet.rings, universe.moons_of(planet.id).size(),
			"  cradle" if planet.id == universe.plan.cradle_id else ""])
	quit()
