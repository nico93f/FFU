class_name SynthKeyboard
extends Instrument
## The synth keyboard, a synthesizer: an instrument standing in the room
## that plays and writes the notes of one synth track of the song.
##
## Three octaves of keys, played with the pointer or with the computer
## keyboard laid out as a piano. Buttons choose its sound and the octave; a
## chord helper makes one key a chord from the song's key; its own REC
## writes what is played on it; sixteen step pads write and fix notes a step
## at a time; eight knobs page through every parameter the engine has for
## the track, with names and values on the screen. LENGTH and a bar button
## set how many bars its loop has, one to eight (`BarPager`), and a red
## button takes every note of its track away (`WipeButton`).
##
## A synthesizer has no fixed role: its sound makes it a bass, keys or a lead
## (iteration 15, package A). Each plays one track (`fixed_part`): the
## party's stand has a keyboard on each of bass, keys and lead and of the
## other sets' (`keys_3`...), the studio three synthesizers named on their
## bodies (`title`: SYNTH 1 on the bass track, SYNTH 2 on the keys, SYNTH 3
## on the lead). Its slot takes any synth cartridge, which pours into its
## track; the cartridge keeps its label (bass, keys or lead) for the shelf.
## Its REC, LENGTH and red button are its track's alone.
##
## Its piano roll (iteration 15, package C): a click on its screen, or N,
## and a big touchscreen rises out of its back as the camera leans in to it
## (`RollStand`): its track's loop, every note drawn, moved, stretched,
## deleted, copied and pasted with the pointer, as in Ableton (`PianoRoll`,
## drawn by `RollScreen`); Esc, N or BACK TO KEYS, and it sinks again.
## The keys, the step pads and REC go on writing the same notes.
##
## The same screen has two more pages (iteration 15, package D: `BigScreen`,
## its tabs along its top): SOUNDS (M, or a click on the sound's name on the
## small screen), its sounds by family, each heard as the pointer passes and
## taken with a click (`SoundBrowser`); SHAPE (I, or a click on the knobs'
## row of the small screen), every knob of the sound as a synthesizer lays
## them out, with pictures of what they do (`SynthShape`); and from either
## the sound saved as the player's own (`SoundSaver`).
##
## This class is what the parts do. The object and its lights are
## `KeyboardBody`, the screen `KeyboardScreen`, writing by steps `StepWriter`,
## the knobs `KnobPages`. Everything that plays or edits goes through its
## song player (`music`: `Music` in the party, the studio's in the studio);
## the keyboard keeps only what it is showing.
##
## Docs: "How the keyboard works" in docs/specs/03-gear-in-the-world.md, and
## "As built by package C" in docs/specs/19-real-instruments-easy-inputs.md.

const NAME: String = "keyboard"
## The track it plays unless told.
const HOME_TRACK: StringName = &"keys"
## The cartridges its slot takes: any synth part.
const SYNTH_PARTS: Array[StringName] = [Cartridge.BASS, Cartridge.KEYS, Cartridge.LEAD]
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
## The small screen: a click on it opens the piano roll; on the sound's name
## along its top, the SOUNDS page; on the knobs' row along its foot, SHAPE.
const SCREEN_ID: String = "screen"
const SCREEN_SOUNDS_ID: String = "screen_sounds"
const SCREEN_SHAPE_ID: String = "screen_shape"
## The page each key brings up (and takes down again).
const PAGE_KEYS: Dictionary[StringName, int] = {
	Controls.PIANO_ROLL: BigLayout.Page.NOTES,
	Controls.SOUNDS_PAGE: BigLayout.Page.SOUNDS,
	Controls.SHAPE_PAGE: BigLayout.Page.SHAPE,
}
## The ids of points on the piano roll's screen that are not parts, for the
## tools and tests (`PianoRoll.point`): `cell:0:60`, `end:0:60`,
## `vel:4@90`, `pitch:60`, `ruler:2`.
const ROLL_POINTS: Array[String] = ["cell", "end", "vel", "pitch", "ruler"]
## A pixel of the big screen's picture, whatever page is up: `pixel:X:Y`.
const PIXEL_POINT: String = "pixel"
## How far the camera is from the piano roll's screen, in metres; how far
## above its middle it looks (so that the screen sits a little low in the
## picture, clear of the line of hints); where the hands wait, just out of
## the picture either side of it (out from its middle, down, and towards
## the player), so that an arm reaches in from the side; and how far behind
## them, towards the player, the shoulders are.
const ROLL_DISTANCE: float = 0.98
const ROLL_LOOK_UP: float = 0.035
const ROLL_HANDS: Vector3 = Vector3(1.0, -0.1, 0.24)
const ROLL_SHOULDERS: float = 0.3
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

