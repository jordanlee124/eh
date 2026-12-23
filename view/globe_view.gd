class_name GlobeView
extends Node3D
## One giant or moon: globe, air, ring, and the speck of light it is from far away. LivingGlobe adds what solid planets need.

const WORLD := preload("res://view/shaders/world.gdshader")
const GAS := preload("res://view/shaders/gas.gdshader")
const AIR := preload("res://view/shaders/air.gdshader")
const RING := preload("res://view/shaders/ring.gdshader")
const GLOW := preload("res://view/shaders/glow.gdshader")
const SHELL := 1.12
const CLOUD_SECONDS := 420.0

static var _ball: SphereMesh

var body_id: int = -1
var look: WorldLook
var tilt: float = 0.0
var grow: float = 1.0
var spin_seconds: float = 60.0
var painted: bool = false

var _skin: ShaderMaterial = ShaderMaterial.new()
var _air_paint: ShaderMaterial = ShaderMaterial.new()
var _ring_paint: ShaderMaterial = ShaderMaterial.new()
var _speck_paint: ShaderMaterial = ShaderMaterial.new()
var _axis: Node3D = Node3D.new()
var _globe: MeshInstance3D = MeshInstance3D.new()
var _shell: MeshInstance3D = MeshInstance3D.new()
var _speck: MeshInstance3D = MeshInstance3D.new()
var _ring: MeshInstance3D


static func ball() -> SphereMesh:
	if _ball == null:
		_ball = SphereMesh.new()
		_ball.radius = 1.0
		_ball.height = 2.0
		_ball.radial_segments = 96
		_ball.rings = 48
	return _ball


## A width of 0 means a small body that shares its picture with others.
func setup(with_look: WorldLook, painter: Painter, width: int) -> void:
	look = with_look
	add_child(_axis)
	_skin.shader = _skin_shader()
	_globe.mesh = ball()
	_globe.material_override = _skin
	_axis.add_child(_globe)
	_air_paint.shader = AIR
	_shell.mesh = ball()
	_shell.material_override = _air_paint
	add_child(_shell)
	_speck_paint.shader = GLOW
	_speck_paint.set_shader_parameter("tightness", 1.6)
	_speck.mesh = QuadMesh.new()
	_speck.material_override = _speck_paint
	add_child(_speck)
	_globe.visible = false
	_shell.visible = false
	repaint(painter, width)
	refresh()


func repaint(painter: Painter, width: int) -> void:
	if width == 0:
		painter.paint_small(look.noise_seed, _on_painted)
	else:
		painter.paint(look.noise_seed + Painter.POOL, _picture(), width, _on_painted)


func _skin_shader() -> Shader:
	return GAS if look.gas else WORLD


func _picture() -> Painter.Picture:
	return Painter.Picture.GAS if look.gas else Painter.Picture.ROCK


func _on_painted(textures: Array[Texture2D]) -> void:
	if look.gas:
		_skin.set_shader_parameter("belts", textures[0])
	else:
		_skin.set_shader_parameter("relief", textures[0])
		_skin.set_shader_parameter("slopes", textures[1])
	painted = true
	_globe.visible = true


## Copies the look into the shaders. Call it when the rules have moved on.
func refresh() -> void:
	if look.gas:
		for part: String in ["dark_color", "mid_color", "pale_color", "storm_color", "air_color", "storm"]:
			_skin.set_shader_parameter(part, look.get(part))
	else:
		for part: String in ["heat", "ice", "dust", "low_color", "high_color"]:
			_skin.set_shader_parameter(part, look.get(part))
	_air_paint.set_shader_parameter("air_color", look.air_color)
	_air_paint.set_shader_parameter("amount", 0.55 if look.gas else look.air)
	_air_paint.set_shader_parameter("glow", smoothstep(0.35, 1.0, look.heat))
	_shell.visible = painted and (look.gas or look.air > 0.01 or look.heat > 0.35)
	_refresh_ring()


func _refresh_ring() -> void:
	var span := Vector2(look.ring_inner(), look.ring_outer())
	if look.ring_amount <= 0.001:
		if _ring:
			_ring.visible = false
		_skin.set_shader_parameter("ring", Vector4.ZERO)
		return
	if _ring == null:
		_ring = MeshInstance3D.new()
		_ring_paint.shader = RING
		_ring.material_override = _ring_paint
		_axis.add_child(_ring)
		_ring.mesh = annulus(span.x, span.y, 160)
	_ring.visible = painted
	var ring_seed: float = float(look.noise_seed % 97) + 1.5
	_ring_paint.set_shader_parameter("seed", ring_seed)
	_ring_paint.set_shader_parameter("inner", span.x)
	_ring_paint.set_shader_parameter("outer", span.y)
	_ring_paint.set_shader_parameter("amount", look.ring_amount)
	_skin.set_shader_parameter("ring", Vector4(span.x * size(), span.y * size(), ring_seed, look.ring_amount))


