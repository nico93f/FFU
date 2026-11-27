class_name StudioLaptop
extends Instrument
## The laptop in the studio: where the song's chords are made, and where a
## song is started and shaped. It is not the party's effects desk (`Laptop`);
## it shares its look. It plays the studio's song (`music`).
##
## The song's chord progression is a chord a bar, one to four bars (see
## `Progression`). On the laptop:
## - the CHORD PROGRESSION part (`GearProgression`, with no track) at the top
##   of the keyboard is the bars: a block each, in its chord's colour, the
##   bar being heard lit. A click on a block chooses the bar the next chord
##   goes into (the cursor, marked under it); the wheel steps its chord, as
##   on every instrument. A block with a plus is a bar past the end.
## - the seven chord keys (1 to 7, in the chords' colours, their names on
##   them) put that chord into the chosen bar, and the cursor moves on to the
##   next, so typing 2 5 1 6 writes ii V I vi; past the last bar it goes on
##   into a new one, and past the fourth back to the first.
## - BARS - and BARS + make the progression shorter or longer (one to four).
## - ten named starting progressions, five lo-fi and five house
##   (`ChordBook`): the song's chords and the scale they are written in; the
##   root stays the song's. One lands at once, or with the NOW / BAR switch
##   on BAR, while the loop plays, on the next bar line, as a clip is
##   launched.
## - KEY - and KEY + move the song's root a semitone, SCALE steps through the
##   scales (Shift back); SLOWER and FASTER (and the trackpad: drag it, turn the
##   wheel over it, or tap it in time) set the tempo; PLAY starts and stops
##   the loop; the red button (twice) starts again with an empty song.
##
## While the loop is stopped a chord put in, or a bar chosen, is heard a
## moment on the keys. A chord typed is heard in the song at once, as B's
## parts are written again at once (see "As built by package D" in
## docs/specs/08-easy-instruments.md).
##
## The synth tracks with nothing on them take the progression's length
## whenever it changes (anywhere), so the song's loop is as long as its
## chords before anything plays them.
##
## The object and its lights are `StudioLaptopBody`, the screen
## `StudioLaptopScreen`. Docs: "As built by package D" in
## docs/specs/08-easy-instruments.md.

const NAME: String = "studio_laptop"
## The kinds of part (`chord:3`, `preset:7`, `root:-1`...).
const BAR: StringName = &"bar"
const CHORD: StringName = &"chord"
const PRESET: StringName = &"preset"
const ROOT: StringName = &"root"
const TEMPO: StringName = &"tempo"
const BARS: StringName = &"bars"
const SCALE_ID: String = "scale"
const PLAY_ID: String = "play"
const PAD_ID: String = "pad"
const LAND_ID: String = "land"
## The keys of the computer keyboard, by what they press.
const CHORD_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7]
const PRESET_KEYS: Array[Key] = [
	KEY_Q, KEY_W, KEY_E, KEY_R, KEY_T, KEY_Y, KEY_U, KEY_I, KEY_O, KEY_P
]
const OTHER_KEYS: Dictionary[Key, String] = {
	KEY_MINUS: "bars:-1",
	KEY_EQUAL: "bars:1",
	KEY_Z: "root:-1",
	KEY_X: "root:1",
	KEY_C: SCALE_ID,
	KEY_COMMA: "tempo:-1",
	KEY_PERIOD: "tempo:1",
	KEY_B: LAND_ID,
}
## What is printed in front of each part for the computer keyboard.
const KEY_HINTS: Dictionary[String, String] = {
	"bars:-1": "-",
	"bars:1": "=",
	"root:-1": "Z",
	"root:1": "X",
	SCALE_ID: "C",
	"tempo:-1": ",",
	"tempo:1": ".",
	LAND_ID: "B",
}
## How a chord is heard while the loop is stopped: on the keys, this long.
const PREVIEW_STEPS: int = 6
const PREVIEW_VELOCITY: int = 84
## Tempo: by a key, by a pixel dragged on the pad, and the taps that count.
const TEMPO_STEP: float = 1.0
const TEMPO_PER_PIXEL: float = 0.2
const TAPS_FORGET_MSEC: int = 2000
const TAPS_COUNTED: int = 4
## How many steps before a bar line a progression waiting for it is put in:
## the engine reads a step ahead of what is heard, and what is heard lags
## the engine a little more.
const LAND_AHEAD: int = 2

