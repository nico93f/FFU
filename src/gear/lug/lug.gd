class_name Lug
extends Instrument
## The Lug: a bass box with one big knob and eight pads that always fit the
## chord. Since iteration 15's package B it is an input plugged into a
## synthesizer (`plug`: SYNTH 1, on the bass track, in the studio): what it
## plays is written there as plain notes, over what is there, and is the
## synthesizer's from then on. Change the notes on SYNTH 1 and nothing here
## fights it; change the chords and the notes stay; press a GROOVE again and
## it writes over them on the chords as they are.
##
## - THE KNOB, the size of a dinner plate: from SUB through ROUND, PLUCK and
##   RUBBER to GROWL, about fifteen of the synthesizer's knobs at once along
##   one path that sounds good everywhere, every point as loud (`LugPath`).
##   Dragged (up or right is towards GROWL), the wheel, or `[` and `]`. A
##   hand closes round it and its arm winds up as it turns (`LugHands`). It
##   never moves the synthesizer's level, but when it first puts its sound
##   on a synthesizer that had another (as a sound chosen there would).
## - GROOVE (1 to 4): HOLD, BOUNCE, WALK, OFFBEAT: a bar written for you
##   over the song's chords (`LugGrooves`), played on each chord of the loop,
##   written over the synthesizer's notes (and its sound, if it had none of
##   the knob's).
## - Eight note pads (A to K): the chord's notes from low to high, the root
##   (HOME) brightest, and two that lead into the next chord. A tap plays the
##   pad's note over the chord heard now. With the synthesizer's REC on (the
##   Lug's REC is the same switch) and the loop running, it is written into
##   the synthesizer's track on the nearest step, in place of what was there
##   (keeping its length): tap pads over a groove to change its notes, or
##   over nothing to write a line of your own.
## - PUMP (P): the bass ducks under the kick (the engine's duck); the whole
##   box bounces a little on the kick while it is on.
## - OCTAVE (Z X): the register it writes in, an octave down or up: its
##   groove is written again there.
## - PLAY (Space): the studio's. REC (R): its synthesizer's own.
## - The red button (0, twice): the synthesizer's notes go.
## - TAKE BACK (Ctrl Z, Backspace; iteration 15, package F): what the last
##   press wrote over is put back (`GearPlug.take_back`), the groove and the
##   octave it showed with it; the pads tapped with REC on are one press.
##
## Since package F it looks like an input plugged into its synthesizer, as
## page 02 of `auditions/2026-11-29-easy-inputs/` draws it: its screen is the
## synthesizer's bass line under the song's chords (`LugScreen`), orange
## where it was changed there by hand, the dashed box round what the next
## GROOVE writes over; the GROOVE buttons are cards showing the rhythm each
## sends (`LugCard`); the lamps say whether the synthesizer plays what it
## sent (`PlugPanel`); the knob is "SYNTH 1'S SOUND". The CHORD PROGRESSION
## part went: the song's chords are along the top of its screen.
##
## What the Lug shows it reads from the song player: the knob from the
## synthesizer's sound, the groove from its notes (which of the grooves they
## are, over the chords as they are), and from its plug whether what it
## wrote is still there and over which chords. It keeps its own settings
## (the groove last pressed, the octave) and what is on its way (a pad
## recorded, waiting for its step to be heard).
##
## Docs: "As built by package F" in docs/specs/08-easy-instruments.md, and
## "As built by package B" in docs/specs/19-real-instruments-easy-inputs.md.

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

## What it is plugged into: the synthesizer it writes into, and what it last
## sent there (the seam package E's cable plugs into).
var plug: GearPlug
## The track it writes, as an index into the song's tracks: its
## synthesizer's.
var track: int:
	get:
		return plug.track()
## Where the knob stands, 0 (SUB) to 1 (GROWL).
var knob: float = LugPath.HOME
## The octave it writes the bass in, -1 to 1, from where the key puts it
## (`LugGrooves.low_for`).
var octave: int = 0
## The groove last pressed (`LugGrooves.HOLD`...), or -1: what OCTAVE writes
## again.
var chosen: int = -1
## When the knob was last turned (`Time.get_ticks_msec`), for the screen.
var knob_turned_at: int = -100000
var body: LugBody
var screen: LugScreen

