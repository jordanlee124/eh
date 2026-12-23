class_name CameraRig
extends Camera3D
## Its own camera operator. It drifts from world to world, turns toward whatever is
## about to happen, and hands over the moment someone touches the screen.

const TRAVEL_SECONDS := 11.0
const HANDS_OFF_SECONDS := 45.0
## Someone who chose a world wants to stay there and watch it.
const STAY_SECONDS := 240.0
const ROUND_SECONDS := 9.0
const DAY_YAW := 0.9
const NIGHT_YAW := 2.45
const TAP_PIXELS := 14.0

var system: SystemView
var shot: Shot
var luck: RandomNumberGenerator = RandomNumberGenerator.new()

var covered: Vector2 = Vector2.ZERO ## how far to move aside for a panel

var _before: Shot ## what it was filming when it set off, kept moving so the start is smooth
var _from_eye: Vector3
var _from_gaze: Vector2
var _from_fov: float = 40.0
var _coast: Vector3 = Vector3.ZERO
var _motion: Vector3 = Vector3.ZERO
var _gaze: Vector2 = Vector2.ZERO ## yaw and pitch, before the subject is placed off centre
var _turning: float = NAN ## how far round it has chosen to turn, kept so it never changes its mind
var _to_star: float = NAN
var _glances: bool = true
var _rounding: float = NAN ## the same for its way round the star
var _travel: float = 1.0
var _travel_seconds: float = TRAVEL_SECONDS
var _recent: Array[int] = []
var _idle: float = 1000.0
var _touches: Dictionary = {}
var _press_at: Vector2
var _moved: bool = false
var _pinch: float = 0.0
var _aside: Vector2 = Vector2.ZERO
## Going round from the day side of a world to its night side, or back. 1 is there.
var _round: float = 1.0
var _round_from: float = 0.0
var _round_to: float = 0.0


func _ready() -> void:
	luck.randomize() # only ever changes the view, never the universe
	near = 0.01
	far = 900.0


## Starts again with a view of everything, for a new universe or after catching up.
func reset() -> void:
	_recent.clear()
	shot = _cloud() if system.is_cloud() else _wide()
	_settle()


## Skips the journey and stands where the shot begins.
func _settle() -> void:
	_travel = 1.0
	_before = null
	_motion = Vector3.ZERO
	position = _keep_clear(shot.eye())
	_gaze = _gaze_of(shot)
	basis = _facing(_gaze)
	fov = _fit(shot.fov)


func start(next: Shot, journey: float = TRAVEL_SECONDS) -> void:
	_set_off(journey)
	shot = next
	# A big turn takes longer, so that it never feels like one.
	var star: float = atan2(position.x, position.z)
	var turn: float = absf(wrapf(star - _gaze.x, -PI, PI)) + absf(wrapf(_gaze_of(next).x - star, -PI, PI))
	_glances = turn < PI
	if not _glances:
		turn = absf(wrapf(_gaze_of(next).x - _gaze.x, -PI, PI))
	if journey >= TRAVEL_SECONDS:
		_travel_seconds = journey * (1.0 + 0.7 * turn / PI)
	var id: int = system.id_of(shot.subject)
	if id >= 0:
		_recent.append(id)
		if _recent.size() > 3:
			_recent.pop_front()


func _set_off(journey: float) -> void:
	_round = 1.0
	_before = shot if _travel >= 1.0 else null
	_from_eye = position
	_from_gaze = _gaze
	_from_fov = fov
	_coast = _motion
	_travel = 0.0
	_travel_seconds = journey
	_turning = NAN
	_to_star = NAN
	_rounding = NAN


## Where the last shot would be by now, or a gentle stop if there is no such shot.
func _old_pose(delta: float) -> void:
	if _before and _before.alive():
		_before.age += delta
		_from_eye = _keep_clear(_before.eye())
		_from_gaze = _gaze_of(_before)
	else:
		_before = null
		_from_eye += _coast * delta
		_coast *= exp(-delta / 2.5)