## The bar the next chord goes into: 0 to 3, which may be one past the
## progression's end (a new bar).
var cursor: int = 0
## Whether a named progression chosen while the loop plays waits for the
## next bar line (the switch on BAR) or lands at once (NOW, as it starts).
var on_the_bar: bool = false
## A named progression waiting for the next bar line (`ChordBook` index), or
## -1.
var waiting: int = -1
var body: StudioLaptopBody
var screen: StudioLaptopScreen
## The song's progression as parts (`bar:0` to `bar:3`).
var strip: GearProgression

## The progression as it was before BARS - cut it, to give back what was
## cut when it is made longer again; null if nothing was.
var _cut: Progression = null
## Taps on the pad, in msec, for the tempo.
var _taps: Array[int] = []
var _dragged: bool = false


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 2.3
	var top: float = StudioLaptopBody.TOP
	var near: float = StudioLaptopBody.NEAR_Z
	stand_at = Vector3(0.0, 0.0, near + 0.5)
	# Put down on the room's side: behind the back row the player would be
	# shut in between the instruments and the wall.
	exit_at = Vector3(0.0, 0.0, Studio.BACK_ROW_EXIT)
	# Over the player's head, looking down at the keys and the screen.
	close_view = View.new(Vector3(0.0, top + 0.76, 0.78), Vector3(0.0, top + 0.1, -0.25), 50.0, 1.0)
	# Tab: up over the lid and the sofa, out through the glass at the party.
	room_view = View.new(Vector3(0.0, top + 0.95, 0.9), Vector3(0.0, 1.15, -8.0), 66.0, 0.0)
	strip = GearProgression.new(-1, String(BAR))
	screen = StudioLaptopScreen.new(self)
	body = StudioLaptopBody.new(self, screen)
	add_child(body)
	hands = GearHands.new(Vector3(-0.34, top, near - 0.02), Vector3(0.34, top, near - 0.02))
	hands.visible = false
	add_child(hands)


func _ready() -> void:
	music.step_started.connect(_on_step)
	music.song_loaded.connect(_on_song_loaded)
	music.chords_changed.connect(_fit_empty_tracks)
	# The chord keys are named in the song's key: a new key or scale (or song)
	# renames them.
	music.chords_changed.connect(body.rename_chords)
	music.part_changed.connect(_on_part_changed)
	_on_part_changed(music.song.track_index(&"keys"))


func _process(_delta: float) -> void:
	if waiting >= 0 and not music.playing:
		_choose(waiting)


# --- for the rest of the game, the screen, tests and the screenshot tool ---


func prompt() -> String:
	return "E  write the song's chords"


func hint() -> String:
	if looking_at_room:
		return "Space  play, stop      Tab  back to the keys      right mouse  look      Esc  leave"
	return (
		"1-7  a chord      click a bar  where it goes      Q-T  lo-fi   Y-P  house"
		+ "      Space  play      Tab  look out      Esc  leave"
	)


## The red button starts a new song; it empties no track of its own first.
func wipes() -> Array[int]:
	return []


func wipe_question() -> String:
	return "START AGAIN, EMPTY?"


