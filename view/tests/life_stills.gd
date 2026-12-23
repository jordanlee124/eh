extends Node
## Photographs real worlds from the real rules at telling moments, by day and by night.
## godot --path . view/tests/life_stills.tscn -- out_folder [first_moment last_moment]

## Universe 3: which world, and on which step.
const MOMENTS: Array[Vector2i] = [
	Vector2i(2, 420), Vector2i(2, 900), Vector2i(2, 2600), Vector2i(2, 10900), Vector2i(2, 17000), Vector2i(2, 18060),
	Vector2i(2, 23500), Vector2i(2, 27060), Vector2i(17, 30000), Vector2i(17, 34000), Vector2i(2, 46440), Vector2i(17, 47000),
]


func _ready() -> void:
	Painter.light_load = true # painting in software is slow
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var view: SystemView = (load("res://view/system_view.tscn") as PackedScene).instantiate()
	add_child(view)
	view.keeper.night_dim = false
	var universe: Universe = Universe.begin(3, true)
	var first: int = int(args[1]) if args.size() > 1 else 0
	var last: int = int(args[2]) if args.size() > 2 else MOMENTS.size() - 1
	for i: int in range(first, last + 1):
		var moment: Vector2i = MOMENTS[i]
		universe.jump(moment.y - universe.clock.step)
		if view.universe == null:
			view.show_universe(universe)
		while view._painter.waiting() > 0:
			await get_tree().process_frame
		var planet: Planet = universe.body(moment.x) as Planet
		if planet == null:
			print("moment %d: no such world" % i)
			continue
		print("%02d world %d step %d: %s %s, haze %.2f oxygen %.2f clouds %.2f weather %.2f ice %.2f water %.2f air %.2f microbes %.2f plants %.2f %s withered %.2f dust %.2f volcanoes %.2f magnetism %.2f" % [
			i, planet.id, universe.clock.step, Planet.Surface.keys()[planet.surface], planet.biosphere.stage_name(), planet.haze,
			planet.oxygen, planet.clouds, planet.weather, planet.ice_cover, planet.water, planet.air, planet.biosphere.microbes,
			planet.biosphere.plants, planet.biosphere.form_name(), planet.biosphere.withered, planet.dust, planet.volcanoes, planet.magnetism])
		await _snap(view, planet.id, 0.8, "%s/life-%02d-day.jpg" % [args[0], i])
		await _snap(view, planet.id, 2.5, "%s/life-%02d-night.jpg" % [args[0], i])
	get_tree().quit()


func _snap(view: SystemView, id: int, yaw: float, path: String) -> void:
	view.rig.visit(id)
	view.rig.shot.yaw = yaw
	view.rig.shot.distance *= 0.7
	view.rig._settle()
	for i: int in 3:
		view.draw_at(view.seconds + 0.1)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path, 0.92)
