@tool
class_name LightSocketPiece
extends LevelPiece
## A place for a light (iteration 13, lights as things): the player carries
## a light here from the store and lets go of it (or throws it up at one out
## of reach), it snaps in, and on the next bar line it is lit and part of the
## show (`LightSocket`, `Lights`). One light a socket.
##
## Its place is on the floor under where the light hangs; `height` is how
## high over that the light is held, and the way the piece is turned is the
## way the light looks (turned 0, towards -Z), tipped `tilt` degrees down
## from level (90: straight down). `form` is what holds it:
##
## - `stand`: a pole on the floor. Low enough (the kit's 2.4 m) to hang a
##   light by hand, and to take it down again.
## - `wall`: an arm from the wall behind it (its +Z side): put the piece on
##   the wall's face.
## - `truss`: a clamp, for under a truss's beam.
## - `ceiling`: a rod down from the hall's ceiling.
##
## `suits` is the kind of light it is meant for: the store stocks one of
## that kind for it, and a game started with every light hung has that one
## here. Any light fits any socket. `starts`: the game starts with its light
## hung (the level's default show); otherwise its light waits in the store.

const KIND: StringName = &"light_socket"
const FORMS: PackedStringArray = ["stand", "wall", "truss", "ceiling"]
const LIGHTS: PackedStringArray = ["mover", "wash", "blinder", "laser", "dancer", "ball"]
## How many sockets a level has room for, and of them how many may be meant
## for a moving head (a lamp that moves is what a light costs the most), for
## a lamp at all (a moving head, a par can, a blinder) and for a mirror ball:
## what the frame's budget allows (iteration 13's spec, "The cost").
const MOST: int = 28
const MOST_MOVING: int = 12
const MOST_LAMPS: int = 20
const MOST_BALLS: int = 2
## How far out from the wall a wall socket holds its light, and how far from
## a stand's foot nobody stands.
const ARM: float = 0.6
const STAND_CLEAR: float = 0.55
## The lowest a light may hang over the floor, and how far under a ceiling.
const LOWEST: float = 1.6
const UNDER_CEILING: float = 0.35
const METAL: Color = Color(0.2, 0.2, 0.25)

## What holds the light: stand, wall, truss or ceiling.
@export_enum("stand", "wall", "truss", "ceiling") var form: String = "stand"
## How high over its place the light is held (metres).
@export var height: float = 2.4
## How far down from level the light looks (degrees; 90 is straight down).
@export_range(-45.0, 90.0) var tilt: float = 20.0
## The kind of light it is meant for.
@export_enum("mover", "wash", "blinder", "laser", "dancer", "ball") var suits: String = "mover"
## The game starts with its light hung.
@export var starts: bool = false

## The socket itself, in the game.
var socket: LightSocket = null


## Where the light is held, in the piece's own space.
func mount() -> Vector3:
	return Vector3(0.0, height, -ARM if form == "wall" else 0.0)


func sits_on_floor() -> bool:
	return form == "stand"


## Its pole stops bodies, not the camera.
func blocks_view() -> bool:
	return false


func built_by_others() -> bool:
	return form == "ceiling"


func _tell(facts: LevelFacts) -> void:
	var held: Vector3 = out(mount())
	facts.sockets.append(held)
	facts.socket_suits.append(suits)
	if form == "stand":
		facts.keep_clear.append(Vector3(position.x, STAND_CLEAR, position.z))
	# For the tools: a step back from under it, looking the way it looks.
	var behind: Vector3 = out(mount() + Vector3(0.0, 0.0, 1.4))
	var turn: float = Level.turn_of(basis)
	facts.markers["socket " + String(name)] = Vector4(behind.x, position.y, behind.z, turn)


func _check(facts: LevelFacts) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	if not FORMS.has(form):
		found.append("no form of socket called %s" % form)
	if not LIGHTS.has(suits):
		found.append("no kind of light called %s" % suits)
	var held: Vector3 = out(mount())
	if facts.halls > 0:
		if not facts.hall.grow(0.05).has_point(
			Vector3(held.x, facts.hall.position.y + 0.1, held.z)
		):
			found.append("it is outside the hall: no light can be brought to it")
		elif held.y > facts.hall.end.y - UNDER_CEILING:
			found.append("it is in the ceiling: there is no room for a light under it")
	if held.y - facts.ground(held.x, held.z) < LOWEST:
		found.append("it is too low: a light hung there lies on the floor")
	if not starts and facts.light_stores == 0:
		found.append("its light waits in a store, and the level has none: add a light_store")
	# The frame's budget: how many lights a level has room for.
	var before: int = 0
	var moving: int = 0
	var lamps: int = 0
	var balls: int = 0
	for index: int in facts.sockets.size():
		if facts.sockets[index].is_equal_approx(held) and facts.socket_suits[index] == suits:
			break
		before += 1
		moving += 1 if facts.socket_suits[index] == "mover" else 0
		lamps += 1 if ["mover", "wash", "blinder"].has(facts.socket_suits[index]) else 0
		balls += 1 if facts.socket_suits[index] == "ball" else 0
	if before >= MOST:
		found.append("one place for a light too many: a level has room for %d" % MOST)
	elif suits == "mover" and moving >= MOST_MOVING:
		found.append("one moving head too many: a level has room for %d" % MOST_MOVING)
	elif ["mover", "wash", "blinder"].has(suits) and lamps >= MOST_LAMPS:
		found.append(
			(
				"one lamp too many: a level has room for %d moving heads, par cans and blinders"
				% MOST_LAMPS
			)
		)
	elif suits == "ball" and balls >= MOST_BALLS:
		found.append("one mirror ball too many: a level has room for %d" % MOST_BALLS)
	return found


