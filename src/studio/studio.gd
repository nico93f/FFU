class_name Studio
extends Node3D
## The studio: a quiet room behind the lobby's +Z wall, the one at the
## player's back as they come in, with a long window looking out through the
## lobby onto the dance floor and a door in the middle of it, on the runway's
## line (iteration 8: `PartyRoom`). It has a song of its own (`music`, a second
## `SongPlayer`), heard only in here: to begin with the song the game started
## with, stopped, so that walking in the first time is silent; and
## a drum machine and a keyboard that play it. The party goes on behind
## the glass, and is not heard while the door is shut.
##
## Everything here is in the party room's space (the studio is a child of
## the game at its origin): the lobby's +Z wall is the studio's front, and
## the room runs on from it towards +Z. `PartyRoom.STUDIO_FRONT` is the
## part of that wall the studio builds, with its windows and its door.
##
## What it looks after besides the room itself:
## - what is heard where (`StudioSound`): the party's bus and its own, by
##   where the player stands and how far the door is open;
## - the picture: in here the party's music does nothing to the whole
##   screen (`PostFx.away`, from where the camera is);
## - the weight of things: the low-gravity moment is the party's, and in
##   here things keep the world's weight as it was before (`_gravity`).
##
## One song in both rooms (iteration 6, package I): a song loaded into the
## party, from the list of songs or at the booth, is the studio's too
## (`music.share(Music)`): one engine, the party's, plays it for both rooms,
## and the studio's instruments show it. The first change made in here (a
## note, a sound, the transport, a new song) makes the studio's song its own
## where it is; the party keeps the song as it was. And only the room the
## player can hear plays: the other's engine rests (`StudioSound`).
##
## Places kept for what comes next (`SHELF`, `TABLES`): see "As built by
## package C" in docs/specs/05-cartridges.md. Since iteration 6 the room is
## three and a half metres deeper, and behind the sofa a row of places waits
## for the laptop with the song's chords and the four easy instruments
## (`LAPTOP_AT`, `CHORD_BAR_AT`, `LUG_AT`, `CRANK_AT`, `POT_AT`): see "As built
## by package B" in docs/specs/08-easy-instruments.md.

## The song its player opens before it takes the party's (`_ready`).
const SONG: String = "res://songs/empty.json"
## What the tools call its instruments.
const KEYBOARD_NAME: String = "studio_keyboard"
const DRUMS_NAME: String = "studio_drums"

## The room inside: from the lobby wall's outer face to its back wall, and
## either side of the middle; its walls are `SHELL` thick.
const FRONT: float = PartyRoom.LOBBY_END + PartyRoom.WALL
const DEPTH: float = 10.4
const BACK: float = FRONT + DEPTH
const SHELL: float = 0.4
const HALF_WIDTH: float = PartyRoom.STUDIO_FRONT.size.x / 2.0 - SHELL
const HEIGHT: float = PartyRoom.STUDIO_FRONT.size.y - SHELL
## The plane of the wall between the two rooms, where the door hangs.
const WALL_MIDDLE: float = PartyRoom.LOBBY_END + PartyRoom.WALL / 2.0
## The doorway: its half width either side of x 0, and its height; the
## windows either side of it, from `WINDOW_INNER` to `WINDOW_OUTER` out
## from the middle, between `SILL` and `WINDOW_TOP` over the floor.
const DOOR_HALF: float = 0.85
const DOOR_TOP: float = 2.85
const WINDOW_INNER: float = 1.3
const WINDOW_OUTER: float = 5.6
const SILL: float = 0.7
const WINDOW_TOP: float = 2.85

