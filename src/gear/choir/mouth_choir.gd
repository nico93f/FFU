class_name MouthChoir
extends Instrument
## The Mouth Choir (iteration 16, package G): five alien heads that sing the
## song's chords, built from the design the user loved ("I love it",
## `auditions/2026-11-27-instruments/`) as an easy machine: an input plugged
## into a synthesizer (`plug`: SYNTH 4 in the studio, at the start), writing
## notes and a choir sound over what is there, as the Lug, the Chord Bar, the
## Crank and the Bop Pot do (`docs/instruments.md`).
##
## - A SING pad (HOLD, PULSE, STABS, CHOP) writes the synthesizer's whole
##   track over: the song's chords as they are, five voices a chord (the root
##   low, the chord as a seventh over it), in that rhythm (`ChoirStyle`); and
##   the choir's sound if the synthesizer has none of the three.
## - MOUTHS (1 to 5) and SIZE (TINY to GIANT) write it again with fewer
##   voices, or higher or lower: the heads that go quiet fall asleep, and the
##   heads grow and shrink.
## - VOWEL slides the synthesizer's vowel (its cutoff on the vowel filter: A
##   E I O U along the knob), a hand on that knob as any knob turned by hand
##   (`SongPlayer.turn_knob`, recorded with the synthesizer's REC); the
##   mouths take its shape.
## - The chord buttons sing a chord of the key at once, to try it: heard, not
##   written. A head clicked sings its note alone.
## - SOUND puts one of its three choir sounds on the synthesizer; TAKE BACK
##   (Ctrl Z, Backspace) the last press's write; the lamps say how the
##   synthesizer stands (`PlugPanel`); the screen shows its notes.
##
## What the heads sing is what the synthesizer plays (`ChoirSingers`), read
## from its notes: so a voicing changed by hand there is sung too. The object
## and its lights are `ChoirBody`, the screen `ChoirScreen`.

const NAME: String = "mouth_choir"
## The track it plays when nothing is plugged in: SYNTH 4's.
const PLAYS: StringName = &"keys_3"
## The kinds of part, and the parts by id.
const CHORD: StringName = &"chord"
const SING: StringName = &"sing"
const SOUND: StringName = &"sound"
const HEAD: StringName = &"head"
const PLAY: String = "play"
const MOUTHS_ID: String = "mouths"
const SIZE_ID: String = "size"
## A point along VOWEL's travel, for tests and tools: `vowel_at:0.5` is I.
const VOWEL_AT: String = "vowel_at:"
## The SOUND buttons: what each says, the sound it gives the synthesizer, and
## how many dB under (or over) the sound's own level the choir sings it: a
## sound's level is for a note at a time, and the choir sings five. Measured
## with the engine's renderer (`auditions/2026-11-30-mouth-choir/make.py`,
## `CHOIR_DB`): five voices held over four chords in A minor at 122 at about
## -35 dBA to the ear, where the Chord Bar's held chords are (Giant choir's
## at GIANT size; at MIDDLE it is 1.5 dB over).
const SOUNDS: Array[Array] = [
	["CHOIR", "Mouth choir", -8.5],
	["YA", "Ya choir", -8.0],
	["GIANT", "Giant choir", -7.0],
]
## The vowel filter (`filter_type`), and how far a key moves VOWEL: a vowel.
const VOWEL_TYPE: float = 4.0
const VOWEL_STEP: float = 0.25
## How hard a chord tried by hand is sung, and a head poked.
const LIVE_VELOCITY: int = 90
## A chord tried rings at least this long, however short the press, and a
## head poked this long (milliseconds); a head's note, in steps, while the
## synthesizer records.
const LEAST_RING: int = 400
const POKE_RING: int = 700
const RING_STEPS: int = 8
## The keys of the computer keyboard: the seven chords, the four SING pads.
const CHORD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
const SING_KEYS: Array[Key] = [KEY_Z, KEY_X, KEY_C, KEY_V]
## How far behind its near edge E reaches it (metres), within its width: it
## is played from behind, from the way behind the sofa, as the back row is
## (from in front, behind the drum machine's table, E is the drum
## machine's).
const BACK_REACH: float = 1.3

## What it is plugged into: the synthesizer it writes into.
var plug: GearPlug
## The track it writes, as an index into the song's tracks: its
## synthesizer's.
var track: int:
	get:
		return plug.track()
