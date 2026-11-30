class_name Studio
extends Node3D
## The studio: a quiet room behind the party's +Z wall, the one at the
## player's back as they come in, with a long window onto the dance floor and
## a door in the middle of it (`PartyRoom`). It has a song of its own (`music`, a second
## `SongPlayer`), heard only in here: to begin with the song the game started
## with, stopped, so that walking in the first time is silent; and
## the instruments that play it: three synthesizers along the window, each
## on a track of its own (iteration 15, package A), and a drum machine. The
## party goes on behind the glass, and is not heard while the door is shut.
##
## Everything here is in the studio's own space, which is the playground's:
## the hall's inner wall is at z `HALL_FACE`, the studio's front is in that
## wall and the room runs on from it towards +Z; `FRONT_WALL` is the part of
## that wall the studio builds, with its windows and its door. A level puts
## the studio where it likes (its `studio` piece: the middle of the doorway
## on the hall's wall, and a turn): `stand_at` moves the whole room there,
## and whatever asks about a point of the world (`contains`, `inside`,
## `music_at`) is answered in the studio's own space. In the playground the
## two spaces are the same.
##
## What it looks after besides the room itself:
## - what is heard where (`StudioSound`): the party's bus and its own, by
##   where the player stands and how far the door is open;
## - the picture: in here the party's music does nothing to the whole
##   screen (`PostFx.away`, from where the camera is);
## - the weight of things: the low-gravity moment is the party's, and in
##   here things keep the world's weight as it was before (`_gravity`).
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
##
## Places kept for what comes next (`TABLES`): see "As built by package C"
## in docs/specs/05-cartridges.md. The two side walls are the library of
## cartridges (`CartridgeLibrary`, iteration 7, package G). Since iteration 6 the room is
## three and a half metres deeper, and behind the sofa a row of places waits
## for the laptop with the song's chords and the four easy instruments
## (`LAPTOP_AT`, `CHORD_BAR_AT`, `LUG_AT`, `CRANK_AT`, `POT_AT`): see "As built
## by package B" in docs/specs/08-easy-instruments.md.

## The song its player opens: the empty song, the workbench clear.
const SONG: String = "res://songs/empty.json"
## What the tools call its instruments.
const DRUMS_NAME: String = "studio_drums"
## Its synthesizers (iteration 15, package A): each plays one synth track of
## the studio's song, has its name on its body, and stands at its place
## along the window, facing the glass. A synthesizer has no fixed role (its
## sound makes it a bass, keys or a lead): they start on the song's bass,
## keys and lead tracks, in a row from left to right as the easy machines
## that write those tracks stand behind the sofa (the Lug, the Chord Bar,
## the Crank), each across the room from its own. More would be more of
## the engine's synth tracks: see "As built by package A" in
## docs/specs/19-real-instruments-easy-inputs.md.
const SYNTH_TRACKS: Array[StringName] = [&"bass", &"keys", &"lead"]
const SYNTH_TITLES: Array[String] = ["SYNTH 1", "SYNTH 2", "SYNTH 3"]
const SYNTH_NAMES: Array[String] = ["studio_synth_1", "studio_synth_2", "studio_synth_3"]
const SYNTHS_AT: Array[Vector3] = [
	Vector3(-3.45, 0.0, 15.2), Vector3(-1.72, 0.0, 15.2), Vector3(1.72, 0.0, 15.2)
]
## The synthesizer (an index into those) each easy machine is plugged into
## at the start (iteration 15, package B): the Lug, the Chord Bar, the
## Crank.
const USUAL_SYNTH: Array[int] = [0, 1, 2]

## Where the hall's inner wall is in the studio's own space (z), and the
## part of that wall that is the studio's front (x, and y up from the
## floor), built by the studio with its windows and its door. The middle of
## the doorway on that wall is what a level places (`DOOR_AT`).
const HALL_FACE: float = 13.0
const FRONT_WALL: Rect2 = Rect2(-6.4, 0.0, 12.8, 3.8)
const DOOR_AT: Vector3 = Vector3(0.0, 0.0, HALL_FACE)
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

