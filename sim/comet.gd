## Always has a course. What it does depends on the world it hits.
class_name Comet
extends CelestialBody

## Water it carries, on the same scale as Planet.water.
var ice: float = 0.2
## True when the player sent it.
var sent: bool = false
## The log entry that announced it.
var entry_id: int = -1
