class_name SynthKeyboard
extends Instrument
## The synth keyboard: an instrument standing in the room that plays and
## writes notes on the song's synth tracks (bass, keys, lead).
##
## Three octaves of keys, played with the pointer or with the computer
## keyboard laid out as a piano. Buttons choose the track, its sound and the
## octave; a chord helper makes one key a chord from the song's key; record
## writes what is played; sixteen step pads write and fix notes a step at a
## time; eight knobs page through every parameter the engine has for the
## track, with names and values on the screen. LENGTH and a bar button set
## how many bars the pattern has (`BarPager`), and a red button takes every
## note of the synth tracks away (`WipeButton`).
##
## A keyboard plays one part (`part`: the party has a keyboard for each of
## bass, keys and lead) or, made with no part, every synth track and
## switches between them on its TRACK buttons (the studio's).
##
## This class is what the parts do. The object and its lights are
## `KeyboardBody`, the screen `KeyboardScreen`, writing by steps `StepWriter`,
## the knobs `KnobPages`. Everything that plays or edits goes through its
## song player (`music`: `Music` in the party, the studio's in the studio);
## the keyboard keeps only what it is showing.
##
## Docs: "How the keyboard works" in docs/specs/03-gear-in-the-world.md.

const NAME: String = "keyboard"
## The track it is pointed at to begin with, if the song has it.
const HOME_TRACK: StringName = &"keys"
## The kinds of part: see `KeyboardBody` for where they are.
const KEY: StringName = &"key"
const STEP: StringName = &"step"
const BAR: StringName = &"bar"
const TRACK: StringName = &"track"
const SOUND: StringName = &"sound"
const OCTAVE: StringName = &"octave"
const PAGE: StringName = &"page"
const PLAY: StringName = &"play"
const RECORD: StringName = &"record"
const CLEAR: StringName = &"clear"
const CHORD: StringName = &"chord"
const LENGTH: StringName = &"length"
## Semitones from the lowest key to the one the A of the computer keyboard
## plays: the computer keyboard is the middle octave.
const TYPING_FROM: int = 12
## Ableton's piano goes on past K.
const MORE_KEYS: Dictionary[Key, int] = {KEY_O: 13, KEY_L: 14, KEY_P: 15}
const OCTAVE_SPAN: int = SongKey.NOTES_PER_OCTAVE
## Velocity per press of the velocity keys.
const KEY_VELOCITY: int = 10
## How long CLEAR waits for the second press.
const CONFIRM_MSEC: int = 2500
## How far in front of its middle (towards -Z, away from the keys) the
## player may be and still be in reach.
const FAR_SIDE: float = -0.4
## How long a note written on a step is heard for, in steps.
const PREVIEW_STEPS: int = 2
## The button each key of the computer keyboard stands for, by its action:
## a finger goes to it when the key is pressed.
const KEY_PARTS: Dictionary[StringName, String] = {
	Controls.PLAY_TOGGLE: "play",
	Controls.RECORD: "record",
	Controls.OCTAVE_DOWN: "octave:-1",
	Controls.OCTAVE_UP: "octave:1",
	Controls.VELOCITY_DOWN: "note:0",
	Controls.VELOCITY_UP: "note:0",
	Controls.LENGTH_TOGGLE: "length",
	Controls.ERASE: "clear",
	Controls.SOUND_PREV: "sound:-1",
	Controls.SOUND_NEXT: "sound:1",
	Controls.PAGE_PREV: "page:-1",
	Controls.PAGE_NEXT: "page:1",
}

## The one part it plays, by its track's id (`&"bass"`), or empty: then it
## plays every synth track and switches between them.
var fixed_part: StringName = &""
## Played live only, on the stage: REC does nothing.
var live_only: bool = false
## The track it plays, as an index into the song's tracks.
var track: int = 0
## The pitch of its lowest key: always a C.
var base: int = 36
## The chord helper: 0 off, or how many notes a key plays (3, 4, 5).
var chord: int = 0
var writer: StepWriter
var pages: KnobPages
## What is held down right now, by the pointer or the computer keyboard.
var live: LiveKeys
var body: KeyboardBody
var screen: KeyboardScreen

