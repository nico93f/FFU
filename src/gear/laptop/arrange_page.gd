class_name ArrangePage
extends RefCounted
## The studio laptop's ARRANGE page: what its touchscreen does. The song is
## blocks along the top of the screen, one for each entry of its arrangement;
## one is chosen, and the tools and the grid under them are about its
## section:
##
## - NEW (an empty section after it), COPY (a copy after it, its own from
##   then on), SHARE (a section after it that shares every loop of it: a
##   loop changed in one is changed in both, its mutes, lanes and length
##   its own; iteration 15, package G), AGAIN (the same section once more
##   after it: change one, both change), REMOVE, MOVE earlier and later, 8
##   and 4 bars shorter or longer (a tap on the length steps through 4, 8,
##   16 and 32), NAME (from the list of `Section.NAMES`) and TYPE (a name
##   typed on the computer keyboard).
## - The grid: a row for each track the song plays, a column a bar. The
##   button right after a track's name is its loop: its own, or shared with
##   another section, and a tap brings up SHARE WITH and COPY FROM another
##   section, ITS OWN and EMPTY (iteration 15, package G: `loops`,
##   `ArrangeLoops`). A tap on a cell mutes the track on that bar or lets it
##   play; dragging along a row does the same to every bar passed. A tap on
##   a track's name does the whole row, on a bar's number the whole bar. The
##   next button at a name says the track plays only on the section's first
##   bar or its last (or of
##   every 4, 8, 16), and the switch in the grid's corner turns taps to
##   beats, and a bar's number to the whole song silent on a beat
##   (iteration 14, package C: `mutes`, `ArrangeMutes`).
## - A lane of knobs under a track's row, opened by the small knob at the end
##   of its name, and the MASTER row's (iteration 14, package B: `knobs`,
##   `ArrangeKnobs`): a line drawn along the bars, where the track's level,
##   cutoff, resonance, echo or reverb send (or the master's echo, reverb or
##   volume) goes over the section.
## - Under them, the six lanes of changes over time (`SectionLanes`):
##   dragged along, a stretch of bars (the filter opening over them, LOWS or
##   HIGHS coming in, the echo or the gate held on, the riser rising into a
##   drop); tapped, a stretch takes its next shape (the filter OPENS,
##   CLOSES, is held SHUT, then goes) and an empty bar gets one (the echo is
##   thrown on its last beat). A tap on a lane's name clears it.
## - FROM A LOOP turns the chosen section's loop into a whole song in a
##   genre's shape (`SongShapes`): the genre is guessed from the song's name
##   or tempo, and GENRE chooses another. Over a song that already has
##   sections it asks first (a second press).
## - PLAY from the top, FROM HERE (from the chosen block, on the next bar
##   line while playing; a double click on a block does the same), and LOOP
##   IT (the block playing goes round by itself: `SongPlayer.holds_section`).
##
## While the song is stopped the instruments edit the chosen section (it is
## shown to them: `choose_section`); while it plays they edit the one heard,
## and so does the progression page. Every edit goes through the laptop's
## song player.
##
## Its parts are `ScreenSpot`s on the screen, put where `ArrangeLayout` says
## and made when first needed; `StudioLaptop` hands it the presses, slides,
## wheel turns and keys of the page. The screen is `ArrangeScreen`.

const CHORDS_ID: String = "chords"
const GENRE_ID: String = "genre"
const LOOP_ID: String = "loop"
const NEW_ID: String = "new"
const COPY_ID: String = "copy"
const SHARE_ALL_ID: String = "share_all"
const AGAIN_ID: String = "again"
const REMOVE_ID: String = "remove"
const LENGTH_ID: String = "length"
const NAME_ID: String = "name"
const TYPE_ID: String = "type"
const TOP_ID: String = "top"
const HERE_ID: String = "here"
const HOLD_ID: String = "hold"
const BLOCK: StringName = &"block"
const MOVE: StringName = &"move"
const LONG: StringName = &"long"
const NAME: StringName = &"name"
const MUTE: StringName = ArrangeMutes.MUTE
const FX: StringName = &"fx"
const LANE: StringName = &"lane"

