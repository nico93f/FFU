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
## moment on the keys. The song's chords are what the easy machines write
## over: a chord typed here changes no note already written (iteration 15,
## package B; until then the parts that followed the chords were written
## again at once), and an easy machine used again writes over its notes on
## the new chords.
##
## The synth tracks with nothing on them take the progression's length
## whenever it changes (anywhere), so the song's loop is as long as its
## chords before anything plays them.
##
## Its screen has two pages, switched by the rocker at the right of the PLAY
## row (or A): the chords, as above, and ARRANGE (`ArrangePage`), where the
## song is arranged in sections on the screen itself, a touchscreen, and the
## camera leans in to it. The chords page edits the chords of the section
## the song is on: the one heard while it plays, the one chosen on the
## ARRANGE page while it is stopped.
##
## The object and its lights are `StudioLaptopBody`, the screen
## `StudioLaptopScreen` (and `ArrangeScreen`). Docs: "As built by package D"
## in docs/specs/08-easy-instruments.md, and "As built by package B" in
## docs/specs/11-song-structure.md.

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
## The rocker that switches the screen's page, and the pages.
const PAGE_ID: String = "page"
const CHORDS_PAGE: int = 0
const ARRANGE_PAGE: int = 1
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
	KEY_A: PAGE_ID,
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
	PAGE_ID: "A",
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
## How far the camera is from the screen on the ARRANGE page, in metres.
const ARRANGE_DISTANCE: float = 0.74
## Where the hands wait on the ARRANGE page: this far out to either side of
## the screen's middle, this high over the keys.
const SCREEN_HANDS: Vector2 = Vector2(0.95, 0.12)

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
## How the song's chords are named on the blocks and the keys: plain (Dm),
## or as the Chord Bar last wrote them into its synthesizer (Dm7 when it
## plays sevenths: the studio tells it, `ChordBar.wrote`). For a song loaded,
## as its keys' notes are (`ChordBarStyle.colour_heard`), or plain.
var chord_colour: StringName = Chord.PLAIN:
	set(to):
		chord_colour = to
		if strip != null and strip.colour != to:
			strip.colour = to
		if body != null:
			body.rename_chords()
## Which page the screen shows: the chords, or ARRANGE.
var page: int = CHORDS_PAGE
## The ARRANGE page.
var arrange: ArrangePage
## Where the pointer last was on the game's screen, for a line drawn along
## a lane of knobs (`ArrangeKnobs.screen_pixel`).
var pointer: Vector2 = Vector2.ZERO

