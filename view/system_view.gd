class_name SystemView
extends Node3D
## The star, its worlds, dust, belts and comets, and the camera that watches them.
## It reads a Universe and never changes it.

signal body_tapped(body_id: int) ## -1 for empty space
signal resting_changed(resting: bool) ## true when nobody has touched it for ten seconds: hide the words

const RUBBLE := preload("res://view/shaders/rubble.gdshader")
const EASE_SECONDS := 6.0
const WATCH_AHEAD := 45.0
const REST_BETWEEN_WATCHES := 40.0
const BURSTS: Array[String] = ["clumps_collide", "great_impact", "comet_strikes", "rock_strikes", "moon_breaks"]
## Changes to a whole world that are worth turning to look at.
const NEWS: Array[String] = ["oceans_begin", "world_freezes", "world_thaws", "oceans_boil", "life_begins", "air_clears",
	"life_moves_ashore", "animals_appear", "life_dies_back", "life_recovers", "life_ends", "lava_floods"]

var universe: Universe
var star: StarView = StarView.new()
var sky: SkyView = SkyView.new()
var dust: DustView = DustView.new()
var rig: CameraRig = CameraRig.new()
var keeper: ScreenKeeper = ScreenKeeper.new()
var seconds: float = 0.0
var light_load: bool = OS.has_feature("web")

var _painter: Painter = Painter.new()
var _drawn: Dictionary[int, DrawnBody] = {}
var _comets: Dictionary[int, CometView] = {}
var _bursts: Array[BurstView] = []
var _loose: Swarm
var _belts: Dictionary[int, Swarm] = {}
var _watched: int = -1
var _sharp: DrawnBody ## the one world painted finely, because someone chose it
var _last_watch: float = -1000.0


func _ready() -> void:
	add_child(_painter)
	add_child(sky)
	add_child(star)
	add_child(dust)
	add_child(rig)
	rig.system = self
	add_child(keeper)
	keeper.resting_changed.connect(resting_changed.emit)
	get_viewport().msaa_3d = Viewport.MSAA_2X if light_load else Viewport.MSAA_4X
	rig.make_current()


func show_universe(which: Universe) -> void:
	if universe:
		universe.body_added.disconnect(_on_body_added)
		universe.body_removed.disconnect(_on_body_removed)
		universe.recorded.disconnect(_on_recorded)
		universe.jumped.disconnect(_rebuild)
	universe = which
	universe.body_added.connect(_on_body_added)
	universe.body_removed.connect(_on_body_removed)
	universe.recorded.connect(_on_recorded)
	universe.jumped.connect(_rebuild)
	sky.setup(universe.seed)
	dust.setup(universe.disc.look_seed, light_load)
	_rebuild()


## Draws one moment. Call it every frame with real seconds since the universe began.
func draw_at(now: float) -> void:
	if universe == null:
		return
	var delta: float = clampf(now - seconds, 0.0, 0.25)
	seconds = now
	_ease_all(1.0 - exp(-delta / EASE_SECONDS))
	_look_ahead()
	_draw(delta)
	rig.animate(delta)
	_dim_trails()
	_sharpen()
	for drawn: DrawnBody in _drawn.values():
		drawn.globe.set_speck(rig.position, rig.pixel_angle(), _lamp())


## Goes to a body and lets the person look round it. -1 is the whole system.
func focus_on(body_id: int) -> void:
	rig.visit(body_id)


## Slides the subject into the part of the screen that a panel leaves free. Shares run 0 to 1.
func set_covered(right: float, bottom: float) -> void:
	rig.covered = Vector2(-right, bottom)


# --- what the camera asks ---

func globe(id: int) -> GlobeView:
	return _drawn[id].globe if _drawn.has(id) else null


func globes() -> Array[GlobeView]:
	var all: Array[GlobeView] = []
	for drawn: DrawnBody in _drawn.values():
		all.append(drawn.globe)
	return all