## What a part does, in a few words, for the screen while the pointer is on
## it: "SUNDAY MORNING", "BARS +". Empty for none.
func says(part_id: String) -> String:
	var found: GearPart = part(part_id)
	if found == null:
		return ""
	match found.kind:
		CHORD:
			var chord: Chord = Chord.new(music.song.key, found.index, strip.colour)
			return "CHORD %d  %s  INTO BAR %d" % [chord.number(), chord.name(), cursor + 1]
		PRESET:
			var entry: ChordBook.Entry = ChordBook.entry(found.index)
			return "%s  %s  %s" % [entry.name.to_upper(), entry.numerals, entry.scale.to_upper()]
		BAR:
			return "BAR %d  CLICK: PUT THE NEXT CHORD HERE" % (found.index + 1)
	return ""


## Choose the bar the next chord goes into (0 to 3; a bar past the end is
## made when a chord goes in). While the loop is stopped its chord is heard.
func choose_bar(bar: int) -> void:
	cursor = clampi(bar, 0, Progression.MOST - 1)
	var chords: Progression = music.song.progression
	if cursor < chords.size() and not music.playing:
		_preview(chords.chords[cursor])


## Put a chord (0 to 6: chord 1 to 7) into the chosen bar, and move on.
func put_chord(degree: int) -> void:
	var chords: Progression = music.song.progression
	var bar: int = mini(cursor, chords.size())
	music.set_progression(chords.with_chord(bar, degree))
	if not music.playing:
		_preview(degree)
	cursor = bar + 1
	if cursor >= Progression.MOST:
		cursor = 0


## Make the progression shorter or longer by `by` bars (one to four bars).
## Bars cut off come back when it is made longer again, as notes past a
## pattern's end do; otherwise a new bar carries on the progression's own
## repeat (two chords become four as ABAB, not ABAA).
func lengthen(by: int) -> void:
	var chords: Progression = music.song.progression
	var bars: int = clampi(chords.size() + by, 1, Progression.MOST)
	if bars < chords.size() and not _starts(_cut, chords):
		_cut = chords.copy()
	var made: Progression = chords.resized(bars)
	if bars > chords.size():
		made = _grown(chords, bars)
	if not made.same_as(chords):
		music.set_progression(made)
	if cursor > bars:
		cursor = bars if bars < Progression.MOST else 0


## Choose a named progression (`ChordBook`): at once, or, with the switch
## on BAR and the loop playing, on the next bar line. Again while it waits:
## not.
func choose(index: int) -> void:
	if index == waiting:
		waiting = -1
	elif music.playing and on_the_bar:
		waiting = index
	else:
		_choose(index)


## The NOW / BAR switch: whether a named progression waits for the bar line
## while the loop plays. Flipped to NOW, one that waits lands at once.
func flip_landing() -> void:
	on_the_bar = not on_the_bar
	if not on_the_bar and waiting >= 0:
		_choose(waiting)


## Move the song's root by semitones, keeping its scale.
func move_root(by: int) -> void:
	var key: SongKey = music.song.key
	music.set_key(posmod(key.root + by, SongKey.NOTES_PER_OCTAVE), key.scale)


## Step through the scales (back for a negative number).
func step_scale(by: int) -> void:
	var names: PackedStringArray = SongKey.scale_names()
	var key: SongKey = music.song.key
	var at: int = names.find(key.scale)
	music.set_key(key.root, names[posmod(at + by, names.size())])


## Change the tempo by so many beats a minute, in whole ones.
func change_tempo(by: float) -> void:
	set_tempo(music.song.tempo + by)


func set_tempo(bpm: float) -> void:
	var info: Dictionary = music.param_info("tempo")
	var fitted: float = clampf(roundf(bpm), info.get("min", 20.0), info.get("max", 300.0))
	if fitted != music.song.tempo:
		music.set_param("tempo", fitted)


