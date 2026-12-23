class_name BurstView
extends Node3D
## Two worlds meeting: light that swells and slowly fades, and cooling debris.

const GLOW := preload("res://view/shaders/glow.gdshader")
const SPARKS := preload("res://view/shaders/sparks.gdshader")
const SECONDS := 26.0

var size: float = 1.0
var color: Color = Color(1.0, 0.62, 0.30)
var done: bool = false
var follow: GlobeView

var _age: float = 0.0
var _flash: MeshInstance3D = MeshInstance3D.new()
var _paint: ShaderMaterial = ShaderMaterial.new()
var _sparks: Swarm = Swarm.new()


func _ready() -> void:
	_paint.shader = GLOW
	_flash.mesh = QuadMesh.new()
	_flash.material_override = _paint
	add_child(_flash)
	var luck := RandomNumberGenerator.new()
	luck.seed = hash(position)
	var tilt := Basis(Vector3(luck.randfn(), luck.randfn(), luck.randfn()).normalized(), luck.randf() * TAU)
	var numbers: Array[Color] = []
	for i: int in 700:
		var way: Vector3 = tilt * Vector3(luck.randfn(), luck.randfn() * 0.4, luck.randfn()).normalized()
		numbers.append(Color(way.x, way.y, way.z, 0.15 + 0.85 * pow(luck.randf(), 2.0)))
	_sparks.setup(SPARKS, QuadMesh.new(), numbers)
	_sparks.put("reach", size * 4.0)
	_sparks.put("size", size * 0.034)
	add_child(_sparks)


func animate(delta: float) -> void:
	_age += delta
	if follow and is_instance_valid(follow):
		position = follow.global_position
	var swell: float = smoothstep(0.0, 0.9, _age) * exp(-maxf(_age - 0.9, 0.0) / 6.0)
	_flash.scale = Vector3.ONE * size * 11.0 * (0.6 + 0.4 * swell)
	_paint.set_shader_parameter("color", color)
	_paint.set_shader_parameter("core", clampf(follow.size() / (_flash.scale.x * 0.5), 0.02, 0.6) if is_instance_valid(follow) else 0.03)
	_paint.set_shader_parameter("power", swell * 2.2)
	_sparks.put("age", clampf(_age / SECONDS, 0.0, 1.0))
	done = _age > SECONDS