## Named worlds that are ready to be looked at closely.
func worlds() -> Array[GlobeView]:
	var found: Array[GlobeView] = []
	for planet: Planet in universe.worlds():
		if _drawn.has(planet.id) and _drawn[planet.id].globe.painted:
			found.append(_drawn[planet.id].globe)
	return found


func id_of(which: GlobeView) -> int:
	return which.body_id if which else -1


func moons_of(which: GlobeView) -> Array[GlobeView]:
	var found: Array[GlobeView] = []
	for moon: Moon in universe.moons_of(which.body_id):
		if _drawn.has(moon.id) and _drawn[moon.id].globe.painted:
			found.append(_drawn[moon.id].globe)
	return found


## How far out the furthest planet is, in scene units.
func reach() -> float:
	var most: float = 7.0
	for planet: Planet in universe.planets:
		if planet.course == null:
			most = maxf(most, Scale.distance(planet.orbit.distance, universe.disc.reach))
	return most


## Still falling together, with nothing solid to visit.
func is_cloud() -> bool:
	return universe.clock.era() == Clock.Era.CLOUD


## The world someone is visiting gets a finer picture. Only one has it at a time, to spare small devices.
func _sharpen() -> void:
	var chosen: DrawnBody = null
	if rig.hands_on() and rig.shot.subject:
		chosen = _drawn.get(id_of(rig.shot.subject))
	if chosen == null or chosen == _sharp:
		return
	if is_instance_valid(_sharp):
		_sharp.set_sharp(false)
	_sharp = chosen
	_sharp.set_sharp(true)


# --- keeping up with the rules ---

func _rebuild() -> void:
	seconds = universe.clock.seconds()
	for id: int in _drawn.keys():
		_forget(id)
	for comet: CometView in _comets.values():
		comet.queue_free()
	_comets.clear()
	for burst: BurstView in _bursts:
		burst.queue_free()
	_bursts.clear()
	for belt: Swarm in _belts.values():
		belt.queue_free()
	_belts.clear()
	_fill_loose()
	for planet: Planet in universe.planets:
		_on_body_added(planet)
	for moon: Moon in universe.moons:
		_on_body_added(moon)
	for comet: Comet in universe.comets:
		_on_body_added(comet)
	_ease_all(1.0)
	_draw(0.0)
	rig.reset()


func _on_body_added(body: CelestialBody) -> void:
	if body is Comet:
		var comet := CometView.new()
		var luck: float = float(body.look_seed % 1000) / 1000.0
		comet.tint = Color(0.45, 0.72, 1.0).lerp(Color(0.50, 1.0, 0.82), luck)
		comet.position = _place(body)
		add_child(comet)
		_comets[body.id] = comet
	elif body is Planet or body is Moon:
		var drawn := DrawnBody.new()
		add_child(drawn)
		drawn.setup(body, universe, _painter)
		_drawn[body.id] = drawn


func _on_body_removed(body: CelestialBody) -> void:
	if _comets.has(body.id):
		_comets[body.id].queue_free()
		_comets.erase(body.id)
	_forget(body.id)


func _forget(id: int) -> void:
	if _drawn.has(id):
		_drawn[id].queue_free()
		_drawn.erase(id)


func _on_recorded(entry: LogEntry) -> void:
	if entry.body_ids.is_empty():
		return
	var struck: GlobeView = globe(entry.body_ids[0])
	if struck == null:
		return
	if entry.kind in NEWS and struck.painted:
		rig.witness(struck)
	if not entry.kind in BURSTS:
		return
	var burst := BurstView.new()
	burst.size = struck.look.radius * (0.35 + 0.35 * entry.weight)
	burst.follow = struck
	burst.position = struck.position
	add_child(burst)
	_bursts.append(burst)