## Where everything stands, in the party room's space, and how it is turned
## (radians about y). Both instruments face the glass, so the player at
## them faces the party.
const KEYBOARD_AT: Vector3 = Vector3(-2.9, 0.0, 15.2)
const DRUMS_AT: Vector3 = Vector3(2.9, 0.0, 15.2)
const SOFA_AT: Vector3 = Vector3(0.0, 0.0, 19.2)
## Kept for the shelf of cartridges (package E): the wall at -X, from
## `SHELF.position.y` to `SHELF.end.y` along z; the shelf's back to the wall,
## its front towards +X, and its player standing at about x -4.6.
const SHELF: Rect2 = Rect2(-HALF_WIDTH, 15.6, 0.8, 4.2)
## Two empty tables for what comes next: where each stands (on the floor, in
## its middle), its size, and how it is turned.
const TABLES: Array[Array] = [
	[Vector3(5.15, 0.0, 17.6), Vector3(0.8, 0.76, 1.8), 0.0],
	[Vector3(2.75, 0.0, 19.9), Vector3(1.4, 0.76, 0.7), 0.0],
]
const MONITORS: Array[Vector3] = [Vector3(-4.7, 0.0, 14.1), Vector3(4.7, 0.0, 14.1)]

## The places for iteration 6's gear: the laptop that holds the song's
## chords in the middle, and the easy instruments either side of it, in a
## row behind the sofa. Each faces the glass as the keyboard and the drum
## machine do (turned by `BACK_ROW_TURN`), so that whoever plays it looks out
## over the room at the party. A place is where the instrument's origin goes
## (on the floor, in its middle); it may take `PLACE` of floor round it
## (across, and from its far edge to its near edge), and its player stands
## within `STAND` of its near edge (+Z), with room for the camera behind
## them before the back wall. The keys' instruments are on the left, beside
## the keyboard's side of the room; the drums' on the right, behind the drum
## machine, its pair.
const LAPTOP_AT: Vector3 = Vector3(0.0, 0.0, 21.8)
const CHORD_BAR_AT: Vector3 = Vector3(-2.3, 0.0, 21.8)
const LUG_AT: Vector3 = Vector3(-4.5, 0.0, 21.8)
const CRANK_AT: Vector3 = Vector3(2.3, 0.0, 21.8)
const POT_AT: Vector3 = Vector3(4.5, 0.0, 21.8)
## Where a back-row instrument puts the player down when they leave it, in
## its own space: in front of it, on the walkway behind the sofa. Behind the
## row they would be shut in: the gaps between places are narrower than the
## player.
const BACK_ROW_EXIT: float = -1.3
const BACK_ROW_TURN: float = 0.0
const PLACE: Vector2 = Vector2(1.7, 1.0)
const STAND: float = 1.0
## What the tools call each of them, when it is built.
const LAPTOP_NAME: String = "studio_laptop"
const CHORD_BAR_NAME: String = "chord_bar"
const LUG_NAME: String = "lug"
const CRANK_NAME: String = "crank"
const POT_NAME: String = "pot"
const PLANTS: Array[Vector3] = [
	Vector3(-5.45, 0.0, 14.0), Vector3(5.45, 0.0, 14.05), Vector3(5.4, 0.0, 19.85)
]

## How fast the picture changes over as the camera goes through the door,
## per second.
const PICTURE_FOLLOW: float = 7.0
## While the studio plays the party's song, its copy of it is taken again
## when the party's changed, at most this often (seconds), and only while
## the player is in here or in the doorway.
const RETAKE_EVERY: float = 0.25
## The studio's instruments are woken while the camera is in here, or looks
## this way from no further than this (metres from the middle of the door).
const SEEN_FROM: float = 16.0

## The studio's song.
var music: SongPlayer
## While on, a song loaded into the party is not taken by the studio if it
## has a song of its own (the party going on to its next song by itself).
var keeps_own: bool = false
var keyboard: SynthKeyboard
var drums: DrumMachine
var pot: BopPot
## The laptop where the song's chords are made (iteration 6, package D).
var laptop: StudioLaptop
## The Lug, at `LUG_AT`: the bass (iteration 6, package F).
var lug: Lug
## The Chord Bar, at `CHORD_BAR_AT`: it plays the keys.
var chord_bar: ChordBar
## The Crank, at `CRANK_AT`: an arpeggio turned out of a music box.
var crank: Crank
var sofa: StudioSofa
var door: StudioDoor
var sound: StudioSound
## Whose ears and whose eyes: the player, and the camera. Whoever builds the
## studio says.
var listener: Player = null:
	set(who):
		listener = who
		door.player = who
