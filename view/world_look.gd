class_name WorldLook
extends RefCounted
## What a globe needs to know to draw itself: the rules' numbers turned into sizes, shares and colours.

## These slide from one step to the next. Everything else stays put for a world's whole life.
const EASED: Array[String] = ["radius", "heat", "water", "ice", "air", "dust", "volcanoes", "storm", "ring_amount",
	"haze", "clouds", "grit", "storms", "microbes", "plants", "animals", "withered", "aurora",
	"low_color", "high_color", "sea_color", "air_color", "microbe_color", "microbe_other", "leaf_color", "grass_color", "aurora_color"]
const GIANTS: Array = [
	["8a5a3c", "c9a077", "efe0c6", "c4603c"], ["7d6a4a", "cdb684", "f1e6c4", "b98a4a"],
	["6a4a5c", "b48a92", "e6cdc4", "8a4a5a"], ["4d6a62", "8fae98", "d8e0c4", "c9905a"],
]
const ICE_GIANTS: Array = [
	["2f5f86", "5f9fbe", "b9dfe6", "e8f4f4"], ["2b3f86", "4a72bd", "9fc0ea", "dfe9fa"], ["3c7a7c", "78b8b0", "cdeade", "f2fbf4"],
]
const ROCKS: Array = [
	["4a3f38", "a08c78"], ["5a3626", "b8764c"], ["3c3e44", "8f9196"],
	["5c4a2c", "c2a66a"], ["46302e", "a56a58"], ["37403c", "94998a"],
]
const ICES: Array = [["6d7f8c", "cfdbe2"], ["7a6c62", "d8ccbc"], ["55697e", "b8ccdc"]]
## Before there is oxygen, seas are murky with iron and the air is brown.
const MURKY_SEA := Color("3d5c50")
const BROWN_AIR := Color("c69a66")
const CLEAR_AIR := Color(0.38, 0.62, 0.98)
const PALE_AIR := Color(0.66, 0.74, 0.80)
## For each tint, the main colour of the mats and a second one mixed in.
const MATS: Dictionary[Biosphere.Tint, Array] = {
	Biosphere.Tint.RUST: ["bd4a22", "8a3f52"], Biosphere.Tint.VIOLET: ["8b3f8f", "b0506a"], Biosphere.Tint.GREEN: ["1f9484", "a3ad35"],
}
## For each form that covers land, its colour where it is wet and where it is dry.
const LEAVES: Dictionary[Biosphere.Form, Array] = {
	Biosphere.Form.MOSS: ["4a6a2a", "8a8a3e"], Biosphere.Form.FOREST: ["17451f", "5f7c33"], Biosphere.Form.GRASSLAND: ["5f7f30", "b09a48"],
}
const CLEAR_SEA := Color("0d3f7a")
const SEAS: Array[String] = ["12405f", "155060", "1b3a6b", "1d5a58"]

var gas: bool = false
var noise_seed: int = 1
var radius: float = 0.3
var heat: float = 0.0
var water: float = 0.0
var ice: float = 0.0
var air: float = 0.0
var dust: float = 0.0
var volcanoes: float = 0.0
var storm: float = 0.0
var ring_amount: float = 0.0
var haze: float = 0.0
var clouds: float = 0.0
var grit: float = 0.0 ## 1 where what blows is sand and not cloud
var storms: float = 0.0
var microbes: float = 0.0
var plants: float = 0.0
var animals: float = 0.0
var withered: float = 0.0
var aurora: float = 0.0
var low_color: Color = Color(0.30, 0.26, 0.24)
var high_color: Color = Color(0.60, 0.54, 0.48)
var sea_color: Color = Color(0.05, 0.17, 0.30)
var air_color: Color = Color(0.40, 0.62, 0.95)
var microbe_color: Color = Color("b04a2c")
var microbe_other: Color = Color("7e4a7a")
var leaf_color: Color = Color("234d26")
var grass_color: Color = Color("75823c")
var aurora_color: Color = Color(0.20, 1.0, 0.45)
var dark_color: Color = Color(0.55, 0.36, 0.24)
var mid_color: Color = Color(0.80, 0.64, 0.47)
var pale_color: Color = Color(0.94, 0.88, 0.78)
var storm_color: Color = Color(0.78, 0.38, 0.24)


