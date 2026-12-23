extends Node
## Photographs real universes at chosen moments, to judge composition and light.
## godot --path . view/tests/shots.tscn -- out_folder [name ...]

var view: SystemView
var out: String
var only: PackedStringArray


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0]
	only = args.slice(1)
	var stages: Array = [["a-cloud", 1, 4], ["b-falling", 1, 14], ["c-lit", 1, 24], ["d-disc", 1, 70], ["e-clumps", 1, 150], ["f-young", 1, 400], ["g-red", 5, 5000]]
	for stage: Array in stages:
		if only.is_empty() or stage[0] in only:
			await _open(stage[1], stage[2])
			await _snap(view.rig._cloud() if stage[2] < 18 else view.rig._wide(), stage[0])
	await _settled(1, 5000, "h")
	await _settled(7, 5000, "i")
	get_tree().quit()


func _settled(from_seed: int, step: int, prefix: String) -> void:
	if not only.is_empty() and not Array(only).any(func(o: String) -> bool: return o.begins_with(prefix)):
		return
	await _open(from_seed, step)
	var rig: CameraRig = view.rig
	await _try(prefix + "-star", rig._star)
	for world: Planet in view.universe.worlds():
		var globe: GlobeView = view.globe(world.id)
		var title: String = "%s-%d" % [prefix, world.id]
		await _try(title + "-portrait", rig._portrait.bind(globe))
		if world.rings > 0.3:
			await _try(title + "-ring", rig._ring.bind(globe))
		if world.air > 0.3:
			await _try(title + "-sunrise", rig._sunrise.bind(globe))
		var moons: Array[GlobeView] = view.moons_of(globe)
		if not moons.is_empty() and not world.is_rock():
			await _try(title + "-moon", rig._from_moon.bind(globe, moons[0]))


func _try(title: String, make: Callable) -> void:
	if only.is_empty() or title in only or title.left(1) in only:
		await _snap(make.call(), title)


func _open(from_seed: int, step: int) -> void:
	if view:
		view.queue_free()
		await get_tree().process_frame
	view = (load("res://view/system_view.tscn") as PackedScene).instantiate()
	add_child(view)
	view.rig.luck.seed = 4
	var universe: Universe = Universe.begin(from_seed, from_seed == 1)
	universe.jump(step)
	view.show_universe(universe)
	while view._painter.waiting() > 0:
		await get_tree().process_frame


func _snap(shot: Shot, title: String) -> void:
	view.rig.shot = shot
	view.rig._settle()
	for i: int in 8:
		view.draw_at(view.seconds + 0.2)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, title])