## Pads recorded and waiting for their step to be heard before they are
## written: each `[step, pad, the track's step when it was pressed]`.
var _waiting: Array[Vector3i] = []
## Which run of pads tapped with REC on is going on: they are one press for
## TAKE BACK, until a groove or REC is pressed.
var _pad_run: int = 0
## Whether the synthesizer's sound is the knob's, and which groove its notes
## are (and in which octave), as last worked out, and whether they have to
## be worked out again: they are asked every frame, and change only with
## the song.
var _mine: bool = false
var _mine_stale: bool = true
var _groove: Vector2i = Vector2i(-1, 0)
var _groove_stale: bool = true


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 2.4
	plug = GearPlug.new(music, [&"bass"])
	screen = LugScreen.new(self)
	body = LugBody.new(self, screen)
	add_child(body)
	var near: Vector3 = body.near_edge()
	stand_at = Vector3(0.0, 0.0, near.z + 0.42)
	# Put down on the room's side: behind the back row the player would be
	# shut in between the instruments and the wall.
	exit_at = Vector3(0.0, 0.0, Studio.BACK_ROW_EXIT)
	var top: float = LugBody.FACE_Y
	# Square on to its face (iteration 17, package C: `GearFace`).
	face = GearFace.new(self, body.face, [body])
	close_view = face.view
	room_view = View.new(Vector3(0.0, top + 0.85, 1.0), Vector3(0.0, top + 0.3, -2.5), 70.0, 0.0)
	var rests: Array[Vector3] = body.hand_rests()
	var made: LugHands = LugHands.new(rests[0], rests[1])
	made.knob = body.knob
	hands = made
	hands.visible = false
	add_child(hands)
	body.flat_shadows()
	plug.replugged.connect(_on_replugged)


func _ready() -> void:
	music.song_loaded.connect(_read_song)
	music.step_started.connect(_on_step)
	music.chords_changed.connect(_keep_register)
	music.song_changed.connect(_on_song_changed)
	_read_song()


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  play the Lug"


func hint() -> String:
	if looking_at_room:
		return "A-K  pads      Tab  back to the Lug      right mouse  look      E  leave"
	return (
		"drag the knob or [ ]  sound      1-4  groove      A-K  pads      R  record over a groove"
		+ "      Ctrl Z  take back      P  pump      Z X  octave      Space  play      E  leave"
	)


## The red button takes the synthesizer's notes away.
func wipes() -> Array[int]:
	return [track]


## Turn the knob by a part of its whole way (towards GROWL for a positive
## number): the synthesizer gets the sound at that point of the path at once.
func turn_knob(by: float) -> void:
	set_knob(knob + by)


## Put the knob at a point of its path, 0 (SUB) to 1 (GROWL). A synthesizer
## that had another sound takes the Lug's level with it, as it would a sound
## chosen there; one that has the knob's keeps the level it has.
func set_knob(at: float) -> void:
	knob = clampf(at, 0.0, 1.0)
	knob_turned_at = Time.get_ticks_msec()
	_sound(not sound_is_mine() or LugPath.is_old(_sound_params()))
	_mine = true
	_mine_stale = false


## Write a groove (`LugGrooves.HOLD`...) into the synthesizer, over the
## song's chords as they are: the bar written for you, on each chord, over
## whatever it had (hand edits, pads recorded, another groove). A
## synthesizer that had no sound of the knob's gets the knob's.
func choose_groove(groove_index: int) -> void:
	plug.writing(&"", [chosen, octave])
	chosen = clampi(groove_index, 0, LugGrooves.NAMES.size() - 1)
	if not sound_is_mine() or LugPath.is_old(_sound_params()):
		_sound(true)
	var made: ChordPart = LugGrooves.write(chosen, null, register_low())
	plug.send(made.render(music.song), made.steps_in(music.song))
	_waiting.clear()
	_pad_run += 1
	_groove_stale = true