## The one part it plays, by its track's id (`&"bass"`, `&"keys_3"`).
var fixed_part: StringName = HOME_TRACK
## What it is called on its body and its screen ("SYNTH 1"), or empty: then
## its track's title is shown (the stage's keyboards).
var title: String = ""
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
## Its piano roll, the big screen it is on, and what that screen shows: its
## pages (`big`: the roll's, the sounds', the knobs'), its picture
## (`big_face`) and the roll's in it.
var roll: PianoRoll
var stand: RollStand
var roll_face: RollScreen
var big: BigScreen
var big_face: BigFace

## Octaves each track has been moved from its home, by track index.
var _octaves: Dictionary[int, int] = {}
var _armed_until: int = 0
## What each input action does when its key goes down.
var _actions: Dictionary[StringName, Callable] = {}
## The close view of the keys and of the piano roll, and the hands of each
## (at the keys' near edge, or waiting either side of the big screen).
var _keys_view: View
var _roll_view: View
var _keys_hands: GearHands
var _roll_hands: GearHands
## Where the pointer last was on the game's screen, and whether Alt is
## down (as its own key left it, or as a mouse event says); whether the
## press being made is a double click.
var _mouse_at: Vector2 = Vector2.INF
var _alt: bool = false
var _alt_key: bool = false
var _double: bool = false


## `plays` is the song player it plays: `Music` if none is given. `plays_part`
## is the one track it plays (a synth track's id: `bass`, or one of the
## stage's others, `bass_2`, `keys_3`). `named` is what its body and screen
## call it ("SYNTH 1"), or empty for its track's title. Its slot takes any
## synth cartridge; `slotted` false is no slot at all.
func _init(
	plays: SongPlayer = null,
	plays_part: StringName = HOME_TRACK,
	slotted: bool = true,
	named: String = ""
) -> void:
	super(plays)
	fixed_part = plays_part if not plays_part.is_empty() else HOME_TRACK
	title = named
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
	track = _own_track()
	base = _home_base()

	screen = KeyboardScreen.new(self)
	body = KeyboardBody.new(self, screen)
	add_child(body)
	face = _face()
	close_view = face.view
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

	_keys_hands = GearHands.new(Vector3(-0.52, top, near + 0.01), Vector3(0.52, top, near + 0.01))
	hands = _keys_hands
	_build_roll()
	for pair: GearHands in [_keys_hands, _roll_hands]:
		pair.visible = false
		add_child(pair)
	_build_actions()
	if not slotted:
		return
	# Any synth part goes in (decision 12 of iteration 15), into its track; an
	# empty one is written as its track's part. Lit in its track's colour.
	var made: GearSlot = GearSlot.new(SYNTH_PARTS)
	made.into = func() -> int: return track
	made.writes_as = func() -> StringName: return music.song.tracks[track].part_id
	made.tint = music.song.tracks[track].color
	add_slot(made, self, KeyboardBody.SLOT_AT, body, KeyboardBody.SLOT_LEAN)
	made.poured.connect(_on_poured)


func _ready() -> void:
	music.song_loaded.connect(_on_song_loaded)
	# A screenshot run or a clip keeps the sounds it saves out of the
	# player's own folder, as it does their cartridges.
	if DevCapture.active and Patch.user_dir == Patch.USER_DIR:
		Patch.user_dir = Patch.LOOKING_DIR
	# (Entering the tree switched it on.)
	_roll_hands.set_process(false)


func _process(delta: float) -> void:
	writer.keep_inside()
	if stand.rise > 0.0:
		stand.light(music.song.tracks[track].color, 0.4 + music.track_level(track) * 3.0)
	big.update(delta)
	if not roll.open:
		return
	roll.update()
	if focused and roll.gesture == PianoRoll.Gesture.NONE and _mouse_at != Vector2.INF:
		roll.pointer = _pixel()


func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	var key: InputEventKey = event as InputEventKey
	if key != null and key.physical_keycode == KEY_ALT:
		_alt_key = key.pressed
	if focused and mouse != null:
		_mouse_at = mouse.position
	_alt = _alt_key or (mouse != null and mouse.alt_pressed)
	if focused and roll.open and not looking_at_room and _right_button(event):
		get_viewport().set_input_as_handled()
		return
	super(event)


# --- for the rest of the game, tests and the screenshot tool ---


