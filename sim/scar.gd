## A crater. Where it is, how big, and when it was made.
class_name Scar
extends Stateful

enum Kind { CRATER, LAVA_FIELD }

var kind: Kind = Kind.CRATER
## Degrees.
var latitude: float = 0.0
var longitude: float = 0.0
## Share of the globe's radius.
var size: float = 0.1
var step: int = 0
