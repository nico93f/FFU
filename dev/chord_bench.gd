extends Instrument
## Dev-only: a test bench for the song's chords and the CHORD PROGRESSION
## part (`GearProgression`), standing where the studio's laptop will. Not
## an instrument of the game: the real ones (the laptop, the Chord Bar, the
## Lug, the Crank) come in packages D to G.
##
## On a small table: the song's progression as the laptop will hold it (a
## part with no track, `bench/song:0` to `song:3`), and under it the part as
## an easy instrument has it, for the track chosen with BASS, KEYS or LEAD
## (`bench/progression:0` to `progression:3`). PARTS writes notes on each
## synth track over the song's chords as they are (the Lug's example on the
## bass, held chords on the keys, an arpeggio on the lead: plain notes since
## iteration 15's package B, which stay as they are when the chords change),
## KEY moves the song to the next of a few keys, PLAY starts and stops the
## studio's song. The screen draws the song's progression flat, the chord
## being heard big with its notes and a small keyboard.

const NAME: String = "bench"
const TABLE_TOP: float = 0.86
const TABLE: Vector3 = Vector3(1.12, 0.05, 0.66)
const DECK: Vector3 = Vector3(1.04, 0.03, 0.6)
const TOP: float = TABLE_TOP + DECK.y
const BUTTON: Vector3 = Vector3(0.09, 0.014, 0.05)
const SCREEN_SIZE: Vector2 = Vector2(0.62, 0.17)
const SCREEN_PIXELS: Vector2i = Vector2i(620, 170)
const KEYS: Array[Array] = [
	[0, "major"], [9, "minor"], [5, "major"], [4, "minor"], [2, "dorian"], [6, "major"]
]
const SOUNDS: Dictionary[StringName, String] = {
	&"bass": "Round bass", &"keys": "Felt keys", &"lead": "Kalimba"
}


## What the screen draws.
class Face:
	extends Control
	var bench: Instrument

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var music: SongPlayer = bench.music
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.02, 0.04))
		var heard: int = music.chord_bar() if music.playing else -1
		var chords: Progression = music.song.progression
		GearProgression.draw_blocks(
			self, Rect2(10.0, 10.0, 330.0, 76.0), chords, music.song.key, heard, Chord.WARM
		)
		var chord: Chord = music.chord(maxi(heard, 0), Chord.WARM)
		Gear.text(self, Rect2(352.0, 6.0, 258.0, 40.0), chord.name(), 34, chord.color())
		var notes: String = "  ".join(chord.note_names())
		Gear.text(self, Rect2(352.0, 46.0, 258.0, 22.0), notes, 17, Gear.TEXT)
		GearProgression.draw_keys(
			self, Rect2(352.0, 74.0, 258.0, 40.0), chord.pitches(60), chord.color(), 60, 83
		)
		var key: String = music.song.key.label().to_upper()
		Gear.text(self, Rect2(10.0, 96.0, 330.0, 30.0), key, 18, Gear.ACCENT)
		var state: String = "PLAYING" if music.playing else "STOPPED"
		Gear.text(self, Rect2(10.0, 128.0, 600.0, 30.0), state, 15, Gear.INK)


## The song's progression, with no track, and the chosen track's part.
var song_strip: GearProgression
var strip: GearProgression
var screen: Face

var _buttons: Dictionary[String, GearButton] = {}
var _key_at: int = 0


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 2.2
	stand_at = Vector3(0.0, 0.0, TABLE.z / 2.0 + 0.32)
	exit_at = Vector3(0.0, 0.0, TABLE.z / 2.0 + 0.8)
	close_view = View.new(Vector3(0.0, TOP + 0.72, 0.62), Vector3(0.0, TOP, -0.06), 50.0, 1.0)
	room_view = View.new(Vector3(0.0, TOP + 0.9, 0.9), Vector3(0.0, TOP + 0.3, -3.0), 66.0, 0.0)
	_build_table()
	var deck: Node3D = Node3D.new()
	deck.position = Vector3(0.0, TOP, 0.0)
	add_child(deck)
	song_strip = GearProgression.new(-1, "song")
	song_strip.colour = Chord.WARM
	song_strip.attach(self, deck, Vector3(0.1, 0.0, -0.02), 0.12)
	GearLook.print_at(deck, "THE SONG", Vector2(-0.33, -0.02), GearLook.INK, 0, 0.014)
	var bass: int = music.song.track_index(&"bass")
	strip = GearProgression.new(bass)
	strip.attach(self, deck, Vector3(0.1, 0.0, 0.11), 0.12)
	var row: float = 0.235
	var names: Array[String] = ["bass", "keys", "lead", "parts", "key", "play"]
	for index: int in names.size():
		var id: String = names[index]
		var button: GearButton = GearButton.new(id, BUTTON, id.to_upper(), 0.013)
		add_part(button, deck, Vector3(-0.39 + index * 0.155, 0.0, row))
		_buttons[id] = button
	screen = Face.new()
	screen.bench = self
	var glass: GearScreen = GearScreen.new(SCREEN_SIZE, SCREEN_PIXELS, screen)
	glass.position = Vector3(0.0, 0.004, -0.13)
	glass.rotation.x = 0.9
	deck.add_child(glass)
	hands = GearHands.new(Vector3(-0.3, TOP, 0.3), Vector3(0.3, TOP, 0.3))
	hands.visible = false
	add_child(hands)


func prompt() -> String:
	return "E  the chord bench"


