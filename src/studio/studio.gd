class_name Studio
extends Node3D
## The studio: a quiet room behind the party's +Z wall, the one at the
## player's back as they come in, with a long window onto the dance floor and
## a door in the middle of it (`PartyRoom`). It has a song of its own (`music`, a second
## `SongPlayer`), heard only in here: to begin with the song the game started
## with, stopped, so that walking in the first time is silent; and
## the instruments that play it: synthesizers along the window, each
## on a track of its own (iteration 15, packages A and D2), and a drum machine. The
## party goes on behind the glass, and is not heard while the door is shut.
##
## Since iteration 18's package B a studio is **a level of its own**, plain
## data (`levels/studios/studio.json`, today's studio, place for place; a
## party level's `studio` piece names the one it opens onto): its room, every
## instrument, the furniture, the library's runs of bays, the book stand and
## the crate are pieces (`src/level/kinds/`), drawn in Godot's editor like
## any level's, and what they say together is `layout` (`StudioFacts`). The
## pieces build the room and the furniture as they are made; the instruments
## are made in `_ready` at their pieces' places (`StudioGear`). A studio
## missing a piece still runs: whatever is missing is left out.
##
## Everything here is in the studio's own space: the middle of its doorway on
## the hall's inner face is the origin, +Z into the room, x across; the
## room's measures below are in it. A level puts the studio where it likes
## (its `studio` piece, a quarter turn at a time on a wall of the hall):
## `stand_at` moves the whole room there, and whatever asks about a point of
## the world (`contains`, `inside`, `music_at`) is answered in the studio's
## own space (`own`). In the playground the door is at z 13 of the world.
##
## What it looks after besides the room itself:
## - what is heard where (`StudioSound`): the party's bus and its own, by
##   where the player stands and how far the door is open;
## - the picture: in here the party's music does nothing to the whole
##   screen (`PostFx.away`, from where the camera is);
## - the weight of things: the low-gravity moment is the party's, and in
##   here things keep the world's weight as it was before (`_physics_process`).
##
## The studio is the player's workbench (iteration 7, package H): its song
## is only what is built in here, empty and stopped to begin with, and a
## song loaded from the list (N, the picker, the booth) goes to the party
## alone. Its song plays on the party's clock (`music.locked_to`), so
## whatever is made in here is on the party's bar. How much of the party is
## heard in here is the fader's by the door (`fader`, iteration 15, package
## S; before, the glass and headphones at the instruments): none at the
## bottom, as loud as in the hall at the top, wherever the player is in here
## (`StudioSound`). And only the room the player can hear plays: the
## studio's engine rests out in the party with the door shut, and while its
## song is stopped and quiet; the party's in here with the fader and the
## door shut, while nothing leans on its clock.

## The song its player opens: the empty song, the workbench clear.
const SONG: String = "res://songs/empty.json"

## Where the hall's inner wall is in the studio's own space (z: the door's
## own origin, iteration 18's package B; z 13 before, the playground's), and
## the part of that wall that is today's studio's front (x, and y up from
## the floor), built by the studio with its windows and its door. Since
## package D a room has a size of its own (`layout.box`, a `StudioBox`):
## `FRONT_WALL`, `DEPTH`, `HALF_WIDTH`, `HEIGHT` and `BACK` are today's
## room's, what a `studio_room` piece starts as, and the game asks the box.
const HALL_FACE: float = 0.0
const FRONT_WALL: Rect2 = Rect2(-6.4, 0.0, 12.8, 3.8)
## The room inside: from the hall wall's outer face to its back wall, and
## either side of the middle; its walls are `SHELL` thick.
const FRONT: float = HALL_FACE + PartyRoom.WALL
const DEPTH: float = 10.4
const BACK: float = FRONT + DEPTH
const SHELL: float = 0.4
const HALF_WIDTH: float = FRONT_WALL.size.x / 2.0 - SHELL
const HEIGHT: float = FRONT_WALL.size.y - SHELL
## The plane of the wall between the two rooms, where the door hangs.
const WALL_MIDDLE: float = HALL_FACE + PartyRoom.WALL / 2.0
## The doorway: its half width either side of x 0, and its height; the
## windows either side of it, from `WINDOW_INNER` to `WINDOW_OUTER` out
## from the middle, between `SILL` and `WINDOW_TOP` over the floor.
const DOOR_HALF: float = 0.85
const DOOR_TOP: float = 2.85
const WINDOW_INNER: float = 1.3
const WINDOW_OUTER: float = 5.6
const SILL: float = 0.7
const WINDOW_TOP: float = 2.85
## Where a back-row instrument puts the player down when they leave it, in
## its own space: in front of it, on the walkway behind the sofa. Behind the
## row they would be shut in: the gaps between places are narrower than the
## player. (The easy machines and the laptop say it of themselves.)
const BACK_ROW_EXIT: float = -1.3