## How long a new, empty section is.
const NEW_BARS: int = 8
## The song player's meta that says which of its laptops was sat at last
## (its instance id: `_arranges`).
const ARRANGED_BY: StringName = &"arranged_by"
## The lengths a tap on the length steps through.
const LENGTHS: Array[int] = [4, 8, 16, 32]
## The most letters of a typed name.
const NAME_MOST: int = 14
## How long FROM A LOOP waits for its second press over a song of sections.
const CONFIRM_MSEC: int = 3000
## The keys of the computer keyboard, by the part they press (more in `key`:
## Left and Right, 1 to 8, Shift).
const KEYS: Dictionary[Key, String] = {
	KEY_N: NEW_ID,
	KEY_C: COPY_ID,
	KEY_S: SHARE_ALL_ID,
	KEY_R: AGAIN_ID,
	KEY_X: REMOVE_ID,
	KEY_DELETE: REMOVE_ID,
	KEY_BACKSPACE: REMOVE_ID,
	KEY_BRACKETLEFT: "move:-1",
	KEY_BRACKETRIGHT: "move:1",
	KEY_MINUS: "long:-4",
	KEY_EQUAL: "long:4",
	KEY_T: TYPE_ID,
	KEY_L: LOOP_ID,
	KEY_G: GENRE_ID,
	KEY_ENTER: HERE_ID,
	KEY_KP_ENTER: HERE_ID,
	KEY_H: HOLD_ID,
	KEY_B: ArrangeMutes.BEATS_ID,
}
## What the keys are printed as, on the screen's buttons.
const KEY_HINTS: Dictionary[String, String] = {
	CHORDS_ID: "A",
	GENRE_ID: "G",
	LOOP_ID: "L",
	NEW_ID: "N",
	COPY_ID: "C",
	SHARE_ALL_ID: "S",
	AGAIN_ID: "R",
	REMOVE_ID: "X",
	"move:-1": "[",
	"move:1": "]",
	"long:-8": "SHIFT -",
	"long:-4": "-",
	"long:4": "=",
	"long:8": "SHIFT =",
	TYPE_ID: "T",
	TOP_ID: "SPACE",
	HERE_ID: "ENTER",
	HOLD_ID: "H",
}

## The entry of the arrangement chosen for editing.
var chosen: int = 0
## Whether the list of names shows in place of the tools.
var listing: bool = false
## Whether a name is being typed, and what has been typed.
var naming: bool = false
var typed: String = ""
## The genre FROM A LOOP makes, and whether the player chose it: guessed
## again for every song.
var genre: StringName = SongShapes.LOFI
var genre_chosen: bool = false
## A stretch being drawn along a lane: its lane (or -1), and the bars it is
## drawn from and to.
var drawing: int = -1
var drawn_from: int = 0
var drawn_to: int = 0
## Where everything is now.
var layout: ArrangeLayout = ArrangeLayout.new()
## The node the spots lie on: on the screen, in its space.
var surface: Node3D
## The lanes of knobs: which are open, their chooser, a line being drawn.
var knobs: ArrangeKnobs
## The grid's mutes: bars, beats, the bars a track plays on.
var mutes: ArrangeMutes
## The loops of the chosen section's tracks: shared with another section,
## copied from one, its own.
var loops: ArrangeLoops

var _laptop: StudioLaptop
var _spots: Dictionary[String, ScreenSpot] = {}
## What the layout was made for, to make it again only when that changes.
var _laid_for: Array = []
## A slide from one cell to the next is under way (a release that is not).
var _sliding: bool = false
## Whether the stretch being drawn has been dragged off its first bar.
var _drawn_along: bool = false
var _confirm_until: int = 0
var _song: Song = null


func _init(laptop: StudioLaptop) -> void:
	_laptop = laptop
	knobs = ArrangeKnobs.new(laptop)
	mutes = ArrangeMutes.new(laptop)
	loops = ArrangeLoops.new(laptop)


