class_name SkyView
extends WorldEnvironment
## Fixed background stars and a faint galaxy.

const SKY := preload("res://view/shaders/sky.gdshader")
const STARS := preload("res://view/shaders/stars.gdshader")
const COUNT := 2600

var _sky_paint: ShaderMaterial = ShaderMaterial.new()
var _star_paint: ShaderMaterial = ShaderMaterial.new()


func setup(sky_seed: int) -> void:
	_sky_paint.shader = SKY
	_sky_paint.set_shader_parameter("cloud", Painter.cloud())
	var sky := Sky.new()
	sky.sky_material = _sky_paint
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	air.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment = air
	_add_stars(sky_seed)


func _add_stars(sky_seed: int) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = sky_seed
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = QuadMesh.new()
	many.instance_count = COUNT
	var pole := Vector3(0.42, 0.72, 0.55).normalized()
	for i: int in COUNT:
		var way := Vector3(luck.randfn(), luck.randfn(), luck.randfn()).normalized()
		if i % 2 == 0:
			way = (way - pole * way.dot(pole) * 0.8).normalized()
		var bright: float = pow(luck.randf(), 5.0)
		var tint: Color = Color(1.0, 0.80, 0.62).lerp(Color(0.72, 0.84, 1.0), luck.randf())
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_color(i, tint * lerpf(0.10, 0.95, bright))
		many.set_instance_custom_data(i, Color(way.x, way.y, way.z, lerpf(1.3, 2.7, bright)))
	_star_paint.shader = STARS
	var field := MultiMeshInstance3D.new()
	for old: Node in get_children():
		old.queue_free()
	field.multimesh = many
	field.material_override = _star_paint
	field.custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	add_child(field)


func set_dim(amount: float) -> void:
	_sky_paint.set_shader_parameter("dim", amount)
	_star_paint.set_shader_parameter("dim", amount)