## How fast the picture changes over as the camera goes through the door,
## per second.
const PICTURE_FOLLOW: float = 7.0
## The screens of the synthesizers and the drum machine are drawn one frame
## in this many while nobody is at the instrument (iteration 15, package A:
## four screens where there were two), every frame at the one played.
const SCREEN_EVERY: int = 3
## The studio's instruments are woken while the camera is in here, or looks
## this way from no further than this (metres from the middle of the door).
const SEEN_FROM: float = 16.0

## The studio's song.
var music: SongPlayer
## The file it was built from, its pieces, what the game knows of them
## (`facts`, a level's: `facts.studio` is `layout`), and what stands where.
var level: Level
var pieces: Array[LevelPiece] = []
var facts: LevelFacts
var layout: StudioFacts
## Its instruments, made from its pieces (`StudioGear`): the first of each
## kind by name (null when the studio has none), for the guided recipes,
## which name the gear by its variable here, the tests and the dev scenes;
## every one of a kind with `all(kind)`, and the second and on by the
## recipes' name as if a variable here (`get("drums_2")`, `get("lug_2")`,
## `get("laptop_2")`: `_get`, iteration 18's package C). The synthesizers
## that play, in the file's order (`synth_1` to `synth_4` are SYNTH 1 to 4,
## past those `get("synth_5")`); and their god mode lines.
var gear: StudioGear
var synths: Array[SynthKeyboard] = []
var synth_1: SynthKeyboard
var synth_2: SynthKeyboard
var synth_3: SynthKeyboard
var synth_4: SynthKeyboard
var lineup: StudioSynths
## Its lines in the god mode panel.
var god: StudioGod
var drums: DrumMachine
var pot: BopPot
## The laptop where the song's chords are made (iteration 6, package D).
var laptop: StudioLaptop
## The Lug: the bass (iteration 6, package F).
var lug: Lug
## The Chord Bar: it plays the keys.
var chord_bar: ChordBar
## The Crank: an arpeggio turned out of a music box.
var crank: Crank
## The Mouth Choir: five heads singing the chords into SYNTH 4 (iteration
## 16, package G).
var mouth_choir: MouthChoir
## The master, worked from the sofa (iteration 14, A).
var master: MasterBox
## The fader by the door: how much of the party comes in.
var fader: PartyFader
## The cables from the easy machines into the real instruments (iteration
## 15, package E).
var cables: StudioCables
var sofa: Node3D = null
var door: StudioDoor
var sound: StudioSound
## Whose ears and whose eyes: the player, and the camera. Whoever builds the
## studio says.
var listener: Player = null:
	set(who):
		listener = who
		door.player = who
		if cables != null:
			cables.player = who
var camera: Camera3D = null
## How the party is heard at a point, as far as the lobby goes (a function of
## the point: `PartyRoom.lobby_at`). Whoever builds the studio says; not
## valid, there is no lobby.
var lobby: Callable = Callable()
## Where the player is, 0 in the party to 1 in here: see `inside`.
var heard_inside: float = 0.0
## The ceiling, for a dev view from above to take away.
var roof: StaticBody3D
## The room's measures (iteration 18, package D: `layout.box`), and its
## sides kept out of the camera's way while the player sits at gear.
var box: StudioBox
var walls: StudioWalls