# --- for the laptop ---


## Once a frame: the chosen section shown to the instruments while stopped,
## and the spots where the layout says. With two laptops or more on one song
## (iteration 18's package C), only the one last sat at shows its chosen
## block (`_arranges`): each would put its own back every frame.
func update() -> void:
	var music: SongPlayer = _laptop.music
	var song: Song = music.song
	if song != _song:
		_new_song(song)
	chosen = clampi(chosen, 0, song.arrangement.size() - 1)
	if _laptop.focused:
		music.set_meta(ARRANGED_BY, _laptop.get_instance_id())
	if not music.playing and song.section != section() and _arranges():
		music.choose_section(section())
	if _confirm_until > 0 and Time.get_ticks_msec() > _confirm_until:
		_confirm_until = 0
	knobs.update()
	_refresh()


## Whether this laptop shows its chosen block to the instruments while the
## song is stopped: it was the last of the song's laptops sat at, or none
## has been yet.
func _arranges() -> bool:
	var music: SongPlayer = _laptop.music
	var by: int = music.get_meta(ARRANGED_BY, 0)
	return by == 0 or by == _laptop.get_instance_id() or not is_instance_id_valid(by)


## The section chosen for editing.
func section() -> int:
	var song: Song = _laptop.music.song
	return song.arrangement[clampi(chosen, 0, song.arrangement.size() - 1)]


## Whether FROM A LOOP is waiting for its second press.
func confirming() -> bool:
	return _confirm_until > 0


## A press on one of the page's spots: true if it was one.
func press(pressed: GearPart) -> bool:
	if not pressed is ScreenSpot or _spots.get(pressed.id) != pressed:
		return false
	if naming and pressed.id != TYPE_ID:
		_finish_naming(true)
	if pressed.id != LOOP_ID:
		_confirm_until = 0
	var slid: bool = _sliding
	_sliding = false
	if knobs.press(pressed):
		# One chooser at a time in place of the tools.
		if knobs.choosing != ArrangeKnobs.NONE:
			mutes.choosing = ArrangeMutes.NONE
			loops.choosing = ArrangeLoops.NONE
	elif loops.press(pressed):
		pass
	elif mutes.press(pressed, slid):
		if mutes.choosing != ArrangeMutes.NONE:
			loops.choosing = ArrangeLoops.NONE
	elif pressed.kind == FX:
		_press_lane(pressed.index, pressed.second, slid)
	else:
		do(pressed.id, _laptop.shift)
	# Laid out again at once, so that the next press finds what it sees.
	_refresh()
	return true


## The pointer came up from a spot: a stretch drawn along a lane, or a line
## along a lane of knobs, is put in.
func release(released: GearPart) -> void:
	if knobs.release():
		_refresh()
		return
	if _sliding:
		return
	mutes.release()
	if drawing >= 0 and released.kind == FX:
		_put_stretch()
		_refresh()


## Whether the pointer held on one spot slides on to another: along a row of
## cells, or a lane.
func slides(from: GearPart, onto: GearPart) -> bool:
	var along: bool = (
		from is ScreenSpot
		and onto is ScreenSpot
		and from.kind == onto.kind
		and from.index == onto.index
		and (from.kind == MUTE or from.kind == FX)
	)
	_sliding = along
	return along


## The pointer moves holding a spot: a line along a lane of knobs, or a
## drag along beats. True while there is one (nothing slides then).
func drag(held: GearPart) -> bool:
	if knobs.drag(held):
		return true
	if mutes.drag(held):
		_refresh()
		return true
	return false


## The wheel over a spot: a block or the length is made longer or shorter
## (a bar at a time with Shift), the genre steps. True if it was one.
func wheel(over: GearPart, notches: int, fine: bool) -> bool:
	if not over is ScreenSpot or _spots.get(over.id) != over:
		return false
	if knobs.wheel(over, notches, fine):
		_refresh()
		return true
	match over.kind:
		BLOCK, &"length", LONG:
			if over.kind == BLOCK:
				choose(over.index)
			var song: Song = _laptop.music.song
			var bars: int = bars_of(song.sections[section()])
			_laptop.music.set_section_bars(
				section(), clampi(bars + notches * (1 if fine else 4), 1, Section.MOST_BARS)
			)
		&"genre":
			_step_genre(notches)
	_refresh()
	return true