func _gaze_of(which: Shot) -> Vector2:
	var way: Vector3 = which.focus() - _keep_clear(which.eye())
	return Vector2(atan2(-way.x, -way.z), atan2(way.y, Vector2(way.x, way.z).length())) if way.length_squared() > 1e-8 else _gaze


func _facing(gaze: Vector2) -> Basis:
	return Basis(Vector3.UP, gaze.x) * Basis(Vector3.RIGHT, gaze.y)


## The turn from one angle to another, going the same way round as last time.
func _steady(from: float, to: float, last: float) -> float:
	var turn: float = wrapf(to - from, -PI, PI)
	return turn if is_nan(last) else last + wrapf(turn - last, -PI, PI)


func hands_on() -> bool:
	return shot.kind == Shot.Kind.HAND


## Someone is steering, or did a moment ago.
func is_held() -> bool:
	return hands_on() and _idle < (STAY_SECONDS if shot.subject else HANDS_OFF_SECONDS)


func animate(delta: float) -> void:
	_idle += delta
	shot.age += delta
	if not shot.alive():
		start(_choose())
	elif hands_on():
		if not is_held():
			start(_choose())
	elif shot.age > shot.seconds and _travel >= 1.0:
		start(_choose())
	_travel = minf(_travel + delta / _travel_seconds, 1.0)
	_go_round(delta)
	var t: float = _travel * _travel * _travel * (_travel * (_travel * 6.0 - 15.0) + 10.0)
	var eye: Vector3 = shot.eye()
	var angle: float = _fit(shot.fov)
	_gaze = _gaze_of(shot)
	if t < 1.0:
		_old_pose(delta)
		eye = _swing(_from_eye, eye, t)
		# Turning from one gaze to the other, and not toward a point, avoids whipping round
		# as the camera passes close by something.
		# On the way it glances at the star, so a journey never crosses only empty dark.
		var star: Vector2 = Vector2(atan2(eye.x, eye.z), atan2(-eye.y, Vector2(eye.x, eye.z).length()))
		if not _glances:
			star = _gaze # the star is too far round, so go straight there
		_to_star = _steady(_from_gaze.x, star.x, _to_star)
		_turning = _steady(_from_gaze.x + _to_star, _gaze.x, _turning)
		var glance: float = 2.0 * t * (1.0 - t)
		_gaze = Vector2(_from_gaze.x + _to_star * glance + (_to_star + _turning) * t * t,
			_from_gaze.y * (1.0 - t) * (1.0 - t) + star.y * glance + _gaze.y * t * t)
		angle = lerpf(_from_fov, angle, t)
	else:
		_before = null
	eye = _keep_clear(eye)
	if delta > 0.0:
		_motion = (eye - position) / delta
	position = eye
	basis = _facing(_gaze)
	fov = angle
	# Place the subject off centre. The slow wander also spares the display.
	var wander := Vector2(sin(fmod(system.seconds * 0.021, TAU)), sin(fmod(system.seconds * 0.017, TAU) + 1.0)) * 0.05
	var wanted: Vector2 = (shot.aside if not hands_on() else Vector2.ZERO) + wander
	if covered != Vector2.ZERO:
		wanted = covered
	_aside = _aside.lerp(wanted, minf(delta * (2.0 if covered != Vector2.ZERO else 0.35), 1.0))
	var half: float = tan(deg_to_rad(fov) * 0.5)
	rotate_object_local(Vector3.UP, atan(_aside.x * half * _aspect()))
	rotate_object_local(Vector3.RIGHT, -atan(_aside.y * half))


func pixel_angle() -> float:
	return 2.0 * tan(deg_to_rad(fov) * 0.5) / maxf(get_viewport().get_visible_rect().size.y, 1.0)


