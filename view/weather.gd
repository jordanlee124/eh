class_name Weather
extends RefCounted
## Where one world's great storms and lightning are at any moment. The rules say how rough the
## weather is. This only chooses places, the same ones each time for the same world and moment.

const STORMS := 3
const BOLTS := 4
const STORM_SECONDS := 540.0
const BOLT_SECONDS := 1.3

var _seed: int = 0


func _init(from_seed: int) -> void:
	_seed = from_seed


## Each points at the eye of a storm. w is its strength, negative where it turns the other way.
func storms_at(seconds: float, roughness: float) -> Array[Vector4]:
	var found: Array[Vector4] = []
	for i: int in STORMS:
		var turn: float = seconds / STORM_SECONDS + float(i) / STORMS
		found.append(_storm(i, int(floor(turn)), fposmod(turn, 1.0), roughness))
	return found


## Each points at a flash. w is how bright it is just now, and mostly 0.
func bolts_at(seconds: float, roughness: float, storms: Array[Vector4]) -> Array[Vector4]:
	var found: Array[Vector4] = []
	for i: int in BOLTS:
		var turn: float = seconds / BOLT_SECONDS + float(i) / BOLTS
		var luck: RandomNumberGenerator = _luck(100 + i, int(floor(turn)))
		if luck.randf() > 0.25 + 0.75 * roughness or roughness <= 0.01:
			found.append(Vector4.ZERO)
			continue
		var at: Vector3 = _way(luck.randf_range(-0.8, 0.8), luck.randf() * TAU)
		var storm: Vector4 = storms[luck.randi_range(0, STORMS - 1)]
		if absf(storm.w) > 0.15 and luck.randf() < 0.65:
			var near := Vector3(luck.randfn(), luck.randfn(), luck.randfn()) * 0.07
			at = (Vector3(storm.x, storm.y, storm.z) + near).normalized()
		found.append(Vector4(at.x, at.y, at.z, _flicker(fposmod(turn, 1.0), luck.randf_range(0.10, 0.35)) * luck.randf_range(0.5, 1.0)))
	return found


## A storm is born near the middle, drifts west and away from it, and dies in cooler places.
func _storm(slot: int, life: int, age: float, roughness: float) -> Vector4:
	var luck: RandomNumberGenerator = _luck(slot, life)
	var side: float = 1.0 if luck.randf() < 0.5 else -1.0
	var latitude: float = side * lerpf(luck.randf_range(0.14, 0.24), luck.randf_range(0.5, 0.85), age * age)
	var longitude: float = luck.randf() * TAU - age * 1.1 + age * age * 0.9
	var strength: float = smoothstep(0.0, 0.3, age) * smoothstep(1.0, 0.75, age) * luck.randf_range(0.6, 1.0)
	var at: Vector3 = _way(latitude, longitude)
	return Vector4(at.x, at.y, at.z, side * strength * clampf(roughness * 1.4, 0.0, 1.0))


## A first stroke and a weaker one after it.
func _flicker(part: float, gap: float) -> float:
	var first: float = exp(-part * 22.0)
	var second: float = exp(-(part - gap) * 16.0) * 0.6 if part > gap else 0.0
	return maxf(first, second) if maxf(first, second) > 0.02 else 0.0


func _luck(slot: int, turn: int) -> RandomNumberGenerator:
	var luck := RandomNumberGenerator.new()
	luck.seed = hash([_seed, slot, turn])
	return luck


static func _way(latitude: float, longitude: float) -> Vector3:
	return Vector3(sin(longitude) * cos(latitude), sin(latitude), cos(longitude) * cos(latitude))