## The progression as it was before BARS - cut it, to give back what was
## cut when it is made longer again; null if nothing was.
var _cut: Progression = null
## Taps on the pad, in msec, for the tempo.
var _taps: Array[int] = []
var _dragged: bool = false
## The section the cursor's bar is in: another shown, the cursor starts on its
## first bar again.
var _cursor_in: int = 0
## The close view of each page: down at the keys, or leaning in to the screen.
var _chords_view: View
var _arrange_view: View
## The hands of each page: at the near edge, or waiting either side of the
## screen, so that a finger reaches in from the side instead of across it
## from behind the camera.
var _keys_hands: GearHands
var _screen_hands: GearHands
## The god mode panel's line of shared loops, and what it was worked out for.
var _loops_asked: Array = []
var _loops_said: String = ""


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	add_to_group(GodBook.GROUP)
	gear_name = NAME
	reach = 2.3
	var top: float = StudioLaptopBody.TOP
	var near: float = StudioLaptopBody.NEAR_Z
	stand_at = Vector3(0.0, 0.0, near + 0.5)
	# Put down on the room's side: behind the back row the player would be
	# shut in between the instruments and the wall.
	exit_at = Vector3(0.0, 0.0, Studio.BACK_ROW_EXIT)
	# Over the player's head, looking down at the keys and the screen.
	_chords_view = View.new(
		Vector3(0.0, top + 0.76, 0.78), Vector3(0.0, top + 0.1, -0.25), 50.0, 1.0
	)
	close_view = _chords_view
	# ARRANGE: square on to the screen, near enough that it fills the picture.
	var middle: Vector3 = StudioLaptopBody.screen_middle()
	var facing: Vector3 = StudioLaptopBody.screen_facing()
	_arrange_view = View.new(middle + facing * ARRANGE_DISTANCE, middle - facing * 0.02, 50.0, 1.0)
	# Tab: up over the lid and the sofa, out through the glass at the party.
	room_view = View.new(Vector3(0.0, top + 0.95, 0.9), Vector3(0.0, 1.15, -8.0), 66.0, 0.0)
	strip = GearProgression.new(-1, String(BAR))
	arrange = ArrangePage.new(self)
	screen = StudioLaptopScreen.new(self)
	body = StudioLaptopBody.new(self, screen)
	add_child(body)
	# The chords page square on to its keys, leaning towards the screen that
	# stands 61 degrees up from them (iteration 17, package C: `GearFace`).
	face = GearFace.new(self, body.deck, [body])
	face.lean = 0.42
	face.section("THE SCREEN", [GearFace.SCREEN], body.lid)
	face.section("THE CHORDS", ["chord:", "bar:"])
	face.section("NAMED PROGRESSIONS", ["preset:", LAND_ID])
	face.section(
		"KEY, BARS, TEMPO", ["root:", SCALE_ID, "bars:", "tempo:", PAD_ID, PLAY_ID, "wipe"]
	)
	_chords_view = face.view
	close_view = _chords_view
	_keys_hands = GearHands.new(Vector3(-0.34, top, near - 0.02), Vector3(0.34, top, near - 0.02))
	var beside: Vector3 = StudioLaptopBody.screen_middle() + Vector3(SCREEN_HANDS.x, 0.0, 0.0)
	beside.y = top + SCREEN_HANDS.y
	_screen_hands = GearHands.new(beside * Vector3(-1.0, 1.0, 1.0), beside, 0.0)
	for pair: GearHands in [_keys_hands, _screen_hands]:
		pair.visible = false
		add_child(pair)
	hands = _keys_hands


func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if focused and mouse != null:
		pointer = mouse.position
	super(event)


func _ready() -> void:
	# The lanes drawn on ARRANGE go back to where the song has a knob now,
	# after it was turned (a starting point on the master, a knob turned).
	music.lanes_follow_knobs = true
	# (Entering the tree switched it on.)
	_screen_hands.set_process(false)
	music.step_started.connect(_on_step)
	music.song_loaded.connect(_on_song_loaded)
	music.chords_changed.connect(_fit_empty_tracks)
	# The chord keys are named in the song's key: a new key or scale (or song)
	# renames them.
	music.chords_changed.connect(body.rename_chords)
	chord_colour = Chord.PLAIN


func _process(_delta: float) -> void:
	if waiting >= 0 and not music.playing:
		_choose(waiting)
	arrange.update()
	if music.song.section != _cursor_in:
		_cursor_in = music.song.section
		cursor = 0
		_cut = null


# --- for the rest of the game, the screen, tests and the screenshot tool ---


func prompt() -> String:
	return "E  write the song's chords"


