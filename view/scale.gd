class_name Scale
extends RefCounted
## A true scale would show a dot and a lot of nothing. This squeezes space so every world can be
## seen, while keeping the order of things: further is still further, bigger is still bigger.

const FULL_REACH := 45.0


## From a place in AU to a place in the scene. disc_reach makes small systems fill the same room.
static func place(at: Vector3, disc_reach: float) -> Vector3:
	var far: float = at.length()
	return at / far * distance(far, disc_reach) if far > 1e-6 else Vector3.ZERO


static func distance(au: float, disc_reach: float) -> float:
	var d: float = au * FULL_REACH / disc_reach
	return 2.5 * (1.0 - exp(-d * 14.0)) + 4.4 * log(1.0 + 1.2 * d) + 0.12 * maxf(d - FULL_REACH, 0.0)


## From Earth radii to scene units.
static func globe(radius: float) -> float:
	return 0.17 * pow(maxf(radius, 0.001), 0.55)


## From a star's radius, where our Sun is 109, to scene units.
static func star(radius: float) -> float:
	return 0.95 * pow(radius / 109.0, 0.35)


## Moon distances, in radii of the planet.
static func moon(radii: float) -> float:
	return 1.35 + 1.25 * log(maxf(radii, 2.0) / 2.0)
