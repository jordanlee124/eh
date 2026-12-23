extends Node
## Lets the camera run by itself through a stretch of a universe, checks that it never jumps,
## loses its subject or ends up inside a world, and saves a picture every so often.
## godot --path . view/tests/watch.tscn -- out_folder seed from_step minutes seconds_between_pictures

const TICK := 0.1

var worst_turn: float = 0.0
var worst_slide: float = 0.0
var inside: int = 0
var lost: int = 0
var empty: int = 0
var ticks: int = 0
var busy_usec: int = 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var universe: Universe = Universe.begin(int(args[1]), int(args[1]) == 1)
	universe.jump(int(args[2]))
	var view: SystemView = (load("res://view/system_view.tscn") as PackedScene).instantiate()
	add_child(view)
	view.show_universe(universe)
	view.keeper.night_dim = false
	view.rig.luck.seed = 11
	view.rig.reset()
	var seconds: float = view.seconds
	var last: Transform3D = view.rig.transform
	var speed: float = 0.0
	var pictures: int = 0
	while ticks * TICK < float(args[3]) * 60.0:
		seconds += TICK
		ticks += 1
		while universe.clock.seconds() + Clock.STEP_SECONDS <= seconds:
			universe.step()
		var started: int = Time.get_ticks_usec()
		view.draw_at(seconds)
		busy_usec += Time.get_ticks_usec() - started
		var here: Transform3D = view.rig.transform
		if ticks > 1:
			_check(view, last, here, seconds)
		last = here
		if ticks % int(float(args[4]) / TICK) == 0:
			while view._painter.waiting() > 0:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%03d-%s.jpg" % [args[0], pictures, Shot.Kind.keys()[view.rig.shot.kind]], 0.9)
			pictures += 1
	print("seed %s from %s: fastest turn %.1f deg/s, fastest slide %.2f of the distance/s, ticks inside a world %d, subject off screen %d, nothing in view %d of %d, %.2f ms a frame" % [
		args[1], args[2], worst_turn, worst_slide, inside, lost, empty, ticks, busy_usec / 1000.0 / ticks])
	get_tree().quit()


func _check(view: SystemView, last: Transform3D, here: Transform3D, seconds: float) -> void:
	var turn: float = rad_to_deg(last.basis.get_rotation_quaternion().angle_to(here.basis.get_rotation_quaternion())) / TICK
	var focus: Vector3 = view.rig.shot.focus()
	var slide: float = last.origin.distance_to(here.origin) / maxf(here.origin.distance_to(focus), 0.1) / TICK
	if turn > 25.0 and turn > worst_turn:
		print("  fast turn %.0f deg/s at %.0f s, %s age %.1f" % [turn, seconds, Shot.Kind.keys()[view.rig.shot.kind], view.rig.shot.age])
	worst_turn = maxf(worst_turn, turn)
	worst_slide = maxf(worst_slide, slide)
	for globe: GlobeView in view.globes():
		if here.origin.distance_to(globe.global_position) < globe.look.radius * 1.02:
			inside += 1
	var seen: bool = false
	var frame: Rect2 = view.get_viewport().get_visible_rect()
	for at: Vector3 in view.globes().map(func(g: GlobeView) -> Vector3: return g.global_position) + [Vector3.ZERO]:
		seen = seen or (not view.rig.is_position_behind(at) and frame.has_point(view.rig.unproject_position(at)))
	if not seen and not view.is_cloud():
		empty += 1
	if view.rig._travel >= 1.0 and not view.get_viewport().get_visible_rect().has_point(view.rig.unproject_position(focus)):
		lost += 1