## How many bars a GROOVE pressed now writes: the chords' (or a bar), as
## its screen says (NEXT GROOVE WRITES ALL 4 BARS).
func groove_bars() -> int:
	var made: ChordPart = LugGrooves.write(LugGrooves.HOLD, null, register_low())
	return maxi(made.steps_in(music.song) / Song.STEPS_PER_BAR, 1)


## TAKE BACK: what the last press wrote over in the synthesizer is put back,
## and the groove and octave the Lug had then.
func take_back() -> void:
	var memo: Variant = plug.take_back()
	_waiting.clear()
	_pad_run += 1
	if memo is Array:
		chosen = memo[0]
		octave = memo[1]
		_keep_register()
	_mine_stale = true
	_groove_stale = true


## The register an octave down or up, within `LugGrooves.LOWEST_OCTAVE` to
## `HIGHEST_OCTAVE`: the groove the synthesizer plays (or the one last
## pressed) is written again there, over what it has.
func shift_octave(by: int) -> void:
	var again: int = groove()
	if again < 0 and not music.song.tracks[track].is_empty():
		again = chosen
	if again >= 0:
		# One press for TAKE BACK, the octave it had remembered.
		plug.writing(&"", [chosen, octave])
	octave = clampi(octave + by, LugGrooves.LOWEST_OCTAVE, LugGrooves.HIGHEST_OCTAVE)
	_keep_register()
	if again >= 0:
		choose_groove(again)
	if not music.playing:
		music.preview_note(track, pad_pitch(0, 0), LugGrooves.TAP_VELOCITY, TAP_STEPS)


## PUMP on or off: the bass ducks under the kick.
func set_pump(on: bool) -> void:
	music.set_param("duck", PUMP_DUCK if on else 0.0, track)


func pump_on() -> bool:
	return music.get_param("duck", track) > 0.01


## Which groove the synthesizer's notes are, over the song's chords as they
## are (in any of the octaves), or -1: none of them, or changed. While what
## the Lug wrote is still there over chords that have changed since, the
## groove it wrote.
func groove() -> int:
	if _groove_stale:
		_groove = LugGrooves.heard(music.song, track)
		_groove_stale = false
	if _groove.x < 0 and plug.state() == GearPlug.OLD_CHORDS:
		return chosen
	return _groove.x


## Whether the synthesizer's sound is a point of the knob's path (and not a
## sound chosen on it since, or a knob of it turned).
func sound_is_mine() -> bool:
	if _mine_stale:
		_mine = LugPath.is_mine(music.song.tracks[track].patch, _sound_params())
		_mine_stale = false
	return _mine


## The chord of the song being heard now (the first while the loop is
## stopped): what it writes over.
func chord_now() -> Chord:
	var bar: int = music.bar if music.playing else 0
	return Chord.new(music.song.key, music.song.progression.at(bar))


## The bottom of the bass's register: where its roots are put, from the
## song's key and the octave.
func register_low() -> int:
	return LugGrooves.low_for(music.song.key, octave)


## The pitch a pad plays over a bar's chord (a bar of the bass's own loop),
## the bar after it coming next.
func pad_pitch(pad: int, at_bar: int) -> int:
	var shown: Progression = music.song.progression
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


## The pads whose notes the synthesizer plays on the step being heard: they
## flash. Whoever wrote the notes: a pad is lit for a note that is its
## pitch over that bar's chord.
func pads_heard() -> Array[int]:
	var found: Array[int] = []
	if not music.playing:
		return found
	var at: int = music.track_step(track)
	var notes: Array[Note] = music.song.tracks[track].notes_at(at)
	for note: Note in notes:
		for pad: int in LugGrooves.PADS.size():
			if pad_pitch(pad, at / Song.STEPS_PER_BAR) == note.pitch and not pad in found:
				found.append(pad)
	return found