func _aspect() -> float:
	var size: Vector2 = get_viewport().get_visible_rect().size
	return size.x / maxf(size.y, 1.0)


## A tall phone screen needs a wider angle to hold the same things.
func _fit(angle: float) -> float:
	var aspect: float = _aspect()
	if aspect >= 1.2:
		return angle
	return minf(rad_to_deg(2.0 * atan(tan(deg_to_rad(angle) * 0.5) * 1.2 / aspect)), 78.0)


## Travels around the star instead of through it.
func _swing(from: Vector3, to: Vector3, t: float) -> Vector3:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	if a.length() < 0.1 or b.length() < 0.1:
		return from.lerp(to, t)
	_rounding = _steady(a.angle(), b.angle(), _rounding)
	var angle: float = a.angle() + _rounding * t
	var reach: float = lerpf(a.length(), b.length(), t)
	var lift: float = sin(t * PI) * minf(a.distance_to(b) * 0.10, 3.0)
	return Vector3(cos(angle) * reach, lerpf(from.y, to.y, t) + lift, sin(angle) * reach)


func _keep_clear(eye: Vector3) -> Vector3:
	eye = _push_from(eye, Vector3.ZERO, system.star.radius * 2.4)
	for globe: GlobeView in system.globes():
		eye = _push_from(eye, globe.global_position, globe.size() * 1.35)
	return eye


func _push_from(eye: Vector3, middle: Vector3, least: float) -> Vector3:
	var off: Vector3 = eye - middle
	var far_off: float = off.length()
	if far_off >= least * 1.5 or far_off < 1e-5:
		return eye
	# Eases outward, so the camera slides past instead of bumping.
	return middle + off / far_off * (least + far_off * far_off / (4.5 * least))


# --- choosing what to look at ---

func _choose() -> Shot:
	if system.is_cloud():
		return _cloud() if shot.kind != Shot.Kind.CLOUD or luck.randf() < 0.6 else _wide()
	var worlds: Array[GlobeView] = []
	for globe: GlobeView in system.worlds():
		if not globe.body_id in _recent:
			worlds.append(globe)
	if worlds.is_empty() or (shot.kind != Shot.Kind.WIDE and luck.randf() < 0.18):
		return _wide() if luck.randf() < 0.8 else _star()
	# Bigger and livelier worlds are visited more often.
	var total: float = 0.0
	for globe: GlobeView in worlds:
		total += _interest(globe)
	var pick: float = luck.randf() * total
	for globe: GlobeView in worlds:
		pick -= _interest(globe)
		if pick <= 0.0:
			return _visit(globe)
	return _visit(worlds.back())


func _interest(globe: GlobeView) -> float:
	var worth: float = 0.3 + globe.look.radius
	worth += globe.look.water * 0.8 + globe.look.heat * 0.5 + globe.look.ring_amount * 0.9
	worth += globe.look.microbes * 0.4 + globe.look.plants * 1.2 + globe.look.withered
	worth += 0.3 * minf(system.moons_of(globe).size(), 3.0)
	return worth


func _visit(globe: GlobeView) -> Shot:
	var moons: Array[GlobeView] = system.moons_of(globe)
	var roll: float = luck.randf()
	if globe.look.ring_amount > 0.3 and roll < 0.55:
		return _ring(globe)
	if roll > 0.45 and roll < 0.45 + 0.35 * _night_interest(globe):
		return _night(globe)
	if not moons.is_empty() and roll < 0.3:
		return _from_moon(globe, moons[luck.randi_range(0, moons.size() - 1)])
	if roll > 0.82 and (globe.look.air > 0.3 or globe.look.gas):
		return _sunrise(globe)
	return _portrait(globe)


## How much there is to see in the dark: lightning, lava and auroras.
func _night_interest(globe: GlobeView) -> float:
	return clampf(globe.look.aurora * 0.5 + globe.look.storms * 0.5 + globe.look.volcanoes * 0.6 + globe.look.heat, 0.0, 1.0)