## A key while the page shows: true if the page used it. (Space, A, Tab, Esc
## and 0 are the laptop's.)
func key(event: InputEventKey) -> bool:
	var code: Key = event.physical_keycode
	var id: String = ""
	if code == KEY_LEFT or code == KEY_RIGHT:
		if event.pressed:
			choose(chosen + (-1 if code == KEY_LEFT else 1))
			_refresh()
			_poke("%s:%d" % [BLOCK, chosen])
		return true
	var number: int = code - KEY_1
	if number >= 0 and number < Section.NAMES.size():
		id = "%s:%d" % [NAME, number]
	elif KEYS.has(code):
		id = KEYS[code]
		if event.shift_pressed or _laptop.shift:
			id = {"long:-4": "long:-8", "long:4": "long:8"}.get(id, id)
	elif code == KEY_E:
		# E leaves the other instruments; the laptop's chords page uses it, so
		# here it does nothing either.
		return true
	if id.is_empty():
		return false
	var held: StringName = StringName("arrange_%d" % code)
	if event.pressed and not event.echo:
		if id != LOOP_ID:
			_confirm_until = 0
		if naming:
			_finish_naming(true)
		do(id, event.shift_pressed or _laptop.shift)
		_refresh()
		var spot: ScreenSpot = _spots.get(id)
		if spot != null and spot.is_visible_in_tree():
			_laptop.hold(held, [spot])
	elif not event.pressed:
		_laptop.let_go(held)
	return true


## While a name is typed every key goes to it: letters, digits, a space and
## a dash; Backspace takes the last one back; Enter keeps it, Esc does not.
func type_key(event: InputEvent) -> bool:
	if not naming:
		return false
	var pressed: InputEventKey = event as InputEventKey
	if pressed == null:
		return event is InputEventAction
	if not pressed.pressed:
		return true
	var code: Key = pressed.physical_keycode
	if code == KEY_ENTER or code == KEY_KP_ENTER:
		_finish_naming(true)
		_refresh()
	elif code == KEY_ESCAPE:
		_finish_naming(false)
	elif code == KEY_BACKSPACE:
		typed = typed.substr(0, maxi(typed.length() - 1, 0))
	elif typed.length() < NAME_MOST:
		typed += _letter(code)
	return true


## Do what a part of the page does, by its id (its key does the same). With
## `shift`, the genre steps back.
func do(id: String, shift: bool = false) -> void:
	var pieces: PackedStringArray = id.split(":")
	var number: int = pieces[1].to_int() if pieces.size() > 1 else 0
	var music: SongPlayer = _laptop.music
	match pieces[0]:
		CHORDS_ID:
			_laptop.show_page(StudioLaptop.CHORDS_PAGE)
		GENRE_ID:
			_step_genre(-1 if shift else 1)
		LOOP_ID:
			from_a_loop()
		"block":
			choose(number)
		NEW_ID, COPY_ID, SHARE_ALL_ID:
			_add(pieces[0])
		AGAIN_ID:
			_again()
		REMOVE_ID:
			_remove()
		"move":
			_move(number)
		"long":
			var bars: int = bars_of(music.song.sections[section()])
			music.set_section_bars(section(), lengthened(bars, number))
		LENGTH_ID:
			_step_length()
		NAME_ID:
			if pieces.size() > 1:
				listing = false
				music.rename_section(section(), Section.NAMES[number])
			else:
				listing = not listing
				knobs.choosing = ArrangeKnobs.NONE
				mutes.choosing = ArrangeMutes.NONE
				loops.choosing = ArrangeLoops.NONE
		TYPE_ID:
			_start_naming()
		TOP_ID:
			if not music.playing:
				# From its top: on the party's clock it would start wherever
				# the party's count put it.
				music.plays_alone = true
			music.set_playing(not music.playing)
		HERE_ID:
			listen_here()
		HOLD_ID:
			_hold()
		ArrangeMutes.BEATS_ID:
			mutes.by_beat = not mutes.by_beat
		"lane":
			_set_spans(SectionLanes.cleared(spans(), number))


