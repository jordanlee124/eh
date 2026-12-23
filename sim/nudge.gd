## Something the player sent. With the seed and the time, these are all that shape a universe.
class_name Nudge
extends Stateful

enum Kind { COMET }

var kind: Kind = Kind.COMET
var target_id: int = -1
## The step it takes effect. Universe.send fills this in.
var step: int = 0


static func comet(at_planet_id: int) -> Nudge:
	var nudge: Nudge = Nudge.new()
	nudge.target_id = at_planet_id
	return nudge
