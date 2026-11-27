class_name Lug
extends Instrument
## The Lug: a bass box with one big knob and eight pads that always fit the
## chord. It plays the bass track of the song player it was made with (the
## studio's), and everything it writes follows the chords (a `ChordPart`,
## written through `SongPlayer.set_part`): the song's progression, from the
## laptop, or chords of its own, on its CHORD PROGRESSION part.
##
## - THE KNOB, the size of a dinner plate: from SUB through ROUND, PLUCK and
##   RUBBER to GROWL, about fifteen of the engine's knobs at once along one
##   path that sounds good everywhere (`LugPath`). Dragged (up or right is
##   towards GROWL), the wheel, or `[` and `]`. A hand closes round it and
##   its arm winds up as it turns (`LugHands`).
## - GROOVE (1 to 4): HOLD, BOUNCE, WALK, OFFBEAT: a bar written for you
##   from the chords (`LugGrooves`), played on each chord of the loop.
## - Eight note pads (A to K): the chord's notes from low to high, the root
##   (HOME) brightest, and two that lead into the next chord. A tap plays the
##   pad's note over the chord heard now. With REC on and the loop running,
##   it is written into the bass on the nearest step, in place of what was
##   there (keeping its length): tap pads over a groove to change its notes,
##   or over nothing to write a line of your own.
## - PUMP (P): the bass ducks under the kick (the engine's duck); the whole
##   box bounces a little on the kick while it is on.
## - OCTAVE (Z X): the bass's register, an octave down or up.
## - PLAY (Space), REC (R): the studio's, as on every instrument.
## - The red button (0, twice): the bass goes, and the groove with it.
##
## What the Lug shows it reads from the song player: the knob is read back
## from the bass's sound when a song is loaded, the groove and the octave from
## the bass's part. It keeps only what is on its way (a pad recorded, waiting
## for its step to be heard).
##
## Docs: "As built by package F" in docs/specs/08-easy-instruments.md.

const NAME: String = "lug"
## The kinds of part: see `LugBody` for where they are.
const KNOB: String = "knob"
const GROOVE: StringName = &"groove"
const PAD: StringName = &"pad"
const OCTAVE: StringName = &"octave"
const PUMP: StringName = &"pump"
const PLAY: StringName = &"play"
const RECORD: StringName = &"record"
## The duck PUMP puts on the bass.
const PUMP_DUCK: float = 0.6
## How far the knob turns for a pixel of drag, for a notch of the wheel, and
## for a press of `[` or `]`, as parts of the whole way.
const KNOB_DRAG: float = 0.004
const WHEEL_TRAVEL: float = 0.025
const KEY_TRAVEL: float = 0.05
## The keys of the computer keyboard that play the pads, by pad.
const PAD_KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K]
## How long a tapped pad sounds, in steps.
const TAP_STEPS: int = 2

## The bass track, as an index into the song's tracks.
var track: int = 0
## Where the knob stands, 0 (SUB) to 1 (GROWL).
var knob: float = LugPath.HOME
## The octave the bass is written in, -1 to 1, from where the key puts it
## (`LugGrooves.low_for`).
var octave: int = 0
## When the knob was last turned (`Time.get_ticks_msec`), for the screen.
var knob_turned_at: int = -100000
var body: LugBody
var screen: LugScreen
## Its CHORD PROGRESSION part.
var strip: GearProgression

## Pads recorded and waiting for their step to be heard before they are
## written: each `[step, pad, the track's step when it was pressed]`.
var _waiting: Array[Vector3i] = []
## Whether the bass's sound is the knob's, and which groove it plays, as last
## worked out, and whether they have to be worked out again: they are asked
## every frame, and change only with the song.
var _mine: bool = false
var _mine_stale: bool = true
var _groove: int = -1
var _groove_stale: bool = true


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 2.4
	track = music.song.track_index(&"bass")
	screen = LugScreen.new(self)
	body = LugBody.new(self, screen)
	add_child(body)
	var near: Vector3 = body.near_edge()
	stand_at = Vector3(0.0, 0.0, near.z + 0.42)
	# Put down on the room's side: behind the back row the player would be
	# shut in between the instruments and the wall.
	exit_at = Vector3(0.0, 0.0, Studio.BACK_ROW_EXIT)
	var top: float = LugBody.FACE_Y
	close_view = View.new(Vector3(0.0, top + 1.0, 0.98), Vector3(0.0, top - 0.05, -0.02), 48.0, 1.0)
	room_view = View.new(Vector3(0.0, top + 0.85, 1.0), Vector3(0.0, top + 0.3, -2.5), 70.0, 0.0)
	var rests: Array[Vector3] = body.hand_rests()
	var made: LugHands = LugHands.new(rests[0], rests[1])
	made.knob = body.knob
	hands = made
	hands.visible = false
	add_child(hands)
	strip = GearProgression.new(track)
	strip.attach(
		self, body.face, Vector3(LugBody.STRIP_AT.x, 0.0, LugBody.STRIP_AT.y), LugBody.STRIP_LEAN
	)
	body.flat_shadows()