## How it sings: its own settings, kept from song to song.
var style: ChoirStyle = ChoirStyle.new()
var body: ChoirBody
var screen: ChoirScreen
## Who sings what, once a frame.
var singers: ChoirSingers
## The chord tried last, its pitches (lowest first) and when (milliseconds).
var hand: Chord = null
var hand_pitches: PackedInt32Array = PackedInt32Array()
var struck_at: int = -100000

## What holds a chord button down: [what, degree].
var _down: Array[Array] = []
## The pitches the hands hold sounding (`note_on`).
var _sounding: PackedInt32Array = PackedInt32Array()
var _ring_until: int = 0
## A head poked: which, its pitch, until when.
var _poke: Vector3i = Vector3i(-1, -1, 0)
## Where on VOWEL's travel the pointer took the cap (so it does not jump).
var _grip: float = 0.0
var _pointer: Vector2 = Vector2.ZERO
var _holding_vowel: int = -1


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 2.2
	plug = GearPlug.new(music, [PLAYS])
	var top: float = ChoirBody.TOP
	var near: float = ChoirBody.NEAR_Z
	stand_at = Vector3(0.0, 0.0, near + 0.42)
	# Put down behind it, on the way behind the sofa.
	exit_at = Vector3(0.0, 0.0, near + 0.53)
	room_view = View.new(
		Vector3(0.0, top + 0.9, near + 0.75), Vector3(-1.2, top + 0.2, -5.0), 66.0, 0.0
	)
	screen = ChoirScreen.new(self)
	body = ChoirBody.new(self, screen)
	add_child(body)
	singers = ChoirSingers.new(self)
	singers.heads = body.heads
	singers.letters = body.letters
	add_child(singers)
	# Square on to its deck, leaning towards the player, so that the heads,
	# looking up at the camera, show their faces (iteration 17, C: `GearFace`).
	face = GearFace.new(self, body.deck, [body])
	face.lean = 0.3
	face.boxes.append(ChoirBody.HEADS_BOX)
	close_view = face.view
	var mouths: Callable = func() -> PackedStringArray:
		return PackedStringArray(["1", "2", "3", "4", "5"])
	(part(MOUTHS_ID) as GearKnob).dial = PickDial.new(
		"MOUTHS", mouths, func() -> int: return style.mouths - 1, set_mouths_at
	)
	var sizes: Callable = func() -> PackedStringArray:
		return PackedStringArray(ChoirStyle.SIZE_NAMES)
	(part(SIZE_ID) as GearKnob).dial = PickDial.new(
		"SIZE", sizes, func() -> int: return style.size, set_size
	)
	hands = GearHands.new(
		Vector3(-0.5, top - 0.02, near + 0.1), Vector3(0.5, top - 0.02, near + 0.1)
	)
	hands.visible = false
	add_child(hands)


func _ready() -> void:
	music.song_loaded.connect(_on_song_loaded)
	_read_style()


func _process(_delta: float) -> void:
	var quiet: bool = _down.is_empty()
	if quiet and not _sounding.is_empty() and Time.get_ticks_msec() >= _ring_until:
		_hush()


func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null:
		_pointer = mouse.position
	super(event)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  the Mouth Choir"


## In reach only from behind it, within its width (`BACK_REACH`).
func in_range(spot: Vector3) -> bool:
	var at: Vector3 = to_local(spot)
	var behind: bool = at.z > ChoirBody.NEAR_Z and at.z < ChoirBody.NEAR_Z + BACK_REACH
	return behind and absf(at.x) < ChoirBody.WIDTH / 2.0 + 0.1 and super(spot)


func hint() -> String:
	if looking_at_room:
		return "1-7  try a chord      Tab  back to the choir      right mouse  look      E  leave"
	return (
		"Z X C V  sing      drag VOWEL  or Q W      D F  mouths      A S  size"
		+ "      1-7  try a chord      Space  play      E  leave"
	)


## The red button takes the synthesizer's notes away.
func wipes() -> Array[int]:
	var mine: Array[int] = [track]
	return mine


## A SING pad: the synthesizer's whole track written over in that rhythm, on
## the song's chords as they are, with the choir's sound if it has none of
## it.
func sing(rhythm: int) -> void:
	plug.writing(&"", _memo())
	style.rhythm = clampi(rhythm, 0, ChoirStyle.RHYTHMS.size() - 1)
	_write()


## MOUTHS: how many heads sing (1 to 5), the track written again so. Turned
## notch by notch, one press for TAKE BACK.
func set_mouths_at(index: int) -> void:
	plug.writing(&"mouths", _memo())
	style.mouths = clampi(index + 1, 1, ChoirStyle.VOICES)
	_write(&"mouths")


