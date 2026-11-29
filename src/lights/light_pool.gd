class_name LightPool
extends ThingPool
## Where the lights that are things come from: a `ThingPool` whose things
## are `LightThing`s. A pool of its own, apart from the sandbox's junk, the
## cartridges and the books, so that no other's cap ever takes a light away
## (and T never drops one in).

## More than a level may have sockets (`LightSocketPiece.MOST`).
const MOST: int = 64


func _init() -> void:
	super()
	cap = MOST


## A light of that kind, at that place (at rest).
func take_light(kind: LightKind, place: Transform3D) -> LightThing:
	var thing: LightThing = take(kind.thing, place) as LightThing
	thing.become(kind)
	thing.process_mode = Node.PROCESS_MODE_INHERIT
	thing.socket = null
	thing.home = Transform3D(Basis.IDENTITY, Vector3.INF)
	return thing


## The lights in the room, as things.
func lights() -> Array[LightThing]:
	var found: Array[LightThing] = []
	for thing: Thing in things:
		found.append(thing as LightThing)
	return found


func _make(kind: ThingKind) -> Thing:
	return LightThing.new(kind)