var camera: Camera3D = null
## Where the player is, 0 in the party to 1 in here: see `inside`.
var heard_inside: float = 0.0
## The ceiling, for a dev view from above to take away.
var roof: StaticBody3D

var _gravity: Area3D
var _weight: float = Gravity.NORMAL
var _monitors: Array[StudioMonitor] = []
## Whether the instruments are lit and drawn right now, and their screens.
var _awake: bool = true
var _screens: Array[SubViewport] = []
## When the party's song was last taken again, on the clock in msec.
var _taken_msec: int = 0


func _init() -> void:
	music = SongPlayer.new()
	music.name = "StudioMusic"
	music.first_song = SONG
	music.playing = false
	add_child(music)
	sound = StudioSound.new(Music, music)
	add_child(sound)
	_build_shell()
	_build_front()
	door = StudioDoor.new()
	door.position = Vector3(-DOOR_HALF + 0.02, 0.0, WALL_MIDDLE)
	add_child(door)
	_build_furniture()
	_build_lights()
	_build_air()
	sofa = StudioSofa.new()
	sofa.position = SOFA_AT
	add_child(sofa)


func _ready() -> void:
	# The song the game started with is here too, as the studio's own and
	# stopped: walking in the first time is silent, and PLAY starts it. A
	# stopped studio's engine renders nothing (`rests_when_still`).
	music.rests_when_still = true
	music.load_song(Music.song.copy())
	# The instruments read the engine's description when they are made, so
	# the song player has to be in the tree first.
	keyboard = SynthKeyboard.new(music)
	keyboard.gear_name = KEYBOARD_NAME
	keyboard.position = KEYBOARD_AT
	add_child(keyboard)
	drums = DrumMachine.new(music)
	drums.gear_name = DRUMS_NAME
	drums.position = DRUMS_AT
	add_child(drums)
	pot = BopPot.new(music)
	pot.gear_name = POT_NAME
	pot.position = POT_AT
	pot.rotation.y = BACK_ROW_TURN
	add_child(pot)
	laptop = StudioLaptop.new(music)
	laptop.position = LAPTOP_AT
	laptop.rotation.y = BACK_ROW_TURN
	add_child(laptop)
	lug = Lug.new(music)
	lug.gear_name = LUG_NAME
	lug.position = LUG_AT
	lug.rotation.y = BACK_ROW_TURN
	add_child(lug)
	chord_bar = ChordBar.new(music)
	chord_bar.name = "ChordBar"
	chord_bar.gear_name = CHORD_BAR_NAME
	chord_bar.position = CHORD_BAR_AT
	chord_bar.rotation.y = BACK_ROW_TURN
	add_child(chord_bar)
	for at: Vector3 in MONITORS:
		var monitor: StudioMonitor = StudioMonitor.new(music)
		monitor.position = at
		# Turned in towards the sofa.
		monitor.rotation.y = atan2(SOFA_AT.x - at.x, SOFA_AT.z - at.z)
		add_child(monitor)
		_monitors.append(monitor)
	crank = Crank.new(music)
	crank.gear_name = CRANK_NAME
	crank.position = CRANK_AT
	crank.rotation.y = BACK_ROW_TURN
	add_child(crank)
	for screen: Node in find_children("*", "SubViewport", true, false):
		_screens.append(screen as SubViewport)
	Music.song_loaded.connect(_take_the_party_song)


## A song loaded into the party is the studio's too, as it is. (But not
## the next song the party goes on to by itself at the end of one, the
## stage's mixer playing a song through, if the studio has a song of its
## own by then: `keeps_own`.)
func _take_the_party_song() -> void:
	if keeps_own and music.shares != Music:
		return
	music.share(Music)
	_taken_msec = Time.get_ticks_msec()


## Whether the studio plays the party's song (`music.share`): until
## something is changed in here.
func plays_party_song() -> bool:
	return music.shares == Music


func _exit_tree() -> void:
	PostFx.away = 0.0


