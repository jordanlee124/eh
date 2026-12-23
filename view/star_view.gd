class_name StarView
extends Node3D
## The star: a slowly boiling surface with a soft glow painted around it.

const SURFACE := preload("res://view/shaders/star.gdshader")
const GLOW := preload("res://view/shaders/glow.gdshader")
const REACH := 9.0

var radius: float = 1.0
var color: Color = Color(1.0, 0.82, 0.56)
var power: float = 1.0
var flare: float = 0.0

var _ball: MeshInstance3D = MeshInstance3D.new()
var _halo: MeshInstance3D = MeshInstance3D.new()
var _surface: ShaderMaterial = ShaderMaterial.new()
var _glow: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	_surface.shader = SURFACE
	_glow.shader = GLOW
	_ball.mesh = GlobeView.ball()
	_ball.material_override = _surface
	_halo.mesh = QuadMesh.new()
	_halo.material_override = _glow
	add_child(_ball)
	add_child(_halo)


func light_color() -> Color:
	return color.lerp(Color.WHITE, 0.62)


func animate(seconds: float) -> void:
	visible = power > 0.001
	var size: float = radius * lerpf(0.55, 1.0, smoothstep(0.0, 1.0, power))
	_ball.visible = power > 0.2 # until then it is only a glow in the cloud
	_ball.scale = Vector3.ONE * size
	_ball.rotation.y = seconds * 0.02
	_halo.scale = Vector3.ONE * size * REACH * 2.0
	_surface.set_shader_parameter("color", color)
	_surface.set_shader_parameter("power", power)
	_surface.set_shader_parameter("age", seconds)
	var ember := Color(1.0, 0.30, 0.10)
	_glow.set_shader_parameter("color", ember.lerp(color, smoothstep(0.2, 0.9, power)))
	_glow.set_shader_parameter("core", 0.97 / REACH)
	_glow.set_shader_parameter("rays", 0.10 + flare * 0.30)
	_glow.set_shader_parameter("turn", seconds * 0.05)
	_glow.set_shader_parameter("tightness", 1.0 / (1.0 + flare))
	_glow.set_shader_parameter("power", power * (1.0 + flare * 0.8))
