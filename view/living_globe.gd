class_name LivingGlobe
extends GlobeView
## A solid planet. It can go from molten rock to seas, ice and life, and it has weather and a night side.

const LIVING := preload("res://view/shaders/living.gdshader")
const AURORA := preload("res://view/shaders/aurora.gdshader")
const PARTS: Array[String] = ["heat", "water", "ice", "air", "haze", "clouds", "grit", "dust", "volcanoes",
	"microbes", "plants", "animals", "withered", "low_color", "high_color", "sea_color", "air_color",
	"microbe_color", "microbe_other", "leaf_color", "grass_color"]
## The second layer of cloud goes round the other way, more slowly.
const HIGH_CLOUD_SECONDS := 1560.0
const HERD_SECONDS := 900.0
const AURORA_SECONDS := 150.0
const AURORA_SIDES := 180
const AURORA_RISES := 6

static var _curtain: ArrayMesh

var _weather: Weather
var _aurora: MeshInstance3D
var _aurora_paint: ShaderMaterial = ShaderMaterial.new()


func setup(with_look: WorldLook, painter: Painter, width: int) -> void:
	_weather = Weather.new(with_look.noise_seed)
	super(with_look, painter, width)


func _skin_shader() -> Shader:
	return LIVING


func _picture() -> Painter.Picture:
	return Painter.Picture.LIVING


func _on_painted(textures: Array[Texture2D]) -> void:
	super(textures)
	if textures.size() > 2:
		_skin.set_shader_parameter("country", textures[2])


func refresh() -> void:
	super()
	for part: String in PARTS:
		_skin.set_shader_parameter(part, look.get(part))
	_refresh_aurora()


func _refresh_aurora() -> void:
	var amount: float = look.aurora * smoothstep(0.05, 0.4, look.air)
	if amount <= 0.01:
		if _aurora:
			_aurora.visible = false
		return
	if _aurora == null:
		_aurora = MeshInstance3D.new()
		_aurora.mesh = curtain()
		_aurora_paint.shader = AURORA
		_aurora.material_override = _aurora_paint
		# A magnetic pole is never quite where the world turns.
		_aurora.rotation.x = 0.10 + 0.12 * float(look.noise_seed % 50) / 50.0
		_globe.add_child(_aurora)
	_aurora.visible = true
	_aurora_paint.set_shader_parameter("amount", amount)
	_aurora_paint.set_shader_parameter("low_light", look.aurora_color)


func animate(seconds: float, star_color: Color, star_light: float, blockers: Array[Vector4]) -> void:
	super(seconds, star_color, star_light, blockers)
	_skin.set_shader_parameter("cloud_turn", fmod(seconds / CLOUD_SECONDS, 1.0))
	_skin.set_shader_parameter("cloud_turn_high", fmod(seconds / HIGH_CLOUD_SECONDS, 1.0))
	_skin.set_shader_parameter("herd_walk", fmod(seconds / HERD_SECONDS, 1.0))
	if _aurora and _aurora.visible:
		_aurora_paint.set_shader_parameter("drift", fmod(seconds / AURORA_SECONDS, 1.0))
		_aurora_paint.set_shader_parameter("centre", global_position)
	var storms: Array[Vector4] = _weather.storms_at(seconds, look.storms)
	_skin.set_shader_parameter("storms", storms)
	_skin.set_shader_parameter("bolts", _weather.bolts_at(seconds, look.storms, storms))


func set_speck(eye: Vector3, pixel_angle: float, star_light: float) -> void:
	super(eye, pixel_angle, star_light)
	# Fine grain costs a little and only shows when the globe fills much of the screen.
	var pixels: float = size() / maxf(eye.distance_to(global_position) * pixel_angle, 1e-6)
	_skin.set_shader_parameter("close", smoothstep(140.0, 320.0, pixels))


func tint() -> Color:
	var c: Color = super()
	return c.lerp(look.leaf_color.lerp(look.grass_color, 0.5), look.plants * (1.0 - look.water * 0.5) * (1.0 - look.withered) * 0.5)


## Two walls that ring the poles. The shader folds them and sets how far out they stand.
static func curtain() -> ArrayMesh:
	if _curtain:
		return _curtain
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for side: float in [1.0, -1.0]:
		var start: int = points.size()
		for i: int in AURORA_SIDES + 1:
			for j: int in AURORA_RISES + 1:
				var a: float = TAU * i / AURORA_SIDES
				points.append(Vector3(sin(a) * 0.4, side, cos(a) * 0.4))
				uvs.append(Vector2(float(i) / AURORA_SIDES, float(j) / AURORA_RISES))
				if i < AURORA_SIDES and j < AURORA_RISES:
					var at: int = start + i * (AURORA_RISES + 1) + j
					var next: int = at + AURORA_RISES + 1
					order.append_array([at, next, at + 1, at + 1, next, next + 1])
	var parts: Array = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_TEX_UV] = uvs
	parts[Mesh.ARRAY_INDEX] = order
	_curtain = ArrayMesh.new()
	_curtain.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return _curtain