func _process(delta: float) -> void:
	if listener != null:
		var ears: Vector3 = listener.global_position
		heard_inside = inside(ears)
		# The party's song changed while the studio plays it: what the
		# instruments in here show is taken again.
		var shared: SongPlayer = music.shares
		var stale: bool = shared != null and shared.revision != music.shared_revision
		var due: bool = Time.get_ticks_msec() - _taken_msec > RETAKE_EVERY * 1000.0
		if stale and due and heard_inside > 0.0:
			_take_the_party_song()
		var doorway: Vector3 = Vector3(0.0, 0.0, WALL_MIDDLE)
		var from_door: float = Vector2(ears.x - doorway.x, ears.z - doorway.z).length()
		sound.hear(heard_inside, door.open(), from_door, delta, PartyRoom.muffled(ears))
	if camera != null:
		var seen: float = 1.0 if contains(camera.global_position) else 0.0
		PostFx.away = lerpf(PostFx.away, seen, 1.0 - exp(-PICTURE_FOLLOW * delta))
		if absf(PostFx.away - seen) < 0.002:
			PostFx.away = seen
		_rest_unless_seen()


func _physics_process(_delta: float) -> void:
	# The low-gravity moment is the party's: in here things keep the weight
	# the world had before it, and follow the world's otherwise.
	if Liftoff.phase == Liftoff.Phase.OFF or Liftoff.phase == Liftoff.Phase.READY:
		_weight = Gravity.level
	elif Liftoff.phase == Liftoff.Phase.DOWN:
		_weight = maxf(Gravity.level, Gravity.wanted)
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	_gravity.gravity = usual * _weight


## The instruments light themselves and draw their screens only while they
## can be seen: the camera in here, or near and turned this way. The party is
## mostly watched with the studio behind the camera, and two instruments
## that nobody sees cost a frame more than a millisecond.
func _rest_unless_seen() -> void:
	var eye: Vector3 = camera.global_position
	var doorway: Vector3 = Vector3(0.0, 1.5, WALL_MIDDLE)
	var ahead: Vector3 = -camera.global_transform.basis.z
	var toward: float = ahead.dot((doorway - eye).normalized())
	var awake: bool = contains(eye) or (eye.distance_to(doorway) < SEEN_FROM and toward > -0.3)
	if awake == _awake:
		return
	_awake = awake
	var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	# An instrument a dev scene took out is skipped, with its screen.
	for resting: Node in [keyboard, drums, pot, laptop, lug, chord_bar, crank] + _monitors:
		if is_instance_valid(resting):
			resting.process_mode = mode
	var drawing: SubViewport.UpdateMode = (
		SubViewport.UPDATE_ALWAYS if awake else SubViewport.UPDATE_DISABLED
	)
	for screen: Variant in _screens:
		if is_instance_valid(screen):
			(screen as SubViewport).render_target_update_mode = drawing


## Whether a point of the world is in the studio: past the middle of the
## wall between the rooms, and inside its walls.
func contains(point: Vector3) -> bool:
	return (
		point.z > WALL_MIDDLE
		and point.z < BACK
		and absf(point.x) < HALF_WIDTH + SHELL * 0.5
		and point.y < HEIGHT + SHELL
	)


## How far into the studio a point of the floor is, as far as sound goes: 0
## in the party, 1 in the studio, and between in the doorway.
func inside(point: Vector3) -> float:
	if absf(point.x) > DOOR_HALF + 0.3:
		return 1.0 if contains(point) else 0.0
	return smoothstep(-0.45, 0.45, point.z - WALL_MIDDLE) if point.z < BACK else 0.0


## The song that is heard at a point of the world: the studio's in here, the
## party's anywhere else.
func music_at(point: Vector3) -> SongPlayer:
	return music if contains(point) else Music


# --- the room ---