func _ready() -> void:
	music.song_loaded.connect(_read_song)
	music.step_started.connect(_on_step)
	music.chords_changed.connect(_keep_register)
	music.song_changed.connect(func() -> void: _mine_stale = true)
	music.part_changed.connect(func(_changed: int) -> void: _groove_stale = true)
	_read_song()


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  play the Lug"


func hint() -> String:
	if looking_at_room:
		return "A-K  pads      Tab  back to the Lug      right mouse  look      E  leave"
	return (
		"drag the knob or [ ]  sound      1-4  groove      A-K  pads      R  record over a groove"
		+ "      P  pump      Z X  octave      Space  play      E  leave"
	)


## The red button takes the bass away, and the groove with it.
func wipes() -> Array[int]:
	return [track]


## Turn the knob by a part of its whole way (towards GROWL for a positive
## number): the bass gets the sound at that point of the path at once.
func turn_knob(by: float) -> void:
	set_knob(knob + by)


## Put the knob at a point of its path, 0 (SUB) to 1 (GROWL).
func set_knob(at: float) -> void:
	knob = clampf(at, 0.0, 1.0)
	knob_turned_at = Time.get_ticks_msec()
	_sound()
	_mine = true
	_mine_stale = false


## Write a groove (`LugGrooves.HOLD`...) on the bass, over the chords it
## follows: the bar written for you. It follows them from then on, the
## pads' changes and any hand edits dropped. A bass that had no sound of the
## knob's gets the knob's.
func choose_groove(groove_index: int) -> void:
	var made: ChordPart = LugGrooves.write(groove_index, music.chord_part(track))
	made.low = register_low()
	if not sound_is_mine():
		_sound()
	music.set_part(track, made)
	_waiting.clear()


## The bass an octave down or up, within `LugGrooves.LOWEST_OCTAVE` to
## `HIGHEST_OCTAVE`. Its part is written again there (if it follows).
func shift_octave(by: int) -> void:
	octave = clampi(octave + by, LugGrooves.LOWEST_OCTAVE, LugGrooves.HIGHEST_OCTAVE)
	var part: ChordPart = music.chord_part(track)
	if part != null:
		var moved: ChordPart = part.copy()
		moved.low = register_low()
		music.set_part(track, moved, part.following)
	if not music.playing:
		music.preview_note(track, pad_pitch(0, 0), LugGrooves.TAP_VELOCITY, TAP_STEPS)


## PUMP on or off: the bass ducks under the kick.
func set_pump(on: bool) -> void:
	music.set_param("duck", PUMP_DUCK if on else 0.0, track)


func pump_on() -> bool:
	return music.get_param("duck", track) > 0.01


## Which groove the bass plays as written, or -1 (none, or changed).
func groove() -> int:
	if _groove_stale:
		_groove = LugGrooves.which(music.chord_part(track))
		_groove_stale = false
	return _groove


## Whether the bass's notes are what its part writes, following the chords.
func follows() -> bool:
	return music.follows(track)


## Whether the bass's sound is a point of the knob's path (and not a sound
## chosen on the keyboard since).
func sound_is_mine() -> bool:
	if _mine_stale:
		_mine = LugPath.is_mine(music.song.tracks[track].patch, _sound_params())
		_mine_stale = false
	return _mine


## The chords the bass follows: its own on OWN, the song's otherwise.
func chords() -> Progression:
	return strip.chords()


## The chord being heard now on the chords the bass follows (the first
## while the loop is stopped).
func chord_now() -> Chord:
	return Chord.new(music.song.key, chords().at(music.bar if music.playing else 0))