## SIZE: TINY (high) to GIANT (low), the track written again so.
func set_size(index: int) -> void:
	plug.writing(&"size", _memo())
	style.size = clampi(index, 0, ChoirStyle.SIZES.size() - 1)
	_write(&"size")


## Where VOWEL is: the synthesizer's cutoff as heard, along its knob's
## travel (0 A to 1 U).
func vowel() -> float:
	return Param.position(music.param_info("cutoff", track), music.knob_value("cutoff", track))


## VOWEL to `along` (0 A to 1 U): the synthesizer's cutoff turned there, as
## a hand turns a knob, on the vowel filter (put on first if it is not).
func set_vowel(along: float) -> void:
	if plug.loose:
		return
	if roundf(music.get_param("filter_type", track)) != VOWEL_TYPE:
		music.set_param("filter_type", VOWEL_TYPE, track)
	var info: Dictionary = music.param_info("cutoff", track)
	music.turn_knob("cutoff", Param.value(info, clampf(along, 0.0, 1.0)), track)


## A chord of the key sung at once, under `what` (the pointer, a key), in
## the choir's voicing, led from the one before: heard, never written.
func strike(degree: int, what: Variant = POINTER) -> void:
	hand = Chord.new(music.song.key, degree, ChoirStyle.COLOUR)
	hand_pitches = style.pitches_of(hand, _upper(hand_pitches))
	lift(what)
	_down.append([what, degree])
	struck_at = Time.get_ticks_msec()
	_ring_until = struck_at + LEAST_RING
	_hush()
	for pitch: int in hand_pitches:
		_note_on(pitch, LIVE_VELOCITY - (0 if pitch == hand_pitches[-1] else 8))


## It comes back up: the chord rings a moment, and stops when nothing holds
## one down.
func lift(what: Variant = POINTER) -> void:
	var still: Array[Array] = []
	for down: Array in _down:
		if not is_same(down[0], what):
			still.append(down)
	_down = still


## The chord in the hands while it sounds (held, or ringing), or nothing.
func singing_hand() -> PackedInt32Array:
	if _sounding.is_empty() and _down.is_empty():
		return PackedInt32Array()
	return hand_pitches


## The head poked and its note, while it sings alone: (head, pitch), or (-1,
## -1).
func poked() -> Vector2i:
	if _poke.x < 0 or Time.get_ticks_msec() > _poke.z:
		return Vector2i(-1, -1)
	return Vector2i(_poke.x, _poke.y)


## TAKE BACK: what the last press wrote over in the synthesizer is put back
## (its notes, and its sound if the press brought the choir's), and the
## choir's style as it was then.
func take_back() -> void:
	var memo: Variant = plug.take_back()
	if memo is ChoirStyle:
		style = (memo as ChoirStyle).copy()


## One of the SOUND buttons: the synthesizer gets that choir sound, at the
## choir's level for it (`SOUNDS`).
func choose_sound(index: int) -> void:
	var patch: Patch = Patch.find(Track.SYNTH, SOUNDS[index][1])
	if patch == null or plug.loose:
		return
	music.apply_patch(track, patch)
	var own: float = patch.params.get("level", music.param_info("level", track)["default"])
	music.set_param("level", own * db_to_linear(SOUNDS[index][2]), track)
	if not music.playing:
		# Heard on the chord tried last, or on chord 1.
		strike(hand.degree if hand != null else 0, &"sound")
		lift(&"sound")


## How many bars a SING press writes now: as the screen says.
func sing_bars() -> int:
	return maxi(style.to_part().steps_in(music.song) / Song.STEPS_PER_BAR, 1)


## Where on the screen a part is, or a point along VOWEL's travel
## (`vowel_at:0.5`), where a drag takes the cap.
func point_of(id: String) -> Vector2:
	if not id.begins_with(VOWEL_AT):
		return super(id)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var along: float = id.trim_prefix(VOWEL_AT).to_float()
	var at: Vector3 = body.vowel.to_global(Vector3(ChoirVowel.x_of(along), ChoirVowel.CAP.y, 0.0))
	if camera == null or camera.is_position_behind(at):
		return Vector2.INF
	return camera.unproject_position(at)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.id == PlugPanel.TAKE_BACK:
		take_back()
		return
	match pressed.kind:
		CHORD:
			hold(POINTER, [pressed])
			strike(pressed.index)
		SING:
			sing(pressed.index)
		SOUND:
			choose_sound(pressed.index)
		HEAD:
			_poke_head(pressed.index)
	if pressed.id == PLAY:
		_ensure_notes()
		music.set_playing(not music.playing)
	elif pressed == body.vowel.cap or pressed == body.vowel.slot:
		_take_vowel(pressed == body.vowel.slot)
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind in [SING, SOUND]:
		button.flash(0.5)


