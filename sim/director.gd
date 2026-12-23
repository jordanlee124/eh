## Picks which event comes next once the system has settled, and spaces them out.
class_name Director
extends Stateful

## Steps before the same kind of event is fully welcome again.
const REST: float = 1500.0

var next_step: int = 0
## The step each event last happened on, by name.
var last_time: Dictionary[String, int] = {}

var _events: Array[StoryEvent] = [
	CometStrikes.new(), CometPasses.new(), RockStrikes.new(), VolcanoesWake.new(),
	MoonCaught.new(), MoonBreaks.new(), RingsFade.new(), WorldFlung.new(),
	StarFlares.new(), StormRises.new(), StormEnds.new(), BeltShatters.new(),
]


func step(universe: Universe) -> void:
	var now: int = universe.clock.step
	if universe.clock.era() != Clock.Era.SETTLED or now < next_step:
		return
	var weights: Array[float] = []
	for event: StoryEvent in _events:
		var fit: float = event.fit(universe)
		var rested: float = minf(1.0, float(now - last_time.get(event.name(), -10000)) / REST)
		weights.append(fit * (0.03 + 0.97 * rested))
	var choice: int = universe.dice.pick(weights)
	if choice >= 0:
		last_time[_events[choice].name()] = now
		_events[choice].happen(universe)
	next_step = now + _pause(universe)


## The young system is busy. Things come further apart as it ages.
func _pause(universe: Universe) -> int:
	var age: int = universe.clock.step - Clock.ERA_STARTS[Clock.Era.SETTLED]
	if age < 360:
		return universe.dice.whole(18, 45)
	if age < Clock.STEPS_PER_DAY:
		return universe.dice.whole(60, 150)
	return universe.dice.whole(180, 480)
