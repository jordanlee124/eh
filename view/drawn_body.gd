class_name DrawnBody
extends Node3D
## One planet or moon on screen: the body from the rules, its globe and the line of its orbit.

const TRAIL := preload("res://view/shaders/trail.gdshader")
const TRAIL_POINTS := 192
## Below this size a body shares its picture with others.
const OWN_PICTURE_RADIUS := 0.135

var body: CelestialBody
var globe: GlobeView

var _universe: Universe
var _painter: Painter
var _own_picture: bool = false
var _trail: MeshInstance3D
var _trail_paint: ShaderMaterial = ShaderMaterial.new()
var _trail_orbit: float = -1.0


func setup(for_body: CelestialBody, universe: Universe, painter: Painter) -> void:
	body = for_body
	_universe = universe
	_painter = painter
	_make_globe()
	if body is Planet:
		_trail_paint.shader = TRAIL
		_trail = MeshInstance3D.new()
		_trail.top_level = true
		_trail.material_override = _trail_paint
		_trail.visible = false
		add_child(_trail)


func _make_globe() -> void:
	if globe:
		globe.queue_free()
	var look: WorldLook = _wanted()
	globe = LivingGlobe.new() if body is Planet and not look.gas else GlobeView.new()
	globe.body_id = body.id
	add_child(globe)
	_own_picture = _deserves_picture(look)
	globe.setup(look, _painter, _width() if _own_picture else 0)
	if body is Planet:
		globe.tilt = (body as Planet).axis * TAU
		globe.spin_seconds = maxf((body as Planet).spin_seconds, 20.0)
	else:
		globe.spin_seconds = body.orbit.lap_seconds # moons keep one face to their planet


func _wanted() -> WorldLook:
	return WorldLook.of_planet(body as Planet, _universe.has_life()) if body is Planet else WorldLook.of_moon(body as Moon)


func _deserves_picture(look: WorldLook) -> bool:
	return look.gas or body is Moon or (body as Planet).is_world or look.radius > OWN_PICTURE_RADIUS


## A solid planet seen closely needs more than it is usually given, unless it has that already.
func set_sharp(sharp: bool) -> void:
	if globe is LivingGlobe and _own_picture and Painter.wide() < Painter.close_up():
		globe.repaint(_painter, Painter.close_up() if sharp else Painter.wide())


func _width() -> int:
	return 512 if body is Moon else Painter.wide()


func ease_on(share: float, seconds: float) -> void:
	var wanted: WorldLook = _wanted()
	if wanted.gas != globe.look.gas:
		# It gathered enough gas to become a giant, which is a different kind of globe.
		var size: float = globe.look.radius
		_make_globe()
		globe.look.radius = size
	if not _own_picture and _deserves_picture(wanted):
		_own_picture = true
		globe.repaint(_painter, _width())
	globe.look.ease_to(wanted, share)
	globe.refresh()
	if body is Planet:
		globe.show_scars((body as Planet).scars, seconds)
	if body.course and body.course.end == Course.End.LEAVE:
		globe.look.radius = wanted.radius * (1.0 - smoothstep(0.75, 1.0, body.course.progress_at(seconds)))


func as_blocker() -> Vector4:
	return Vector4(position.x, position.y, position.z, globe.size())


func draw_trail(seconds: float, strength: float) -> void:
	if _trail == null:
		return
	strength *= 1.0 if (body as Planet).is_world else 0.25
	_trail.visible = strength > 0.01 and body.course == null
	if not _trail.visible:
		return
	if not is_equal_approx(_trail_orbit, body.orbit.distance):
		_trail_orbit = body.orbit.distance
		_trail.mesh = _line(_universe.disc.reach)
	_trail_paint.set_shader_parameter("amount", strength)
	_trail_paint.set_shader_parameter("head", body.orbit.phase_at(seconds))


## The orbit itself, traced from the rules' own curve so that the world never leaves its line.
func _line(disc_reach: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var start: float = body.orbit.phase_second - body.orbit.phase * body.orbit.lap_seconds
	for i: int in TRAIL_POINTS + 1:
		var part: float = float(i) / TRAIL_POINTS
		points.append(Scale.place(body.orbit.position_at(start + part * body.orbit.lap_seconds), disc_reach))
		uvs.append(Vector2(part, 0.0))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	var line := ArrayMesh.new()
	line.add_surface_from_arrays(Mesh.PRIMITIVE_LINE_STRIP, arrays)
	return line