## How large it is drawn just now.
func size() -> float:
	return look.radius * grow


## Seen from across the system, worlds are drawn larger, or they would be specks. The extra
## melts away as the camera comes near. Small worlds need more of it than giants.
func grow_for(eye: Vector3) -> void:
	var extra: float = lerpf(1.5, 0.55, smoothstep(0.1, 0.6, look.radius))
	grow = 1.0 + extra * smoothstep(5.0, 22.0, eye.distance_to(global_position))


## Moves with the clock on the wall: spin, clouds, light and shadows.
func animate(seconds: float, star_color: Color, star_light: float, blockers: Array[Vector4]) -> void:
	_axis.rotation = Vector3(0.0, 0.0, tilt)
	_axis.scale = Vector3.ONE * size()
	_globe.rotation.y = fmod(seconds / spin_seconds, 1.0) * TAU
	_shell.scale = Vector3.ONE * size() * SHELL
	var up: Vector3 = _axis.global_basis.y.normalized()
	for paint: ShaderMaterial in [_skin, _ring_paint, _air_paint]:
		if paint.shader == null:
			continue
		paint.set_shader_parameter("star_color", star_color)
		paint.set_shader_parameter("star_light", star_light)
		paint.set_shader_parameter("centre", global_position)
	for paint: ShaderMaterial in [_skin, _ring_paint]:
		paint.set_shader_parameter("blockers", blockers)
	_skin.set_shader_parameter("ring_up", up)
	_ring_paint.set_shader_parameter("planet_radius", size())
	_air_paint.set_shader_parameter("radius", size())
	if look.gas:
		_skin.set_shader_parameter("flow", fmod(seconds / 90.0, 1.0))


## From far off a world is too small to see, so it gets a soft point of light instead.
func set_speck(eye: Vector3, pixel_angle: float, star_light: float) -> void:
	var far: float = eye.distance_to(global_position)
	var pixels: float = size() / maxf(far * pixel_angle, 1e-6)
	var need: float = 1.0 - smoothstep(4.0, 22.0, pixels)
	_speck.visible = need > 0.01
	if not _speck.visible:
		return
	var wide: float = maxf(size() * 2.6, far * pixel_angle * 13.0)
	_speck.scale = Vector3.ONE * wide * 2.0
	_speck_paint.set_shader_parameter("core", size() / wide * 0.5)
	_speck_paint.set_shader_parameter("color", tint())
	_speck_paint.set_shader_parameter("power", need * (0.55 * star_light + look.heat * 0.6))


func tint() -> Color:
	if look.gas:
		return look.mid_color.lerp(look.pale_color, 0.4)
	var c: Color = look.high_color.lerp(look.sea_color * 1.8, look.water * 0.8).lerp(Color(0.85, 0.92, 1.0), look.ice * 0.8)
	return c.lerp(look.air_color, look.air * 0.35).lerp(Color(1.0, 0.42, 0.14), look.heat)


## Craters the story made, newest first. Fresh ones still glow.
func show_scars(scars: Array[Scar], seconds: float) -> void:
	if look.gas:
		return
	var places: Array[Vector4] = []
	var glows: Array[float] = []
	var lavas: Array[float] = []
	for i: int in 6:
		if i >= scars.size():
			places.append(Vector4.ZERO)
			glows.append(0.0)
			lavas.append(0.0)
			continue
		var scar: Scar = scars[scars.size() - 1 - i]
		var lat: float = deg_to_rad(scar.latitude)
		var lon: float = deg_to_rad(scar.longitude)
		places.append(Vector4(sin(lon) * cos(lat), sin(lat), cos(lon) * cos(lat), clampf(scar.size, 0.03, 0.6)))
		# A plain of lava takes far longer to go dark than a crater does.
		var lava: bool = scar.kind == Scar.Kind.LAVA_FIELD
		glows.append(exp(-maxf(seconds - scar.step * Clock.STEP_SECONDS, 0.0) / (1800.0 if lava else 240.0)))
		lavas.append(1.0 if lava else 0.0)
	_skin.set_shader_parameter("scars", places)
	_skin.set_shader_parameter("scar_glow", glows)
	_skin.set_shader_parameter("scar_lava", lavas)


static func annulus(inner: float, outer: float, sides: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var order := PackedInt32Array()
	for i: int in sides + 1:
		var a: float = TAU * i / sides
		var way := Vector3(cos(a), 0.0, sin(a))
		points.append(way * inner)
		points.append(way * outer / cos(PI / sides))
		normals.append(Vector3.UP)
		normals.append(Vector3.UP)
		if i < sides:
			order.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2])
	var parts: Array = []
	parts.resize(Mesh.ARRAY_MAX)
	parts[Mesh.ARRAY_VERTEX] = points
	parts[Mesh.ARRAY_NORMAL] = normals
	parts[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parts)
	return mesh