func _release(released: GearPart) -> void:
	if released.kind == CHORD:
		lift(POINTER)
	elif released == body.vowel.cap or released == body.vowel.slot:
		_let_go_of_vowel()


func _drag(held: GearPart, _by: Vector2, _fine: bool) -> bool:
	if held != body.vowel.cap and held != body.vowel.slot:
		return false
	var along: float = _along(_pointer)
	if not is_nan(along):
		set_vowel(along - _grip)
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if over == body.vowel.cap or over == body.vowel.slot:
		set_vowel(vowel() + notches * (0.01 if fine else 0.04))
		return
	super(over, notches, fine)


func _names(on: GearPart) -> String:
	if on.id == PlugPanel.TAKE_BACK:
		return body.lamps.take_back_says()
	if on == body.vowel.cap or on == body.vowel.slot:
		return "VOWEL  %s" % _vowel_words()
	if on.kind == HEAD:
		var pitch: int = singers.pitches[on.index]
		var sung: String = music.song.key.spell(pitch) if pitch >= 0 else "nothing now"
		var asleep: String = "  asleep" if (on as ChoirHead).asleep else ""
		return "SINGER %d  %s%s" % [on.index + 1, sung, asleep]
	if on.kind == CHORD:
		var chord: Chord = Chord.new(music.song.key, on.index, ChoirStyle.COLOUR)
		return "CHORD %d  %s" % [on.index + 1, chord.name()]
	if on.kind == SING:
		return "SING  %s" % ChoirStyle.RHYTHMS[on.index]
	return super(on)


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if PlugPanel.is_take_back(event):
		take_back()
		poke(part(PlugPanel.TAKE_BACK))
		return true
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		_ensure_notes()
		music.set_playing(not music.playing)
		poke(part(PLAY))
		return true
	if key == null or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	var code: Key = key.physical_keycode
	var chord: int = CHORD_KEYS.find(code)
	if chord >= 0:
		if key.pressed and not key.echo:
			hold(code, [part("%s:%d" % [CHORD, chord])])
			strike(chord, code)
		elif not key.pressed:
			lift(code)
			let_go(code)
		return true
	if key.pressed and not key.echo:
		return _letter(code)
	return false


func _focus_changed() -> void:
	if not focused:
		_down.clear()
		_let_go_of_vowel()
		_hush()


# --- inside ---


## A letter of the computer keyboard that works a part: whether it was one.
func _letter(code: Key) -> bool:
	var sung: int = SING_KEYS.find(code)
	if sung >= 0:
		sing(sung)
		poke(part("%s:%d" % [SING, sung]))
		return true
	match code:
		KEY_Q, KEY_W:
			# A vowel down or up, from the nearest.
			var at: float = roundf(vowel() / VOWEL_STEP) * VOWEL_STEP
			set_vowel(at + (VOWEL_STEP if code == KEY_W else -VOWEL_STEP))
			poke(body.vowel.cap)
		KEY_D, KEY_F:
			set_mouths_at(style.mouths - 1 + (1 if code == KEY_F else -1))
			poke(part(MOUTHS_ID))
		KEY_A, KEY_S:
			set_size(style.size + (1 if code == KEY_A else -1))
			poke(part(SIZE_ID))
		KEY_BRACKETLEFT, KEY_BRACKETRIGHT:
			var at: int = maxi(_sound_index(), 0)
			choose_sound(posmod(at + (1 if code == KEY_BRACKETRIGHT else -1), SOUNDS.size()))
			poke(part("%s:%d" % [SOUND, _sound_index()]))
		_:
			return false
	return true


## The pointer took VOWEL's cap (or the slot, which puts the cap there): a
## hand on the synthesizer's cutoff until it lets go.
func _take_vowel(on_slot: bool) -> void:
	var along: float = _along(_pointer)
	# Held where the cap is shown (a frame behind a sound just changed).
	_grip = 0.0 if on_slot or is_nan(along) else along - body.vowel.at
	if on_slot:
		active = body.vowel.cap
		hold(POINTER, [body.vowel.cap])
		if not is_nan(along):
			set_vowel(along)
	_holding_vowel = track
	music.hold_knob("cutoff", track, true)


