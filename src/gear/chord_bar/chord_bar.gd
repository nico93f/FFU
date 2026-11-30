class_name ChordBar
extends Instrument
## The Chord Bar: seven fat buttons, each a chord of the song's key, that
## play a synthesizer: since iteration 15's package B an input plugged into
## one (`plug`: SYNTH 2, on the keys track, in the studio). Press them in
## any order and it sounds like a song. See "As built by package E" in
## docs/specs/08-easy-instruments.md, and "As built by package B" in
## docs/specs/19-real-instruments-easy-inputs.md.
##
## A button struck plays its chord at once, voiced the way a keyboard player
## leads one chord into the next (`Chord.voiced`), the root low under it,
## for as long as it is held (and a moment more). With REC on (the Chord
## Bar's own), what is struck in a bar becomes that bar's chord of the
## song's progression (the laptop shows the same), and that bar of the
## synthesizer is written in the Chord Bar's rhythm on it: the progression
## played in as an actual chord part. With the loop stopped every chord
## struck is the next bar, from the first.
##
## Its RHYTHM, COLOUR, HIGH / LOW and STRUM are its `style`
## (`ChordBarStyle`): each of them changed writes the whole synthesizer's
## track over again in that style (a `ChordPart` rendered over the song's
## chords as they are, `GearPlug.send`), over whatever it had. The notes are
## the synthesizer's from then on: voice them there, and nothing here fights
## it; change the chords on the laptop and they stay; press a RHYTHM again
## and it writes over them on the new chords. Swiping the strip strums the
## chord in the hands, and how fast it is swiped is how wide it writes the
## strum.
##
## The object and its lights are `ChordBarBody`, the screen
## `ChordBarScreen`. It plays its song player (`music`: the studio's).
##
## Since iteration 15's package F it looks like an input plugged into its
## synthesizer, as page 03 of `auditions/2026-11-29-easy-inputs/` draws it:
## its big screen is the synthesizer's chord part a bar a column, each on a
## keyboard, orange where it was changed there by hand, the dashed box round
## what the next press writes over (every bar, or with REC the next bar);
## every chord button has a little screen in its cap with the chord's very
## notes on keys (`ChordCaps`); COLOUR is four buttons; the lamps and TAKE
## BACK (Ctrl Z, Backspace: the last press's write put back, and the style
## it had) are `PlugPanel`'s. The CHORD PROGRESSION part went: the song's
## chords are over the screen's columns, and REC sets them.

## It wrote the synthesizer's notes (anything of its style changed, PLAY on
## empty keys, a chord recorded): the studio's laptop names the song's
## chords in its colour.
signal wrote

const NAME: String = "chord_bar"
## The track it plays when nothing is plugged in.
const PLAYS: StringName = &"keys"
## The kinds of part (see `ChordBarBody` for where they are).
const CHORD: StringName = &"chord"
const COLOUR: StringName = &"colour"
const RHYTHM: StringName = &"rhythm"
const STRUM: StringName = &"strum"
const SOUND: StringName = &"sound"
const PLAY: StringName = &"play"
const RECORD: StringName = &"record"
const HEIGHT_ID: String = "height"
## The SOUND buttons: what each says, the sound it gives the keys, and how
## many dB under (or over) the sound's own level the Chord Bar plays it.
## A sound's level is for a note at a time; the Chord Bar plays four or five
## at once, and a held chord of a sound that sustains came in up to 10 dB
## over the mix (`docs/specs/15-guided-recipes.md`). Measured with
## `tools/render.sh` over four on the floor (iteration 14, package A), each
## brings the keys to about -35 dBA to the ear, between HOLD and LAZY TWO,
## where the kick and the clap are.
const SOUNDS: Array[Array] = [
	["FELT", "Felt keys", -4.5],
	["DUSTY", "Dusty keys", -8.0],
	["VELVET", "Velvet keys", -6.5],
	["PAD", "Warm pad", -8.0],
	["STAB", "Deep stab", 2.5],
	["ORGAN", "House organ", -4.5],
]
## How hard a chord struck by hand is played.
const LIVE_VELOCITY: int = 92
## A chord struck by hand rings at least this long, however short the slap,
## and a note strummed on the strip this long, in milliseconds.
const LEAST_RING: int = 350
const STRUM_RING: int = 900
## For so long after it was struck (milliseconds), the chord in the hands
## is what is shown and what the strip strums, not the loop's.
const SHOWN_FOR: int = 900
## While recording, a chord struck this late in a bar (of the way through
## it) is the next bar's: a press a little early still lands on the one.
const LATE: float = 0.875
## How long a note sounds that cannot be held (while its synthesizer's track
## records by hand, `music.records`), in steps.
const RING_STEPS: int = 8
## A swipe across the strip that would take this long to cross the chord's
## notes, or longer, strums as wide as the strum goes; a quicker one less,
## and one quicker than `QUICKEST_SWIPE` not at all. In seconds.
const SLOWEST_SWIPE: float = 0.6
const QUICKEST_SWIPE: float = 0.06
## The keys of the computer keyboard: the seven chords, the five rhythms.
const CHORD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
const RHYTHM_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_B]

