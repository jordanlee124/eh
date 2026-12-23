class_name DustView
extends Node3D
## The cloud a system starts as, and the glowing disc it falls into.

const DUST := preload("res://view/shaders/dust.gdshader")
const VEIL := preload("res://view/shaders/veil.gdshader")
const DISC := preload("res://view/shaders/disc.gdshader")
const REACH := 24.0
const MAX_LANES := 10

var fall: float = 0.0
var amount: float = 1.0

var _grains: Swarm
var _veils: Swarm
var _slices: Array[MeshInstance3D] = []


func setup(cloud_seed: int, light_load: bool) -> void:
	for old: Node in get_children():
		old.queue_free()
	_slices.clear()
	_grains = Swarm.new()
	_veils = Swarm.new()
	var luck := RandomNumberGenerator.new()
	luck.seed = cloud_seed ^ 0xd057
	var quad := QuadMesh.new()
	var grains: Array[Color] = []
	for i: int in (5000 if light_load else 11000):
		grains.append(Color(1.8 + 19.0 * pow(luck.randf(), 0.8), luck.randf(), clampf(luck.randfn(0.0, 0.5), -1.2, 1.2), pow(luck.randf(), 4.0)))
	_grains.setup(DUST, quad, grains)
	add_child(_grains)
	var veils: Array[Color] = []
	for i: int in (16 if light_load else 30):
		veils.append(Color(luck.randf(), luck.randf(), luck.randf_range(-1.0, 1.0), luck.randf()))
	_veils.setup(VEIL, quad, veils)
	_veils.put("cloud", Painter.cloud())
	add_child(_veils)
	var tint: Color = [Color(0.32, 0.20, 0.34), Color(0.16, 0.26, 0.40), Color(0.34, 0.18, 0.20)][luck.randi_range(0, 2)]
	var many: int = 3 if light_load else 5
	for i: int in many:
		var shelf: float = (i - (many - 1) / 2.0) / ((many - 1) / 2.0)
		var slice := MeshInstance3D.new()
		slice.mesh = GlobeView.annulus(1.0, REACH, 96)
		slice.position.y = shelf * 0.30
		var paint := ShaderMaterial.new()
		paint.shader = DISC
		paint.set_shader_parameter("cloud", Painter.cloud())
		paint.set_shader_parameter("shelf", shelf)
		paint.set_shader_parameter("reach", REACH)
		paint.set_shader_parameter("far_color", tint)
		slice.material_override = paint
		slice.sorting_offset = -5.0
		add_child(slice)
		_slices.append(slice)


## lanes: distance, half width and depth of the gap each planet has swept.
func animate(clock: float, star: StarView, lanes: Array[Vector4]) -> void:
	visible = amount > 0.004
	if not visible:
		return
	lanes = lanes.slice(0, MAX_LANES)
	while lanes.size() < MAX_LANES:
		lanes.append(Vector4.ZERO)
	for swarm: Swarm in [_grains, _veils]:
		swarm.put("fall", fall)
		swarm.put("clock", clock)
		swarm.put("star_power", star.power)
		swarm.put("star_color", star.color)
	_grains.put("amount", amount)
	var veil: float = amount * (1.0 - smoothstep(0.45, 0.95, fall))
	_veils.put("amount", veil)
	_veils.visible = veil > 0.004
	for slice: MeshInstance3D in _slices:
		var paint: ShaderMaterial = slice.material_override
		var disc: float = amount * smoothstep(0.45, 1.0, fall)
		slice.visible = disc > 0.004
		paint.set_shader_parameter("amount", disc)
		paint.set_shader_parameter("clock", clock)
		paint.set_shader_parameter("star_power", star.power)
		paint.set_shader_parameter("star_color", star.color)
		paint.set_shader_parameter("lanes", lanes)