## A pad is struck: its note sounds over the chord of the step it belongs
## on; with the synthesizer's REC on and the loop running it is written
## there, once that step has been heard.
func play_pad(pad: int) -> void:
	var at: int = music.nearest_step(track)
	var bar: int = at / Song.STEPS_PER_BAR if at >= 0 else (music.bar if music.playing else 0)
	var length: int = TAP_STEPS
	if music.records(track) and at >= 0:
		var on_step: Array[Note] = music.song.tracks[track].notes_at(at)
		if not on_step.is_empty():
			length = on_step[0].length
		_waiting.append(Vector3i(at, pad, music.track_step(track)))
		if music.track_step(track) == at:
			_write_waiting(true)
	music.preview_note(track, pad_pitch(pad, bar), LugGrooves.TAP_VELOCITY, length)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.id == PlugPanel.TAKE_BACK:
		take_back()
		return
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
			_toggle_record()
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
	if PlugPanel.is_take_back(event):
		take_back()
		poke(part(PlugPanel.TAKE_BACK))
		return true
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
		Controls.RECORD: _toggle_record,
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


func _names(on: GearPart) -> String:
	if on.id == PlugPanel.TAKE_BACK:
		return body.lamps.take_back_says()
	return super(on)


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


## REC: the synthesizer's own (`SongPlayer.arm`), on or off. Lit on both.
func _toggle_record() -> void:
	music.arm([track], not music.armed.has(track))
	_pad_run += 1


## A step was heard: the pads waiting for it are written.
func _on_step(_step: int) -> void:
	if not _waiting.is_empty():
		_write_waiting(false)


## Write the recorded pads whose step has been heard: the bass is on their
## step now, or (`heard_now` false: a step has just begun) it has moved on
## from the step it was on when they were struck, in case a step went by
## unseen. Each goes in place of every note that starts on its step, as long
## and as hard as the first of them was (or a short tap on a step that had
## none), whoever wrote them.
func _write_waiting(heard_now: bool) -> void:
	var at: int = music.track_step(track)
	var still: Array[Vector3i] = []
	var wrote: bool = false
	for waiting: Vector3i in _waiting:
		var due: bool = at == waiting.x or (not heard_now and at != waiting.z)
		if not due or not music.playing:
			still.append(waiting)
			continue
		if not music.records(track) or waiting.x >= music.song.tracks[track].length:
			continue
		if not wrote:
			plug.writing(&"pads:%d" % _pad_run, [chosen, octave])
		var step: int = waiting.x
		var was: Array[Note] = music.song.tracks[track].notes_at(step)
		var velocity: int = was[0].velocity if not was.is_empty() else LugGrooves.TAP_VELOCITY
		var length: int = was[0].length if not was.is_empty() else LugGrooves.TAP_LENGTH
		for note: Note in was:
			music.remove_note(track, step, note.pitch)
		music.put_note(
			track, step, pad_pitch(waiting.y, step / Song.STEPS_PER_BAR), velocity, length
		)
		wrote = true
	_waiting = still
	if wrote:
		plug.sent()


## The synthesizer's sound from the knob: only the knobs that changed, and
## the sound's name; with `with_level` its level too (`LugPath.LEVEL`), as a
## sound chosen there would bring it.
func _sound(with_level: bool = false) -> void:
	var wanted: Patch = LugPath.patch(knob)
	if with_level:
		wanted.params["level"] = LugPath.level()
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


## A song was loaded, or another synthesizer plugged in: the knob where its
## sound is on the path, the groove and the octave its notes are in, if
## they are one of the grooves.
func _read_song() -> void:
	_waiting.clear()
	_mine_stale = true
	_groove_stale = true
	if sound_is_mine():
		knob = LugPath.nearest(_sound_params())
	groove()
	chosen = _groove.x
	if _groove.x >= 0:
		octave = _groove.y
	_keep_register()


func _on_replugged() -> void:
	_read_song()


func _on_song_changed() -> void:
	_mine_stale = true
	_groove_stale = true


## The chords or the key changed: the register it writes in goes with the
## key, so that the new key's home chord still has the lowest root. Nothing
## is written: the synthesizer's notes stay as they are.
func _keep_register() -> void:
	_groove_stale = true