func _let_go_of_vowel() -> void:
	if _holding_vowel >= 0:
		music.hold_knob("cutoff", _holding_vowel, false)
		_holding_vowel = -1


## Where along VOWEL's travel a point of the screen is, on the deck's plane;
## NAN if the pointer's ray misses it.
func _along(screen_point: Vector2) -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return NAN
	var slider: ChoirVowel = body.vowel
	var up: Vector3 = slider.global_basis.y.normalized()
	var plane: Plane = Plane(up, slider.global_position + up * ChoirVowel.CAP.y)
	var hit_at: Variant = plane.intersects_ray(
		camera.project_ray_origin(screen_point), camera.project_ray_normal(screen_point)
	)
	return NAN if hit_at == null else slider.along_of(hit_at)


## What VOWEL says on the line under the hint: the vowel, and how it sounds.
func _vowel_words() -> String:
	var at: float = vowel() * (ChoirVowel.VOWELS.size() - 1)
	var nearest: int = clampi(roundi(at), 0, ChoirVowel.VOWELS.size() - 1)
	var said: String = ChoirVowel.SOUNDS_LIKE[nearest]
	var low: int = clampi(floori(at), 0, ChoirVowel.VOWELS.size() - 2)
	if absf(at - nearest) > 0.15:
		said = "%s TO %s" % [ChoirVowel.SOUNDS_LIKE[low], ChoirVowel.SOUNDS_LIKE[low + 1]]
	if roundf(music.get_param("filter_type", track)) != VOWEL_TYPE:
		said += "  (moving it puts the vowel filter on)"
	return said


## A head clicked: it sings its note alone (the one it sings now, or its
## note of the chord tried last, or of the song's chord heard).
func _poke_head(index: int) -> void:
	var pitch: int = singers.pitches[index]
	if pitch < 0:
		var degree: int = hand.degree if hand != null else music.song.progression.at(0)
		var chord: Chord = Chord.new(music.song.key, degree, ChoirStyle.COLOUR)
		var all: PackedInt32Array = style.pitches_of(chord, PackedInt32Array())
		var heads: Array[int] = ChoirSingers.heads_for(all.size())
		var at: int = heads.find(index)
		pitch = all[at] if at >= 0 else all[all.size() - 1]
	_poke = Vector3i(index, pitch, Time.get_ticks_msec() + POKE_RING)
	music.preview_note(track, pitch, LIVE_VELOCITY, RING_STEPS)


## Write the synthesizer's whole track over in the choir's style, on the
## song's chords as they are; and its choir sound if it has none of the
## three.
func _write(gesture: StringName = &"") -> void:
	if _sound_index() < 0:
		var patch: Patch = Patch.find(Track.SYNTH, SOUNDS[0][1])
		if patch != null:
			music.apply_patch(track, patch)
			var own: float = patch.params.get("level", 0.2)
			music.set_param("level", own * db_to_linear(SOUNDS[0][2]), track)
	var made: ChordPart = style.to_part()
	plug.send(made.render(music.song), made.steps_in(music.song), PackedInt32Array(), gesture)


## What TAKE BACK gives back to it: its style as it was before a press.
func _memo() -> ChoirStyle:
	return style.copy()


## The synthesizer sings the choir's style if it has nothing else: written
## the first time PLAY is pressed on an empty one, so that the loop sings.
func _ensure_notes() -> void:
	if music.song.tracks[track].is_empty():
		plug.writing(&"", _memo())
		_write()


## Which SOUND button its synthesizer's sound is, or -1.
func _sound_index() -> int:
	var patch: String = music.song.tracks[track].patch
	for index: int in SOUNDS.size():
		if SOUNDS[index][1] == patch:
			return index
	return -1


## The voices of a chord sung, without its root: what the next is led from.
func _upper(pitches: PackedInt32Array) -> PackedInt32Array:
	if pitches.size() <= ChoirStyle.VOICES - 1:
		return pitches
	return pitches.slice(1)


## One note from the hands. While the synthesizer records (its REC) a note
## that ends by itself, never recorded: the choir writes with SING.
func _note_on(pitch: int, velocity: int) -> void:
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
	for pitch: int in _sounding:
		music.note_off(track, pitch)
	_sounding.clear()


## Its style as far as the synthesizer's notes tell it.
func _read_style() -> void:
	style = ChoirStyle.heard(music.song, track, style)


func _on_song_loaded() -> void:
	_hush()
	_down.clear()
	hand = null
	hand_pitches = PackedInt32Array()
	_read_style()
