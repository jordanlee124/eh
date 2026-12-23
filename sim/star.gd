class_name Star
extends CelestialBody

enum Kind { RED, YELLOW, WHITE }

var kind: Kind = Kind.YELLOW
var lit: bool = false
## Light given off, where our Sun today is 1. Zero until it lights.
var brightness: float = 0.0
## What it settles to just after birth. It climbs slowly from there.
var first_brightness: float = 0.7
## Surface heat in kelvin, for its colour. About 3,200 is red, 5,800 yellow, 8,500 white.
var surface_heat: float = 5800.0
## 0 for a calm star, 1 at the peak of a flare. Fades over about ten minutes.
var flare: float = 0.0


## Distances, in AU, between which an ordinary world can hold liquid water.
func mild_zone() -> Vector2:
	var reach: float = sqrt(maxf(brightness, first_brightness))
	return Vector2(0.9 * reach, 1.45 * reach)


## Beyond this, in AU, water was ice in the newborn disc.
func ice_line() -> float:
	return 2.7 * sqrt(first_brightness / 0.7)