func _side() -> float:
	return 1.0 if luck.randf() < 0.5 else -1.0


func _make(kind: Shot.Kind, subject: GlobeView = null) -> Shot:
	var next := Shot.new()
	next.kind = kind
	next.subject = subject
	return next


func _wide() -> Shot:
	var next: Shot = _make(Shot.Kind.WIDE)
	next.yaw = luck.randf() * TAU
	next.pitch = luck.randf_range(0.13, 0.42)
	next.distance = system.reach() * luck.randf_range(0.95, 1.3) + 3.0
	next.turn = _side() * luck.randf_range(0.006, 0.011)
	next.push = luck.randf_range(-0.22, 0.05)
	next.seconds = luck.randf_range(40.0, 60.0)
	next.aside = Vector2(luck.randf_range(-0.2, 0.2), luck.randf_range(-0.12, 0.12))
	return next


func _cloud() -> Shot:
	var next: Shot = _make(Shot.Kind.CLOUD)
	next.yaw = luck.randf() * TAU
	next.pitch = luck.randf_range(-0.25, 0.5)
	next.distance = luck.randf_range(13.0, 24.0)
	next.turn = _side() * luck.randf_range(0.008, 0.014)
	next.push = luck.randf_range(-0.4, -0.15)
	next.seconds = luck.randf_range(60.0, 90.0)
	next.aside = Vector2(luck.randf_range(-0.3, 0.3), luck.randf_range(-0.2, 0.2))
	next.fov = 50.0
	return next


func _star() -> Shot:
	var next: Shot = _make(Shot.Kind.STAR)
	next.yaw = luck.randf() * TAU
	next.pitch = luck.randf_range(-0.2, 0.3)
	next.distance = system.star.radius * luck.randf_range(4.5, 6.5)
	next.turn = _side() * 0.012
	next.seconds = 42.0
	next.aside = Vector2(_side() * 0.4, 0.0)
	next.fov = 34.0
	return next


func _portrait(globe: GlobeView) -> Shot:
	var next: Shot = _make(Shot.Kind.PORTRAIT, globe)
	var side: float = _side()
	next.yaw = side * luck.randf_range(0.7, 1.35)
	next.turn = side * luck.randf_range(0.004, 0.010)
	next.pitch = luck.randf_range(-0.18, 0.38)
	next.distance = globe.look.radius * luck.randf_range(5.0, 7.5) * (1.0 + 0.5 * globe.look.ring_amount)
	next.push = luck.randf_range(-0.25, 0.12)
	next.aside = Vector2(-side * luck.randf_range(0.10, 0.36), luck.randf_range(-0.1, 0.1))
	next.seconds = luck.randf_range(45.0, 70.0)
	next.fov = 32.0
	return next


## From the dark side, as the star comes out from behind the edge.
func _sunrise(globe: GlobeView) -> Shot:
	var next: Shot = _make(Shot.Kind.SUNRISE, globe)
	var side: float = _side()
	next.yaw = side * luck.randf_range(2.92, 3.0)
	next.turn = -side * 0.004
	next.pitch = luck.randf_range(0.02, 0.10)
	next.distance = globe.look.radius * luck.randf_range(4.2, 5.4)
	next.aside = Vector2(side * 0.18, -0.10)
	next.seconds = 45.0
	next.fov = 40.0
	return next


## The dark half, with only a thin edge of day.
func _night(globe: GlobeView) -> Shot:
	var next: Shot = _make(Shot.Kind.NIGHT, globe)
	var side: float = _side()
	next.yaw = side * luck.randf_range(2.3, 2.55)
	next.turn = side * 0.003
	next.pitch = luck.randf_range(0.10, 0.45)
	next.distance = globe.look.radius * luck.randf_range(4.2, 5.4)
	next.push = -0.12
	next.aside = Vector2(side * luck.randf_range(0.0, 0.2), 0.0)
	next.seconds = 60.0
	next.fov = 34.0
	return next