## Played from the side its keys are on: from in front of it (in the
## party, the crowd's side) it is not in reach, so that a keyboard of the
## second row never takes the walk to the gear of the front row.
func in_range(spot: Vector3) -> bool:
	var mine: Vector3 = global_transform.affine_inverse() * spot
	return super(spot) and mine.z > FAR_SIDE


func prompt() -> String:
	if not title.is_empty():
		return "E  play %s" % title
	return "E  play the %s keyboard" % music.song.tracks[track].title.to_lower()


## What it is called: its name, or its track's title.
func called() -> String:
	return title if not title.is_empty() else music.song.tracks[track].title.to_upper()


func hint() -> String:
	if slot != null and slot.naming:
		return GearSlot.NAMING_HINT
	# A name typed, the room looked at, a page of the big screen up.
	var screen: String = big.hint()
	if not screen.is_empty():
		return screen
	if writer.step != StepWriter.NONE:
		return (
			"a key  write it on the step      Left Right  step      Backspace  empty the step"
			+ "      Enter  done      Esc  leave"
		)
	return (
		"A-K  play      Z X  octave      C V  velocity      Q  chord      R  record"
		+ "      Enter  by steps      N M I  piano roll, sounds, shape"
		+ "      Tab  look up      Esc  leave"
	)


## The tracks it plays, as indices into the song's: its one track. What its
## LENGTH, red button, REC, MUTE and SOLO act on.
func playable_tracks() -> Array[int]:
	var own: Array[int] = [track]
	return own


## The red button empties its track, and no other.
func wipes() -> Array[int]:
	return playable_tracks()


func wipe_question() -> String:
	return "WIPE %s?" % called()


## Whether its own REC is on (the song player's REC for every track counts
## too, as notes played here are written then).
func is_recording() -> bool:
	return music.records(track)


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


## The piano roll up (its screen rises, the camera leans in to it, the hands
## wait either side of it) or down again.
func show_roll(on: bool) -> void:
	show_page(BigLayout.Page.NOTES if on else BigLayout.Page.KEYS)


## The big screen up on a page (`BigLayout.Page`: NOTES, SOUNDS, SHAPE), or
## down (`KEYS`): from one page to another it stays up, the camera where it
## is.
func show_page(wanted: int) -> void:
	if wanted == big.page:
		return
	big.show(wanted)
	var up: bool = wanted != BigLayout.Page.KEYS
	stand.open(up)
	for id: String in [SCREEN_ID, SCREEN_SOUNDS_ID, SCREEN_SHAPE_ID]:
		part(id).visible = not up
	release()
	_hover(null)
	close_view = _roll_view if up else _keys_view
	show_room(false)


## The view of the room, or back; the hands go with the view: either side of
## the big screen while it is looked at, at the keys otherwise.
func show_room(on: bool) -> void:
	super(on)
	var up: bool = big != null and big.page != BigLayout.Page.KEYS
	var other: GearHands = _roll_hands if up and not on else _keys_hands
	if other == hands:
		return
	hands.lift_all()
	hands.appear(false)
	hands = other
	hands.appear(focused)


## Where a part is on the screen, as for any instrument; and on the piano
## roll's screen a point that is no part (`ROLL_POINTS`: `cell:0:60` is the
## middle of the cell of the loop's first step at middle C, `end:0:60` the
## end of the note that starts there; `PianoRoll.point`); and on any page
## of the big screen a pixel of its picture (`pixel:335:400`, for a drag on
## a knob or the filter's curve in a clip: iteration 15, package D).
func point_of(id: String) -> Vector2:
	var kind: String = id.get_slice(":", 0).get_slice("@", 0)
	var pixel: Vector2 = Vector2.INF
	if kind == PIXEL_POINT and big.page != BigLayout.Page.KEYS:
		pixel = Vector2(id.get_slice(":", 1).to_float(), id.get_slice(":", 2).to_float())
	elif kind in ROLL_POINTS and roll.open:
		pixel = roll.point(id)
	else:
		return super(id)
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null or pixel == Vector2.INF:
		return Vector2.INF
	var at: Vector3 = stand.point_at(pixel)
	return Vector2.INF if camera.is_position_behind(at) else camera.unproject_position(at)