## Octaves each track has been moved from its home, by track index.
var _octaves: Dictionary[int, int] = {}
var _armed_until: int = 0
## What each input action does when its key goes down.
var _actions: Dictionary[StringName, Callable] = {}


## `plays` is the song player it plays: `Music` if none is given. `plays_part`
## is the one part it plays (a synth track's id: `bass`, or one of the
## stage's others, `bass_2`, `keys_3`), or empty for all of the song's own.
## Its slot takes cartridges of its part's kind, or of every kind in
## `slot_takes` if that is given (the stage's second keyboard takes any
## synth part); `slotted` false is no slot at all.
func _init(
	plays: SongPlayer = null,
	plays_part: StringName = &"",
	slotted: bool = true,
	slot_takes: Array[StringName] = []
) -> void:
	super(plays)
	fixed_part = plays_part
	writer = StepWriter.new(music)
	writer.pager.tracks = playable_tracks
	pages = KnobPages.new(music)
	live = LiveKeys.new(music)
	gear_name = NAME
	reach = 2.6
	var top: float = KeyboardBody.TOP
	var near: float = KeyboardBody.HINGE_Z + KeyboardBody.NEAR_Z
	stand_at = Vector3(0.0, 0.0, near + 0.43)
	exit_at = Vector3(0.0, 0.0, near + 0.95)
	close_view = View.new(
		Vector3(0.0, top + 0.98, 0.72), Vector3(0.0, top + 0.09, -0.02), 46.0, 1.0
	)
	room_view = View.new(Vector3(0.0, top + 0.9, 0.95), Vector3(0.0, top - 0.35, -2.5), 72.0, 0.0)
	# It starts on its part, or on the keys if the song has such a track, or
	# on its first synth.
	track = music.song.track_index(fixed_part if not fixed_part.is_empty() else HOME_TRACK)
	if not track in synth_tracks():
		track = synth_tracks()[0]
	base = _home_base()

	screen = KeyboardScreen.new(self)
	body = KeyboardBody.new(self, screen)
	add_child(body)
	var names: Array[String] = ["VELOCITY", "LENGTH", "CHANCE"]
	var dials: Array[NumberDial] = [
		NumberDial.new(
			names[0],
			Note.MIN_VELOCITY,
			Note.MAX_VELOCITY,
			func() -> int: return writer.shown_velocity(track),
			func(value: int) -> void: writer.set_velocity(track, value)
		),
		NumberDial.new(
			names[1],
			1,
			Song.MAX_STEPS,
			func() -> int: return writer.shown_length(track),
			func(value: int) -> void: writer.set_length(track, value)
		),
		NumberDial.new(
			names[2],
			1,
			Note.MAX_CHANCE,
			func() -> int: return writer.shown_chance(track),
			func(value: int) -> void: writer.set_chance(track, value)
		),
	]
	dials[0].notch = 4
	dials[2].notch = 5
	dials[2].suffix = "%"
	for index: int in dials.size():
		body.note_knobs[index].dial = dials[index]

	hands = GearHands.new(Vector3(-0.52, top, near + 0.01), Vector3(0.52, top, near + 0.01))
	hands.visible = false
	add_child(hands)
	_build_actions()
	# The slot takes its own part's cartridges, or on a keyboard that
	# switches any part's (and turns to that part).
	if not slotted:
		return
	var parts: Array[StringName] = [Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]
	if not slot_takes.is_empty():
		parts = slot_takes
	elif not fixed_part.is_empty():
		parts = [music.song.tracks[track].part_id]
	var made: GearSlot = GearSlot.new(parts)
	made.into = func() -> int: return track
	made.writes_as = func() -> StringName: return music.song.tracks[track].part_id
	add_slot(made, self, KeyboardBody.SLOT_AT, body, KeyboardBody.SLOT_LEAN)


func _ready() -> void:
	music.song_loaded.connect(_on_song_loaded)