## The world in the studio's own space (`stand_at`).
var _back: Transform3D = Transform3D.IDENTITY
var _gravity: Area3D
var _weight: float = Gravity.NORMAL
var _monitors: Array[Node3D] = []
## Whether the instruments are lit and drawn right now, and their screens.
var _awake: bool = true
var _screens: Array[SubViewport] = []
## The studio's tempo when the party last heard of it (`_keep_time`).
var _tempo_given: float = NAN
## The real instruments' screens, drawn by turns while nobody is at them,
## and the instrument each is on (`SCREEN_EVERY`).
var _turning: Array[GearScreen] = []
var _turning_on: Array[Instrument] = []


## The studio of a studio's file (`levels/studios/`; none given: the game's
## own, `Level.STUDIO`).
func _init(of: Level = null) -> void:
	add_to_group(GodBook.GROUP)
	level = of if of != null else Level.studio_named(Level.STUDIO)
	if level == null:
		push_error("level: the game's studio is missing from %s" % Level.GAME_DIR)
		level = Level.new()
	music = SongPlayer.new()
	music.name = "StudioMusic"
	music.first_song = SONG
	music.playing = false
	add_child(music)
	sound = StudioSound.new(Music, music)
	add_child(sound)
	_build_pieces()
	door = StudioDoor.new()
	door.position = Vector3(-DOOR_HALF + 0.02, 0.0, WALL_MIDDLE)
	add_child(door)
	walls.add(StudioBox.FRONT, door)


## The room and the furniture, built by their pieces; the rest of the pieces
## (the instruments, the library, the crate, the book stand) are places the
## game makes them at.
func _build_pieces() -> void:
	var unread: Array[String] = []
	var made: Array[LevelPiece] = LevelKinds.pieces_of(level, unread)
	facts = LevelFacts.from(made, level.name, 0, true, true)
	layout = facts.studio
	box = layout.box
	walls = StudioWalls.new(box)
	for problem: String in unread + Array(level.problems) + Array(facts.problems):
		print("level: %s: %s" % [level.name, problem])
	var room: StudioRoomPiece = null
	for piece: LevelPiece in made:
		if not piece.belongs_in(true):
			piece.free()
			continue
		if piece is StudioRoomPiece:
			if room != null:
				piece.free()
				continue
			room = piece
			# The middle of its front, where the facts have it (package D: its x
			# slides it round the door; nothing else of its place counts).
			room.transform = layout.room
		pieces.append(piece)
	if room == null:
		room = LevelKinds.make(&"studio_room") as StudioRoomPiece
		room.name = "room"
		pieces.push_front(room)
	for piece: LevelPiece in pieces:
		add_child(piece)
		piece.build(self)
		var gear_piece: StudioGearPiece = piece as StudioGearPiece
		if gear_piece != null:
			walls.add(gear_piece.side_of_room(), gear_piece)
		var furniture: FurniturePiece = piece as FurniturePiece
		if furniture == null or furniture.made == null:
			continue
		if furniture.what == "sofa" and sofa == null:
			sofa = furniture.made
		elif furniture.what == "monitor":
			_monitors.append(furniture.made)
	for side: int in room.sides.size():
		for part: Variant in room.sides[side]:
			walls.add(side, part as Node)
	roof = room.roof
	_gravity = room.weight


