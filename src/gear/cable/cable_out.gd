class_name CableOut
extends Node3D
## Where an easy machine's cable comes out of it (iteration 15, package E):
## a sign standing on the machine's far edge, facing whoever plays it,
## saying INTO and what the cable is plugged into (SYNTH 1, DRUM MACHINE, or
## NOTHING in amber with the cable out), lit in that instrument's colour,
## its SEND lamp flashing whenever the machine writes; printed on its back
## too, for the room. The cable leaves by a socket on its top edge, up and
## away from the player, and falls to the floor behind the machine (as in
## package F's pictures).
##
## Its origin is the middle of the sign's foot; the sign faces +Z (the
## machine's player), the cable leaves towards -Z. Made by `StudioCables`,
## on the machine.

const SIGN: Vector2 = Vector2(0.34, 0.13)
## Where the socket is along the top edge, and how steeply the cable leaves
## it, up from level (radians).
const SOCKET_X: float = 0.1
const RISE: float = 0.45

var sign: CablePlate


func _init() -> void:
	sign = CablePlate.new(SIGN, "INTO", true)
	add_child(sign)
	var tilt: float = PI / 2.0 - RISE
	var nut: MeshInstance3D = Shapes.cylinder(0.026, 0.02, Shapes.paint(CableJack.RING, 0.0, 0.3))
	nut.rotation.x = -tilt
	nut.position = _socket()
	add_child(nut)
	var boot: MeshInstance3D = Shapes.cylinder(
		0.022, 0.06, Shapes.paint(CableLook.RUBBER, 0.0, 0.5)
	)
	boot.rotation.x = -tilt
	boot.position = _socket() + _way() * 0.035
	add_child(boot)
	for part: MeshInstance3D in [nut, boot]:
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the cable leaves it, in the world, and the way it leaves.
func mouth() -> Vector3:
	return global_transform * (_socket() + _way() * 0.065)


func out() -> Vector3:
	return (global_basis * _way()).normalized()


## The sign says what the cable is plugged into: lit in its colour, or
## NOTHING with the cable out.
func show_into(into: String, colour: Color, plugged: bool) -> void:
	sign.say(into, colour, plugged)


func _socket() -> Vector3:
	return Vector3(SOCKET_X, SIGN.y + 0.004, -0.015)


func _way() -> Vector3:
	return Vector3(0.0, sin(RISE), -cos(RISE))
