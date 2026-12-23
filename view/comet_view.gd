class_name CometView
extends Node3D
## A comet: a bright head, a straight blue tail of gas and a curved pale tail of dust.
## Both point away from the star, and grow as it comes closer.

const GLOW := preload("res://view/shaders/glow.gdshader")
const TAIL := preload("res://view/shaders/tail.gdshader")

var tint: Color = Color(0.55, 0.80, 1.0)
var fade: float = 1.0

var _last: Vector3
var _motion: Vector3 = Vector3.ZERO
var _head: MeshInstance3D = MeshInstance3D.new()
var _head_paint: ShaderMaterial = ShaderMaterial.new()
var _gas: ShaderMaterial = ShaderMaterial.new()
var _dust: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_last = position
	_head_paint.shader = GLOW
	_head_paint.set_shader_parameter("core", 0.02)
	_head_paint.set_shader_parameter("tightness", 0.8)
	_head.mesh = QuadMesh.new()
	_head.material_override = _head_paint
	add_child(_head)
	for paint: ShaderMaterial in [_gas, _dust]:
		paint.shader = TAIL
		paint.set_shader_parameter("cloud", Painter.cloud())
		var strip := MeshInstance3D.new()
		strip.mesh = _strip(40)
		strip.material_override = paint
		strip.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
		add_child(strip)


func animate(clock: float, delta: float, star_light: float) -> void:
	if delta > 0.0:
		_motion = _motion.lerp((position - _last) / delta, minf(delta * 2.0, 1.0))
	_last = position
	var near: float = clampf(1.0 / (1.0 + pow(position.length() / 9.0, 2.0)), 0.0, 1.0)
	var power: float = fade * star_light * lerpf(0.30, 1.0, near)
	var away: Vector3 = position.normalized()
	var trailing: Vector3 = -_motion.normalized() if _motion.length() > 0.001 else away
	_head.scale = Vector3.ONE * lerpf(0.5, 1.1, near)
	_head_paint.set_shader_parameter("color", tint.lerp(Color.WHITE, 0.4))
	_head_paint.set_shader_parameter("power", power * 1.2)
	for paint: ShaderMaterial in [_gas, _dust]:
		paint.set_shader_parameter("head", position)
		paint.set_shader_parameter("clock", clock)
	_gas.set_shader_parameter("away", away)
	_gas.set_shader_parameter("reach", lerpf(1.5, 7.5, near))
	_gas.set_shader_parameter("lag", trailing * 0.5)
	_gas.set_shader_parameter("end_width", 0.32)
	_gas.set_shader_parameter("streaks", 0.9)
	_gas.set_shader_parameter("color", tint)
	_gas.set_shader_parameter("power", power * 0.75)
	_dust.set_shader_parameter("away", away)
	_dust.set_shader_parameter("reach", lerpf(1.0, 4.6, near))
	_dust.set_shader_parameter("lag", trailing * lerpf(0.8, 3.2, near))
	_dust.set_shader_parameter("end_width", 0.95)
	_dust.set_shader_parameter("streaks", 0.35)
	_dust.set_shader_parameter("color", Color(1.0, 0.86, 0.66))
	_dust.set_shader_parameter("power", power * 0.42)


static func _strip(parts: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	for i: int in parts + 1:
		for side: int in 2:
			points.append(Vector3(i, side, 0.0))
			uvs.append(Vector2(float(i) / parts, side))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, arrays)
	return mesh