## Choose an entry of the arrangement for editing (while stopped the
## instruments then edit its section).
func choose(entry: int) -> void:
	var music: SongPlayer = _laptop.music
	chosen = clampi(entry, 0, music.song.arrangement.size() - 1)
	listing = false
	knobs.choosing = ArrangeKnobs.NONE
	mutes.choosing = ArrangeMutes.NONE
	loops.stop()
	if not music.playing:
		music.choose_section(section())


## Play from the chosen block: from its top, or on the next bar line while
## the song plays. On a clock of its own (`SongPlayer.plays_alone`): on the
## party's, which the studio's song keeps otherwise, it would be wherever
## the party's count put it, and take no jump.
func listen_here() -> void:
	var music: SongPlayer = _laptop.music
	music.plays_alone = true
	music.jump_to(chosen)
	if not music.playing:
		music.set_playing(true)


## FROM A LOOP: the chosen section's loop made into a whole song in the
## genre's shape, by mutes and changes over time only. Over a song that has
## sections already, the first press asks and the second does it.
func from_a_loop() -> void:
	var music: SongPlayer = _laptop.music
	var song: Song = music.song
	if song.sections.size() > 1 and _confirm_until == 0:
		_confirm_until = Time.get_ticks_msec() + CONFIRM_MSEC
		return
	_confirm_until = 0
	listing = false
	var loop: int = section()
	var rest: PackedFloat32Array = SectionLanes.rests(music)
	var parts: Array[SongShapes.Part] = SongShapes.parts(genre, song, loop, music.tracks_used())
	music.holds_section = false
	for index: int in range(song.sections.size() - 1, -1, -1):
		if index != loop:
			music.remove_section(index)
			if index < loop:
				loop -= 1
	var made: Dictionary[String, int] = {}
	var names: PackedStringArray = PackedStringArray()
	var order: PackedInt32Array = PackedInt32Array()
	for part: SongShapes.Part in parts:
		if part.again:
			order.append(made[part.name])
			continue
		# Every section shares the loop's loops (iteration 15, package G): the
		# loop is changed once for the whole song; a section's own is a press
		# on ARRANGE (ITS OWN, or COPY FROM).
		var index: int = music.add_section(part.name, part.bars, loop, -1, true)
		made[part.name] = index
		names.append(part.name)
		order.append(index)
		music.set_mutes(index, part.mutes)
		for track: int in part.only:
			music.set_only(index, track, part.only[track].x, part.only[track].y)
		for muted: Vector2i in part.beats:
			music.set_beat_mute(index, muted.x, muted.y, true)
		var changes: Array[Section.Change] = []
		music.set_changes(index, SectionLanes.write(changes, part.spans, rest, part.bars))
	music.set_arrangement(order)
	music.remove_section(loop)
	# Named while the loop was there, a section may have got a number.
	for index: int in names.size():
		if music.song.sections[index].name != names[index]:
			music.rename_section(index, names[index])
	chosen = 0
	if music.playing:
		music.jump_to(0)
	else:
		music.choose_section(section())


## The chosen section's stretches on the five lanes.
func spans() -> Array[SectionLanes.Span]:
	var music: SongPlayer = _laptop.music
	var here: Section = music.song.sections[section()]
	return SectionLanes.read(here.changes, SectionLanes.rests(music), here.length_in_bars())