func _ring(globe: GlobeView) -> Shot:
	var next: Shot = _make(Shot.Kind.RING, globe)
	var side: float = _side()
	next.yaw = side * luck.randf_range(0.4, 1.3)
	next.turn = side * 0.008
	next.pitch = luck.randf_range(0.10, 0.45) * _side()
	next.distance = globe.look.radius * globe.look.ring_outer() * luck.randf_range(2.4, 3.4)
	next.push = -0.25
	next.aside = Vector2(luck.randf_range(-0.25, 0.25), 0.0)
	next.seconds = 65.0
	next.fov = 34.0
	return next


## Over a moon's shoulder, with its planet beyond.
func _from_moon(globe: GlobeView, moon: GlobeView) -> Shot:
	var next: Shot = _make(Shot.Kind.FROM_MOON, moon)
	next.other = globe
	var side: float = _side()
	next.yaw = side * luck.randf_range(0.10, 0.22)
	next.turn = side * 0.005
	next.pitch = luck.randf_range(0.1, 0.3)
	next.distance = moon.look.radius * luck.randf_range(7.0, 10.0)
	next.seconds = 60.0
	next.fov = 40.0
	return next


## Goes to watch something that is about to happen.
## from is where it is coming from, so it can be seen falling in behind the world it will hit.
func watch(subject: GlobeView, seconds_until: float, from: Vector3) -> void:
	if is_held():
		return
	var next: Shot = _make(Shot.Kind.WATCH, subject)
	var side: float = _side()
	var at: Vector3 = subject.global_position
	var way: Vector3 = from - at
	if way.length() > subject.look.radius:
		way = way.normalized()
		next.yaw = atan2(-way.x, -way.z) - atan2(-at.x, -at.z) + side * 0.42
		next.pitch = clampf(asin(-way.y) + 0.14, -0.6, 0.6)
	else:
		next.yaw = side * luck.randf_range(0.7, 1.4)
		next.pitch = 0.2
	next.turn = side * 0.005
	next.distance = maxf(subject.look.radius * 9.0, 1.3)
	next.seconds = seconds_until + 22.0
	next.fov = 36.0
	start(next, clampf(seconds_until * 0.75, 9.0, TRAVEL_SECONDS * 1.6))


## Stands back to see the whole system, for instance as the star lights.
func watch_all(journey: float = TRAVEL_SECONDS) -> void:
	if is_held():
		return
	start(_wide(), journey)


# --- hands ---

## Something has just changed on a world, so go and see it. Does nothing if someone is steering.
func witness(globe: GlobeView) -> void:
	if not is_held() and shot.kind != Shot.Kind.WATCH and _travel >= 1.0 and shot.subject != globe:
		start(_portrait(globe))


## True once the world someone chose fills the view.
func is_visiting(globe: GlobeView) -> bool:
	return hands_on() and shot.subject == globe and globe != null


## From the day side of the chosen world to its night side, or back again.
func turn_round() -> void:
	if not hands_on() or shot.subject == null:
		return
	_idle = 0.0
	var now: float = wrapf(shot.yaw + shot.turn * shot.age, -PI, PI)
	var side: float = 1.0 if now >= 0.0 else -1.0
	shot.yaw = now
	shot.age = 0.0
	_round_from = now
	_round_to = side * (NIGHT_YAW if absf(now) < PI * 0.5 else DAY_YAW)
	_round = 0.0


func _go_round(delta: float) -> void:
	if _round >= 1.0:
		return
	_round = minf(_round + delta / ROUND_SECONDS, 1.0)
	shot.yaw = lerpf(_round_from, _round_to, smoothstep(0.0, 1.0, _round)) - shot.turn * shot.age