## The bottom of the bass's register: where its roots are put, from the
## song's key and the octave.
func register_low() -> int:
	return LugGrooves.low_for(music.song.key, octave)


## The pitch a pad plays over a bar's chord (a bar of the bass's own loop),
## the bar after it coming next.
func pad_pitch(pad: int, at_bar: int) -> int:
	var shown: Progression = chords()
	var chord: Chord = Chord.new(music.song.key, shown.at(at_bar))
	var next: Chord = Chord.new(music.song.key, shown.at(at_bar + 1))
	var part: ChordPart = ChordPart.new()
	part.low = register_low()
	return part.pitch_of(LugGrooves.PADS[pad], chord, next, PackedInt32Array())


## What is printed under a pad's number: the note it plays over the chord
## heard now, and HOME or NEXT where it is one.
func pad_name(pad: int) -> String:
	var bar: int = music.bar if music.playing else 0
	var spelled: String = music.song.key.spell(pad_pitch(pad, bar))
	var word: String = LugGrooves.PAD_WORDS[pad]
	return spelled if word.is_empty() else "%s %s" % [spelled, word]


## The pads whose notes the bass plays on the step being heard: they flash.
func pads_heard() -> Array[int]:
	var found: Array[int] = []
	var part: ChordPart = music.chord_part(track)
	if part == null or not part.following or not music.playing:
		return found
	var at: int = music.track_step(track) % (part.bars * Song.STEPS_PER_BAR)
	for hit: ChordPart.Hit in part.hits_at(at):
		var pad: int = LugGrooves.PADS.find(hit.role)
		if pad >= 0:
			found.append(pad)
	return found


## A pad is struck: its note sounds over the chord of the step it belongs
## on; with REC on and the loop running it is written there, once that step
## has been heard.
func play_pad(pad: int) -> void:
	var at: int = music.nearest_step(track)
	var bar: int = at / Song.STEPS_PER_BAR if at >= 0 else (music.bar if music.playing else 0)
	var length: int = TAP_STEPS
	if music.recording and at >= 0 and _can_record():
		var part: ChordPart = music.chord_part(track)
		if part != null:
			var on_step: Array[ChordPart.Hit] = (
				LugGrooves.unrolled(part, part.bars_over(chords().size())).hits_at(at)
			)
			if not on_step.is_empty():
				length = on_step[0].length
		_waiting.append(Vector3i(at, pad, music.track_step(track)))
		if music.track_step(track) == at:
			_write_waiting(true)
	music.preview_note(track, pad_pitch(pad, bar), LugGrooves.TAP_VELOCITY, length)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	match pressed.kind:
		GROOVE:
			choose_groove(pressed.index)
		PAD:
			play_pad(pressed.index)
		OCTAVE:
			shift_octave(pressed.index)
		PUMP:
			set_pump(not pump_on())
		PLAY:
			music.set_playing(not music.playing)
		RECORD:
			music.recording = not music.recording
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind == OCTAVE:
		button.flash(0.6)


## The knob is turned by dragging: up or to the right is towards GROWL.
## Shift turns it finely.
func _drag(held: GearPart, by: Vector2, fine: bool) -> bool:
	if held.id != KNOB:
		return false
	turn_knob((by.x - by.y) * KNOB_DRAG * (Dial.FINE if fine else 1.0))
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if over.id == KNOB:
		turn_knob(notches * WHEEL_TRAVEL * (Dial.FINE if fine else 1.0))


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key != null and not key.echo and _pad_key(key):
		return true
	if key != null and key.physical_keycode == KEY_P and not key.ctrl_pressed:
		if key.pressed and not key.echo:
			set_pump(not pump_on())
			poke(part(PUMP))
		return true
	for groove_index: int in LugGrooves.NAMES.size():
		if event.is_action_pressed(Controls.TRACKS[groove_index]):
			choose_groove(groove_index)
			poke(part("%s:%d" % [GROOVE, groove_index]))
			return true
	var actions: Dictionary[StringName, Callable] = {
		Controls.PLAY_TOGGLE: func() -> void: music.set_playing(not music.playing),
		Controls.RECORD: func() -> void: music.recording = not music.recording,
		Controls.OCTAVE_DOWN: shift_octave.bind(-1),
		Controls.OCTAVE_UP: shift_octave.bind(1),
		Controls.SOUND_PREV: turn_knob.bind(-KEY_TRAVEL),
		Controls.SOUND_NEXT: turn_knob.bind(KEY_TRAVEL),
	}
	var parts: Dictionary[StringName, String] = {
		Controls.PLAY_TOGGLE: PLAY,
		Controls.RECORD: RECORD,
		Controls.OCTAVE_DOWN: "%s:-1" % OCTAVE,
		Controls.OCTAVE_UP: "%s:1" % OCTAVE,
		Controls.SOUND_PREV: KNOB,
		Controls.SOUND_NEXT: KNOB,
	}
	for action: StringName in actions:
		if event.is_action_pressed(action, action in [Controls.SOUND_PREV, Controls.SOUND_NEXT]):
			actions[action].call()
			poke(part(parts[action]))
			return true
	return false


