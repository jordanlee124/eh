## The cloud, and the disc it falls into. Both thin to nothing.
class_name Disc
extends Stateful

## 0 is a wide, shapeless cloud. 1 is a flat disc.
var flatness: float = 0.0
## What is left, 0 to 1.
var gas: float = 1.0
var dust: float = 1.0
## Outer edge in AU.
var reach: float = 45.0
var look_seed: int = 0
