class_name LightKind
extends RefCounted
## One kind of light that is a thing (iteration 13): what it looks like and
## weighs in the hands (`thing`, a `ThingKind` like any junk), where a socket
## holds it, where its light comes out, and what it does in the show once it
## hangs (`LightRig.entry` makes its `ShowLight`). The kinds there are, and
## how a new one is added, are in `LightKinds`.
##
## Every light is built lying on the floor looking along -Z, with a plate at
## its back: a socket holds it by the middle of that plate (`tail`) and
## turns the whole lamp the way its light looks. A mirror ball hangs
## (`hangs`): its tail is its top, and it looks down whatever its socket
## does.

var id: StringName
## What the hints call it: "the moving head".
var title: String
## What it does, in a line, for whoever reads about it.
var says: String
## Its look, shapes and weight in the hands.
var thing: ThingKind
## What glows on it (its lens): drawn over the thing with the lights' own
## paint (`LightThing`), in the thing's own space.
var lens: ArrayMesh
## Where a socket holds it, in the thing's own space, and how far in front
## of that its light comes out.
var tail: Vector3
var nose: float = 0.4
var hangs: bool = false
## The part of the song its lens blinks with in the hands (nothing: it
## glows steadily, and flashes with the bars if `bars` is not 0).
var follows: StringName = &""
## The colour of its lens in the hands: its own, or (black) the show's
## colour of the moment.
var glow: Color = Color.BLACK
## How many real lamps it costs the renderer once it hangs (0: its light is
## cones in the haze, which light nothing and cost next to nothing).
var lamps: int = 0
## Whether its lamp moves (a moving lamp costs the renderer the most).
var moves: bool = false


func _init(kind_id: StringName, kind_title: String, does: String) -> void:
	id = kind_id
	title = kind_title
	says = does