## What it is plugged into: the synthesizer it writes into, and what it last
## sent there (the seam package E's cable plugs into).
var plug: GearPlug
## The track it plays, as an index into the song's tracks: its
## synthesizer's.
var track: int:
	get:
		return plug.track()
## How it plays the chords: its own settings, kept from song to song.
var style: ChordBarStyle = ChordBarStyle.new()
## Whether REC is on: chords struck are written into the song's chords, and
## that bar of the synthesizer in its rhythm.
var recording: bool = false
var body: ChordBarBody
var screen: ChordBarScreen
## The little screens in the chord buttons' caps.
var caps: ChordCaps
## The chord in the hands: the last one struck, its notes (the root first,
## if the rhythm has one, then the voices from the bottom), and when, in
## milliseconds.
var hand: Chord = null
var hand_pitches: PackedInt32Array = PackedInt32Array()
var struck_at: int = -100000
## When each pitch last sounded from the hands, in milliseconds: the strip
## flashes it.
var sounded: Dictionary[int, int] = {}
## The bar the last chord recorded went to, and when.
var recorded_bar: int = -1
var recorded_at: int = -100000

## The next bar a chord struck while stopped goes to.
var _next_bar: int = 0
## Which REC is going on: the chords struck while it is on are one press for
## TAKE BACK.
var _rec_run: int = 0
## The pitches the hands hold sounding (by `note_on`).
var _sounding: PackedInt32Array = PackedInt32Array()
## What holds a chord button down, the latest last: [what, degree].
var _down: Array[Array] = []
## Notes of a strum still to come: [when in microseconds, pitch, velocity].
var _pending: Array[Array] = []
## The swipe going on: [when in microseconds, piece of the strip], in order.
var _swipe: Array[Array] = []
## Until when what the hands play rings once nothing holds it, in
## milliseconds.
var _ring_until: int = 0
## What is shown, worked out once a frame (`_look`).
var _seen_frame: int = -1
var _seen_chord: Chord = null
var _seen_pitches: PackedInt32Array = PackedInt32Array()


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 2.2
	plug = GearPlug.new(music, [PLAYS])
	var top: float = ChordBarBody.TOP
	var near: float = ChordBarBody.NEAR_Z
	stand_at = Vector3(0.0, 0.0, near + 0.42)
	# Put down on the room's side, in front of it: behind the back row the
	# player would be shut in between the instruments and the wall.
	exit_at = Vector3(0.0, 0.0, ChordBarBody.FAR_Z - 0.55)
	close_view = View.new(
		Vector3(0.0, top + 0.95, near + 0.52), Vector3(0.0, top - 0.04, -0.1), 51.0, 1.0
	)
	room_view = View.new(
		Vector3(0.0, top + 0.85, near + 0.7), Vector3(0.0, top - 0.1, -3.0), 70.0, 0.0
	)
	screen = ChordBarScreen.new(self)
	caps = ChordCaps.new(self)
	add_child(caps)
	body = ChordBarBody.new(self, screen)
	add_child(body)
	# Square on to its deck, leaning a little towards its screen (iteration 17,
	# package C: `GearFace`).
	face = GearFace.new(self, body.deck, [body])
	face.lean = 0.2
	close_view = face.view
	var heights: Callable = func() -> PackedStringArray:
		return PackedStringArray(ChordBarStyle.HEIGHT_NAMES)
	(part(HEIGHT_ID) as GearKnob).dial = PickDial.new(
		"HIGH / LOW", heights, func() -> int: return style.height, set_height
	)
	# Everything on the top lies flat on it: casting shadows under the lamp
	# would only draw it all twice. The hands and the bar itself still do.
	for flat: Node in body.deck.find_children("*", "GeometryInstance3D", true, false):
		(flat as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The hands wait just off the near edge, clear of the near row's keys.
	var left: Vector3 = Vector3(-0.5, top - 0.02, near + 0.11)
	hands = GearHands.new(left, Vector3(0.5, top - 0.02, near + 0.11))
	hands.visible = false
	add_child(hands)


func _ready() -> void:
	music.song_loaded.connect(_on_song_loaded)
	music.song_changed.connect(_changed)
	_read_style()


func _process(_delta: float) -> void:
	_play_pending()
	var quiet: bool = _down.is_empty() and _pending.is_empty()
	if quiet and not _sounding.is_empty() and Time.get_ticks_msec() >= _ring_until:
		_hush()
	# A swipe is over once the pointer is no longer on the strip.
	if not _swipe.is_empty() and (active == null or active.kind != STRUM):
		_finish_swipe()


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  play the Chord Bar"


func hint() -> String:
	if looking_at_room:
		return "1-7  chords      Tab  back to the Chord Bar      right mouse  look      E  leave"
	return (
		"1-7  chords      Q W  colour      Z X C V B  rhythm      A S  low high"
		+ "      swipe the strip  strum      R  record      Space  play      E  leave"
	)


## The red button takes the synthesizer's notes away.
func wipes() -> Array[int]:
	var mine: Array[int] = [track]
	return mine


## A chord goes down, under `what` (the pointer, a key): it sounds at once,
## voiced from the chord before, and with REC on it is written.
func strike(degree: int, what: Variant = POINTER) -> void:
	_strike(degree, what)
	if recording:
		_record(degree)


## It comes back up. The chord rings on a moment, and stops when nothing
## holds a chord down.
func lift(what: Variant = POINTER) -> void:
	var still: Array[Array] = []
	for down: Array in _down:
		if not is_same(down[0], what):
			still.append(down)
	_down = still
	_changed()


## Each of these changes its style and writes the synthesizer's track over
## in it, on the song's chords as they are.
func set_colour(chord_colour: StringName) -> void:
	if not chord_colour in Chord.COLOURS:
		return
	plug.writing(&"", _memo())
	style.colour = chord_colour
	_write()
	_changed_under_hand()


func set_rhythm(index: int) -> void:
	plug.writing(&"", _memo())
	style.rhythm = clampi(index, 0, ChordBarStyle.RHYTHMS.size() - 1)
	_write()


## HIGH / LOW turned notch by notch is one press for TAKE BACK.
func set_height(index: int) -> void:
	plug.writing(&"height", _memo())
	style.height = clampi(index, 0, ChordBarStyle.HEIGHTS.size() - 1)
	_write(&"height")
	_changed_under_hand()


## How wide it writes the strum (0 to `ChordBarStyle.MOST_STRUM`), and
## which way.
func set_strum(amount: int, up: bool) -> void:
	plug.writing(&"", _memo())
	style.strum = clampi(amount, 0, ChordBarStyle.MOST_STRUM)
	style.strum_up = up
	_write()


## TAKE BACK: what the last press wrote over in the synthesizer is put back
## (its notes; the song's chords too, for chords struck with REC), and the
## Chord Bar's style as it was then.
func take_back() -> void:
	var memo: Variant = plug.take_back()
	_rec_run += 1
	if memo is Array:
		style = (memo[0] as ChordBarStyle).copy()
		_next_bar = memo[1]
		_changed_under_hand()
	_changed()
	wrote.emit()


## The notes a chord struck now plays, the root first if the rhythm has one,
## then the voices from the bottom: voiced from the chord before, in the
## colour and at the height of the moment. What its button's cap shows.
func voicing_of(degree: int) -> PackedInt32Array:
	var chord: Chord = Chord.new(music.song.key, degree, style.colour)
	var span: Vector2i = style.span()
	var pitches: PackedInt32Array = PackedInt32Array()
	if style.has_root():
		pitches.append(chord.root_pitch(style.root_low()))
	pitches.append_array(chord.voiced(_leading(), span.x, span.y))
	return pitches


## How many bars a RHYTHM pressed now writes: as its screen says (A RHYTHM
## WRITES ALL 4 BARS).
func rhythm_bars() -> int:
	return maxi(style.to_part().steps_in(music.song) / Song.STEPS_PER_BAR, 1)


## One of the SOUND buttons: the keys get that sound, at the Chord Bar's
## level for it (`SOUNDS`).
func choose_sound(index: int) -> void:
	var patch: Patch = Patch.find(Track.SYNTH, SOUNDS[index][1])
	if patch == null:
		return
	music.apply_patch(track, patch)
	var own: float = patch.params.get("level", music.param_info("level", track)["default"])
	music.set_param("level", own * db_to_linear(SOUNDS[index][2]), track)
	if not music.playing:
		# Heard on the chord in the hands, or on chord 1.
		_strike(hand.degree if hand != null else 0, &"sound", false)
		lift(&"sound")


## The chord being shown: the one in the hands for a moment after it is
## struck, otherwise the song's chord the loop is on now (or the first), or
## null while the synthesizer has no notes.
func shown_chord() -> Chord:
	_look()
	return _seen_chord


## The notes being shown, as pitches, lowest first: the chord in the hands,
## or the notes the synthesizer plays in the bar heard.
func shown_pitches() -> PackedInt32Array:
	_look()
	return _seen_pitches


## The degree of the song's chord the loop is on now, or -1 while it is
## stopped.
func heard_degree() -> int:
	if not music.playing:
		return -1
	return music.song.progression.at(music.bar)


## Where a chord struck while stopped with REC on will go: the next bar.
func next_bar() -> int:
	return _next_bar


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.id == PlugPanel.TAKE_BACK:
		take_back()
		return
	match pressed.kind:
		CHORD:
			var pad: ChordBarPad = pressed as ChordBarPad
			var palm: Array[GearPart] = [pad]
			palm.append_array(pad.spots)
			hold(POINTER, palm)
			strike(pressed.index)
		COLOUR:
			set_colour(Chord.COLOURS[pressed.index])
		RHYTHM:
			set_rhythm(pressed.index)
		STRUM:
			_pluck(pressed.index)
		SOUND:
			choose_sound(pressed.index)
		PLAY:
			_ensure_notes()
			music.set_playing(not music.playing)
		RECORD:
			_toggle_recording()
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind in [RHYTHM, SOUND, COLOUR]:
		button.flash(0.5)


func _release(released: GearPart) -> void:
	if released.kind == CHORD:
		lift(POINTER)


func _names(on: GearPart) -> String:
	if on.id == PlugPanel.TAKE_BACK:
		return body.lamps.take_back_says()
	return super(on)


## A finger slides along the strip.
func _slides(from: GearPart, onto: GearPart) -> bool:
	return from.kind == onto.kind and from.kind == STRUM


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if PlugPanel.is_take_back(event):
		take_back()
		poke(part(PlugPanel.TAKE_BACK))
		return true
	if key != null and not (key.ctrl_pressed or key.alt_pressed or key.meta_pressed):
		var code: Key = key.physical_keycode
		var chord: int = CHORD_KEYS.find(code)
		if chord >= 0:
			if key.pressed and not key.echo:
				var pad: ChordBarPad = body.pads[chord]
				var palm: Array[GearPart] = [pad]
				palm.append_array(pad.spots)
				hold(code, palm)
				strike(chord, code)
			elif not key.pressed:
				lift(code)
				let_go(code)
			return true
		if key.pressed and not key.echo and _letter(code):
			return true
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		_ensure_notes()
		music.set_playing(not music.playing)
		poke(part(String(PLAY)))
		return true
	if event.is_action_pressed(Controls.RECORD):
		_toggle_recording()
		poke(part(String(RECORD)))
		return true
	return false


func _focus_changed() -> void:
	if not focused:
		_down.clear()
		_swipe.clear()
		_hush()


# --- playing ---


## A letter of the computer keyboard that works a part: whether it was one.
func _letter(code: Key) -> bool:
	var colour_at: int = Chord.COLOURS.find(style.colour)
	match code:
		KEY_Q, KEY_W:
			var to: int = clampi(
				colour_at + (1 if code == KEY_W else -1), 0, Chord.COLOURS.size() - 1
			)
			set_colour(Chord.COLOURS[to])
			poke(part("%s:%d" % [COLOUR, to]))
		KEY_A, KEY_S:
			set_height(style.height + (1 if code == KEY_S else -1))
			poke(part(HEIGHT_ID))
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var at: int = maxi(_sound_index(), 0)
			var by: int = 1 if code == KEY_BRACKETRIGHT else -1
			choose_sound(posmod(at + by, SOUNDS.size()))
			poke(part("sound:%d" % _sound_index()))
		_:
			var rhythm: int = RHYTHM_KEYS.find(code)
			if rhythm < 0:
				return false
			set_rhythm(rhythm)
			poke(part("rhythm:%d" % rhythm))
	return true


## Which SOUND button the keys' sound is, or -1.
func _sound_index() -> int:
	var patch: String = music.song.tracks[track].patch
	for index: int in SOUNDS.size():
		if SOUNDS[index][1] == patch:
			return index
	return -1


## A chord goes down and sounds, and nothing is written. A slap thumps the
## bar; a chord sounded for a new sound, or changed under the hand, does not.
func _strike(degree: int, what: Variant, slap: bool = true) -> void:
	_take(degree)
	lift(what)
	_down.append([what, degree])
	struck_at = Time.get_ticks_msec()
	_ring_until = struck_at + LEAST_RING
	_sound(hand_pitches, LIVE_VELOCITY)
	if slap:
		body.thump()


## A chord in the hands, voiced from the one before in the colour and at
## the height of the moment, and not sounded.
func _take(degree: int) -> void:
	var pitches: PackedInt32Array = voicing_of(degree)
	hand = Chord.new(music.song.key, degree, style.colour)
	hand_pitches = pitches
	_changed()


## The colour or the height changed: a chord held down changes under the
## hand, and one only shown is shown as it now is.
func _changed_under_hand() -> void:
	if hand == null:
		return
	if not _down.is_empty():
		_strike(hand.degree, _down[_down.size() - 1][0], false)
	else:
		_take(hand.degree)


## Sound a chord from the hands: the notes one after another as the strum
## has them (a sixteenth apart on ROLL), the first at once.
func _sound(pitches: PackedInt32Array, velocity: int) -> void:
	_hush()
	var count: int = pitches.size()
	var now: int = Time.get_ticks_usec()
	var step_usec: float = 60.0 / music.song.tempo / Song.STEPS_PER_BEAT * 1000000.0
	var apart: float = 0.0
	if style.rhythm == ChordBarStyle.ROLL:
		apart = step_usec
	elif count > 1:
		apart = style.strum / 100.0 * step_usec / (count - 1)
	for index: int in count:
		var order: int = index if style.strum_up else count - 1 - index
		var top: bool = index == count - 1
		var loud: int = velocity - (0 if top else 6)
		_pending.append([now + int(order * apart), pitches[index], loud])
	_play_pending()


func _play_pending() -> void:
	if _pending.is_empty():
		return
	var now: int = Time.get_ticks_usec()
	var later: Array[Array] = []
	for note: Array in _pending:
		if note[0] <= now:
			_note_on(note[1], note[2])
		else:
			later.append(note)
	_pending = later


## One note from the hands. While its synthesizer's track records by hand
## (the synthesizer's REC) it is a note that ends by itself, which is never
## recorded: what the Chord Bar writes is written by its own REC, in its
## rhythm, not as it is slapped.
func _note_on(pitch: int, velocity: int) -> void:
	sounded[pitch] = Time.get_ticks_msec()
	if music.records(track):
		music.preview_note(track, pitch, velocity, RING_STEPS)
		return
	if pitch in _sounding:
		music.note_off(track, pitch)
	else:
		_sounding.append(pitch)
	music.note_on(track, pitch, velocity)


## Every note from the hands lets go.
func _hush() -> void:
	_pending.clear()
	for pitch: int in _sounding:
		music.note_off(track, pitch)
	_sounding.clear()


## The voices to lead the next chord from: the hands' last chord if it was
## struck lately or the loop is stopped, otherwise what the loop plays.
func _leading() -> PackedInt32Array:
	var span: Vector2i = style.span()
	var lately: bool = Time.get_ticks_msec() - struck_at < _bar_msec()
	var from: PackedInt32Array = hand_pitches
	if music.playing and not lately:
		from = shown_pitches()
	var upper: PackedInt32Array = PackedInt32Array()
	for pitch: int in from:
		if pitch >= span.x - 2:
			upper.append(pitch)
	return upper


## Work out what is shown, once a frame (the strip and the screen both
## ask), or again after anything changed.
func _look() -> void:
	var frame: int = Engine.get_process_frames()
	if frame == _seen_frame:
		return
	_seen_frame = frame
	if _hands_shown():
		_seen_chord = hand
		_seen_pitches = hand_pitches.duplicate()
		_seen_pitches.sort()
		return
	var bar: int = music.bar if music.playing else 0
	_seen_chord = Chord.new(music.song.key, music.song.progression.at(bar), style.colour)
	var mine: Track = music.song.tracks[track]
	var first: int = _bar_heard() * Song.STEPS_PER_BAR
	_seen_pitches = PackedInt32Array()
	for note: Note in mine.notes:
		if note.step >= first and note.step < first + Song.STEPS_PER_BAR:
			if note.step < mine.length and not note.pitch in _seen_pitches:
				_seen_pitches.append(note.pitch)
	_seen_pitches.sort()


## Something shown changed: work it out again when next asked.
func _changed() -> void:
	_seen_frame = -1


func _hands_shown() -> bool:
	if hand == null:
		return false
	var lately: bool = Time.get_ticks_msec() - struck_at < SHOWN_FOR
	return not _down.is_empty() or lately or not music.playing


## Which bar of the keys' own loop is heard now (0 while stopped).
func _bar_heard() -> int:
	return music.track_bar(track) if music.playing else 0


func _bar_msec() -> float:
	return 60000.0 / music.song.tempo * Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT


# --- writing ---


## REC: what is struck in a bar becomes that bar's chord of the song's
## progression, and that bar of the synthesizer is written over in the
## Chord Bar's rhythm on it (every bar of its loop that plays that chord).
## While the loop plays, the bar heard (or the next, struck late), the
## chords as long as the loop first; while it is stopped, the next bar from
## the first, one after another.
func _record(degree: int) -> void:
	var chords: Progression = music.song.progression
	var bar: int = _next_bar
	if music.playing:
		var loop: int = music.song.length / Song.STEPS_PER_BAR
		var size: int = clampi(maxi(chords.size(), loop), 1, Progression.MOST)
		chords = chords.resized(size)
		bar = posmod(music.bar + (1 if music.bar_phase >= LATE else 0), size)
	plug.writing(&"rec:%d" % _rec_run, _memo())
	if not music.playing:
		_next_bar = (_next_bar + 1) % Progression.MOST
	music.set_progression(chords.with_chord(bar, degree))
	_write_bar(bar)
	recorded_bar = bar
	recorded_at = Time.get_ticks_msec()


func _toggle_recording() -> void:
	recording = not recording
	_rec_run += 1
	if recording:
		_next_bar = 0
		_ensure_notes()


## Write the synthesizer's whole track over in the Chord Bar's style, on the
## song's chords as they are.
func _write(gesture: StringName = &"") -> void:
	var part: ChordPart = style.to_part()
	plug.send(part.render(music.song), part.steps_in(music.song), PackedInt32Array(), gesture)
	wrote.emit()


## What TAKE BACK gives back to it: its style and where REC goes next, as
## they were before a press.
func _memo() -> Array:
	return [style.copy(), _next_bar]


## Write one bar of the song's chords over in the synthesizer: every bar of
## its loop that plays it (a loop longer than the chords plays each more
## than once), in the Chord Bar's style, the rest of the loop kept. A loop
## shorter than the chords is made as long, repeating what it had first.
func _write_bar(chord_bar: int) -> void:
	var part: ChordPart = style.to_part()
	var written: Array[Note] = part.render(music.song)
	var bars: int = part.bars_over(music.song.progression.size())
	var steps: int = maxi(music.song.tracks[track].length, bars * Song.STEPS_PER_BAR)
	var mine: PackedInt32Array = PackedInt32Array()
	var notes: Array[Note] = []
	for at: int in ceili(steps / float(Song.STEPS_PER_BAR)):
		if at % music.song.progression.size() != chord_bar:
			continue
		mine.append(at)
		var from: int = (at % bars) * Song.STEPS_PER_BAR
		for note: Note in written:
			if note.step >= from and note.step < from + Song.STEPS_PER_BAR:
				notes.append(note.moved_to(note.step - from + at * Song.STEPS_PER_BAR))
	plug.send(notes, steps, mine, &"rec:%d" % _rec_run)
	wrote.emit()


## The synthesizer plays the Chord Bar's style if it has nothing else:
## written the first time anything but a chord button is worked (PLAY, REC),
## so that chords struck alone over a loop are only heard.
func _ensure_notes() -> void:
	if music.song.tracks[track].is_empty():
		plug.writing(&"", _memo())
		_write()


## Its style as far as the synthesizer's notes tell it (their rhythm, colour
## and strum: `ChordBarStyle.heard`); the rest as it was.
func _read_style() -> void:
	style = ChordBarStyle.heard(music.song, track, style)


func _on_song_loaded() -> void:
	_hush()
	_down.clear()
	hand = null
	hand_pitches = PackedInt32Array()
	_read_style()


# --- the strip ---


## The pointer comes onto a piece of the strip: every note of the chord in
## the hands between the last piece and this one sounds, in the order it
## was passed.
func _pluck(index: int) -> void:
	var from: int = index
	if not _swipe.is_empty():
		from = _swipe[_swipe.size() - 1][1]
	_swipe.append([Time.get_ticks_usec(), index])
	if hand == null or not _hands_shown():
		_take_heard_chord()
	var low: int = mini(from, index)
	var high: int = maxi(from, index)
	var passed: Array[int] = []
	for pitch: int in hand_pitches:
		var at: int = ChordBarStrip.segment_at(strip_place(pitch))
		var fresh: bool = at != from or from == index
		if at >= low and at <= high and fresh:
			passed.append(pitch)
	passed.sort()
	if index < from:
		passed.reverse()
	for pitch: int in passed:
		_note_on(pitch, LIVE_VELOCITY - 4)
	struck_at = Time.get_ticks_msec()
	_ring_until = struck_at + STRUM_RING


## How far along the strip a pitch sits, 0 (its left end) to 1: from the
## lowest root to the highest voice.
func strip_place(pitch: int) -> float:
	var span: Vector2i = style.span()
	var lowest: int = style.root_low()
	return clampf(float(pitch - lowest) / float(span.y - lowest), 0.0, 1.0)


## The chord the loop plays now becomes the one in the hands, to be strummed.
func _take_heard_chord() -> void:
	var chord: Chord = shown_chord()
	var pitches: PackedInt32Array = shown_pitches()
	if chord == null:
		chord = Chord.new(music.song.key, 0, style.colour)
	hand = chord
	if pitches.is_empty():
		var span: Vector2i = style.span()
		pitches.append(chord.root_pitch(style.root_low()))
		pitches.append_array(chord.voiced(PackedInt32Array(), span.x, span.y))
	hand_pitches = pitches
	_changed()


## A swipe over the strip is over: how fast it went is how wide the part is
## strummed, and which way, the way it went. A tap changes nothing.
func _finish_swipe() -> void:
	var first: Array = _swipe[0]
	var last: Array = _swipe[_swipe.size() - 1]
	_swipe.clear()
	var crossed: int = absi(int(last[1]) - int(first[1]))
	if crossed == 0:
		return
	var lowest: int = ChordBarStrip.SEGMENTS
	var highest: int = 0
	for pitch: int in hand_pitches:
		var at: int = ChordBarStrip.segment_at(strip_place(pitch))
		lowest = mini(lowest, at)
		highest = maxi(highest, at)
	var chord_wide: int = maxi(highest - lowest, 1)
	var seconds: float = (int(last[0]) - int(first[0])) / 1000000.0
	var whole: float = seconds * chord_wide / crossed
	var amount: float = (whole - QUICKEST_SWIPE) / (SLOWEST_SWIPE - QUICKEST_SWIPE)
	var strum: int = roundi(clampf(amount, 0.0, 1.0) * ChordBarStyle.MOST_STRUM)
	set_strum(strum, int(last[1]) > int(first[1]))
