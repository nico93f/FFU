class_name CartridgePool
extends ThingPool
## Where the cartridges in the room come from and go back to: a `ThingPool`
## whose things are `CartridgeThing`s. It has a pool of its own, apart from
## the sandbox's junk, so that the cap on junk never takes a cartridge of
## the player's collection away.
##
##     var thing: CartridgeThing = pool.take_cartridge(cartridge, place)
##     pool.take_cartridge(null, place)     # an empty one

## Far more than a collection will be for a while: the shelf, the empties,
## what the sandbox drops in.
const MOST: int = 600


func _init() -> void:
	super()
	cap = MOST


## A cartridge as a thing, at that place (at rest): its kind follows from
## what it holds (`CartridgeKinds`). Null for an empty one.
func take_cartridge(
	cartridge: Cartridge, place: Transform3D, speed: Vector3 = Vector3.ZERO
) -> CartridgeThing:
	var kind: ThingKind = CartridgeKinds.for_cartridge(cartridge)
	var thing: CartridgeThing = take(kind, place, speed) as CartridgeThing
	# Parked while the library rested out of the physics world: back in it.
	thing.process_mode = Node.PROCESS_MODE_INHERIT
	thing.cartridge = cartridge
	thing.slot = null
	thing.flying = -1.0
	thing.refused_by = null
	thing.dropped = false
	thing.home = Transform3D(Basis.IDENTITY, Vector3.INF)
	return thing


## The cartridges in the room, as things.
func cartridges() -> Array[CartridgeThing]:
	var found: Array[CartridgeThing] = []
	for thing: Thing in things:
		found.append(thing as CartridgeThing)
	return found


func _make(kind: ThingKind) -> Thing:
	return CartridgeThing.new(kind)
