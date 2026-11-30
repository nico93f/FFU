class_name PlugPool
extends ThingPool
## Where the plugs of the cables come from (iteration 15, package E): a
## `ThingPool` whose things are `PlugThing`s, apart from the sandbox's junk,
## so that no other pool's cap ever takes a plug away.

const MOST: int = 16


func _init() -> void:
	super()
	cap = MOST


## A cable's plug, at that place, its flag saying whose.
func take_plug(of: GearCable, place: Transform3D) -> PlugThing:
	var plug: PlugThing = take(PlugThing.plug_kind(), place) as PlugThing
	plug.cable = of
	plug.jack = null
	plug.name_it(of.called)
	return plug


func _make(kind: ThingKind) -> Thing:
	return PlugThing.new(kind)