## What a spot does, in a few words, for the line along the bottom.
func says(id: String) -> String:
	var spot: ScreenSpot = _spots.get(id)
	if spot == null:
		return ""
	var song: Song = _laptop.music.song
	var here: Section = song.sections[section()]
	var words: String = knobs.says(spot)
	if words.is_empty():
		words = loops.says(spot)
	if words.is_empty():
		words = mutes.says(spot)
	if not words.is_empty():
		return words
	match spot.kind:
		BLOCK:
			var entry: int = clampi(spot.index, 0, song.arrangement.size() - 1)
			var item: Section = song.sections[song.arrangement[entry]]
			var at: float = song.entry_start(entry) * 60.0 / song.tempo / Song.STEPS_PER_BEAT
			words = (
				"%s  %s  FROM %s:  CLICK TO EDIT IT, TWICE TO PLAY IT"
				% [item.name, ArrangeScreen.bars_text(bars_of(item)), ArrangeScreen.clock(at)]
			)
			var other: int = song.arrangement[entry]
			var used: Array[int] = _laptop.music.tracks_used()
			var shared: String = ArrangeLoops.shared_words(song, section(), other, used)
			if not shared.is_empty():
				words = (
					"%s  %s  SHARES  %s  WITH  %s"
					% [item.name, ArrangeScreen.bars_text(bars_of(item)), shared, here.name]
				)
		MOVE:
			words = "MOVE  %s  %s" % [here.name, "EARLIER" if spot.index < 0 else "LATER"]
		LONG:
			words = "%d BARS %s" % [absi(spot.index), "SHORTER" if spot.index < 0 else "LONGER"]
		FX:
			words = _says_lane(spot.index, spot.second)
		LANE:
			words = "CLEAR THE %s LANE OF  %s" % [SectionLanes.NAMES[spot.index], here.name]
		NAME:
			if id != NAME_ID:
				words = "CALL IT  %s" % Section.NAMES[spot.index]
	return words if not words.is_empty() else _says_button(id, here)


## A section's length in bars, as a whole number (0 bars is its loop's).
static func bars_of(here: Section) -> int:
	return maxi(ceili(here.length_in_bars()), 1)


## `bars` made `by` longer or shorter: to the next multiple of 4 (or 8) up,
## or the one down; under four bars, halved.
static func lengthened(bars: int, by: int) -> int:
	var step: int = absi(by)
	if by > 0:
		return mini((bars / step + 1) * step, Section.MOST_BARS)
	var down: int = ((bars - 1) / step) * step
	return down if down >= 1 else maxi(bars / 2, 1)


# --- the parts ---


func _press_lane(lane: int, bar: int, slid: bool) -> void:
	if slid and drawing == lane:
		drawn_to = bar
		_drawn_along = _drawn_along or bar != drawn_from
		return
	drawing = lane
	drawn_from = bar
	drawn_to = bar
	_drawn_along = false


## The stretch drawn along a lane goes in: over the bars dragged, or, for a
## tap, the bar's next shape.
func _put_stretch() -> void:
	var lane: int = drawing
	drawing = -1
	var now: Array[SectionLanes.Span] = spans()
	if _drawn_along:
		_set_spans(SectionLanes.paint(now, lane, drawn_from, drawn_to))
	else:
		_set_spans(SectionLanes.tap(now, lane, drawn_from))


func _set_spans(made: Array[SectionLanes.Span]) -> void:
	var music: SongPlayer = _laptop.music
	var here: Section = music.song.sections[section()]
	var rest: PackedFloat32Array = SectionLanes.rests(music)
	music.set_changes(
		section(), SectionLanes.write(here.changes, made, rest, here.length_in_bars())
	)


## NEW, COPY or SHARE (by its id): an empty section after the chosen block,
## a copy of its section, or a section that shares every loop of it.
func _add(how: String) -> void:
	var music: SongPlayer = _laptop.music
	var here: Section = music.song.sections[section()]
	var at: int = chosen + 1
	var index: int = -1
	if how == NEW_ID:
		index = music.add_section(_fresh_name(music.song), NEW_BARS, -1, at)
	else:
		index = music.add_section(here.name, here.bars, section(), at, how == SHARE_ALL_ID)
	if index >= 0:
		choose(at)


