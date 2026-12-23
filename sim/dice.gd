## The only source of chance in the rules.
## Written out here, instead of using Godot's generator, so that an engine update can't change a universe.
class_name Dice
extends Stateful

var state: int


func _init(from_seed: int = 0) -> void:
	state = from_seed


## SplitMix64. Whole-number arithmetic wraps the same way on every platform.
func roll() -> int:
	state += -7046029254386353131
	var z: int = state
	z = (z ^ ((z >> 30) & 0x3FFFFFFFF)) * -4658895280553007687
	z = (z ^ ((z >> 27) & 0x1FFFFFFFFF)) * -7723592293110705685
	return z ^ ((z >> 31) & 0x1FFFFFFFF)


## From 0 up to, but not including, 1.
func unit() -> float:
	return float((roll() >> 11) & 0x1FFFFFFFFFFFFF) / 9007199254740992.0


func between(low: float, high: float) -> float:
	return low + (high - low) * unit()


## Both ends included.
func whole(low: int, high: int) -> int:
	return low + int(unit() * float(high - low + 1))


func chance(probability: float) -> bool:
	return unit() < probability


## An index into weights, picked in proportion to them. -1 when they are all zero.
func pick(weights: Array[float]) -> int:
	var total: float = 0.0
	for weight: float in weights:
		total += weight
	if total <= 0.0:
		return -1
	var left: float = unit() * total
	for i: int in weights.size():
		left -= weights[i]
		if left < 0.0:
			return i
	return weights.size() - 1
