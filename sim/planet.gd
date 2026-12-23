## Any body that circles the star, from a newborn clump to a giant.
class_name Planet
extends CelestialBody

enum Kind { ROCK, ICE_GIANT, GAS_GIANT }
enum Surface { MOLTEN, DRY, OCEAN, FROZEN, STEAM, GAS }

const SCARS_KEPT: int = 12

var kind: Kind = Kind.ROCK
var surface: Surface = Surface.MOLTEN
## False while it is one of dozens of clumps. True once it is a world with a name.
var is_world: bool = false
## Share made of ice, 0 to 1.
var iciness: float = 0.0
## 1 is glowing all over, 0 is a cold crust.
var molten: float = 1.0
## 0 is bone dry, about 0.6 is Earth, 1 is all ocean. Counts water in any state.
var water: float = 0.0
## Share of the globe under ice, 0 to 1.
var ice_cover: float = 0.0
## Air pressure, where Earth is 1.
var air: float = 0.0
## What the air drifts back to.
var usual_air: float = 0.0
## Average surface heat in kelvin.
var heat: float = 0.0
## Dust thrown up by an impact, 0 to 1. Fades.
var dust: float = 0.0
## How active the volcanoes are, 0 to 1. Fades.
var volcanoes: float = 0.0
## 0 is none, 1 is bright.
var rings: float = 0.0
## A great storm on a giant, 0 to 1.
var storm: float = 0.0
## Lean of the axis, in turns.
var axis: float = 0.0
## Real seconds for one turn, slowed for the eye.
var spin_seconds: float = 60.0
## Brown haze from before there was oxygen, 0 to 1.
var haze: float = 0.0
## 0 is none, 1 is a clear blue sky.
var oxygen: float = 0.0
## How overcast it is, 0 to 1.
var clouds: float = 0.0
## How rough the weather is, 0 to 1. On a dry world with air this is blowing dust.
var weather: float = 0.0
## The shield that turns the star's flares into auroras, 0 to 1.
var magnetism: float = 0.0
## Degrees added to the heat by slow swings in climate. Below zero in an ice age.
var warmth: float = 0.0
## Where warmth is heading. It gets there in under an hour, and the goal itself drifts back to nothing over a few more.
var warmth_goal: float = 0.0
var biosphere: Biosphere = Biosphere.new()
var scars: Array[Scar] = []
## For each quality, the log entry that last changed it. Later entries name these as causes.
var marks: Dictionary[String, int] = {}


func is_rock() -> bool:
	return kind == Kind.ROCK


func is_dry() -> bool:
	return is_rock() and water < 0.1


func save_state() -> Dictionary:
	var state: Dictionary = super()
	var kept: Array[Dictionary] = []
	for scar: Scar in scars:
		kept.append(scar.save_state())
	state["scars"] = kept
	return state


func load_state(state: Dictionary) -> void:
	var rest: Dictionary = state.duplicate()
	var kept: Array = rest["scars"]
	rest.erase("scars")
	super(rest)
	scars.clear()
	for one: Dictionary in kept:
		var scar: Scar = Scar.new()
		scar.load_state(one)
		scars.append(scar)