func _process(_delta: float) -> void:
	writer.keep_inside()


# --- for the rest of the game, tests and the screenshot tool ---


## Played from the side its keys are on: from in front of it (in the
## party, the crowd's side) it is not in reach, so that a keyboard of the
## second row never takes the walk to the gear of the front row.
func in_range(spot: Vector3) -> bool:
	var mine: Vector3 = global_transform.affine_inverse() * spot
	return super(spot) and mine.z > FAR_SIDE


func prompt() -> String:
	if fixed_part.is_empty():
		return "E  play the keyboard"
	return "E  play the %s keyboard" % music.song.tracks[track].title.to_lower()


func hint() -> String:
	if slot != null and slot.naming:
		return GearSlot.NAMING_HINT
	if looking_at_room:
		return "A-K  play      Tab  back to the keys      right mouse  look      Esc  leave"
	if writer.step != StepWriter.NONE:
		return (
			"a key  write it on the step      Left Right  step      Backspace  empty the step"
			+ "      Enter  done      Esc  leave"
		)
	return (
		"A-K  play      Z X  octave      C V  velocity      Q  chord      R  record"
		+ "      Enter  write by steps      Tab  look up      Esc  leave"
	)


## The indices of the song's synth tracks, in the song's order: of the set
## its part is in (the song's own, unless it plays one of the stage's
## second ones).
func synth_tracks() -> Array[int]:
	var of_set: int = 0
	var own: int = music.song.track_index(fixed_part)
	if own >= 0:
		of_set = music.song.tracks[own].set_index
	var found: Array[int] = []
	for index: int in music.song.set_tracks(of_set):
		if not music.song.tracks[index].is_drum():
			found.append(index)
	return found


## The tracks it can play: its own part's, or every synth track.
func playable_tracks() -> Array[int]:
	if fixed_part.is_empty():
		return synth_tracks()
	var own: Array[int] = [track]
	return own


## The red button empties what the keyboard plays: its own part, or (on a
## keyboard that switches) every synth track, not only the one being played.
func wipes() -> Array[int]:
	return playable_tracks()


## Point the keyboard at a track of the song, by its index there.
func choose_track(index: int) -> void:
	if index == track or not index in synth_tracks():
		return
	if not fixed_part.is_empty():
		return
	_let_go()
	track = index
	base = _home_base()


## Move every key up or down by octaves.
func shift_octave(by: int) -> void:
	var lowest: int = -_home() / OCTAVE_SPAN
	var highest: int = (Note.MAX_PITCH + 1 - KeyboardBody.KEY_COUNT - _home()) / OCTAVE_SPAN
	_let_go()
	_octaves[track] = clampi(_octaves.get(track, 0) + by, lowest, highest)
	base = _home_base()


## The id of the key that plays a pitch right now, or "" if it is off the
## ends of the keyboard.
func key_id(pitch: int) -> String:
	var index: int = pitch - base
	return "key:%d" % index if index >= 0 and index < KeyboardBody.KEY_COUNT else ""


## The letter of the computer keyboard printed on a key, or "": the keys are
## counted from the lowest.
func letter_for(key_index: int) -> String:
	var semitone: int = key_index - TYPING_FROM
	var found: Variant = LiveKeys.SEMITONES.find_key(semitone)
	if found == null:
		found = MORE_KEYS.find_key(semitone)
	return OS.get_keycode_string(found) if found != null else ""


## Whether CLEAR is waiting for its second press.
func is_armed() -> bool:
	return Time.get_ticks_msec() < _armed_until


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.kind != CLEAR:
		_armed_until = 0
	match pressed.kind:
		KEY:
			_key_down(POINTER, base + pressed.index)
		STEP:
			_choose_step(writer.bar() * Song.STEPS_PER_BAR + pressed.index)
		BAR:
			writer.hold_bar(pressed.index)
		TRACK:
			choose_track(playable_tracks()[pressed.index])
		SOUND:
			_step_sound(pressed.index)
		OCTAVE:
			shift_octave(pressed.index)
		PAGE:
			pages.turn(track, pressed.index)
		PLAY:
			music.set_playing(not music.playing)
		RECORD:
			_toggle_record()
		CLEAR:
			_clear()
		CHORD:
			chord = 0 if chord == pressed.index else pressed.index
		LENGTH:
			writer.pager.toggle_length()
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind in [SOUND, OCTAVE, PAGE, CLEAR]:
		button.flash(0.6)