func _ready() -> void:
	# The empty song, stopped: PLAY starts it, on the party's bar. A stopped
	# studio's engine renders nothing (`rests_when_still`).
	music.rests_when_still = true
	music.locked_to = Music
	# The instruments read the engine's description when they are made, so
	# the song player has to be in the tree first.
	gear = StudioGear.new(self)
	gear.make(layout)
	synths.assign(gear.all(StudioFacts.SYNTH))
	synth_1 = gear.named("synth_1") as SynthKeyboard
	synth_2 = gear.named("synth_2") as SynthKeyboard
	synth_3 = gear.named("synth_3") as SynthKeyboard
	synth_4 = gear.named("synth_4") as SynthKeyboard
	lineup = StudioSynths.new(self, synths)
	god = StudioGod.new(self)
	drums = gear.first(StudioFacts.DRUMS) as DrumMachine
	pot = gear.first(StudioFacts.EASY, "pot") as BopPot
	laptop = gear.first(StudioFacts.LAPTOP) as StudioLaptop
	lug = gear.first(StudioFacts.EASY, "lug") as Lug
	chord_bar = gear.first(StudioFacts.EASY, "chord_bar") as ChordBar
	crank = gear.first(StudioFacts.EASY, "crank") as Crank
	mouth_choir = gear.first(StudioFacts.EASY, "mouth_choir") as MouthChoir
	master = gear.first(StudioFacts.MASTER) as MasterBox
	fader = gear.first(StudioFacts.FADER) as PartyFader
	_plug_in()
	# The screens woken and put to rest with the room's instruments (not the
	# ones standing dark: those are never drawn).
	for screen: Node in find_children("*", "SubViewport", true, false):
		if not gear.dark.any(func(dark: Instrument) -> bool: return dark.is_ancestor_of(screen)):
			_screens.append(screen as SubViewport)
	_put_out_lamps_over_the_roof()
	var real: Array[Instrument] = []
	real.append_array(synths)
	real.append_array(all(StudioFacts.DRUMS))
	for index: int in real.size():
		for found: Node in real[index].find_children("*", "Node3D", true, false):
			if found is GearScreen:
				(found as GearScreen).turn = index
				_turning.append(found as GearScreen)
				_turning_on.append(real[index])
	# The party's tempo as the game comes in is its own: only a change from
	# here on is given to it (`_keep_time`).
	_tempo_given = music.song.tempo


## Every easy machine plugged into the real instrument its piece names
## (iteration 15, package B; since iteration 18's package B the file says
## which), by a real cable that can be carried to any of them (package E:
## `StudioCables`). The laptops name the song's chords as a Chord Bar writes
## them.
func _plug_in() -> void:
	cables = StudioCables.new(self)
	add_child(cables)
	for bar: Variant in all(StudioFacts.EASY, "chord_bar"):
		(bar as ChordBar).wrote.connect(_name_chords.bind(bar))


## A Chord Bar wrote its synthesizer: every laptop names the song's chords in
## its colour (if a dev scene has not taken it out).
func _name_chords(bar: ChordBar) -> void:
	for each: Variant in all(StudioFacts.LAPTOP):
		if is_instance_valid(each):
			(each as StudioLaptop).chord_colour = bar.style.colour


## The lamp an instrument hangs over itself (`GearLook.lamp`) is five metres
## up, for the hall; in here that is over the roof, which shadows it: it
## lights nothing and still draws its shadows every frame. Out (iteration
## 15, package A, which put three synthesizers in here: their lamps were
## four shadow passes a frame).
func _put_out_lamps_over_the_roof() -> void:
	for each: Variant in instruments():
		if not is_instance_valid(each):
			continue
		for lamp: Node in (each as Node).find_children("*", "SpotLight3D", true, false):
			var light: SpotLight3D = lamp as SpotLight3D
			if own(light.global_position).y > box.high:
				light.visible = false


## In the god mode panel (`GodBook`), on its MUSIC page, folded: the studio's
## real instruments (iteration 15, package A: `StudioSynths.god_entries`),
## the easy machines plugged into them (package B), and every instrument of
## the studio's file by name (iteration 18's package C): `StudioGod`.
func god_entries(book: GodBook) -> void:
	god.entries(book)


## Every instrument in here that plays: the synthesizers, the drum machines,
## the easy machines, the laptops, the masters and the fader by the door,
## those the studio has, in that order (each kind in the file's order; not
## the ones standing dark, `gear.dark`). (A `Variant` each: a dev scene may
## have taken one out.)
func instruments() -> Array:
	var found: Array = []
	found.append_array(synths)
	for kind: StringName in [StudioFacts.DRUMS, StudioFacts.EASY]:
		found.append_array(all(kind))
	for each: Variant in [laptop, master, fader]:
		if each != null:
			found.append(each)
	for kind: StringName in [StudioFacts.LAPTOP, StudioFacts.MASTER]:
		for each: Variant in all(kind):
			if not each in found:
				found.append(each)
	return found