## Goes to one world and lets the person look round it. -1 is the whole system.
func visit(id: int) -> void:
	var globe: GlobeView = system.globe(id)
	var next: Shot = _make(Shot.Kind.HAND, globe)
	next.yaw = DAY_YAW
	next.pitch = 0.22
	next.turn = 0.004
	next.distance = globe.look.radius * (5.5 + 2.0 * globe.look.ring_amount) if globe else system.reach() * 1.15 + 3.0
	next.fov = 34.0 if globe else 40.0
	_idle = 0.0
	_round = 1.0
	start(next, 3.5)


func _take_over() -> void:
	_idle = 0.0
	_round = 1.0
	if hands_on():
		return
	var next: Shot = _make(Shot.Kind.HAND, shot.subject)
	var at: Vector3 = next.focus()
	var off: Vector3 = position - at
	var base: float = atan2(-at.x, -at.z) if at.length() > 0.5 else 0.0
	next.yaw = atan2(off.x, off.z) - base
	next.pitch = asin(clampf(off.y / maxf(off.length(), 1e-5), -1.0, 1.0))
	next.distance = off.length()
	next.turn = 0.0
	next.fov = shot.fov
	var kept: float = _travel
	shot = next
	_before = null
	# If it was mid-journey, stop there and turn to face the subject.
	if kept < 1.0:
		_set_off(1.5)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_on_touch(event)
	elif event is InputEventScreenDrag:
		_on_drag(event)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.0 / 0.9)
	elif event is InputEventMagnifyGesture:
		_zoom(1.0 / maxf(event.factor, 0.01))


func _on_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		if _touches.is_empty():
			_press_at = event.position
			_moved = false
		_touches[event.index] = event.position
		_pinch = 0.0
		return
	_touches.erase(event.index)
	_pinch = 0.0
	if _touches.is_empty() and not _moved:
		_on_tap(system.id_of(_at_screen(event.position)))


## A world is visited, and tapping it again goes round to its other side. Empty space only clears the choice, so the view stays put.
func _on_tap(id: int) -> void:
	if id >= 0 and is_visiting(system.globe(id)):
		turn_round()
	elif id >= 0:
		visit(id)
	system.body_tapped.emit(id)


func _on_drag(event: InputEventScreenDrag) -> void:
	_touches[event.index] = event.position
	if _touches.size() >= 2:
		_moved = true
		var ends: Array = _touches.values()
		var gap: float = ends[0].distance_to(ends[1])
		if _pinch > 0.0 and gap > 0.0:
			_zoom(_pinch / gap)
		_pinch = gap
		return
	if not _moved and event.position.distance_to(_press_at) < TAP_PIXELS:
		return
	_moved = true
	_take_over()
	var turn_per_pixel: float = 3.2 / get_viewport().get_visible_rect().size.y
	shot.yaw -= event.relative.x * turn_per_pixel
	shot.pitch = clampf(shot.pitch + event.relative.y * turn_per_pixel, -1.4, 1.4)


func _zoom(by: float) -> void:
	_take_over()
	var least: float = shot.subject.look.radius * 1.9 if shot.subject else system.star.radius * 3.0
	shot.distance = clampf(shot.distance * by, least, 70.0)
	# Pulling right back from a world returns to the whole system.
	if shot.subject and shot.distance > maxf(shot.subject.look.radius * 34.0, 9.0):
		visit(-1)


func _at_screen(point: Vector2) -> GlobeView:
	var best: GlobeView = null
	var best_miss: float = 1.0
	for globe: GlobeView in system.globes():
		if is_position_behind(globe.global_position):
			continue
		var size: float = globe.size() / maxf(position.distance_to(globe.global_position) * pixel_angle(), 1e-6)
		var allowed: float = maxf(size, 30.0) # a fingertip
		var miss: float = unproject_position(globe.global_position).distance_to(point) / allowed
		if miss < best_miss:
			best_miss = miss
			best = globe
	return best
