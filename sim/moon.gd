## Circles a planet: parent_id is the planet, and orbit.distance is in planet radii.
class_name Moon
extends CelestialBody

## How it came to be there, for its look and its story.
enum Origin { IMPACT, GREW, CAUGHT }

var origin: Origin = Origin.GREW
var iciness: float = 0.0