func _build_shell() -> void:
	var outer: float = HALF_WIDTH + SHELL
	var wide: float = outer * 2.0
	# The floor runs on under the doorway a little way into the party, so
	# that nothing feels a seam there; it is drawn only from the wall on.
	var under: StaticBody3D = StaticBody3D.new()
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(wide, SHELL, DEPTH + SHELL * 2.0 + 0.2)
	var floor_collider: CollisionShape3D = CollisionShape3D.new()
	floor_collider.shape = floor_shape
	floor_collider.position = Vector3(
		0.0, -SHELL / 2.0, PartyRoom.LOBBY_END - 0.2 + floor_shape.size.z / 2.0
	)
	under.add_child(floor_collider)
	var boards: MeshInstance3D = Shapes.box(
		Vector3(wide, SHELL, DEPTH + SHELL * 2.0), StudioLook.floor_boards()
	)
	boards.position = Vector3(0.0, -SHELL / 2.0, PartyRoom.LOBBY_END + (DEPTH + SHELL * 2.0) / 2.0)
	under.add_child(boards)
	_solid(under)

	roof = Shapes.solid_box(Vector3(wide, SHELL, DEPTH + SHELL), StudioLook.ceiling())
	roof.position = Vector3(0.0, HEIGHT + SHELL / 2.0, FRONT + (DEPTH + SHELL) / 2.0)
	_solid(roof)
	var back: StaticBody3D = Shapes.solid_box(Vector3(wide, HEIGHT, SHELL), StudioLook.plaster())
	back.position = Vector3(0.0, HEIGHT / 2.0, BACK + SHELL / 2.0)
	_solid(back)
	for side: float in [-1.0, 1.0]:
		var wall: StaticBody3D = Shapes.solid_box(
			Vector3(SHELL, HEIGHT, DEPTH), StudioLook.plaster()
		)
		wall.position = Vector3(
			side * (HALF_WIDTH + SHELL / 2.0), HEIGHT / 2.0, FRONT + DEPTH / 2.0
		)
		_solid(wall)
	# A skirting board of dark wood all round, and a beam over the window.
	var skirting: Material = StudioLook.dark_wood()
	for side: float in [-1.0, 1.0]:
		_look(
			Shapes.box(Vector3(0.03, 0.12, DEPTH), skirting),
			Vector3(side * (HALF_WIDTH - 0.015), 0.06, FRONT + DEPTH / 2.0)
		)
	_look(
		Shapes.box(Vector3(HALF_WIDTH * 2.0, 0.12, 0.03), skirting),
		Vector3(0.0, 0.06, BACK - 0.015)
	)
	for beam: int in ceili((DEPTH - 1.6) / 2.2):
		var z: float = FRONT + 1.6 + beam * 2.2
		_look(
			Shapes.box(Vector3(HALF_WIDTH * 2.0, 0.16, 0.22), StudioLook.dark_wood()),
			Vector3(0.0, HEIGHT - 0.08, z)
		)