## The chosen section once more, right after itself.
func _again() -> void:
	var music: SongPlayer = _laptop.music
	var order: PackedInt32Array = music.song.arrangement.duplicate()
	if order.size() >= Song.MOST_ENTRIES:
		return
	order.insert(chosen + 1, section())
	music.set_arrangement(order)
	choose(chosen + 1)


## The chosen block out of the song: its section too, if it plays nowhere
## else. The last block stays.
func _remove() -> void:
	var music: SongPlayer = _laptop.music
	var order: PackedInt32Array = music.song.arrangement.duplicate()
	if order.size() <= 1:
		return
	var index: int = section()
	if order.count(index) == 1 and music.song.sections.size() > 1:
		music.remove_section(index)
	else:
		order.remove_at(chosen)
		music.set_arrangement(order)
	choose(mini(chosen, music.song.arrangement.size() - 1))


func _move(by: int) -> void:
	var music: SongPlayer = _laptop.music
	var order: PackedInt32Array = music.song.arrangement.duplicate()
	var to: int = chosen + by
	if to < 0 or to >= order.size():
		return
	var moved: int = order[chosen]
	order[chosen] = order[to]
	order[to] = moved
	music.set_arrangement(order)
	chosen = to


func _step_length() -> void:
	var music: SongPlayer = _laptop.music
	var bars: int = bars_of(music.song.sections[section()])
	var next: int = LENGTHS[0]
	for length: int in LENGTHS:
		if length > bars:
			next = length
			break
	music.set_section_bars(section(), next)


## LOOP IT: the block playing goes round by itself; switched on, the song
## goes to the chosen block first (and starts, if it was stopped).
func _hold() -> void:
	var music: SongPlayer = _laptop.music
	if music.shares != null:
		# What the studio hears changes: the song is its own from here.
		music.own()
	music.holds_section = not music.holds_section
	if music.holds_section:
		# Held round on its own clock: the party's would not hold it.
		music.plays_alone = true
	if music.holds_section and (not music.playing or music.entry != chosen):
		listen_here()


func _step_genre(by: int) -> void:
	genre = SongShapes.next(genre, by)
	genre_chosen = true


func _start_naming() -> void:
	listing = false
	naming = true
	typed = ""


func _finish_naming(keep: bool) -> void:
	if not naming:
		return
	naming = false
	if keep and not typed.strip_edges().is_empty():
		_laptop.music.rename_section(section(), typed)
	typed = ""


## Let go of a name being typed (keeping it): the laptop was left.
func stop_naming() -> void:
	_finish_naming(true)
	drawing = -1
	mutes.stop()
	knobs.stop()
	loops.stop()


# --- inside ---


func _new_song(song: Song) -> void:
	_song = song
	chosen = 0
	if _laptop.music.holds_section and _laptop.music.shares == null:
		_laptop.music.holds_section = false
	listing = false
	drawing = -1
	mutes.stop()
	loops.stop()
	_confirm_until = 0
	_finish_naming(false)
	genre = SongShapes.guess(song)
	genre_chosen = false


## The first name of the list no section has yet, or SECTION.
static func _fresh_name(song: Song) -> String:
	for name: String in Section.NAMES:
		if song.index_of_section(name) < 0:
			return name
	return "SECTION"


## What a key types into a name.
static func _letter(code: Key) -> String:
	if code >= KEY_A and code <= KEY_Z:
		return char(code)
	if code >= KEY_0 and code <= KEY_9:
		return char(code)
	if code == KEY_SPACE:
		return " "
	if code == KEY_MINUS:
		return "-"
	return ""


## The layout made again if what it shows has changed.
func _refresh() -> void:
	var song: Song = _laptop.music.song
	chosen = clampi(chosen, 0, song.arrangement.size() - 1)
	var wanted: Array = [
		_laptop.music.revision,
		song,
		song.arrangement,
		chosen,
		listing,
		song.sections.size(),
		knobs.open.duplicate(),
		knobs.choosing,
		mutes.choosing,
		mutes.by_beat,
		loops.choosing,
	]
	if wanted != _laid_for:
		_laid_for = wanted
		_lay_out(song)