## living is false in a universe begun before the rules knew of climate and life.
static func of_planet(planet: Planet, living: bool) -> WorldLook:
	var look := WorldLook.new()
	look.noise_seed = planet.look_seed
	look.radius = Scale.globe(planet.radius)
	look.dust = planet.dust
	look.ring_amount = planet.rings
	look.gas = not planet.is_rock()
	if look.gas:
		look.storm = planet.storm
		look._choose_giant(planet.kind == Planet.Kind.ICE_GIANT)
		return look
	look.heat = planet.molten
	look.volcanoes = planet.volcanoes
	look.air = 1.0 - exp(-1.7 * planet.air)
	look.ice = planet.ice_cover
	look._choose_ground(planet.iciness)
	if living:
		look._read_weather(planet)
		look._read_life(planet.biosphere)
	else:
		look.clouds = look.air * smoothstep(0.0, 0.5, planet.water + planet.ice_cover * 0.4) * 0.6
	match planet.surface:
		Planet.Surface.OCEAN, Planet.Surface.FROZEN:
			look.water = planet.water
			look.air_color = CLEAR_AIR
			if living:
				look.air_color = PALE_AIR.lerp(CLEAR_AIR, planet.oxygen).lerp(BROWN_AIR, planet.haze)
				look.sea_color = MURKY_SEA.lerp(look.sea_color.lerp(CLEAR_SEA, 0.65), planet.oxygen)
		Planet.Surface.STEAM:
			look.water = planet.water * 0.4
			look.air = 1.0
			look.clouds = 1.0
			look.air_color = Color(0.86, 0.84, 0.80)
		Planet.Surface.MOLTEN:
			look.air_color = Color(0.85, 0.42, 0.22)
		_:
			# Dry air is the colour of the dust in it.
			look.air_color = look.high_color.lerp(Color(0.95, 0.74, 0.44), 0.6)
	return look


static func of_moon(moon: Moon) -> WorldLook:
	var look := WorldLook.new()
	look.noise_seed = moon.look_seed
	look.radius = Scale.globe(moon.radius)
	look._choose_ground(moon.iciness)
	look.ice = clampf(moon.iciness - 0.55, 0.0, 1.0) * 1.6
	return look


## Slides part of the way toward another look.
func ease_to(other: WorldLook, share: float) -> void:
	for part: String in EASED:
		set(part, lerp(get(part), other.get(part), share))


func ring_inner() -> float:
	return 1.28


func ring_outer() -> float:
	return 1.75 + 0.3 * float(noise_seed % 100) / 100.0


func _read_weather(planet: Planet) -> void:
	haze = planet.haze
	clouds = planet.clouds
	storms = planet.weather if planet.clouds > 0.05 else 0.0
	if planet.surface == Planet.Surface.DRY and planet.water < 0.1:
		grit = 1.0
		clouds = maxf(clouds, planet.weather * 0.7 * smoothstep(0.0, 0.1, planet.air))
	aurora = planet.magnetism
	# Oxygen glows green. Without it the curtains are blue and violet.
	aurora_color = Color(0.25, 0.40, 1.0).lerp(Color(0.20, 1.0, 0.45), planet.oxygen)


func _read_life(life: Biosphere) -> void:
	microbes = life.microbes
	withered = life.withered
	animals = life.animals
	var mats: Array = MATS[life.tint]
	microbe_color = Color(mats[0])
	microbe_other = Color(mats[1])
	if not LEAVES.has(life.form):
		return
	plants = life.plants
	# Enough to tell one living world from another, and never so much that it stops looking alive.
	var shift: float = (life.hue - 0.5) * 0.16
	leaf_color = _turned(Color(LEAVES[life.form][0]), shift)
	grass_color = _turned(Color(LEAVES[life.form][1]), shift * 0.6)


func _turned(color: Color, shift: float) -> Color:
	return Color.from_hsv(fposmod(color.h + shift, 1.0), color.s, color.v)


func _pick(sets: Array) -> Variant:
	var luck := RandomNumberGenerator.new()
	luck.seed = noise_seed ^ 0x5eed
	return sets[luck.randi_range(0, sets.size() - 1)]


func _choose_giant(icy: bool) -> void:
	var pick: Array = _pick(ICE_GIANTS if icy else GIANTS)
	dark_color = Color(pick[0])
	mid_color = Color(pick[1])
	pale_color = Color(pick[2])
	storm_color = Color(pick[3])
	air_color = pale_color.lerp(mid_color, 0.5)


func _choose_ground(iciness: float) -> void:
	var rock: Array = _pick(ROCKS)
	var frost: Array = _pick(ICES)
	low_color = Color(rock[0]).lerp(Color(frost[0]), iciness)
	high_color = Color(rock[1]).lerp(Color(frost[1]), iciness)
	sea_color = Color(_pick(SEAS))