## Where everything stands, in the party room's space, and how it is turned
## (radians about y). The instruments face the glass, so the player at them
## faces the party. The drum machine stands beside the sofa on the right,
## in front of the Bop Pot that writes into it (iteration 15, package A;
## before, at the window where SYNTH 3 is).
const DRUMS_AT: Vector3 = Vector3(3.1, 0.0, 17.5)
const SOFA_AT: Vector3 = Vector3(0.0, 0.0, 19.2)
## The master (iteration 14, package A): its low table just in front of the
## sofa, between the two monitors, worked from the sofa. Facing the glass, as
## the instruments do. Its front edge is 1.5 m past the way in from the door
## (z 16.6, where the lanes round the sofa start).
const MASTER_AT: Vector3 = Vector3(0.0, 0.0, 18.38)
const MASTER_NAME: String = "master"
## A table for what comes next (the crate of empties stands on it): where
## it stands (on the floor, in its middle), its size, and how it is turned.
## The side walls are the library of cartridges (`CartridgeLibrary`): the
## bays stand along both of them, from the window to the back row.
const TABLES: Array[Array] = [
	[Vector3(2.75, 0.0, 19.9), Vector3(1.4, 0.76, 0.7), 0.0],
]
## The fader that lets the party in (iteration 15, package S): on the wall at
## the latch side of the door, between the door's frame and the window's.
const FADER_AT: Vector3 = Vector3((DOOR_HALF + WINDOW_INNER) / 2.0, 0.0, FRONT + 0.03)
## Either side of the door, high on the wall over the fader and its twin
## pillar (on stands in front of them until package S), out of the
## library's way.
const MONITORS: Array[Vector3] = [Vector3(-FADER_AT.x, 0.0, FADER_AT.z), FADER_AT]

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
## The stand with the books of the guided recipes (`GuideBooks`, iteration
## 11): left of the sofa, its covers to the middle of the room (the camera
## behind whoever takes a book has the open floor and the sofa, not an
## instrument), clear of every way to an instrument (iteration 15, package
## A; before, where the drum machine is now, its covers to the door), and
## behind the way from the shelf at z 17.7 to the door (the run the game is
## about starts there). Where it stands and how it is turned, and the floor
## lamp beside it, which lit the sofa's left arm where a book is taken now.
const BOOKS_AT: Vector3 = Vector3(-3.0, 0.0, 19.0)
const BOOKS_TURN: float = -PI / 2.0
const LAMP_AT: Vector3 = Vector3(-3.6, 0.0, 19.75)
## Out of the library's way: in the front corners, by the glass.
const PLANTS: Array[Vector3] = [Vector3(-5.5, 0.0, 14.0), Vector3(5.5, 0.0, 14.0)]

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
## Its synthesizers, SYNTH 1 to 3 (iteration 15, package A), each by name
## too, for the guided recipes, which name the gear by its variable here.
var synths: Array[SynthKeyboard] = []
var synth_1: SynthKeyboard
var synth_2: SynthKeyboard
var synth_3: SynthKeyboard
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
## The master, at `MASTER_AT`, worked from the sofa (iteration 14, A).
var master: MasterBox
## The fader by the door, at `FADER_AT`: how much of the party comes in.
var fader: PartyFader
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
## How the party is heard at a point, as far as the lobby goes (a function of
## the point: `PartyRoom.lobby_at`). Whoever builds the studio says; not
## valid, there is no lobby.
var lobby: Callable = Callable()
## Where the player is, 0 in the party to 1 in here: see `inside`.
var heard_inside: float = 0.0
## The ceiling, for a dev view from above to take away.
var roof: StaticBody3D

## The world in the studio's own space (`stand_at`).
var _back: Transform3D = Transform3D.IDENTITY
var _gravity: Area3D
var _weight: float = Gravity.NORMAL
var _monitors: Array[StudioMonitor] = []
## Whether the instruments are lit and drawn right now, and their screens.
var _awake: bool = true
var _screens: Array[SubViewport] = []
## The studio's tempo when the party last heard of it (`_keep_time`).
var _tempo_given: float = NAN
## The real instruments' screens, drawn by turns while nobody is at them,
## and the instrument each is on (`SCREEN_EVERY`).
var _turning: Array[GearScreen] = []
var _turning_on: Array[Instrument] = []