func _release(released: GearPart) -> void:
	if released.kind == KEY:
		live.stop(POINTER)


## A finger slides from key to key.
func _slides(from: GearPart, onto: GearPart) -> bool:
	return from.kind == KEY and onto.kind == KEY


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key != null and _play_from_typing(key):
		return true
	# With LENGTH lit the number keys are bars, not tracks.
	if writer.pager.length_key(event):
		return true
	for index: int in mini(Controls.TRACKS.size(), playable_tracks().size()):
		if event.is_action_pressed(Controls.TRACKS[index]):
			choose_track(playable_tracks()[index])
			poke(part("track:%d" % index))
			return true
	for action: StringName in _actions:
		if event.is_action_pressed(action, action in Controls.REPEATING):
			_actions[action].call()
			poke(part(_part_for(action)))
			return true
	return false


## The id of the button a key stands for right now, by its action, or "".
func _part_for(action: StringName) -> String:
	if action == Controls.CHORD_NEXT:
		# The chord's own button, or the last one, which the key turns off.
		return "chord:%d" % (chord if chord > 0 else SongKey.NINTH)
	if action in [Controls.STEP_WRITE, Controls.STEP_PREV, Controls.STEP_NEXT]:
		if writer.step == StepWriter.NONE:
			return ""
		return "step:%d" % (writer.step % Song.STEPS_PER_BAR)
	return KEY_PARTS.get(action, "")


## A cartridge for another part, on a keyboard that switches: it turns to
## that part, which the cartridge then pours into.
func _cartridge_in(thing: CartridgeThing) -> void:
	if fixed_part.is_empty() and thing.cartridge != null:
		choose_track(music.song.track_index(thing.cartridge.kind))


func _focus_changed() -> void:
	if not focused:
		_let_go()
		writer.stop()
		writer.pager.sets_length = false


# --- playing ---


## The computer keyboard as a piano. Returns true if the key is one of the
## piano's, whether or not it played anything.
func _play_from_typing(key: InputEventKey) -> bool:
	var code: Key = key.physical_keycode
	var semitone: int = LiveKeys.SEMITONES.get(code, MORE_KEYS.get(code, -1))
	if semitone < 0 or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if key.pressed and not key.echo:
		_key_down(code, base + TYPING_FROM + semitone)
	elif not key.pressed:
		live.stop(code)
		let_go(code)
	return true


## A key goes down, under the pointer or a finger of the computer keyboard
## (`what` says which, so it can be let go again). Live, it sounds until it
## comes up, and is recorded if record is on. With a step chosen it is
## written on the step instead, or taken off it.
##
## Either way every key it stands for is down for as long as it is held: one
## key, or with the chord helper on each key of the chord, a finger on each.
func _key_down(what: Variant, pitch: int) -> void:
	if pitch > Note.MAX_PITCH:
		return
	var pitches: PackedInt32Array = PackedInt32Array([pitch])
	if chord > 0:
		pitches = music.song.key.chord(pitch, chord)
	var keys: Array[GearPart] = []
	for each: int in pitches:
		var key: GearPart = part(key_id(each))
		if key != null:
			keys.append(key)
	hold(what, keys)
	if writer.step == StepWriter.NONE:
		live.start(what, track, pitch, writer.velocity, chord)
		return
	writer.toggle(track, pitches)
	for each: int in pitches:
		music.preview_note(track, each, writer.velocity, PREVIEW_STEPS)


func _let_go() -> void:
	live.release_all()
	let_go_of_everything()


# --- the buttons ---