## A tap on the pad: three or more in time set the tempo to theirs.
func tap_tempo(at_msec: int = -1) -> void:
	var now: int = at_msec if at_msec >= 0 else Time.get_ticks_msec()
	if not _taps.is_empty() and now - _taps[_taps.size() - 1] > TAPS_FORGET_MSEC:
		_taps.clear()
	_taps.append(now)
	if _taps.size() > TAPS_COUNTED:
		_taps.remove_at(0)
	if _taps.size() >= 3:
		var beat: float = (_taps[_taps.size() - 1] - _taps[0]) / float(_taps.size() - 1)
		if beat > 0.0:
			set_tempo(60000.0 / beat)


## How many taps the pad is counting, for the screen.
func taps() -> int:
	return _taps.size()


# --- the parts ---


func _press(pressed: GearPart) -> void:
	match pressed.kind:
		BAR:
			choose_bar(pressed.index)
		CHORD:
			put_chord(pressed.index)
		PRESET:
			choose(pressed.index)
		ROOT:
			move_root(pressed.index)
		TEMPO:
			change_tempo(pressed.index * TEMPO_STEP)
		BARS:
			lengthen(pressed.index)
	match pressed.id:
		SCALE_ID:
			step_scale(-1 if shift else 1)
		PLAY_ID:
			music.set_playing(not music.playing)
		LAND_ID:
			flip_landing()
		PAD_ID:
			_dragged = false
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind in [ROOT, TEMPO, BARS, CHORD]:
		button.flash(0.5)


func _release(released: GearPart) -> void:
	if released.id == PAD_ID and not _dragged:
		tap_tempo()


## Dragging on the pad: up or right is faster.
func _drag(held: GearPart, by: Vector2, fine: bool) -> bool:
	if held.id != PAD_ID:
		return false
	_dragged = true
	_taps.clear()
	var moved: float = (by.x - by.y) * TEMPO_PER_PIXEL * (0.25 if fine else 1.0)
	set_tempo(music.song.tempo + moved + signf(moved) * 0.49)
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if over.kind == BAR:
		strip.step_block(over.index, notches)
	elif over.id == PAD_ID or over.kind == TEMPO:
		change_tempo(notches * TEMPO_STEP)
	elif over.kind == ROOT:
		move_root(notches)
	elif over.id == SCALE_ID:
		step_scale(notches)
	else:
		super(over, notches, fine)


func _key(event: InputEvent) -> bool:
	if event.is_action(Controls.PLAY_TOGGLE):
		if event.is_action_pressed(Controls.PLAY_TOGGLE):
			music.set_playing(not music.playing)
			poke(part(PLAY_ID))
		return true
	var key: InputEventKey = event as InputEventKey
	if key == null or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	var id: String = _id_of_key(key.physical_keycode)
	if id.is_empty():
		return _cursor_key(key)
	# The key is down on its part, a finger on it, for as long as it is held;
	# only the tempo's keys repeat.
	if key.pressed and (not key.echo or id.begins_with(String(TEMPO))):
		_press(part(id))
		hold(key.physical_keycode, [part(id)])
	elif not key.pressed:
		let_go(key.physical_keycode)
	return true


func _focus_changed() -> void:
	_taps.clear()


## The red button's second press: a new, empty song.
func _wiped() -> void:
	music.open_song(SongShelf.NEW_SONG)


# --- inside ---


## The part a key of the computer keyboard stands for, or "".
func _id_of_key(code: Key) -> String:
	var chord: int = CHORD_KEYS.find(code)
	if chord >= 0:
		return "%s:%d" % [CHORD, chord]
	var preset: int = PRESET_KEYS.find(code)
	if preset >= 0 and preset < ChordBook.size():
		return "%s:%d" % [PRESET, preset]
	return OTHER_KEYS.get(code, "")


## Left and right move the cursor along the bars.
func _cursor_key(key: InputEventKey) -> bool:
	var by: int = 0
	if key.physical_keycode == KEY_LEFT:
		by = -1
	elif key.physical_keycode == KEY_RIGHT:
		by = 1
	if by == 0:
		return false
	if key.pressed:
		var last: int = mini(music.song.progression.size(), Progression.MOST - 1)
		choose_bar(posmod(cursor + by, last + 1))
		poke(part("%s:%d" % [BAR, cursor]))
	return true