func _init() -> void:
	add_to_group(GodBook.GROUP)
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
	# The empty song, stopped: PLAY starts it, on the party's bar. A stopped
	# studio's engine renders nothing (`rests_when_still`).
	music.rests_when_still = true
	music.locked_to = Music
	# The instruments read the engine's description when they are made, so
	# the song player has to be in the tree first.
	for index: int in SYNTH_TRACKS.size():
		var synth: SynthKeyboard = SynthKeyboard.new(
			music, SYNTH_TRACKS[index], true, SYNTH_TITLES[index]
		)
		synth.gear_name = SYNTH_NAMES[index]
		synth.position = SYNTHS_AT[index]
		add_child(synth)
		synths.append(synth)
	synth_1 = synths[0]
	synth_2 = synths[1]
	synth_3 = synths[2]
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
		var monitor: StudioMonitor = StudioMonitor.new(music, true)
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
	master = MasterBox.new(music)
	master.gear_name = MASTER_NAME
	master.position = MASTER_AT
	# Worked sitting on the sofa; got up from in front of the table.
	master.stand_at = SOFA_AT + StudioSofa.SIT_AT - MASTER_AT
	add_child(master)
	fader = PartyFader.new()
	fader.position = FADER_AT
	add_child(fader)
	_plug_in()
	for screen: Node in find_children("*", "SubViewport", true, false):
		_screens.append(screen as SubViewport)
	_put_out_lamps_over_the_roof()
	var real: Array[Instrument] = []
	real.append_array(synths)
	real.append(drums)
	for index: int in real.size():
		for found: Node in real[index].find_children("*", "Node3D", true, false):
			if found is GearScreen:
				(found as GearScreen).turn = index
				_turning.append(found as GearScreen)
				_turning_on.append(real[index])
	# The party's tempo as the game comes in is its own: only a change from
	# here on is given to it (`_keep_time`).
	_tempo_given = music.song.tempo


## Every easy machine plugged into the real instrument it writes into, its
## usual one (iteration 15, package B): the Lug into SYNTH 1, the Chord Bar
## into SYNTH 2, the Crank into SYNTH 3, the Bop Pot into the drum machine,
## each across the room from its own (`GearPlug`; package E makes it a
## cable, plugged into any of them). The laptop names the song's chords as
## the Chord Bar writes them.
func _plug_in() -> void:
	lug.plug.instrument = synths[USUAL_SYNTH[0]]
	chord_bar.plug.instrument = synths[USUAL_SYNTH[1]]
	crank.plug.instrument = synths[USUAL_SYNTH[2]]
	pot.plug.instrument = drums
	chord_bar.wrote.connect(_name_chords)


## The Chord Bar wrote its synthesizer: the laptop names the song's chords in
## its colour (if a dev scene has not taken the laptop out).
func _name_chords() -> void:
	if is_instance_valid(laptop):
		laptop.chord_colour = chord_bar.style.colour


## The lamp an instrument hangs over itself (`GearLook.lamp`) is five metres
## up, for the hall; in here that is over the roof, which shadows it: it
## lights nothing and still draws its shadows every frame. Out (iteration
## 15, package A, which put three synthesizers in here: their lamps were
## four shadow passes a frame).
func _put_out_lamps_over_the_roof() -> void:
	for gear: Variant in instruments():
		if not is_instance_valid(gear):
			continue
		for lamp: Node in (gear as Node).find_children("*", "SpotLight3D", true, false):
			var light: SpotLight3D = lamp as SpotLight3D
			if own(light.global_position).y > HEIGHT:
				light.visible = false


