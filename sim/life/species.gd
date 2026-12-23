## A kind of animal worth following. What it is decides what it can live through.
class_name Species
extends Stateful

enum Home { SEA, DEEP, SHORE, LAND, ICE }
enum Food { GRAZES, HUNTS }
enum Shape { LEGS, SHELL, BELL, RIBBON, WING, SPINES }
enum Gift { SLEEPS, BURROWS, ARMOUR, WARM, SMALL, HUGE, WANDERS, BUILDS, GLOWS }

## Which gifts help against each kind of disaster.
const SHIELDS: Dictionary[String, Array] = {
	"cold": [Gift.WARM, Gift.SLEEPS, Gift.WANDERS],
	"heat": [Gift.BURROWS, Gift.WANDERS],
	"dust": [Gift.SLEEPS, Gift.BURROWS, Gift.SMALL],
	"lava": [Gift.BURROWS, Gift.SMALL],
	"thin_air": [Gift.SLEEPS, Gift.SMALL],
	"poison_air": [Gift.SLEEPS, Gift.BURROWS],
}
## Gifts that keep a hunter off.
const DEFENCES: Array[Gift] = [Gift.ARMOUR, Gift.BURROWS, Gift.HUGE]
const GIFTS_KEPT: int = 3

## Shares its numbering with bodies, so one id is never two things.
var id: int = 0
var born_name: String = ""
var planet_id: int = -1
var born_step: int = 0
## The kind it came from, or -1.
var parent_id: int = -1
var home: Home = Home.SEA
var food: Food = Food.GRAZES
var shape: Shape = Shape.SHELL
## Oldest first.
var gifts: Array[int] = []
## Every gift it has ever gained by itself, so that it never learns the same thing twice.
var once_had: Array[int] = []
## What a hunter lives on, or -1.
var prey_id: int = -1
## Another kind it depends on, or -1.
var partner_id: int = -1
## Kinds that want the same food, but have found a way to share it.
var at_peace_with: Array[int] = []
## 0 to 1. About 0.5 is ordinary.
var numbers: float = 0.3
## Still alive, but so few that nobody has seen one. Views should not show it.
var hidden: bool = false
## The entries that explain it: "born", "home", "gift", "prey", "pair", "spread", "low" and "hidden".
var marks: Dictionary[String, int] = {}


func has(gift: Gift) -> bool:
	return gifts.has(gift)


func hunts() -> bool:
	return food == Food.HUNTS


## A digger can follow a digger, and a giant can bring down a giant. Nothing gets through plates.
func can_be_caught(by: Species = null) -> bool:
	return keeps_off_with(by) < 0


## The gift that keeps this hunter off, or any hunter when none is given. -1 when nothing does.
func keeps_off_with(hunter: Species = null) -> int:
	for gift: Gift in DEFENCES:
		if has(gift) and not (hunter and gift != Gift.ARMOUR and hunter.has(gift)):
			return gift
	return -1


func gain(gift: Gift) -> void:
	gifts.append(gift)
	once_had.append(gift)
	if gifts.size() > GIFTS_KEPT:
		gifts.pop_front()


## Fact words, for entries. The log turns them into sentences.
static func home_word(home_of: int) -> String:
	return (Home.keys()[home_of] as String).to_lower()


static func gift_word(gift: int) -> String:
	return (Gift.keys()[gift] as String).to_lower()


static func shape_word(shape_of: int) -> String:
	return (Shape.keys()[shape_of] as String).to_lower()