func _choose(index: int) -> void:
	waiting = -1
	var entry: ChordBook.Entry = ChordBook.entry(index)
	_cut = null
	music.set_progression(entry.chords)
	if music.song.key.scale != entry.scale:
		music.set_key(music.song.key.root, entry.scale)
	cursor = 0


## `chords` made `bars` long: with the bars that were cut off, if they
## were cut from these chords, or else carrying on their shortest repeat.
func _grown(chords: Progression, bars: int) -> Progression:
	var made: Progression = chords.copy()
	var kept: bool = _starts(_cut, chords)
	while made.size() < bars:
		var bar: int = made.size()
		if kept and bar < _cut.size():
			made.chords.append(_cut.chords[bar])
		else:
			made.chords.append(made.chords[bar - _period(made)])
	return made


## Whether `whole` is longer than `start` and begins with its chords.
static func _starts(whole: Progression, start: Progression) -> bool:
	if whole == null or whole.size() <= start.size():
		return false
	return whole.chords.slice(0, start.size()) == start.chords


## The fewest bars after which a progression repeats itself: 2 for ABA.
static func _period(chords: Progression) -> int:
	for period: int in range(1, chords.size()):
		var repeats: bool = true
		for bar: int in range(period, chords.size()):
			if chords.chords[bar] != chords.chords[bar - period]:
				repeats = false
				break
		if repeats:
			return period
	return chords.size()


## A named progression lands just before the bar line it waits for.
func _on_step(step: int) -> void:
	if waiting < 0:
		return
	var left: int = Song.STEPS_PER_BAR - step % Song.STEPS_PER_BAR
	var to_top: int = music.song.length - step
	if mini(left, to_top) <= LAND_AHEAD:
		_choose(waiting)


func _on_song_loaded() -> void:
	waiting = -1
	cursor = 0
	_cut = null
	_on_part_changed(music.song.track_index(&"keys"))


## The names on the blocks and keys are the chords as the keys play them:
## Dm7 when the keys' part plays sevenths.
func _on_part_changed(track: int) -> void:
	if track != music.song.track_index(&"keys"):
		return
	var part: ChordPart = music.chord_part(track)
	var colour: StringName = part.colour if part != null else Chord.PLAIN
	if colour != strip.colour:
		strip.colour = colour
	body.rename_chords()


## The synth tracks that have nothing on them (no notes, no part) take the
## progression's length whenever the chords change, from here or anywhere,
## so that the song loops its chords before anything plays them. Tracks
## with notes, and the drums, are left as they are.
func _fit_empty_tracks() -> void:
	var steps: int = music.song.progression.size() * Song.STEPS_PER_BAR
	for index: int in music.song.tracks.size():
		var track: Track = music.song.tracks[index]
		if track.is_drum() or not track.is_empty() or track.chord_part != null:
			continue
		if track.length != steps:
			music.set_track_length(index, steps)


## Let a chord be heard a moment on the keys: its root low, and the chord
## voiced over it as the keys would play it.
func _preview(degree: int) -> void:
	var keys: int = music.song.track_index(&"keys")
	if keys < 0:
		return
	var part: ChordPart = music.chord_part(keys)
	var low: int = part.low if part != null else ChordPart.LOW
	var span: Vector2i = part.voicing if part != null else ChordPart.VOICING
	var chord: Chord = Chord.new(music.song.key, degree, strip.colour)
	var pitches: PackedInt32Array = PackedInt32Array([chord.root_pitch(low - 12)])
	pitches.append_array(chord.voiced(PackedInt32Array(), span.x, span.y))
	for pitch: int in pitches:
		music.preview_note(keys, pitch, PREVIEW_VELOCITY, PREVIEW_STEPS)