func hint() -> String:
	if looking_at_room:
		return "Space  play, stop      Tab  back to the keys      right mouse  look      Esc  leave"
	if page == ARRANGE_PAGE:
		return (
			"click a block  edit it      tap a bar  mute      B  beats      drag along a lane  draw it"
			+ "      by a name  its loop, bars, lane      C  copy   S  share      Space  play"
			+ "      Esc  leave"
		)
	return (
		"1-7  a chord      click a bar  where it goes      Q-T  lo-fi   Y-P  house"
		+ "      A  arrange      Space  play      Tab  look out      Esc  leave"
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
	var words: String = ""
	if found is ScreenSpot:
		words = arrange.says(part_id)
	elif found != null and found.kind == CHORD:
		var chord: Chord = Chord.new(music.song.key, found.index, strip.colour)
		words = "CHORD %d  %s  INTO BAR %d" % [chord.number(), chord.name(), cursor + 1]
	elif found != null and found.kind == PRESET:
		var entry: ChordBook.Entry = ChordBook.entry(found.index)
		words = "%s  %s  %s" % [entry.name.to_upper(), entry.numerals, entry.scale.to_upper()]
	elif found != null and found.kind == BAR:
		words = "BAR %d  CLICK: PUT THE NEXT CHORD HERE" % (found.index + 1)
	elif part_id == PAGE_ID:
		words = "THE SCREEN: ARRANGE THE SONG IN SECTIONS"
	return words


## For the line under the hint: what the screen says of the part (`says`),
## or what every instrument says of it. Nothing on ARRANGE's touchscreen,
## which says what is under the pointer along its own foot.
func _names(on: GearPart) -> String:
	if on is ScreenSpot and page == ARRANGE_PAGE:
		return ""
	var said: String = says(on.id)
	return said if not said.is_empty() else super(on)


## Where a part is on the screen, as for any instrument; and for a lane of
## knobs on ARRANGE, a cell at a height: `auto:8:3@0.9` is the bass's lane
## on bar 4, nine tenths of the way up (`ArrangeKnobs.point_at`); and a beat
## of a cell or a bar's number: `mute:0:7@3` is the kick on bar 8's last
## beat, `column:7@3` that beat for the whole song (`ArrangeMutes.point_at`).
func point_of(id: String) -> Vector2:
	if not "@" in id:
		return super(id)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var beat: bool = id.begins_with(ArrangeMutes.MUTE) or id.begins_with(ArrangeMutes.COLUMN)
	var at: Vector3 = arrange.mutes.point_at(id) if beat else arrange.knobs.point_at(id)
	if camera == null or at == Vector3.INF or camera.is_position_behind(at):
		return Vector2.INF
	return camera.unproject_position(at)


## A double click on a block of the ARRANGE page plays from it; on a track's
## loop button, it makes a shared loop the section's own (iteration 15,
## package G: one gesture, its chooser showing it).
func press(pressed: GearPart, double_click: bool = false) -> void:
	super(pressed, double_click)
	if double_click and pressed is ScreenSpot and pressed.kind == ArrangePage.BLOCK:
		arrange.listen_here()
	if double_click and pressed is ScreenSpot and pressed.kind == ArrangeLoops.LINK:
		arrange.loops.make_own(pressed.index)


## Its entry in the god mode panel (iteration 12's registry): the riser that
## ARRANGE's RISER lane sweeps over a build, turned by hand on the party's
## song (iteration 14, package C), to hear what it is.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section("Arranging", true, "What ARRANGE on the studio's laptop draws over a section.")
	(
		book
		. slider(&"arrange.riser", "Riser at the party", 0.0, 1.0, _riser, _set_riser)
		. back_to(0.0)
		. said("The RISER lane's noise sweep, by hand on the party's song: up is all of it.")
	)
	# Iteration 15, package G: loops shared between sections.
	book.info(&"arrange.loops", "Shared loops", _shared_loops)
	book.button(&"arrange.own_all", "Every loop its own", _own_every_loop).said(
		"The studio's song: every loop shared between sections made a copy of its own."
	)


## Show a page on the screen (`CHORDS_PAGE`, `ARRANGE_PAGE`); the camera
## leans in to the screen for ARRANGE, and back.
func show_page(which: int) -> void:
	if which == page:
		return
	page = which
	arrange.stop_naming()
	# What the pointer was on, on the other page, is not there any more.
	release()
	_hover(null)
	close_view = _arrange_view if page == ARRANGE_PAGE else _chords_view
	var other: GearHands = _screen_hands if page == ARRANGE_PAGE else _keys_hands
	hands.lift_all()
	hands.appear(false)
	hands = other
	hands.appear(focused)
	show_room(false)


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
	if arrange.press(pressed):
		return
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
		PAGE_ID:
			show_page(CHORDS_PAGE if page == ARRANGE_PAGE else ARRANGE_PAGE)
		PAD_ID:
			_dragged = false
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind in [ROOT, TEMPO, BARS, CHORD]:
		button.flash(0.5)


func _release(released: GearPart) -> void:
	arrange.release(released)
	if released.id == PAD_ID and not _dragged:
		tap_tempo()


func _slides(from: GearPart, onto: GearPart) -> bool:
	return arrange.slides(from, onto)


## Dragging on the pad: up or right is faster. Along a lane of knobs on
## ARRANGE: a line is drawn (the pointer may wander off the lane); along
## the beats of a row, they are muted.
func _drag(held: GearPart, by: Vector2, fine: bool) -> bool:
	if arrange.drag(held):
		return true
	if held.id != PAD_ID:
		return false
	_dragged = true
	_taps.clear()
	var moved: float = (by.x - by.y) * TEMPO_PER_PIXEL * (0.25 if fine else 1.0)
	set_tempo(music.song.tempo + moved + signf(moved) * 0.49)
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if arrange.wheel(over, notches, fine):
		return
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
			if page == ARRANGE_PAGE:
				# The song from its top, as the page's PLAY.
				arrange.do(ArrangePage.TOP_ID)
			else:
				music.set_playing(not music.playing)
			poke(part(PLAY_ID) if page == CHORDS_PAGE else part(ArrangePage.TOP_ID))
		return true
	var key: InputEventKey = event as InputEventKey
	if key == null or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if page == ARRANGE_PAGE and key.physical_keycode != KEY_A:
		return arrange.key(key)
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
	arrange.stop_naming()


## While the ARRANGE page is typing a section's name, every key goes to it.
func _name_key(event: InputEvent) -> bool:
	return arrange.type_key(event) or super(event)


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


func _riser() -> float:
	return Music.get_param("riser")


func _set_riser(amount: float) -> void:
	Music.set_param("riser", amount)


## The loops shared between the studio song's sections, in words (worked
## out again only when the song has changed: the panel asks every frame).
func _shared_loops() -> String:
	var asked: Array = [music.song, music.revision]
	if asked != _loops_asked:
		_loops_asked = asked
		_loops_said = SectionLoops.summary(music.song, music.tracks_used())
	return _loops_said


## Every loop of the studio's song that is shared made a copy of its own.
func _own_every_loop() -> void:
	var song: Song = music.song
	for index: int in song.sections.size():
		var shared: Array[int] = []
		for track: int in song.tracks.size():
			if SectionLoops.is_shared(song, index, track):
				shared.append(track)
		if not shared.is_empty():
			music.own_loops(index, shared)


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
	# The chords named as the keys' notes play them, if they are a colour's.
	var keys: int = music.song.track_index(&"keys")
	var heard: StringName = &""
	if keys >= 0 and not music.song.tracks[keys].is_empty():
		heard = ChordBarStyle.colour_heard(music.song, keys)
	chord_colour = heard if not heard.is_empty() else Chord.PLAIN


## The synth tracks that have nothing on them (no notes) take the
## progression's length whenever the chords change, from here or anywhere,
## so that the song loops its chords before anything plays them: the song's
## synth tracks (`SongPlayer.synths_used`: the bass, keys and lead and every
## synthesizer's, SYNTH 4's `keys_3` since iteration 15's package D2). Tracks
## with notes, and the drums, are left as they are: the easy machines write
## over the chords as they are when they are used (iteration 15, package B).
func _fit_empty_tracks() -> void:
	var steps: int = music.song.progression.size() * Song.STEPS_PER_BAR
	for index: int in music.synths_used():
		var track: Track = music.song.tracks[index]
		if not track.is_empty():
			continue
		if track.length != steps:
			music.set_track_length(index, steps)


## Let a chord be heard a moment on the keys: its root low, and the chord
## voiced over it as a keyboard player would.
func _preview(degree: int) -> void:
	var keys: int = music.song.track_index(&"keys")
	if keys < 0:
		return
	var low: int = ChordPart.LOW
	var span: Vector2i = ChordPart.VOICING
	var chord: Chord = Chord.new(music.song.key, degree, strip.colour)
	var pitches: PackedInt32Array = PackedInt32Array([chord.root_pitch(low - 12)])
	pitches.append_array(chord.voiced(PackedInt32Array(), span.x, span.y))
	for pitch: int in pitches:
		music.preview_note(keys, pitch, PREVIEW_VELOCITY, PREVIEW_STEPS)