func _scaled(by: Vector3) -> void:
	height = snappedf(height * by.y, 0.1)


func _build() -> void:
	_hardware()
	socket = LightSocket.new()
	socket.called = StringName(name)
	socket.suits = StringName(suits)
	socket.starts = starts
	socket.basis = Basis(Vector3.RIGHT, -deg_to_rad(tilt))
	add_part(socket, mount())


## In the editor: what holds the light, a ring where it hangs, an arrow the
## way it looks, and what it is for.
func _sketch() -> void:
	_hardware()
	var looks: Vector3 = Basis(Vector3.RIGHT, -deg_to_rad(tilt)) * Vector3.FORWARD
	var tint: Color = Color(1.0, 0.9, 0.3, 0.9) if starts else Color(0.4, 0.95, 1.0, 0.9)
	ghost_box(Vector3(0.36, 0.36, 0.36), mount(), tint)
	for step: int in range(1, 5):
		ghost_box(Vector3(0.08, 0.08, 0.08), mount() + looks * (0.45 * step), tint)
	var words: String = "%s%s" % [suits.to_upper(), " (lit at the start)" if starts else ""]
	ghost_words(words, mount() + Vector3(0.0, 0.5, 0.0), Color(tint, 1.0))


## What holds the light, as its form says.
func _hardware() -> void:
	var metal: StandardMaterial3D = Shapes.paint(METAL, 0.0, 0.4)
	metal.metallic = 0.6
	var held: Vector3 = mount()
	add_part(Shapes.sphere(0.06, metal), held)
	match form:
		"wall":
			add_part(
				Shapes.box(Vector3(0.06, 0.06, ARM), metal), held + Vector3(0.0, 0.0, ARM * 0.5)
			)
			add_part(Shapes.box(Vector3(0.32, 0.32, 0.04), metal), Vector3(0.0, height, -0.02))
		"truss":
			add_part(Shapes.cylinder(0.03, 0.3, metal), held + Vector3(0.0, 0.15, 0.0))
			add_part(Shapes.box(Vector3(0.16, 0.1, 0.4), metal), held + Vector3(0.0, 0.33, 0.0))
		"ceiling":
			var up: float = 0.6
			if facts != null and facts.halls > 0:
				up = maxf(facts.hall.end.y - (position.y + height), 0.05)
			add_part(Shapes.cylinder(0.03, up, metal), held + Vector3(0.0, up * 0.5, 0.0))
			add_part(Shapes.cylinder(0.14, 0.04, metal), held + Vector3(0.0, up - 0.02, 0.0))
		_:
			# A stand: a pole on a round foot, solid.
			var pole: StaticBody3D = StaticBody3D.new()
			var shape: CylinderShape3D = CylinderShape3D.new()
			shape.radius = 0.07
			shape.height = height
			var collider: CollisionShape3D = CollisionShape3D.new()
			collider.shape = shape
			pole.add_child(collider)
			pole.add_child(Shapes.cylinder(0.035, height, metal))
			add_part(pole, Vector3(0.0, height * 0.5, 0.0))
			add_part(Shapes.cylinder(0.32, 0.05, metal), Vector3(0.0, 0.025, 0.0))
			# Two bands of the room's neon, so that it is seen in the dark.
			var band: StandardMaterial3D = PartyRoom.neon_paint(party, 1)
			for high: float in [0.9, height - 0.25]:
				add_part(Shapes.cylinder(0.045, 0.1, band), Vector3(0.0, high, 0.0))
			for leg: int in 3:
				var round: float = leg * TAU / 3.0
				var strut: MeshInstance3D = Shapes.box(Vector3(0.04, 0.04, 0.5), metal)
				strut.rotation = Vector3(0.5, round, 0.0)
				add_part(strut, Vector3(sin(round) * 0.2, 0.16, cos(round) * 0.2))
