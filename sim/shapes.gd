## Size from mass. Written with plain arithmetic, because powers differ in the last digit between platforms.
class_name Shapes
extends RefCounted


static func cube_root(value: float) -> float:
	if value <= 0.0:
		return 0.0
	var root: float = maxf(value, 1.0)
	for i: int in 60:
		var next: float = (2.0 * root + value / (root * root)) / 3.0
		if absf(next - root) < root * 1.0e-12:
			return next
		root = next
	return root


static func rock_radius(mass: float) -> float:
	return cube_root(mass)


static func radius_of(planet: Planet) -> float:
	match planet.kind:
		Planet.Kind.GAS_GIANT:
			return 4.0 + 7.5 * planet.mass / (planet.mass + 40.0)
		Planet.Kind.ICE_GIANT:
			return 2.0 + 2.2 * planet.mass / (planet.mass + 4.0)
	return minf(rock_radius(planet.mass), 2.0) * (1.0 + 0.15 * planet.iciness)
