class_name RackSlot
extends GearSlot
## One slot of the rack: a row (an instrument) of one column (a section).
## It is E's `GearSlot` in everything that matters (a cartridge slams into
## it, is knocked out by another, is grabbed out of it), with three
## differences:
##
## - It pours nothing (`music` is null): the rack decides when what is in it
##   plays.
## - It only catches what the rack sends to it. Its neighbours are a hand's
##   width away, so the rack chooses, while the cartridge is still in the
##   player's hands, which slot it goes into (the column the player stands
##   at, the row of the cartridge's kind), shows it, and keeps to that choice
##   when it is let go of (`Rack.sending`). So it beckons only when it is the
##   one (`would_take`).
## - The rack draws it: its pod, its mouth and its lights are part of the
##   rack's own meshes, so that thirty-two slots cost what a few do. It has
##   no housing of its own (`_build`) and lights nothing itself
##   (`_light_up`).

## How far a cartridge the rack sends here may be from the mouth and still be
## pulled in: from the player's hands to the bottom row.
const SENT_FROM: float = 3.2

## The rack it belongs to.
var rack: Rack = null
var row: int = 0
var column: int = 0


func _init(kinds: Array[StringName], at_row: int, at_column: int) -> void:
	super(kinds, null)
	row = at_row
	column = at_column
	takes_blanks = false
	reach = SENT_FROM


## Whether it would take this cartridge, were it let go of now: it fits,
## and the rack has chosen this slot for it.
func would_take(thing: CartridgeThing) -> bool:
	return accepts(thing) and rack != null and rack.aimed == self


## It catches only what the rack has sent to it.
func can_catch(thing: CartridgeThing) -> bool:
	return rack != null and rack.sending(thing) == self and super(thing)


func _ready() -> void:
	super()
	# Nothing of its own to light or jolt, every frame: the rack does it.
	set_process(false)


## Nothing of its own to see: the rack draws its pod and its lights.
func _build() -> void:
	_housing = Node3D.new()
	add_child(_housing)
	_rim = StandardMaterial3D.new()
	_light = StandardMaterial3D.new()


func _light_up() -> void:
	pass
