## A world's life: how far it has come, how much of it there is, and what it looks like from afar.
## Every world has one. On most it stays empty.
class_name Biosphere
extends Stateful

enum Stage { NONE, MICROBES, OXYGEN, PLANTS, ANIMALS }
enum Tint { RUST, VIOLET, GREEN }
## What most of it is made of. Mats and reefs keep to the water; the rest cover land.
enum Form { NONE, MATS, REEFS, MOSS, FOREST, GRASSLAND }

const STAGE_NAMES: Array[String] = ["none", "microbes", "oxygen", "plants", "animals"]
const TINT_NAMES: Array[String] = ["rust", "violet", "green"]
const FORM_NAMES: Array[String] = ["none", "mats", "reefs", "moss", "forest", "grassland"]

## The furthest stage it has now. A great extinction can set it back.
var stage: Stage = Stage.NONE
var form: Form = Form.NONE
var tint: Tint = Tint.GREEN
## Keeps living worlds from all being the same green. 0 to 1. Changes with each recovery.
var hue: float = 0.5
## How full of life the world is, 0 to 1. Falls in an extinction and climbs back.
var vigour: float = 0.0
## How far microbes tint the coasts, 0 to 1.
var microbes: float = 0.0
## Share of the liveable land under plants, 0 to 1.
var plants: float = 0.0
## Herds, 0 to 1.
var animals: float = 0.0
## Plant cover that has just died, 0 to 1. Fades over an hour or so.
var withered: float = 0.0
## Times that most of it died.
var extinctions: int = 0

## The furthest this world can ever get. For the rules only: nothing shown to the player should give it away.
var ceiling: Stage = Stage.NONE
## Where the last of it is holding on after an extinction: seas, deep, shore, land or ice. Empty in good times.
var refuge: String = ""
## What it had before the last extinction.
var form_lost: Form = Form.NONE
var stage_lost: Stage = Stage.NONE
## The step on which the land last changed its cover.
var form_since: int = 0
## How ready it is for the next stage, 0 to 1.
var ripeness: float = 0.0
## Until this step it only recovers.
var stunned_until: int = 0
var last_dieback: int = -100000
var drawn_up: bool = false
## Its own chance, so that one world's life never changes another's.
var dice: Dice = Dice.new()


func is_alive() -> bool:
	return stage != Stage.NONE


func stage_name() -> String:
	return STAGE_NAMES[stage]


func form_name() -> String:
	return FORM_NAMES[form]


func tint_name() -> String:
	return TINT_NAMES[tint]