## The wall between the two rooms, where the studio is: the party's wall as
## the party sees it, with two windows and a doorway in it, and on this side
## a lining of wood round them. Glass and wall alike stop bodies and the
## camera.
func _build_front() -> void:
	var outer: float = HALF_WIDTH + SHELL
	var party_wall: Material = Shapes.paint(PartyRoom.LOBBY_WALL, 0.0, 0.9)
	var top: float = PartyRoom.STUDIO_FRONT.size.y
	# The solid pieces, as rectangles on x and y: over the windows and the
	# door, at either end, under each window, and between window and door.
	var pieces: Array[Rect2] = [
		Rect2(-outer, WINDOW_TOP, outer * 2.0, top - WINDOW_TOP),
		Rect2(-outer, 0.0, outer - WINDOW_OUTER, WINDOW_TOP),
		Rect2(WINDOW_OUTER, 0.0, outer - WINDOW_OUTER, WINDOW_TOP),
		Rect2(-WINDOW_OUTER, 0.0, WINDOW_OUTER - WINDOW_INNER, SILL),
		Rect2(WINDOW_INNER, 0.0, WINDOW_OUTER - WINDOW_INNER, SILL),
		Rect2(-WINDOW_INNER, 0.0, WINDOW_INNER - DOOR_HALF, WINDOW_TOP),
		Rect2(DOOR_HALF, 0.0, WINDOW_INNER - DOOR_HALF, WINDOW_TOP),
	]
	var thick: float = PartyRoom.WALL
	for piece: Rect2 in pieces:
		var wall: StaticBody3D = Shapes.solid_box(
			Vector3(piece.size.x, piece.size.y, thick), party_wall
		)
		wall.position = Vector3(piece.get_center().x, piece.get_center().y, WALL_MIDDLE)
		_solid(wall)
	# The lining on the studio's side, a few centimetres proud of the wall.
	var lining: Material = StudioLook.wood()
	for piece: Rect2 in pieces:
		var height: float = minf(piece.end.y, HEIGHT) - piece.position.y
		if height <= 0.0:
			continue
		_look(
			Shapes.box(Vector3(piece.size.x, height, 0.03), lining),
			Vector3(piece.get_center().x, piece.position.y + height / 2.0, FRONT + 0.015)
		)
	# The glass, in the middle of the wall, and its frames and sills.
	var frame: Material = StudioLook.dark_wood()
	for side: float in [-1.0, 1.0]:
		var middle: float = side * (WINDOW_INNER + WINDOW_OUTER) / 2.0
		var wide: float = WINDOW_OUTER - WINDOW_INNER
		var high: float = WINDOW_TOP - SILL
		var pane: StaticBody3D = Shapes.solid_box(Vector3(wide, high, 0.03), StudioLook.glass())
		pane.position = Vector3(middle, SILL + high / 2.0, WALL_MIDDLE)
		(pane.get_child(1) as MeshInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
		_solid(pane)
		_look(
			Shapes.box(Vector3(wide + 0.1, 0.05, 0.26), frame),
			Vector3(middle, SILL - 0.01, FRONT + 0.06)
		)
		for y: float in [SILL, WINDOW_TOP]:
			_look(Shapes.box(Vector3(wide, 0.07, 0.1), frame), Vector3(middle, y, FRONT + 0.03))
		for x: float in [WINDOW_INNER, WINDOW_OUTER]:
			_look(
				Shapes.box(Vector3(0.07, high, 0.1), frame),
				Vector3(side * x, SILL + high / 2.0, FRONT + 0.03)
			)
	# The doorway's frame, both sides.
	for face: float in [FRONT + 0.03, PartyRoom.LOBBY_END - 0.03]:
		for x: float in [-DOOR_HALF, DOOR_HALF]:
			_look(
				Shapes.box(Vector3(0.08, DOOR_TOP, 0.08), frame), Vector3(x, DOOR_TOP / 2.0, face)
			)
		_look(
			Shapes.box(Vector3(DOOR_HALF * 2.0 + 0.08, 0.08, 0.08), frame),
			Vector3(0.0, DOOR_TOP, face)
		)
	# A brass strip on the floor where one room becomes the other.
	var brass: StandardMaterial3D = Shapes.paint(Color(0.7, 0.52, 0.26), 0.0, 0.35)
	brass.metallic = 0.8
	_look(
		Shapes.box(Vector3(DOOR_HALF * 2.0, 0.008, 0.36), brass), Vector3(0.0, 0.004, WALL_MIDDLE)
	)


func _build_furniture() -> void:
	# A rug under the sofa: rust, with a band of mustard.
	var rug_at: Vector3 = Vector3(0.0, 0.0, SOFA_AT.z - 0.6)
	_look(Shapes.box(Vector3(3.6, 0.012, 2.8), StudioLook.rug()), rug_at + Vector3.UP * 0.006)
	_look(Shapes.box(Vector3(3.3, 0.014, 2.5), StudioLook.cloth(1)), rug_at + Vector3.UP * 0.007)
	_look(Shapes.box(Vector3(3.1, 0.016, 2.3), StudioLook.rug()), rug_at + Vector3.UP * 0.008)
	for table: Array in TABLES:
		_table(table[0], table[1], table[2])
	for at: Vector3 in PLANTS:
		_plant(at)
	_floor_lamp(Vector3(-1.75, 0.0, SOFA_AT.z + 0.45))
	# Cloth panels on the walls, to keep the room quiet: on the back wall
	# behind the sofa, and on the wall at +X over the table. The wall at -X
	# is kept bare for the shelf.
	for row: int in 2:
		for column: int in 5:
			var at: Vector3 = Vector3(-2.4 + column * 1.2, 1.25 + row * 1.05, BACK - 0.04)
			_look(Shapes.box(Vector3(1.0, 0.9, 0.08), StudioLook.cloth(column + row * 2)), at)
	for row: int in 2:
		for column: int in 6:
			var at: Vector3 = Vector3(HALF_WIDTH - 0.04, 1.35 + row * 1.0, 14.9 + column * 1.15)
			_look(Shapes.box(Vector3(0.08, 0.85, 0.95), StudioLook.cloth(column + row + 1)), at)


## An empty table: a top on four legs.
func _table(at: Vector3, size: Vector3, turn: float) -> void:
	var table: StaticBody3D = Shapes.solid_box(Vector3(size.x, 0.05, size.z), StudioLook.wood())
	table.position = at + Vector3(0.0, size.y - 0.025, 0.0)
	table.rotation.y = turn
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var leg: MeshInstance3D = Shapes.box(
			Vector3(0.05, size.y - 0.05, 0.05), StudioLook.dark_wood()
		)
		leg.position = Vector3(
			corner.x * (size.x / 2.0 - 0.06),
			-(size.y - 0.05) / 2.0 - 0.025,
			corner.y * (size.z / 2.0 - 0.06)
		)
		table.add_child(leg)
	var legs: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(size.x - 0.1, size.y - 0.05, size.z - 0.1)
	legs.shape = shape
	legs.position = Vector3(0.0, -size.y / 2.0, 0.0)
	table.add_child(legs)
	_solid(table, false)


## A plant in a pot: a few leaves made of squashed balls.
func _plant(at: Vector3) -> void:
	var plant: Node3D = Node3D.new()
	plant.position = at
	var pot: MeshInstance3D = Shapes.cylinder(0.22, 0.42, StudioLook.pot())
	pot.position.y = 0.21
	plant.add_child(pot)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = int(at.x * 100.0 + at.z * 7.0)
	for leaf: int in 9:
		var ball: MeshInstance3D = Shapes.sphere(0.2, StudioLook.leaf())
		var turn: float = leaf * TAU / 9.0 + dice.randf() * 0.4
		var out: float = 0.12 + dice.randf() * 0.16
		ball.position = Vector3(cos(turn) * out, 0.62 + dice.randf() * 0.75, sin(turn) * out)
		ball.scale = Vector3(0.55, 1.5 + dice.randf() * 0.6, 0.3)
		ball.rotation = Vector3(dice.randf_range(-0.5, 0.5), turn, dice.randf_range(-0.5, 0.5))
		plant.add_child(ball)
	var stem: StaticBody3D = StaticBody3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.24
	shape.height = 0.9
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.45
	stem.add_child(collider)
	plant.add_child(stem)
	add_child(plant)


## A floor lamp by the sofa: a pole, a cloth shade, a warm light under it.
func _floor_lamp(at: Vector3) -> void:
	var lamp: Node3D = Node3D.new()
	lamp.position = at
	var pole: MeshInstance3D = Shapes.cylinder(0.02, 1.55, StudioLook.metal())
	pole.position.y = 0.78
	lamp.add_child(pole)
	var foot: MeshInstance3D = Shapes.cylinder(0.17, 0.03, StudioLook.metal())
	foot.position.y = 0.015
	lamp.add_child(foot)
	var shade_paint: StandardMaterial3D = Shapes.paint(Color(0.95, 0.78, 0.55), 1.1, 0.9)
	var shade: MeshInstance3D = Shapes.cylinder(0.24, 0.34, shade_paint)
	(shade.mesh as CylinderMesh).top_radius = 0.16
	shade.position.y = 1.62
	lamp.add_child(shade)
	var stand: StaticBody3D = StaticBody3D.new()
	var shape: CylinderShape3D = CylinderShape3D.new()
	shape.radius = 0.17
	shape.height = 1.7
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = 0.85
	stand.add_child(collider)
	lamp.add_child(stand)
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = StudioLook.LAMP
	light.light_energy = 1.3
	light.omni_range = 3.6
	light.omni_attenuation = 1.3
	light.position.y = 1.5
	lamp.add_child(light)
	add_child(lamp)


func _build_lights() -> void:
	# Warm lamps hanging from the beams: over the sofa, over the table, and
	# one washing the wall where the shelf will be.
	var hung: Array[Array] = [
		[Vector3(0.0, HEIGHT, SOFA_AT.z - 0.7), 1.8, 58.0, true],
		[Vector3(TABLES[0][0].x - 0.3, HEIGHT, TABLES[0][0].z), 2.0, 38.0, false],
		[Vector3(-3.9, HEIGHT, SHELF.get_center().y), 3.6, 50.0, false],
	]
	for lamp: Array in hung:
		var at: Vector3 = lamp[0]
		var cord: MeshInstance3D = Shapes.cylinder(0.008, 0.55, StudioLook.metal())
		cord.position = at - Vector3(0.0, 0.275, 0.0)
		add_child(cord)
		var shade: MeshInstance3D = Shapes.cylinder(0.2, 0.22, StudioLook.dark_wood())
		(shade.mesh as CylinderMesh).top_radius = 0.07
		shade.position = at - Vector3(0.0, 0.63, 0.0)
		add_child(shade)
		var bulb: MeshInstance3D = Shapes.sphere(0.06, StudioLook.bulb())
		bulb.position = at - Vector3(0.0, 0.74, 0.0)
		add_child(bulb)
		var light: SpotLight3D = SpotLight3D.new()
		light.light_color = StudioLook.LAMP
		light.light_energy = lamp[1]
		light.spot_angle = lamp[2]
		light.spot_range = 5.0
		light.spot_attenuation = 0.8
		light.shadow_enabled = lamp[3]
		light.position = at - Vector3(0.0, 0.72, 0.0)
		# Straight down, or (the one by the shelf) down and across at the wall.
		var aim: Vector3 = Vector3(-1.0, -0.6, 0.0) if at.x < SHELF.end.x else Vector3.DOWN
		light.basis = Basis.looking_at(
			aim.normalized(), Vector3.BACK if aim == Vector3.DOWN else Vector3.UP
		)
		add_child(light)
	# A soft warm light over the middle of the room, far enough from the
	# glass not to reach the party.
	var fill: OmniLight3D = OmniLight3D.new()
	fill.light_color = StudioLook.LAMP
	fill.light_energy = 0.7
	fill.omni_range = 5.2
	fill.omni_attenuation = 1.6
	fill.position = Vector3(0.0, HEIGHT - 0.6, BACK - 2.2)
	add_child(fill)
	# A strip of warm light along the top of the back wall.
	_look(
		Shapes.box(Vector3(HALF_WIDTH * 2.0 - 0.4, 0.05, 0.05), StudioLook.cove()),
		Vector3(0.0, HEIGHT - 0.3, BACK - 0.06)
	)


## The room's own air: no party fog in here, and the world's weight kept
## through the party's low-gravity moment.
func _build_air() -> void:
	var clear: FogVolume = FogVolume.new()
	clear.size = Vector3(HALF_WIDTH * 2.0, HEIGHT, DEPTH)
	clear.position = Vector3(0.0, HEIGHT / 2.0, FRONT + DEPTH / 2.0)
	var none: FogMaterial = FogMaterial.new()
	none.density = -1.0
	clear.material = none
	add_child(clear)

	_gravity = Area3D.new()
	_gravity.gravity_space_override = Area3D.SPACE_OVERRIDE_REPLACE
	_gravity.gravity_direction = Vector3.DOWN
	_gravity.collision_layer = 0
	_gravity.collision_mask = Layers.PLAYER | Layers.THINGS | Layers.GUESTS
	_gravity.monitorable = false
	var shape: BoxShape3D = BoxShape3D.new()
	# From the party's side of the doorway on, so that nobody stands in it
	# without weight.
	var from: float = PartyRoom.LOBBY_END
	shape.size = Vector3(HALF_WIDTH * 2.0, HEIGHT, BACK - from)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, HEIGHT / 2.0, (from + BACK) / 2.0)
	_gravity.add_child(collider)
	add_child(_gravity)


## A body of the room: solid, and something the camera stays in front of.
func _solid(body: StaticBody3D, blocks_view: bool = true) -> void:
	if blocks_view:
		body.collision_layer |= CameraRig.BLOCKS_VIEW
	add_child(body)


func _look(node: Node3D, at: Vector3) -> void:
	node.position = at
	add_child(node)