func hint() -> String:
	return "click a block  next chord      Shift  back      PARTS  write notes      Esc  leave"


func _process(_delta: float) -> void:
	for id: String in ["bass", "keys", "lead"]:
		var lit: bool = music.song.track_index(StringName(id)) == strip.track
		_buttons[id].light(music.song.track(StringName(id)).color, 1.2 if lit else 0.1)
	_buttons["play"].light(Gear.GO, 1.4 if music.playing else 0.15)
	_buttons["parts"].light(Gear.ACCENT, 0.3)
	_buttons["key"].light(Gear.WARN, 0.3)


func _press(pressed: GearPart) -> void:
	match pressed.id:
		"bass", "keys", "lead":
			strip.show_track(music.song.track_index(StringName(pressed.id)))
			strip.colour = Chord.WARM if pressed.id != "bass" else Chord.PLAIN
		"parts":
			write_parts()
		"key":
			_key_at = (_key_at + 1) % KEYS.size()
			music.set_key(KEYS[_key_at][0], KEYS[_key_at][1])
		"play":
			music.set_playing(not music.playing)


## A part on each synth track, as the easy instruments will write them, and
## a quiet beat under them: the Lug's example on the bass (the root on beat
## one, the fifth on the and of two, an octave jump, a note into the next
## chord), held chords on the keys, an arpeggio up two octaves on the lead.
func write_parts() -> void:
	write_parts_on(music)


## The same on any song player, for a dev scene with no bench.
static func write_parts_on(music: SongPlayer) -> void:
	var song: Song = music.song
	for id: StringName in SOUNDS:
		var patch: Patch = Patch.find(Track.SYNTH, SOUNDS[id])
		if patch != null:
			music.apply_patch(song.track_index(id), patch)
	var bass: ChordPart = ChordPart.new()
	bass.low = 33
	bass.add(0, ChordPart.ROOT, 112, 3)
	bass.add(6, ChordPart.FIFTH, 96, 2)
	bass.add(10, ChordPart.OCTAVE, 80, 1)
	bass.add(14, ChordPart.BELOW_NEXT, 92, 2)
	_write(music, &"bass", bass)
	var keys: ChordPart = ChordPart.new()
	keys.colour = Chord.WARM
	keys.voicing = Vector2i(53, 72)
	for voice: int in 4:
		keys.add(0, ChordPart.voice(voice), 74 - voice * 2, 5, 100, voice * 5)
		keys.add(6, ChordPart.voice(voice), 64 - voice * 2, 4, 100, voice * 3)
	_write(music, &"keys", keys)
	var lead: ChordPart = ChordPart.new()
	lead.low = 64
	var climb: Array[int] = [
		ChordPart.ROOT,
		ChordPart.THIRD,
		ChordPart.FIFTH,
		ChordPart.SEVENTH,
		ChordPart.OCTAVE,
		ChordPart.OCTAVE + ChordPart.THIRD,
		ChordPart.OCTAVE + ChordPart.FIFTH,
		ChordPart.OCTAVE + ChordPart.THIRD,
	]
	for index: int in climb.size():
		lead.add(index * 2, climb[index], 88 if index % 2 == 0 else 72, 2)
	_write(music, &"lead", lead)
	music.set_param("level", 0.22, song.track_index(&"lead"))
	music.set_param("level", 0.2, song.track_index(&"keys"))
	var kick: int = song.track_index(&"kick")
	var hat: int = song.track_index(&"hat")
	var snare: int = song.track_index(&"snare")
	for at: int in [0, 7, 10]:
		music.put_note(kick, at, Note.DRUM_PITCH, 100)
	for at: int in [4, 12]:
		music.put_note(snare, at, Note.DRUM_PITCH, 96)
	for at: int in range(0, 16, 2):
		music.put_note(hat, at, Note.DRUM_PITCH, 70 if at % 4 == 0 else 46)


## A part's notes written over a track, over the song's chords as they are.
static func _write(music: SongPlayer, id: StringName, part: ChordPart) -> void:
	music.write_notes(
		music.song.track_index(id), part.render(music.song), part.steps_in(music.song)
	)


func _build_table() -> void:
	var wood: StandardMaterial3D = Shapes.paint(Color(0.2, 0.13, 0.09), 0.0, 0.6)
	var top: MeshInstance3D = Shapes.box(TABLE, wood)
	top.position.y = TABLE_TOP - TABLE.y / 2.0
	add_child(top)
	var metal: StandardMaterial3D = Shapes.paint(GearLook.METAL, 0.0, 0.4)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			var leg: MeshInstance3D = Shapes.box(Vector3(0.04, TABLE_TOP - TABLE.y, 0.04), metal)
			leg.position = Vector3(
				x * (TABLE.x / 2.0 - 0.06), (TABLE_TOP - TABLE.y) / 2.0, z * (TABLE.z / 2.0 - 0.06)
			)
			add_child(leg)
	var deck: MeshInstance3D = Shapes.box(DECK, Shapes.paint(GearLook.DECK, 0.0, 0.5))
	deck.position.y = TABLE_TOP + DECK.y / 2.0
	add_child(deck)
	var lamp: SpotLight3D = GearLook.lamp(22.0, 1.8)
	lamp.position = Vector3(0.0, 3.2, 0.05)
	add_child(lamp)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(TABLE.x, TABLE_TOP + 0.2, TABLE.z)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position.y = shape.size.y / 2.0
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)
