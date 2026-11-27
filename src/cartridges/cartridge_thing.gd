class_name CartridgeThing
extends Thing
## A cartridge as a thing in the room: grabbed, whipped over the head,
## carried, dropped, thrown and kicked like any other (`Grabber`), and slammed
## into a slot on an instrument (`GearSlot`). What it holds is `cartridge`
## (B's `Cartridge`, the data); an empty one holds nothing until it is
## written in a slot, and then it is that cartridge for ever.
##
## Its look is the kind of its lane and whether it was found or made
## (`CartridgeKinds`): writing one changes its kind where it is. Its name is
## lent to it while the player is near (`CartridgeLabels`).
##
## Made by a `CartridgePool`, never with `new`.

## What it holds, or null: an empty one.
var cartridge: Cartridge = null
## The slot it is in, or null.
var slot: GearSlot = null
## Seconds since it left the player's hands, while a slot may still catch
## it; below zero once it has come to rest, been caught or is held.
var flying: float = -1.0
## The slot that last spat it out: that one does not take it again until it
## has been in somebody's hands.
var refused_by: GearSlot = null
## Where it belongs on the shelf (`CartridgeShelf`), or not valid.
var home: Transform3D = Transform3D(Basis.IDENTITY, Vector3.INF)
## Dropped into the room by the sandbox's key: put back, it goes away.
var dropped: bool = false


func _init(of: ThingKind) -> void:
	super(of)


## Whether it is an empty one.
func is_blank() -> bool:
	return cartridge == null


## Hold a cartridge from now on, looking the part (`CartridgeKinds`).
func hold_cartridge(written: Cartridge) -> void:
	cartridge = written
	change_kind(CartridgeKinds.for_cartridge(written))


## What it is called, as its label says: its name, or for an empty one
## nothing.
func title() -> String:
	return "" if cartridge == null else cartridge.name


## What the hints call it: its name, or "the empty cartridge".
func called() -> String:
	return "the %s" % kind.title if cartridge == null else cartridge.name


## Whether it has a home on the shelf.
func has_home() -> bool:
	return home.origin.is_finite()
