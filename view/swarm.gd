class_name Swarm
extends MultiMeshInstance3D
## Many small things drawn in one go. Each has four numbers and its shader does the rest.

var paint: ShaderMaterial = ShaderMaterial.new()


func setup(shader: Shader, shape: Mesh, numbers: Array[Color]) -> void:
	paint.shader = shader
	material_override = paint
	fill(shape, numbers)
	# The shader moves everything, so Godot can't tell what is on screen.
	custom_aabb = AABB(Vector3.ONE * -80.0, Vector3.ONE * 160.0)


func fill(shape: Mesh, numbers: Array[Color]) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = shape
	many.instance_count = numbers.size()
	for i: int in numbers.size():
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, numbers[i])
	multimesh = many


func put(key: String, value: Variant) -> void:
	paint.set_shader_parameter(key, value)


## Numbers for rocks spread around a ring: distance, angle, height, size.
static func ring(from_seed: int, inner: float, outer: float, many: int, thick: float, size: float) -> Array[Color]:
	var luck := RandomNumberGenerator.new()
	luck.seed = from_seed
	var numbers: Array[Color] = []
	for i: int in many:
		var r: float = lerpf(inner, outer, (luck.randf() + luck.randf()) * 0.5)
		numbers.append(Color(r, luck.randf() * TAU, luck.randfn(0.0, thick), size * (0.35 + 1.6 * pow(luck.randf(), 6.0))))
	return numbers


static func rock() -> Mesh:
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 7
	shape.rings = 4
	return shape