## The spots where the layout says; the others hidden.
func _lay_out(song: Song) -> void:
	layout = ArrangeLayout.new(
		song, chosen, listing, knobs.open, knobs.choosing, mutes.choosing, loops.choosing
	)
	var pixels: Vector2 = Vector2(ArrangeLayout.WIDTH, ArrangeLayout.HEIGHT)
	var size: Vector2 = StudioLaptopBody.SCREEN_SIZE
	for id: String in _spots:
		if not layout.spots.has(id):
			_spots[id].visible = false
	for id: String in layout.spots:
		var spot: ScreenSpot = _spots.get(id)
		if spot == null:
			spot = ScreenSpot.new(id)
			_laptop.add_part(spot, surface, Vector3.ZERO)
			_spots[id] = spot
		spot.place(layout.spots[id], pixels, size)
		spot.visible = true


func _poke(id: String) -> void:
	var spot: ScreenSpot = _spots.get(id)
	if spot != null and spot.is_visible_in_tree():
		_laptop.poke(spot)


func _says_lane(lane: int, bar: int) -> String:
	var found: SectionLanes.Span = SectionLanes.at(spans(), lane, bar)
	var name: String = SectionLanes.NAMES[lane]
	if found != null:
		var next: int = SectionLanes.next_shape(lane, found.shape)
		var then: String = "TAKE IT AWAY" if next < 0 else SectionLanes.word(lane, next)
		return "%s %s:  TAP FOR  %s" % [name, SectionLanes.word(lane, found.shape), then]
	if lane == SectionLanes.ECHO:
		return "ECHO  BAR %d:  TAP TO THROW ITS LAST BEAT, DRAG TO HOLD IT ON" % (bar + 1)
	var shape: String = SectionLanes.word(lane, SectionLanes.first_shape(lane))
	return "%s  BAR %d:  DRAG ALONG THE BARS IT  %s  OVER" % [name, bar + 1, shape]


func _says_button(id: String, here: Section) -> String:
	var music: SongPlayer = _laptop.music
	var bars: int = SongShapes.bars_of(genre)
	var seconds: float = bars * 4.0 * 60.0 / music.song.tempo
	var guessed: String = "" if genre_chosen else "  (A GUESS)"
	var held: String = "KEEP PLAYING  %s  ROUND AND ROUND" % here.name
	var words: Dictionary[String, String] = {
		CHORDS_ID: "BACK TO THE CHORDS",
		GENRE_ID: "FROM A LOOP MAKES A  %s  SONG%s" % [SongShapes.label(genre), guessed],
		LOOP_ID:
		(
			"%s  INTO A WHOLE  %s  SONG:  %d BARS, %s"
			% [here.name, SongShapes.label(genre), bars, ArrangeScreen.clock(seconds)]
		),
		NEW_ID: "A NEW, EMPTY SECTION AFTER  %s" % here.name,
		COPY_ID: "A COPY OF  %s  AFTER IT, TO CHANGE ON ITS OWN" % here.name,
		SHARE_ALL_ID:
		(
			"A SECTION AFTER  %s  THAT SHARES ITS LOOPS (ONE CHANGED, BOTH CHANGE), ITS OWN MUTES"
			% here.name
		),
		AGAIN_ID: "%s  ONCE MORE: THE SAME SECTION, CHANGED TOGETHER" % here.name,
		REMOVE_ID: "TAKE THIS BLOCK OUT OF THE SONG",
		LENGTH_ID: "TAP FOR 4, 8, 16 OR 32 BARS",
		NAME_ID: "CLOSE THE NAMES" if listing else "NAME IT FROM A LIST",
		TYPE_ID: "TYPE A NAME, THEN ENTER",
		TOP_ID: "STOP" if music.playing else "PLAY THE SONG FROM THE TOP",
		HERE_ID: "PLAY FROM  %s" % here.name,
		HOLD_ID: "PLAY ON THROUGH THE SONG" if music.holds_section else held,
	}
	return words.get(id, "")
