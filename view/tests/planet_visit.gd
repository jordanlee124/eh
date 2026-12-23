extends Node
## Chooses a living world as a finger would, taps it again to go round to its night side, and photographs the way.
## godot --path . view/tests/planet_visit.tscn -- out_folder [narrow]

const MOMENTS: Dictionary[String, float] = {"1-far": 0.1, "2-arrived": 6.0, "3-near": 12.0, "4-turning": 16.5, "5-night": 26.0}

var failures: int = 0
var flashed: bool = false


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 1:
		get_window().size = Vector2i(390, 844)
	var universe: Universe = Universe.begin(1, true)
	universe.jump(5000)
	var world: Planet = universe.body(universe.plan.cradle_id) as Planet
	_dress(world)
	var view: SystemView = (load("res://view/system_view.tscn") as PackedScene).instantiate()
	add_child(view)
	view.light_load = true
	view.keeper.night_dim = false
	view.show_universe(universe)
	while view._painter.waiting() > 0:
		await get_tree().process_frame
	view.rig.shot = view.rig._wide()
	view.rig._settle()
	var globe: GlobeView = view.globe(world.id)
	var brightest: float = 0.0
	var time: float = 0.0
	var zoomed: bool = false
	var turned: bool = false
	while time < 27.0:
		time += 1.0 / 30.0
		if time > 0.2 and not view.rig.is_visiting(globe):
			view.rig._on_tap(world.id)
		if time > 7.0 and not zoomed:
			zoomed = true
			for i: int in 6:
				view.rig._zoom(0.9)
			_expect(view.rig.is_visiting(globe), "zooming in stays with the world")
		if time > 12.5 and not turned:
			turned = true
			view.rig._on_tap(world.id)
		view.draw_at(universe.clock.seconds() + fmod(time, 10.0))
		if time > 22.0:
			var storms: Array[Vector4] = (globe as LivingGlobe)._weather.storms_at(view.seconds, globe.look.storms)
			for bolt: Vector4 in (globe as LivingGlobe)._weather.bolts_at(view.seconds, globe.look.storms, storms):
				brightest = maxf(brightest, bolt.w)
				var at: Vector3 = (globe as LivingGlobe)._globe.global_basis.orthonormalized() * Vector3(bolt.x, bolt.y, bolt.z)
				if bolt.w > 0.4 and not flashed and at.dot((view.rig.position - globe.global_position).normalized()) > 0.6:
					flashed = true
					await _snap(view, args[0] + "/visit-" + ("narrow-" if args.size() > 1 else "") + "6-lightning")
		for title: String in MOMENTS:
			if absf(time - MOMENTS[title]) < 0.5 / 30.0:
				await _snap(view, args[0] + "/visit-" + ("narrow-" if args.size() > 1 else "") + title)
	var to_eye: Vector3 = (view.rig.position - globe.global_position).normalized()
	_expect(to_eye.dot(-globe.global_position.normalized()) < -0.4, "a second tap goes to the night side")
	_expect(brightest > 0.1, "there is lightning in the dark")
	print("visit: all good" if failures == 0 else "visit: %d failed" % failures)
	get_tree().quit(mini(failures, 1))


func _expect(right: bool, what: String) -> void:
	if not right:
		failures += 1
		print("FAILED: ", what)


func _snap(view: SystemView, path: String) -> void:
	while view._painter.waiting() > 0:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(path + ".jpg", 0.92)


## The first world with seas, brought to life at once.
func _dress(planet: Planet) -> void:
	var model: Planet = StageMaker.make("plants", planet.look_seed)
	for part: String in ["molten", "air", "water", "ice_cover", "surface", "oxygen", "clouds", "weather", "magnetism", "biosphere"]:
		planet.set(part, model.get(part))