## Every instrument of a kind (`StudioFacts.SYNTH`, `DRUMS`, `EASY`...; and
## of that `what`), in the file's order.
func all(kind: StringName, what: String = "") -> Array:
	return gear.all(kind, what) if gear != null else []


## The instrument an easy machine's cable starts in, as its piece says, or
## null.
func plugged_at_start(machine: Instrument) -> Instrument:
	return gear.plugged_at_start(machine)


## An instrument by the name the guided recipes and the dev scenes give it,
## as if it were a variable here: a synthesizer past `synth_4`
## (`get("synth_5")`), the second of a kind and on (`get("drums_2")`,
## `get("lug_2")`, `get("laptop_2")`, `get("master_2")`; iteration 18's
## package C). Null for one the studio has not, or that stands dark.
func _get(property: StringName) -> Variant:
	return gear.named(property) if gear != null else null


func _exit_tree() -> void:
	PostFx.away = 0.0


## Put the whole room where a level has it: `door` is the level's place for
## the middle of its doorway on the hall's inner wall (+Z into the studio),
## which is the studio's own origin. Before it enters the tree.
func stand_at(door_at: Transform3D) -> void:
	transform = door_at
	_back = transform.affine_inverse()


## A point of the world in the studio's own space.
func own(point: Vector3) -> Vector3:
	return _back * point


## The floor inside the room's walls, in its own space (x and z).
func floor_area() -> Rect2:
	return box.floor_area()


func _process(delta: float) -> void:
	if listener != null:
		var ears: Vector3 = listener.global_position
		heard_inside = inside(ears)
		var at: Vector3 = own(ears)
		var doorway: Vector3 = Vector3(0.0, 0.0, WALL_MIDDLE)
		var from_door: float = Vector2(at.x - doorway.x, at.z - doorway.z).length()
		var through_lobby: Vector2 = lobby.call(ears) if lobby.is_valid() else Vector2.ZERO
		var let_in: float = fader.share() if is_instance_valid(fader) else PartyFader.FIRST
		# The studio's song plays on the party's clock, and PLAY is pressed at
		# gear: the party's engine runs while either may need it.
		var clock_used: bool = listener.seated or music.playing
		sound.hear(heard_inside, door.open(), from_door, delta, through_lobby, let_in, clock_used)
	if camera != null:
		var seen: float = 1.0 if contains(camera.global_position) else 0.0
		PostFx.away = lerpf(PostFx.away, seen, 1.0 - exp(-PICTURE_FOLLOW * delta))
		if absf(PostFx.away - seen) < 0.002:
			PostFx.away = seen
		_rest_unless_seen()
		_keep_walls_out_of_the_way(delta)
	_keep_time()
	for index: int in _turning.size():
		var wanted: int = 1 if _turning_on[index].focused else SCREEN_EVERY
		if _turning[index].every != wanted:
			_turning[index].every = wanted


## The studio's song plays on the party's clock (`music.locked_to`), and the
## party plays from the start, silently, at the empty song's tempo: a tempo
## set in here would not be heard. So a party with nothing in it (one loop,
## every track empty) takes the studio's tempo whenever that changes (a
## tempo set in here, another song opened here) (iteration 14, package A,
## the game's rule; before, only while a guided recipe was followed). A
## party with music in it keeps its own; and a tempo set at the party while
## it is silent (the booth, a stage drum machine) stands until the studio's
## next change. Only a change is given, never a tempo that stands: a game
## leaving (still there for a frame) changes nothing in the next one's party.
func _keep_time() -> void:
	if Music == music:
		return
	var ours: float = music.song.tempo
	if ours == _tempo_given:
		return
	_tempo_given = ours
	if is_silent(Music.song) and Music.song.tempo != ours:
		Music.set_param("tempo", ours)