## A double click on the piano roll's notes deletes one.
func press(pressed: GearPart, double_click: bool = false) -> void:
	_double = double_click
	super(pressed, double_click)
	_double = false


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.kind != CLEAR:
		_armed_until = 0
	if _on_roll(pressed):
		var at: Vector2 = _pixel()
		_follow(pressed, at)
		roll.press(pressed.id, at, shift, _alt, _double)
		return
	if stand.page_of(pressed) >= 0:
		var on: Vector2 = _pixel()
		_follow(pressed, on)
		big.press(pressed, on, _mouse_at, shift, _double)
		return
	match pressed.id:
		SCREEN_ID:
			show_roll(true)
			return
		SCREEN_SOUNDS_ID:
			show_page(BigLayout.Page.SOUNDS)
			return
		SCREEN_SHAPE_ID:
			show_page(BigLayout.Page.SHAPE)
			return
	match pressed.kind:
		KEY:
			_key_down(POINTER, base + pressed.index)
		STEP:
			_choose_step(writer.bar() * Song.STEPS_PER_BAR + pressed.index)
		BAR:
			writer.hold_bar(pressed.index)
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
	elif _on_roll(released):
		roll.release()
	elif stand.page_of(released) >= 0:
		big.release()


## A finger slides from key to key.
func _slides(from: GearPart, onto: GearPart) -> bool:
	return from.kind == KEY and onto.kind == KEY


## On the piano roll's screen the pointer works where it is (a note moved,
## a box, a lane painted), whatever part it wanders over.
func _drag(held: GearPart, _by: Vector2, fine: bool) -> bool:
	if stand.page_of(held) > BigLayout.Page.NOTES:
		return big.drag(_pixel(), _mouse_at, fine)
	if not _on_roll(held):
		return false
	var at: Vector2 = _pixel()
	_follow(held, at)
	roll.drag(at, ctrl, _alt)
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if stand.page_of(over) > BigLayout.Page.NOTES:
		if not big.wheel(over, notches, fine):
			super(over, notches, fine)
		return
	if not _on_roll(over) or not roll.wheel(over.id, _pixel(), notches, shift):
		super(over, notches, fine)


## For the line under the hint: a key by its note, a button by how it
## stands (`KeyboardNames`). Nothing on the big screen's pages, which say
## what is under the pointer on a line of their own.
func _names(on: GearPart) -> String:
	if stand.page_of(on) > BigLayout.Page.KEYS:
		return ""
	var said: String = KeyboardNames.of(self, on)
	return said if not said.is_empty() else super(on)


## While a sound's name is typed (SAVE AS MINE) every key is the name's,
## as while a cartridge's is.
func _name_key(event: InputEvent) -> bool:
	return super(event) or big.type_key(event)


func _key(event: InputEvent) -> bool:
	if _page_key(event) or big.key(event) or (roll.open and roll.key(event)):
		return true
	var key: InputEventKey = event as InputEventKey
	if key != null and _play_from_typing(key):
		return true
	# With LENGTH lit the number keys are bars.
	if writer.pager.length_key(event):
		poke(part(BarPager.LENGTH_ID))
		return true
	for action: StringName in _actions:
		if event.is_action_pressed(action, action in Controls.REPEATING):
			_actions[action].call()
			poke(part(_part_for(action)))
			return true
	return false


## N, M, I: a page of the big screen up, or down again, or from one page to
## another. Returns whether the key was one of them.
func _page_key(event: InputEvent) -> bool:
	for action: StringName in PAGE_KEYS:
		if (
			event.is_action_pressed(action)
			and (big.page != BigLayout.Page.KEYS or not looking_at_room)
		):
			var wanted: int = PAGE_KEYS[action]
			show_page(BigLayout.Page.KEYS if big.page == wanted else wanted)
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


## A cartridge has poured in: if its notes are off the ends of the keys (a
## lead's poured into a synthesizer on the bass track), the keys move by
## octaves to where they are.
func _on_poured(_cartridge: Cartridge, _bar: int) -> void:
	var notes: Array[Note] = music.song.tracks[track].notes
	if notes.is_empty():
		return
	var lowest: int = Note.MAX_PITCH
	var highest: int = 0
	for note: Note in notes:
		lowest = mini(lowest, note.pitch)
		highest = maxi(highest, note.pitch)
	var top: int = base + KeyboardBody.KEY_COUNT - 1
	if lowest >= base and highest <= top:
		return
	var middle: int = (lowest + highest) / 2 - KeyboardBody.KEY_COUNT / 2
	shift_octave(roundi((middle - base) / float(OCTAVE_SPAN)))


func _focus_changed() -> void:
	if not focused:
		_let_go()
		writer.stop()
		writer.pager.sets_length = false
		show_roll(false)
		_mouse_at = Vector2.INF
		_alt_key = false
		roll.pointer = Vector2.INF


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


## REC, its own track's (`SongPlayer.arm`), but not on the stage: played
## live only there.
func _toggle_record() -> void:
	if not live_only:
		music.arm(playable_tracks(), not music.armed.has(track))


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


# --- the piano roll ---