## The rules move in steps of ten seconds, so the picture slides from one to the next.
func _ease_all(share: float) -> void:
	for drawn: DrawnBody in _drawn.values():
		drawn.ease_on(share, seconds)
	var shining: float = clampf(universe.star.brightness / maxf(universe.star.first_brightness, 0.001), 0.0, 1.0)
	# Before it lights, the middle of the cloud glows with the heat of falling in.
	var power: float = maxf(shining, 0.30 * smoothstep(0.35, 1.0, universe.disc.flatness) if is_cloud() else 0.0)
	star.power = lerpf(star.power, power, share)
	star.radius = Scale.star(universe.star.radius)
	star.color = heat_color(universe.star.surface_heat)
	star.flare = lerpf(star.flare, universe.star.flare, share)
	dust.fall = lerpf(dust.fall, universe.disc.flatness, share)
	dust.amount = lerpf(dust.amount, clampf(universe.disc.dust * 0.75 + universe.disc.gas * 0.35, 0.0, 1.0), share)
	for belt: Belt in universe.belts:
		if not _belts.has(belt.id):
			_add_belt(belt)


## Turns the camera toward the next notable thing while there is still time to get there.
func _look_ahead() -> void:
	if is_cloud():
		if universe.clock.step == Clock.ERA_STARTS[Clock.Era.DISC] - 2 and _watched != -2:
			_watched = -2
			rig.watch_all()
		return
	if seconds - _last_watch < REST_BETWEEN_WATCHES:
		return
	for body: CelestialBody in universe.about_to_happen():
		var left: float = body.course.to_step * Clock.STEP_SECONDS - seconds
		if left > WATCH_AHEAD or left < 14.0 or body.id == _watched:
			continue
		var subject: GlobeView = globe(body.course.target_id if body.course.end == Course.End.STRIKE else body.id)
		if subject == null or not _is_notable(body):
			continue
		_watched = body.id
		_last_watch = seconds + left
		rig.watch(subject, left, _place(body))
		return


func _is_notable(body: CelestialBody) -> bool:
	if body is Comet or (body is Planet and (body as Planet).is_world):
		return true
	var target: Planet = universe.body(body.course.target_id) as Planet
	return target != null and target.mass > 0.15


# --- drawing one moment ---

func _lamp() -> float:
	return smoothstep(0.1, 1.0, star.power)


func _draw(delta: float) -> void:
	var clock: float = fmod(seconds, 7200.0)
	var lamp: float = _lamp()
	var color: Color = star.light_color()
	for drawn: DrawnBody in _drawn.values():
		drawn.globe.grow_for(rig.position)
	star.animate(pingpong(seconds, 3600.0))
	for drawn: DrawnBody in _drawn.values():
		# While catching up, a world can be gone before the picture is rebuilt. It waits where it was.
		if drawn.body is Planet and universe.body(drawn.body.id):
			drawn.position = _place(drawn.body)
	for drawn: DrawnBody in _drawn.values():
		if drawn.body is Moon:
			_place_moon(drawn)
	for drawn: DrawnBody in _drawn.values():
		drawn.globe.animate(seconds, color, lamp, _blockers(drawn))
	dust.animate(clock, star, _lanes())
	for swarm: Swarm in _belts.values() + [_loose]:
		swarm.put("clock", clock)
		swarm.put("star_light", lamp)
		swarm.put("star_color", color)
	var loose: float = universe.disc.dust * smoothstep(0.7, 1.0, dust.fall)
	_loose.visible = loose > 0.01
	_loose.put("amount", loose)
	_loose.put("heat", loose * 0.3)
	for id: int in _comets:
		var comet: Comet = universe.body(id) as Comet
		if comet == null or comet.course == null:
			continue
		_comets[id].position = _place(comet)
		var along: float = comet.course.progress_at(seconds)
		var leaving: bool = comet.course.end == Course.End.LEAVE
		_comets[id].fade = smoothstep(0.0, 0.10, along) * (1.0 - smoothstep(0.88, 1.0, along) if leaving else 1.0)
		_comets[id].animate(clock, delta, lamp)
	for burst: BurstView in _bursts.duplicate():
		burst.animate(delta)
		if burst.done:
			_bursts.erase(burst)
			burst.queue_free()


