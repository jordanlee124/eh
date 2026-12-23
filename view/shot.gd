class_name Shot
extends RefCounted
## One way of framing something. Every shot keeps moving for as long as it lasts.

enum Kind { WIDE, PORTRAIT, SUNRISE, RING, FROM_MOON, CLOUD, STAR, WATCH, HAND, NIGHT }

var kind: Kind = Kind.WIDE
var subject: GlobeView
var other: GlobeView
var seconds: float = 55.0
var age: float = 0.0
var yaw: float = 0.0
var pitch: float = 0.3
var distance: float = 28.0
var turn: float = 0.01 ## radians a second
var push: float = 0.0 ## share of the distance gained or lost over the shot
var aside: Vector2 = Vector2.ZERO ## where the subject sits, as a share of half the screen
var fov: float = 40.0


## False once the thing it was looking at has gone.
func alive() -> bool:
	return kind in [Kind.WIDE, Kind.CLOUD, Kind.STAR] or (kind == Kind.HAND and subject == null) or (is_instance_valid(subject) and not subject.is_queued_for_deletion())


func focus() -> Vector3:
	if subject and is_instance_valid(subject):
		if kind == Kind.FROM_MOON and is_instance_valid(other):
			return subject.global_position.lerp(other.global_position, 0.8)
		if other and is_instance_valid(other):
			return subject.global_position.lerp(other.global_position, 0.5)
		return subject.global_position
	return Vector3.ZERO


func eye() -> Vector3:
	if kind == Kind.FROM_MOON and is_instance_valid(other):
		var out: Vector3 = (subject.global_position - other.global_position).normalized()
		out = out.rotated(Vector3.UP, yaw + turn * age) + Vector3.UP * pitch
		return subject.global_position + out.normalized() * distance
	var at: Vector3 = focus()
	var way: float = yaw + turn * age
	var reach: float = distance * (1.0 + push * smoothstep(0.0, seconds, age))
	if other and is_instance_valid(other):
		reach = maxf(reach, subject.global_position.distance_to(other.global_position) * 1.9)
	# Angles are measured from the line to the star, so the light stays as composed.
	var base: float = 0.0
	if at.length() > 0.5:
		base = atan2(-at.x, -at.z)
	return at + Basis(Vector3.UP, base + way) * Basis(Vector3.RIGHT, -pitch) * Vector3(0.0, 0.0, reach)