## Its face, as the camera frames it (iteration 17, package C): square to the
## panel, the keys below it leaning 15 degrees away and the screen over it
## 26; and its sections, moved in on.
func _face() -> GearFace:
	var made: GearFace = GearFace.new(self, body.panel, [body])
	made.section("THE CARTRIDGE", ["write", GearFace.SLOT])
	made.section(
		"THIS TRACK", ["track:", "sound:", "octave:", "page:", "wipe", "all_mute", "all_solo"]
	)
	made.section("THE KNOBS", ["knob:", SCREEN_ID, SCREEN_SOUNDS_ID, SCREEN_SHAPE_ID])
	made.section("PLAYING", ["play", "record", "clear", "chord:", "note:"])
	made.section("STEPS AND BARS", ["step:", "bar:", BarPager.LENGTH_ID])
	return made.section("THE KEYS", ["key:"])


## The big screen, its pages and their spots, its view and its hands.
func _build_roll() -> void:
	roll = PianoRoll.new(self)
	roll_face = RollScreen.new(self)
	big = BigScreen.new(self)
	big_face = BigFace.new(self, roll_face)
	stand = RollStand.new(big_face)
	add_child(stand)
	if not title.is_empty():
		stand.name_back(title, music.song.tracks[track].color.lerp(Color.WHITE, 0.25))
	big.build(stand)
	# Square on to the screen, near enough that it nearly fills the picture.
	var middle: Vector3 = RollStand.middle()
	var facing: Vector3 = RollStand.facing()
	_keys_view = close_view
	var lifted: Vector3 = middle + Vector3.UP * ROLL_LOOK_UP
	_roll_view = View.new(lifted + facing * ROLL_DISTANCE, lifted - facing * 0.02, 50.0, 1.0)
	var beside: Vector3 = middle + ROLL_HANDS
	_roll_hands = GearHands.new(beside * Vector3(-1.0, 1.0, 1.0), beside, ROLL_SHOULDERS)


## Whether a part is on the piano roll's page of the big screen.
func _on_roll(found: GearPart) -> bool:
	return stand.page_of(found) == BigLayout.Page.NOTES


## Where the pointer is on the piano roll's picture, in its pixels.
func _pixel() -> Vector2:
	if _mouse_at == Vector2.INF:
		return Vector2.INF
	return stand.pixel_at(get_viewport().get_camera_3d(), _mouse_at)


## The finger on a spot of the big screen goes where the pointer is on it.
func _follow(spot: GearPart, at: Vector2) -> void:
	if at != Vector2.INF:
		spot.touch = spot.to_local(stand.point_at(at))


## The right button on the piano roll: on a note it deletes it, and held,
## every note it passes; elsewhere it looks round, as it does at every
## instrument. Returns whether the event was the roll's.
func _right_button(event: InputEvent) -> bool:
	var button: InputEventMouseButton = event as InputEventMouseButton
	var motion: InputEventMouseMotion = event as InputEventMouseMotion
	if button != null and button.button_index == MOUSE_BUTTON_RIGHT:
		if button.pressed:
			var at: Vector2 = _pixel()
			if at == Vector2.INF or not roll.right_press(at):
				return false
			var spot: GearPart = part(RollLayout.NOTES_ID)
			_follow(spot, at)
			hold(MOUSE_BUTTON_RIGHT, [spot])
			return true
		if roll.gesture == PianoRoll.Gesture.ERASE:
			roll.right_release()
			let_go(MOUSE_BUTTON_RIGHT)
			return true
		return false
	if motion != null and roll.gesture == PianoRoll.Gesture.ERASE:
		var at: Vector2 = _pixel()
		_follow(part(RollLayout.NOTES_ID), at)
		roll.right_drag(at)
		return true
	return false


# --- housekeeping ---


## The track's home C, where the computer keyboard starts when no octave has
## been asked for.
func _home() -> int:
	var home: int = music.song.tracks[track].home_pitch - TYPING_FROM
	return clampi(home - posmod(home, OCTAVE_SPAN), 0, Note.MAX_PITCH)


func _home_base() -> int:
	return _home() + _octaves.get(track, 0) * OCTAVE_SPAN


func _on_song_loaded() -> void:
	# The song loaded gave the engine its own sounds: nothing heard over them.
	big.sounds.stop_hearing()
	_let_go()
	writer.stop()
	writer.pager.sets_length = false
	_armed_until = 0
	track = _own_track()
	base = _home_base()


## The index of the track it plays in the song.
func _own_track() -> int:
	var found: int = music.song.track_index(fixed_part)
	return found if found >= 0 else music.song.track_index(HOME_TRACK)