## In the god mode panel (`GodBook`), on its MUSIC page, folded: the studio's
## real instruments (iteration 15, package A): what each synthesizer plays,
## every loop made so many bars at once (each real instrument's LENGTH), and
## every one's REC at once.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section(
		"The studio's synthesizers",
		true,
		"SYNTH 1 to 3 and the drum machine, each on its own tracks of the studio's song."
	)
	for index: int in synths.size():
		var id: StringName = StringName("studio.synth_%d" % (index + 1))
		book.info(id, SYNTH_TITLES[index], _synth_says.bind(index))
	var bars: PackedStringArray = PackedStringArray()
	for count: int in range(1, Song.MAX_BARS + 1):
		bars.append("%d BAR%s" % [count, "" if count == 1 else "S"])
	book.choice(&"studio.bars", "Every loop", bars, _loop_bars, _every_loop).stays().said(
		"LENGTH on every synthesizer and the drum machine at once: new bars repeat."
	)
	book.switch(&"studio.rec", "REC on every one", _all_armed, _arm_all).back_to(false).said(
		"Each one's own REC, all at once: what is played on any of them is written."
	)
	# Package C: the piano roll on every synthesizer (N at one, or a click
	# on its screen).
	book.switch(&"studio.roll.hear", "Piano roll: notes heard", _roll_hears, _hear_roll).said(
		"Every synthesizer's piano roll sounds a note as it is drawn, clicked or moved (HEAR)."
	)
	book.info(&"studio.roll.clip", "Piano roll: copied", _roll_clip)
	# Package D: the same screen's SOUNDS page (M) and SHAPE page (I).
	SoundsGod.entries(book)
	# Iteration 15, package B: the easy machines are inputs plugged into
	# those, writing over what is there.
	book.section(
		"The easy machines",
		true,
		"What each writes into, and whether that still plays what it wrote, on which chords."
	)
	var easy: Array[Instrument] = [lug, chord_bar, crank, pot]
	var called: Array[String] = ["The Lug", "The Chord Bar", "The Crank", "The Bop Pot"]
	for index: int in easy.size():
		var id: StringName = StringName("studio.into.%s" % easy[index].gear_name)
		book.info(id, called[index], _plug_says.bind(easy[index]))
	(
		book
		. button(&"studio.write_again", "Write again on these chords", _write_again)
		. called("WRITE")
		. said("The Lug's groove and the Chord Bar's rhythm written over their synthesizers again.")
	)


## Where an easy machine writes, and how what it wrote stands, for the god
## mode panel.
func _plug_says(gear: Instrument) -> String:
	var plug: GearPlug = gear.get("plug")
	var words: PackedStringArray = ["nothing written", "as written", "over old chords", "changed"]
	if gear == pot:
		var how: String = "a beat changed there" if pot.writer.is_own() else "its grooves"
		return "into the drum machine, %s" % how
	return "into %s, %s" % [plug.title(), words[plug.state()]]


## What the god mode panel's WRITE does: every easy machine that writes over
## the chords writes again over the chords as they are now, as pressing its
## groove or its rhythm again would.
func _write_again() -> void:
	if lug.chosen >= 0:
		lug.choose_groove(lug.chosen)
	chord_bar.set_rhythm(chord_bar.style.rhythm)


## What a synthesizer plays, for the god mode panel: its track, its sound,
## how many bars.
func _synth_says(index: int) -> String:
	var synth: SynthKeyboard = synths[index]
	var track: Track = music.song.tracks[synth.track]
	var sound: String = track.patch if not track.patch.is_empty() else "no name"
	return "%s, %s, %d bars" % [track.title.to_lower(), sound, synth.writer.pager.bars()]


func _roll_hears() -> bool:
	return PianoRoll.hears


func _hear_roll(on: bool) -> void:
	PianoRoll.hears = on


## What the piano rolls' clipboard holds (the same on every synthesizer).
func _roll_clip() -> String:
	var held: String = RollClipboard.says()
	return held.to_lower() if not held.is_empty() else "nothing"


func _real() -> Array[Instrument]:
	var real: Array[Instrument] = []
	real.append_array(synths)
	real.append(drums)
	return real


func _loop_bars() -> int:
	return music.song.bars() - 1


func _every_loop(index: int) -> void:
	for synth: SynthKeyboard in synths:
		synth.writer.pager.choose_length(index + 1)
	drums.pager.choose_length(index + 1)


func _all_armed() -> bool:
	for instrument: Instrument in _real():
		if not instrument.wipes().all(func(track: int) -> bool: return music.armed.has(track)):
			return false
	return true


func _arm_all(on: bool) -> void:
	for instrument: Instrument in _real():
		music.arm(instrument.wipes(), on)