func _wiped() -> void:
	_waiting.clear()


# --- inside ---


## A key of A to K: its pad goes down and plays, and comes up with the key.
func _pad_key(key: InputEventKey) -> bool:
	var pad: int = PAD_KEYS.find(key.physical_keycode)
	if pad < 0 or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if key.pressed:
		var held: Array[GearPart] = [part("%s:%d" % [PAD, pad])]
		hold(key.physical_keycode, held)
		play_pad(pad)
	else:
		let_go(key.physical_keycode)
	return true


## Whether the pads may write into the bass: unless its notes were written
## by hand (then a GROOVE, or FOLLOW on the part, is the player's way back).
func _can_record() -> bool:
	var part: ChordPart = music.chord_part(track)
	if part != null:
		return part.following
	return music.song.tracks[track].is_empty()


## A step was heard: the pads waiting for it are written.
func _on_step(_step: int) -> void:
	if not _waiting.is_empty():
		_write_waiting(false)


## Write the recorded pads whose step has been heard: the bass is on their
## step now, or (`heard_now` false: a step has just begun) it has moved on
## from the step it was on when they were struck, in case a step went by
## unseen.
func _write_waiting(heard_now: bool) -> void:
	var at: int = music.track_step(track)
	var still: Array[Vector3i] = []
	var part: ChordPart = music.chord_part(track)
	for waiting: Vector3i in _waiting:
		var due: bool = at == waiting.x or (not heard_now and at != waiting.z)
		if not due or not music.playing:
			still.append(waiting)
			continue
		if not _can_record():
			continue
		if part == null:
			part = ChordPart.new()
			part.low = register_low()
		part = LugGrooves.record(part, waiting.x, waiting.y, chords().size())
		music.set_part(track, part)
	_waiting = still


## The bass's sound from the knob: only the engine's knobs that changed, and
## the sound's name.
func _sound() -> void:
	var wanted: Patch = LugPath.patch(knob)
	var changed: Patch = Patch.new()
	changed.name = wanted.name
	changed.kind = wanted.kind
	for param: String in wanted.params:
		if not is_equal_approx(music.get_param(param, track), wanted.params[param]):
			changed.params[param] = wanted.params[param]
	music.apply_patch(track, changed)


## Every knob of the bass's sound the path sets, as the engine has them.
func _sound_params() -> Dictionary[String, float]:
	var params: Dictionary[String, float] = {}
	for param: String in LugPath.ANCHORS:
		params[param] = music.get_param(param, track)
	for param: String in LugPath.STEPS:
		params[param] = music.get_param(param, track)
	return params


## A song was loaded: the knob where the bass's sound is on its path, the
## octave the bass's part is in.
func _read_song() -> void:
	track = music.song.track_index(&"bass")
	_waiting.clear()
	_mine_stale = true
	_groove_stale = true
	if sound_is_mine():
		knob = LugPath.nearest(_sound_params())
	var part: ChordPart = music.chord_part(track)
	if part != null:
		octave = LugGrooves.octave_of(part, music.song.key)


## The key changed: the bass's register goes with it, so that the new key's
## home chord still has the lowest root.
func _keep_register() -> void:
	var part: ChordPart = music.chord_part(track)
	if part != null and part.low != register_low():
		var moved: ChordPart = part.copy()
		moved.low = register_low()
		music.set_part(track, moved, part.following)
