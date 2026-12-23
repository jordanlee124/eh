class_name StageMaker
extends RefCounted
## Makes planets at each moment of their lives, to judge the picture without waiting days for one.

const STAGES: Array[String] = ["molten", "seas", "microbes", "ice_age", "plants", "animals", "extinction", "recovery", "dry", "steam"]


static func make(stage: String, look_seed: int) -> Planet:
	var planet := Planet.new()
	planet.id = 1
	planet.look_seed = look_seed
	planet.radius = 1.0
	planet.mass = 1.0
	planet.is_world = true
	planet.molten = 0.0
	planet.iciness = 0.05
	planet.axis = 0.06
	planet.air = 1.0
	planet.water = 0.6
	planet.ice_cover = 0.18
	planet.magnetism = 0.8
	planet.surface = Planet.Surface.OCEAN
	planet.clouds = 0.42
	planet.weather = 0.5
	var life: Biosphere = planet.biosphere
	life.hue = float(look_seed % 7) / 6.0
	life.tint = (look_seed % 3) as Biosphere.Tint
	match stage:
		"molten":
			planet.molten = 0.55
			planet.water = 0.0
			planet.ice_cover = 0.0
			planet.air = 0.1
			planet.clouds = 0.0
			planet.weather = 0.0
			planet.magnetism = 0.0
			planet.surface = Planet.Surface.MOLTEN
		"seas":
			planet.haze = 0.75
			planet.volcanoes = 0.6
			planet.ice_cover = 0.05
		"microbes":
			planet.haze = 0.45
			life.stage = Biosphere.Stage.MICROBES
			life.form = Biosphere.Form.MATS
			life.microbes = 0.9
			planet.ice_cover = 0.1
		"ice_age":
			planet.oxygen = 0.6
			planet.ice_cover = 0.62
			planet.clouds = 0.25
			life.stage = Biosphere.Stage.OXYGEN
			life.microbes = 0.4
		"plants":
			_grow(planet, Biosphere.Stage.PLANTS, Biosphere.Form.FOREST, 0.75)
		"animals":
			_grow(planet, Biosphere.Stage.ANIMALS, Biosphere.Form.GRASSLAND, 0.95)
			life.animals = 1.0
		"extinction":
			_grow(planet, Biosphere.Stage.PLANTS, Biosphere.Form.FOREST, 0.12)
			life.withered = 0.9
			planet.dust = 0.25
			planet.haze = 0.25
			planet.volcanoes = 0.8
			_scar(planet, Scar.Kind.LAVA_FIELD, 0.45)
			_scar(planet, Scar.Kind.CRATER, 0.22)
		"recovery":
			_grow(planet, Biosphere.Stage.PLANTS, Biosphere.Form.MOSS, 0.5)
			_scar(planet, Scar.Kind.LAVA_FIELD, 0.45)
			planet.scars[0].step = -100000
		"dry":
			planet.water = 0.0
			planet.ice_cover = 0.05
			planet.air = 0.15
			planet.clouds = 0.0
			planet.weather = 0.3
			planet.magnetism = 0.0
			planet.surface = Planet.Surface.DRY
		"steam":
			planet.surface = Planet.Surface.STEAM
			planet.ice_cover = 0.0
			planet.air = 30.0
			planet.clouds = 1.0
	return planet


static func _grow(planet: Planet, stage: Biosphere.Stage, form: Biosphere.Form, plants: float) -> void:
	planet.oxygen = 1.0
	planet.biosphere.stage = stage
	planet.biosphere.form = form
	planet.biosphere.plants = plants
	planet.biosphere.microbes = 0.1


static func _scar(planet: Planet, kind: Scar.Kind, size: float) -> void:
	var scar := Scar.new()
	scar.kind = kind
	scar.size = size
	scar.latitude = 14.0 if kind == Scar.Kind.LAVA_FIELD else -20.0
	scar.longitude = -150.0 if kind == Scar.Kind.LAVA_FIELD else -115.0
	planet.scars.append(scar)
