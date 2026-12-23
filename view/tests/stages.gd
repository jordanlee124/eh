extends Node
## Photographs one world at every stage of its life, by day and by night, with no labels.
## godot --path . view/tests/stages.tscn -- out_folder [seed ...]
## Makes seed-day.png and seed-night.png, five to a row, in the order of StageMaker.STAGES.
## With three seeds or more it also names each day picture by its colours alone, having seen only the other
## worlds, and says how often that was right. Guessing would be right one time in ten.

const TILE := 480
const PER_ROW := 5

var _painter: Painter = Painter.new()
## For each world, the colours of its picture at each stage.
var _seen: Array[Array] = []
var _eye: Camera3D = Camera3D.new()


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	get_window().size = Vector2i(TILE, TILE)
	get_window().content_scale_size = Vector2i(TILE, TILE)
	add_child(_painter)
	_eye.fov = 30.0
	_eye.near = 0.01
	add_child(_eye)
	for word: String in (args.slice(1) if args.size() > 1 else PackedStringArray(["11", "12", "13"])):
		var globe: LivingGlobe = LivingGlobe.new()
		add_child(globe)
		globe.position = Vector3(0.0, 0.0, 9.0)
		globe.setup(WorldLook.of_planet(StageMaker.make("plants", int(word)), true), _painter, 2048)
		while _painter.waiting() > 0:
			await get_tree().process_frame
		await _sheet(globe, int(word), "day", 0.85)
		await _sheet(globe, int(word), "night", 2.65)
		globe.free()
	if _seen.size() > 2:
		_name_them()
	get_tree().quit()


func _sheet(globe: LivingGlobe, look_seed: int, title: String, yaw: float) -> void:
	var rows: int = ceili(float(StageMaker.STAGES.size()) / PER_ROW)
	var sheet: Image = Image.create_empty(TILE * PER_ROW, TILE * rows, false, Image.FORMAT_RGB8)
	var colors: Array[PackedFloat32Array] = []
	for i: int in StageMaker.STAGES.size():
		var planet: Planet = StageMaker.make(StageMaker.STAGES[i], look_seed)
		globe.look = WorldLook.of_planet(planet, true)
		globe.look.radius = 1.0
		globe.tilt = planet.axis * TAU
		globe.spin_seconds = 1e9
		globe.refresh()
		globe.show_scars(planet.scars, 200.0)
		var none: Array[Vector4] = [Vector4.ZERO, Vector4.ZERO, Vector4.ZERO, Vector4.ZERO]
		globe.animate(200.2, Color(1.0, 0.95, 0.88), 1.0, none)
		var off: Vector3 = Basis(Vector3.UP, PI + yaw) * Basis(Vector3.RIGHT, -0.2) * Vector3(0.0, 0.0, 4.6)
		_eye.look_at_from_position(globe.position + off, globe.position)
		globe.set_speck(_eye.position, 2.0 * tan(deg_to_rad(15.0)) / TILE, 1.0)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var picture: Image = get_viewport().get_texture().get_image()
		picture.convert(Image.FORMAT_RGB8)
		colors.append(_colors_of(picture))
		sheet.blit_rect(picture, Rect2i(0, 0, TILE, TILE), Vector2i(i % PER_ROW * TILE, i / PER_ROW * TILE))
	if title == "day":
		_seen.append(colors)
	sheet.save_png("%s/%d-%s.png" % [OS.get_cmdline_user_args()[0], look_seed, title])


## What share of the picture each of 64 colours fills.
func _colors_of(picture: Image) -> PackedFloat32Array:
	var small: Image = picture.duplicate()
	small.resize(60, 60, Image.INTERPOLATE_BILINEAR)
	var found := PackedFloat32Array()
	found.resize(64)
	for x: int in 60:
		for y: int in 60:
			var c: Color = small.get_pixel(x, y)
			var at: int = mini(int(c.r * 5.0), 3) * 16 + mini(int(c.g * 5.0), 3) * 4 + mini(int(c.b * 5.0), 3)
			if at > 0:
				found[at] += 1.0 / 3600.0
	return found


func _name_them() -> void:
	var right: int = 0
	for one: int in _seen.size():
		for stage: int in StageMaker.STAGES.size():
			var best: int = -1
			var least: float = INF
			for guess: int in StageMaker.STAGES.size():
				for other: int in _seen.size():
					var gap: float = _gap(_seen[one][stage], _seen[other][guess])
					if other != one and gap < least:
						least = gap
						best = guess
			if best == stage:
				right += 1
			else:
				print("world %d: %s was taken for %s" % [one, StageMaker.STAGES[stage], StageMaker.STAGES[best]])
	print("stages named from colours alone: %d of %d" % [right, _seen.size() * StageMaker.STAGES.size()])


func _gap(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var sum: float = 0.0
	for i: int in a.size():
		sum += absf(a[i] - b[i])
	return sum
