class_name StudioMonitor
extends Node3D
## A studio monitor: a speaker whose cone moves with the kick of the studio's
## song, and a small light that says it is on. It follows the song it is
## handed, not the party's. Origin at floor level; it faces +Z.
##
## On a stand by default; `on_wall`, it hangs on a bracket high on the wall
## its origin is on, leaning down a little (since iteration 15's package S,
## either side of the studio's door: the pillar at the latch side holds the
## fader that lets the party in, at hand height, under it).

const CABINET: Vector3 = Vector3(0.34, 0.5, 0.36)
const STAND_HEIGHT: float = 1.0
## On the wall: how high the cabinet's foot is, how far its back is off the
## wall, and how far it leans down (radians).
const WALL_HEIGHT: float = 1.95
const WALL_GAP: float = 0.09
const WALL_LEAN: float = 0.16
const WOOFER: float = 0.12
const TWEETER: float = 0.045

var music: SongPlayer

var _woofer: MeshInstance3D
var _ring: StandardMaterial3D
var _on: StandardMaterial3D


func _init(plays: SongPlayer, on_wall: bool = false) -> void:
	music = plays
	var metal: Material = StudioLook.metal()
	# The cabinet and what is on it, its origin the middle of its foot.
	var box: Node3D = Node3D.new()
	add_child(box)
	if on_wall:
		box.position = Vector3(0.0, WALL_HEIGHT, WALL_GAP + CABINET.z / 2.0)
		box.rotation.x = -WALL_LEAN
		_bracket(metal)
	else:
		box.position.y = STAND_HEIGHT + 0.015
		_stand(metal)
	var cabinet: MeshInstance3D = Shapes.box(CABINET, StudioLook.dark_wood())
	var middle: float = CABINET.y / 2.0
	cabinet.position.y = middle
	box.add_child(cabinet)
	var front: float = CABINET.z / 2.0
	_ring = Shapes.paint(Color(0.85, 0.66, 0.32), 0.0, 0.35)
	var rim: MeshInstance3D = Shapes.cylinder(WOOFER + 0.015, 0.012, _ring)
	rim.rotation.x = PI / 2.0
	rim.position = Vector3(0.0, middle - 0.07, front + 0.004)
	box.add_child(rim)
	_woofer = Shapes.cylinder(WOOFER, 0.03, Shapes.paint(Color(0.08, 0.08, 0.08), 0.0, 0.9))
	_woofer.rotation.x = PI / 2.0
	_woofer.position = Vector3(0.0, middle - 0.07, front + 0.01)
	box.add_child(_woofer)
	var tweeter: MeshInstance3D = Shapes.cylinder(TWEETER, 0.02, _ring)
	tweeter.rotation.x = PI / 2.0
	tweeter.position = Vector3(0.0, middle + 0.14, front + 0.008)
	box.add_child(tweeter)
	_on = Shapes.paint(Color(1.0, 0.5, 0.2), 1.5, 0.3)
	var light: MeshInstance3D = Shapes.sphere(0.008, _on)
	light.position = Vector3(CABINET.x / 2.0 - 0.04, 0.04, front + 0.005)
	box.add_child(light)


func _process(_delta: float) -> void:
	var kick: float = music.level(&"kick")
	var punch: float = kick * kick
	_woofer.position.z = CABINET.z / 2.0 + 0.01 + punch * 0.025
	_woofer.scale = Vector3.ONE * (1.0 + punch * 0.06)
	_on.emission_energy_multiplier = 1.2 + (1.5 if music.playing else 0.0)


## A pole on a round foot, and a plate on top.
func _stand(metal: Material) -> void:
	var pole: MeshInstance3D = Shapes.cylinder(0.025, STAND_HEIGHT, metal)
	pole.position.y = STAND_HEIGHT / 2.0
	add_child(pole)
	var foot: MeshInstance3D = Shapes.cylinder(0.2, 0.03, metal)
	foot.position.y = 0.015
	add_child(foot)
	var plate: MeshInstance3D = Shapes.box(Vector3(0.3, 0.03, 0.3), metal)
	plate.position.y = STAND_HEIGHT
	add_child(plate)


## A plate on the wall and a shelf out from it under the cabinet.
func _bracket(metal: Material) -> void:
	var plate: MeshInstance3D = Shapes.box(Vector3(0.12, 0.22, 0.012), metal)
	plate.position = Vector3(0.0, WALL_HEIGHT - 0.06, 0.006)
	add_child(plate)
	var arm: MeshInstance3D = Shapes.box(Vector3(0.04, 0.03, WALL_GAP + CABINET.z * 0.6), metal)
	arm.position = Vector3(0.0, WALL_HEIGHT - 0.03, (WALL_GAP + CABINET.z * 0.6) / 2.0)
	add_child(arm)