## Whether a song plays nothing: one loop, every track empty (the party's
## silent song, `SongPlayer.SILENT_SONG`).
static func is_silent(song: Song) -> bool:
	if not song.is_plain():
		return false
	for track: Track in song.tracks:
		if not track.is_empty():
			return false
	return true


func _physics_process(_delta: float) -> void:
	# The low-gravity moment is the party's: in here things keep the weight
	# the world had before it, and follow the world's otherwise.
	if Liftoff.phase == Liftoff.Phase.OFF or Liftoff.phase == Liftoff.Phase.READY:
		_weight = Gravity.level
	elif Liftoff.phase == Liftoff.Phase.DOWN:
		_weight = maxf(Gravity.level, Gravity.wanted)
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	_gravity.gravity = usual * _weight


## While the player sits at the studio's gear, a wall (or the ceiling) that
## stands between the camera and that gear is out of the camera's sight
## (iteration 18, package D: `StudioWalls`); on foot, or sat at gear out in
## the party, every wall is drawn.
func _keep_walls_out_of_the_way(delta: float) -> void:
	var at: Node3D = null
	if listener != null and listener.seated:
		for each: Variant in instruments():
			if is_instance_valid(each) and (each as Instrument).focused:
				at = each
				break
	if (
		at == null
		and not (listener != null and listener.seated and contains(camera.global_position))
	):
		walls.show_all()
		return
	walls.see(own(camera.global_position), at, _back, delta)


## The instruments light themselves and draw their screens only while they
## can be seen: the camera in here, or near and turned this way (to the
## doorway, which is always in the room's front: a window along it is seen
## from where the doorway is, within `SEEN_FROM`). The party is mostly
## watched with the studio behind the camera, and two instruments that
## nobody sees cost a frame more than a millisecond.
func _rest_unless_seen() -> void:
	var eye: Vector3 = own(camera.global_position)
	var doorway: Vector3 = Vector3(0.0, 1.5, WALL_MIDDLE)
	var ahead: Vector3 = _back.basis * -camera.global_transform.basis.z
	var toward: float = ahead.dot((doorway - eye).normalized())
	var awake: bool = (
		contains(camera.global_position) or (eye.distance_to(doorway) < SEEN_FROM and toward > -0.3)
	)
	if awake == _awake:
		return
	_awake = awake
	var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if awake else Node.PROCESS_MODE_DISABLED
	# An instrument a dev scene took out is skipped, with its screen.
	var resting_too: Array = instruments()
	resting_too.append_array(_monitors)
	for resting: Variant in resting_too:
		if is_instance_valid(resting):
			(resting as Node).process_mode = mode
	var drawing: SubViewport.UpdateMode = (
		SubViewport.UPDATE_ALWAYS if awake else SubViewport.UPDATE_DISABLED
	)
	for screen: Variant in _screens:
		if is_instance_valid(screen):
			(screen as SubViewport).render_target_update_mode = drawing


## Whether a point of the world is in the studio: past the middle of the
## wall between the rooms, and inside its walls (the room as drawn: `box`).
func contains(point: Vector3) -> bool:
	var at: Vector3 = own(point)
	return (
		at.z > WALL_MIDDLE
		and at.z < box.back()
		and at.x > box.left() - SHELL * 0.5
		and at.x < box.right() + SHELL * 0.5
		and at.y < box.high + SHELL
	)


## How far into the studio a point of the floor is, as far as sound goes: 0
## in the party, 1 in the studio, and between in the doorway.
func inside(point: Vector3) -> float:
	var at: Vector3 = own(point)
	if absf(at.x) > DOOR_HALF + 0.3:
		return 1.0 if contains(point) else 0.0
	return smoothstep(-0.45, 0.45, at.z - WALL_MIDDLE) if at.z < box.back() else 0.0


## The song that is heard at a point of the world: the studio's in here
## while it plays, the party's anywhere else (and in here while the studio's
## is stopped: a cartridge pointed at on the shelf plays on its clock).
func music_at(point: Vector3) -> SongPlayer:
	return music if contains(point) and music.playing else Music