func _build_actions() -> void:
	_actions = {
		Controls.PLAY_TOGGLE: func() -> void: music.set_playing(not music.playing),
		Controls.RECORD: _toggle_record,
		Controls.OCTAVE_DOWN: shift_octave.bind(-1),
		Controls.OCTAVE_UP: shift_octave.bind(1),
		Controls.VELOCITY_DOWN:
		func() -> void: writer.set_velocity(track, writer.shown_velocity(track) - KEY_VELOCITY),
		Controls.VELOCITY_UP:
		func() -> void: writer.set_velocity(track, writer.shown_velocity(track) + KEY_VELOCITY),
		Controls.CHORD_NEXT: _next_chord,
		Controls.STEP_WRITE: _toggle_writing,
		Controls.STEP_PREV: _move_step.bind(-1),
		Controls.STEP_NEXT: _move_step.bind(1),
		Controls.LENGTH_TOGGLE: writer.pager.toggle_length,
		Controls.ERASE: _clear,
		Controls.SOUND_PREV: _step_sound.bind(-1),
		Controls.SOUND_NEXT: _step_sound.bind(1),
		Controls.PAGE_PREV: func() -> void: pages.turn(track, -1),
		Controls.PAGE_NEXT: func() -> void: pages.turn(track, 1),
	}


## REC, but not on the stage: played live only there.
func _toggle_record() -> void:
	if not live_only:
		music.recording = not music.recording


## Off, triad, seventh, ninth, and round again.
func _next_chord() -> void:
	chord = 0 if chord == SongKey.NINTH else maxi(chord + 1, SongKey.TRIAD)


## A step pad: choose the step and hear what is on it, or let go of it.
func _choose_step(at: int) -> void:
	_let_go()
	if writer.choose(at):
		_hear_step()


func _toggle_writing() -> void:
	_let_go()
	if writer.step == StepWriter.NONE:
		writer.move(0)
		_hear_step()
	else:
		writer.stop()


func _move_step(by: int) -> void:
	_let_go()
	writer.move(by)
	_hear_step()


## Sound what is written on the chosen step, unless the loop is there to do
## it.
func _hear_step() -> void:
	if music.playing:
		return
	for note: Note in writer.notes(track):
		music.preview_note(track, note.pitch, note.velocity, PREVIEW_STEPS)


## CLEAR: empty the chosen step. With none chosen, empty the whole track,
## on a second press.
func _clear() -> void:
	if writer.step != StepWriter.NONE:
		writer.clear(track)
	elif is_armed():
		_armed_until = 0
		music.clear_track(track)
	else:
		_armed_until = Time.get_ticks_msec() + CONFIRM_MSEC


## Give the track the previous or next sound that fits it, and play it if
## the loop is not there to show it off.
func _step_sound(direction: int) -> void:
	var mine: Track = music.song.tracks[track]
	var library: Array[Patch] = Patch.library(mine.kind)
	if library.is_empty():
		return
	var current: int = -1
	for index: int in library.size():
		if library[index].name == mine.patch:
			current = index
	if current < 0 and direction < 0:
		current = 0
	music.apply_patch(track, library[posmod(current + direction, library.size())])
	if not music.playing:
		var pitch: int = base + TYPING_FROM
		music.preview_note(track, pitch, writer.velocity, Song.STEPS_PER_BEAT)


# --- housekeeping ---


## The track's home C, where the computer keyboard starts when no octave has
## been asked for.
func _home() -> int:
	var home: int = music.song.tracks[track].home_pitch - TYPING_FROM
	return clampi(home - posmod(home, OCTAVE_SPAN), 0, Note.MAX_PITCH)


func _home_base() -> int:
	return _home() + _octaves.get(track, 0) * OCTAVE_SPAN


func _on_song_loaded() -> void:
	_let_go()
	writer.stop()
	writer.pager.sets_length = false
	_armed_until = 0
	if not fixed_part.is_empty() and music.song.track_index(fixed_part) >= 0:
		track = music.song.track_index(fixed_part)
	if not track in synth_tracks():
		track = synth_tracks()[0]
	base = _home_base()