func _place(body: CelestialBody) -> Vector3:
	return Scale.place(universe.place_of(body.id, seconds), universe.disc.reach)


func _place_moon(drawn: DrawnBody) -> void:
	var home: DrawnBody = _drawn.get(drawn.body.parent_id)
	if home == null:
		return
	var at: Vector3 = drawn.body.orbit.position_at(seconds)
	var tilted: Basis = Basis(Vector3.BACK, home.globe.tilt)
	drawn.position = home.position + tilted * at.normalized() * Scale.moon(at.length()) * home.globe.size()


## Moons shade their planet, and a planet its moons.
func _blockers(drawn: DrawnBody) -> Array[Vector4]:
	var found: Array[Vector4] = []
	if drawn.body is Moon:
		if _drawn.has(drawn.body.parent_id):
			found.append(_drawn[drawn.body.parent_id].as_blocker())
	else:
		for moon: Moon in universe.moons_of(drawn.body.id):
			if found.size() < 4 and _drawn.has(moon.id):
				found.append(_drawn[moon.id].as_blocker())
	while found.size() < 4:
		found.append(Vector4.ZERO)
	return found


## Orbit lines belong to the wide view. Up close they would cut across the world.
func _dim_trails() -> void:
	var away: float = smoothstep(5.0, 15.0, rig.position.distance_to(rig.shot.focus()))
	for drawn: DrawnBody in _drawn.values():
		drawn.draw_trail(seconds, away * _lamp())


func _lanes() -> Array[Vector4]:
	var planets: Array[Planet] = universe.planets.duplicate()
	planets.sort_custom(func(a: Planet, b: Planet) -> bool: return a.mass > b.mass)
	var lanes: Array[Vector4] = []
	for planet: Planet in planets.slice(0, DustView.MAX_LANES):
		var size: float = _drawn[planet.id].globe.look.radius if _drawn.has(planet.id) else 0.0
		lanes.append(Vector4(Scale.distance(planet.orbit.distance, universe.disc.reach), 0.10 + size * 1.1, clampf(size * 2.4, 0.0, 0.93), 0.0))
	return lanes


## A star's colour from its surface heat, pushed a little so the kinds are easy to tell apart.
static func heat_color(kelvin: float) -> Color:
	var red := Color(1.0, 0.46, 0.22)
	var yellow := Color(1.0, 0.80, 0.50)
	var white := Color(0.74, 0.85, 1.0)
	if kelvin < 5750.0:
		return red.lerp(yellow, clampf((kelvin - 3200.0) / 2550.0, 0.0, 1.0))
	return yellow.lerp(white, clampf((kelvin - 5750.0) / 2750.0, 0.0, 1.0))


# --- making the small things ---

func _add_belt(belt: Belt) -> void:
	var swarm := Swarm.new()
	var many: int = int((1000 if light_load else 2600) * clampf(belt.density, 0.1, 1.0))
	var inner: float = Scale.distance(belt.inner, universe.disc.reach)
	var outer: float = Scale.distance(belt.outer, universe.disc.reach)
	swarm.setup(RUBBLE, Swarm.rock(), Swarm.ring(belt.look_seed, inner, outer, many, 0.10, 0.013))
	if belt.icy:
		swarm.put("rock_color", Color(0.62, 0.70, 0.78))
	add_child(swarm)
	_belts[belt.id] = swarm


func _fill_loose() -> void:
	if _loose:
		_loose.queue_free()
	_loose = Swarm.new()
	_loose.setup(RUBBLE, Swarm.rock(), Swarm.ring(universe.disc.look_seed, 3.0, 21.0, 700 if light_load else 1500, 0.16, 0.016))
	add_child(_loose)