## Every instrument in here: the synthesizers, the drum machine, the easy
## machines, the laptop, the master and the fader by the door. (A `Variant`
## each: a dev scene may have taken one out.)
func instruments() -> Array:
	var all: Array = []
	all.append_array(synths)
	all.append_array([drums, pot, laptop, lug, chord_bar, crank, master, fader])
	return all


func _exit_tree() -> void:
	PostFx.away = 0.0


## Put the whole room where a level has it: `door` is the level's place for
## the middle of its doorway on the hall's inner wall (+Z into the studio).
## Before it enters the tree.
func stand_at(door: Transform3D) -> void:
	transform = door * Transform3D(Basis.IDENTITY, -DOOR_AT)
	_back = transform.affine_inverse()


## A point of the world in the studio's own space.
func own(point: Vector3) -> Vector3:
	return _back * point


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


## The instruments light themselves and draw their screens only while they
## can be seen: the camera in here, or near and turned this way. The party is
## mostly watched with the studio behind the camera, and two instruments
## that nobody sees cost a frame more than a millisecond.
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
## wall between the rooms, and inside its walls.
func contains(point: Vector3) -> bool:
	var at: Vector3 = own(point)
	return (
		at.z > WALL_MIDDLE
		and at.z < BACK
		and absf(at.x) < HALF_WIDTH + SHELL * 0.5
		and at.y < HEIGHT + SHELL
	)


## How far into the studio a point of the floor is, as far as sound goes: 0
## in the party, 1 in the studio, and between in the doorway.
func inside(point: Vector3) -> float:
	var at: Vector3 = own(point)
	if absf(at.x) > DOOR_HALF + 0.3:
		return 1.0 if contains(point) else 0.0
	return smoothstep(-0.45, 0.45, at.z - WALL_MIDDLE) if at.z < BACK else 0.0


## The song that is heard at a point of the world: the studio's in here
## while it plays, the party's anywhere else (and in here while the studio's
## is stopped: a cartridge pointed at on the shelf plays on its clock).
func music_at(point: Vector3) -> SongPlayer:
	return music if contains(point) and music.playing else Music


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
	floor_collider.position = Vector3(0.0, -SHELL / 2.0, HALL_FACE - 0.2 + floor_shape.size.z / 2.0)
	under.add_child(floor_collider)
	var boards: MeshInstance3D = Shapes.box(
		Vector3(wide, SHELL, DEPTH + SHELL * 2.0), StudioLook.floor_boards()
	)
	boards.position = Vector3(0.0, -SHELL / 2.0, HALL_FACE + (DEPTH + SHELL * 2.0) / 2.0)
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
	var party_wall: Material = Shapes.paint(PartyRoom.WALL_COLOR, 0.0, 0.85)
	var top: float = FRONT_WALL.size.y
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
	for face: float in [FRONT + 0.03, HALL_FACE - 0.03]:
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
	_floor_lamp(LAMP_AT)
	# Cloth panels on the back wall behind the sofa, to keep the room quiet.
	# The side walls are the library's.
	for row: int in 2:
		for column: int in 5:
			var at: Vector3 = Vector3(-2.4 + column * 1.2, 1.25 + row * 1.05, BACK - 0.04)
			_look(Shapes.box(Vector3(1.0, 0.9, 0.08), StudioLook.cloth(column + row * 2)), at)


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
	# Warm lamps hanging from the beams: over the sofa, and two washing each
	# side wall, where the library is.
	var hung: Array[Array] = [
		[Vector3(0.0, HEIGHT, SOFA_AT.z - 0.7), 1.8, 58.0, true],
		[Vector3(-3.9, HEIGHT, 15.4), 3.0, 55.0, false],
		[Vector3(-3.9, HEIGHT, 19.2), 3.0, 55.0, false],
		[Vector3(3.9, HEIGHT, 15.4), 3.0, 55.0, false],
		[Vector3(3.9, HEIGHT, 19.2), 3.0, 55.0, false],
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
		# Straight down, or (those by the library) down and across at a wall.
		var aim: Vector3 = Vector3.DOWN
		if absf(at.x) > 1.0:
			aim = Vector3(signf(at.x), -0.6, 0.0)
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
	var from: float = HALL_FACE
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
