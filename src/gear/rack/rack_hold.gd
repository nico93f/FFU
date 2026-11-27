class_name RackHold
extends Node
## The cartridge in the player's hands while they work the rack (focused on
## it): low in the middle of the picture, between the hands, its label to
## the camera, bobbing with the beat. Clicking a cartridge in the rack takes
## it out into the hands; clicking a section puts the one in the hands into
## its own row there (`Rack`); one carried up to the rack comes along into
## the hands when the player focuses on it, and leaving hands it back.
##
## While it is held it is in somebody's hands (`Thing.take`), as in the
## player's own, and touches nothing: it is inside the player, who sits.

## Where it is held, in the rack's space.
const SPOT: Vector3 = Vector3(0.0, 0.5, 0.9)
## How long it takes to fly there, in seconds.
const FLY_TIME: float = 0.12
## How far it bobs with the beat, in metres.
const BOB: float = 0.008

## What it is held in front of: the rack, or the stage's mixer (any
## instrument), and where, in its space.
var rack: Instrument
var held_at: Vector3 = SPOT
## What is held, or null.
var thing: CartridgeThing = null

var _from: Transform3D
var _clock: float = 0.0


func _init(of: Instrument, at: Vector3 = SPOT) -> void:
	rack = of
	held_at = at


func _ready() -> void:
	set_process(thing != null)


## Take a cartridge into the hands. It flies there from where it is.
func take(taken: CartridgeThing) -> void:
	if thing != null:
		release()
	thing = taken
	thing.take()
	thing.collision_layer = 0
	_from = thing.global_transform
	_clock = 0.0
	set_process(true)


## Let go of it where it is, at rest, a loose thing again (frozen, to be
## slammed into a slot or taken by the player). Returns it, or null.
func release() -> CartridgeThing:
	var out: CartridgeThing = thing
	thing = null
	set_process(false)
	if out == null or not is_instance_valid(out):
		return null
	out.let_go()
	out.freeze = true
	return out


## Where it is held, in the world.
func spot() -> Transform3D:
	var bob: float = sin(rack.music.beat_phase * TAU) * BOB
	return rack.global_transform * Transform3D(Basis.IDENTITY, held_at + Vector3(0.0, bob, 0.0))


func _process(delta: float) -> void:
	if thing == null or not is_instance_valid(thing) or not thing.is_inside_tree():
		thing = null
		set_process(false)
		return
	_clock += delta
	var along: float = clampf(_clock / FLY_TIME, 0.0, 1.0)
	thing.global_transform = _from.interpolate_with(spot(), along * (2.0 - along))
