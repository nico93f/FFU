class_name RaveLights
extends RefCounted
## Dev-only: `dev/rave.tscn`'s cues for the lights that are things
## (iteration 13, `src/lights/`), for screenshots, clips and measuring:
##
## - `rave-light=FRAME:KIND:SOCKET` (and `:now`): at that frame a light of
##   that kind (`mover`, `wash`, `blinder`, `laser`, `dancer`, `ball`; or `-`
##   for the kind the socket is meant for) is hung in the socket called
##   SOCKET, as if it had just been caught: it comes on at the next bar line
##   (`:now`: at once). `--arg "rave-light=300:laser:left laser"`.
## - `rave-unlight=FRAME:SOCKET`: at that frame that socket's light is
##   knocked out and falls.
## - `rave-lights=all|none|KIND|KIND*N`: from frame 3, every light hung;
##   or none at all (the default show's taken down too); or only the lights
##   of one kind, each in a socket meant for it (`mover*4`: four of them).
## - `rave-hand-light=KIND`: a light of that kind hangs in front of the
##   player's chest, to be grabbed (`--input 30:grab`).


## A light of `kind` (or the socket's own kind, for `-`) into the socket
## called `called`.
static func hang(game: Node3D, kind: String, called: String, at_once: bool) -> void:
	var lights: Lights = game.get("lights")
	var socket: LightSocket = lights.socket_called(StringName(called))
	if socket == null:
		push_error("rave-light: this level has no socket called %s" % called)
		return
	var wanted: StringName = socket.suits if kind == "-" else StringName(kind)
	var thing: LightThing = lights.spare(wanted)
	if thing == null:
		push_error("rave-light: no %s is left" % wanted)
		return
	socket.insert(thing, at_once)


static func knock_out(game: Node3D, called: String) -> void:
	var lights: Lights = game.get("lights")
	var socket: LightSocket = lights.socket_called(StringName(called))
	if socket != null:
		socket.knock_out(Vector3(0.6, 1.0, 0.4))


## Every light hung, none, or only those of one kind.
static func only(game: Node3D, which: String) -> void:
	var lights: Lights = game.get("lights")
	if which == "all":
		lights.install_all()
		return
	lights.take_all_down()
	if which == "none":
		return
	var kind: StringName = StringName(which.get_slice("*", 0))
	var most: int = which.get_slice("*", 1).to_int() if which.contains("*") else 1000
	var hung: int = 0
	for socket: LightSocket in lights.sockets:
		if socket.suits != kind or hung >= most:
			continue
		var thing: LightThing = lights.spare(kind)
		if thing != null:
			socket.insert(thing, true)
			hung += 1


## A light of that kind in front of the player's chest, to be grabbed.
static func hand(game: Node3D, kind: String) -> void:
	var lights: Lights = game.get("lights")
	var thing: LightThing = lights.spare(StringName(kind))
	if thing == null:
		push_error("rave-hand-light: no %s is left" % kind)
		return
	var player: Player = game.get("player")
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * 0.8 + Vector3(0.0, 0.9, 0.0)
	thing.freeze = true
	thing.global_transform = Transform3D(facing, at)
