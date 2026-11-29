class_name BarPager
extends RefCounted
## Which bar of the pattern a row of sixteen step pads stands for. A pattern
## is up to eight bars (`Song.MAX_BARS`; four until iteration 15's package
## A) and the pads are one: bars are pages.
##
## The page follows the bar that is playing until a bar is asked for, and
## then stays on that one. Asking for the bar that is held lets it follow
## again.
##
## It is also where an instrument sets how many bars the pattern has, on the
## same buttons: LENGTH (`toggle_length`) makes the next bar button, or the
## next of the number keys 1 to 8, choose the length instead of the page.
## `press` is a bar button either way, and `light` lights the bar buttons and
## LENGTH the same on every instrument.
##
## The pattern is the instrument's own: each track loops a length of its own
## (package A of iteration 5), so the pager pages through, and sets the
## length of, the tracks the instrument plays (`tracks`): the drum machine's
## eight together, a keyboard's one. The song is as long as its longest
## track, so a one-bar drum loop plays four times under a four-bar chord
## progression, and each instrument shows its own bars.

## How many bars a pattern can have.
const MAX_BARS: int = Song.MAX_BARS
## The part an instrument has for it, and what it is lit in.
const LENGTH_ID: String = "length"
const LENGTH_COLOR: Color = Color(1.0, 0.35, 0.8)
## How brightly a bar button glows: the bar on show, another bar of the
## pattern, and how much the beat adds to the bar that is playing.
const SHOWN: float = 1.0
const OTHER: float = 0.12
const BEAT: float = 0.5
## How the sections that share the loop follow its section's name
## (`section`), the words for more of them, and the colour of sharing.
const SHARED: String = " + "
const MORE: String = "%d MORE"
const SHARED_TINT: Color = Color(1.0, 0.7, 0.2)

## Whether the page follows the bar that is playing.
var follow: bool = true
## Set while something on the page is being pointed at: the page then stays
## where it is though it follows, so that a pad does not change under a
## finger on its way down.
var frozen: bool = false
## Whether the bar buttons choose how long the pattern is, not which bar is
## on show: LENGTH is lit. It goes out when a length has been chosen.
var sets_length: bool = false
## The song player whose pattern it pages through and sets the length of.
var music: SongPlayer
## The tracks it pages through and sets the length of: a function that
## returns their indices in the song (the instrument's own tracks, which
## are read again each time). Not valid: every track of the song.
var tracks: Callable = Callable()

var _bar: int = 0
## What `section` said last, and what it was asked about.
var _asked: Array = []
var _said: String = ""


func _init(plays: SongPlayer) -> void:
	music = plays


## The bar on show.
func bar() -> int:
	if follow and music.playing and not frozen:
		_bar = playing_bar()
	return clampi(_bar, 0, bars() - 1)


## The indices of the tracks it pages through.
func own_tracks() -> Array[int]:
	var found: Array[int] = []
	if tracks.is_valid():
		found.assign(tracks.call())
	else:
		for index: int in music.song.tracks.size():
			found.append(index)
	return found


## How many steps the pattern is: the longest of its tracks.
func length() -> int:
	var longest: int = 1
	for track: int in own_tracks():
		if track >= 0 and track < music.song.tracks.size():
			longest = maxi(longest, music.song.tracks[track].length)
	return longest


## How many bars the pattern is, rounded up.
func bars() -> int:
	return ceili(length() / float(Song.STEPS_PER_BAR))


## Where the pattern is in its own loop, as heard: the song's step modulo
## its length.
func step() -> int:
	return music.step % length()


## The bar of its own loop that is playing.
func playing_bar() -> int:
	return step() / Song.STEPS_PER_BAR


## The first step of the bar on show, counted from the start of the pattern.
func first_step() -> int:
	return bar() * Song.STEPS_PER_BAR


## A bar button: show that bar and stay on it, or, if it is the one being
## held, follow the song again.
func hold(index: int) -> void:
	if index < 0 or index >= bars():
		return
	if not follow and _bar == index:
		follow = true
	else:
		_bar = index
		follow = false


## A bar button, whatever the bar buttons do right now: with LENGTH lit the
## pattern becomes that many bars long, otherwise that bar is held.
func press(index: int) -> void:
	if sets_length:
		choose_length(index + 1)
	else:
		hold(index)


## LENGTH: the next bar button chooses how long the pattern is. Pressed
## again, it lets go.
func toggle_length() -> void:
	sets_length = not sets_length


## Make the pattern `count` bars long, and put LENGTH out: its own tracks,
## and no others (`SongPlayer.set_track_length`). Bars that are cut off keep
## their notes, unplayed. Bars that are added come back as they were left if
## anything is written in them, on any of its tracks; if they are empty they
## are filled by repeating what the pattern had, on each of its tracks.
func choose_length(count: int) -> void:
	sets_length = false
	var old: int = length()
	var steps: int = clampi(count, 1, MAX_BARS) * Song.STEPS_PER_BAR
	var repeat: bool = steps > old and is_empty(old, steps)
	if not tracks.is_valid():
		music.set_length(steps, repeat)
		return
	for track: int in own_tracks():
		music.set_track_length(track, steps, repeat)


## While LENGTH is lit the number keys choose the length as well: 1 to 8.
## Returns whether the event was one of them.
func length_key(event: InputEvent) -> bool:
	if not sets_length:
		return false
	for index: int in mini(MAX_BARS, Controls.BAR_COUNTS.size()):
		if event.is_action_pressed(Controls.BAR_COUNTS[index]):
			choose_length(index + 1)
			return true
	return false


## Whether none of its tracks has a note that starts on the steps from
## `from` up to, not including, `to`.
func is_empty(from: int, to: int) -> bool:
	for index: int in own_tracks():
		for note: Note in music.song.tracks[index].notes:
			if note.step >= from and note.step < to:
				return false
	return true


## Light an instrument's bar buttons and its LENGTH button. `shown` is the
## bar its pads stand for. A bar the pattern does not have is dark. With
## LENGTH lit the buttons show the length instead: lit as far as the pattern
## goes, and the rest breathing, waiting to be asked for.
func light(buttons: Array[GearButton], length_button: GearButton, shown: int) -> void:
	var count: int = bars()
	var playing: int = playing_bar()
	var beat: float = 1.0 - music.beat_phase
	var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	for index: int in buttons.size():
		var on_it: float = beat if music.playing and playing == index else 0.0
		if sets_length:
			buttons[index].light(LENGTH_COLOR, 1.4 if index < count else 0.02 + 0.1 * breath)
		elif index >= count:
			buttons[index].light(Color.BLACK, 0.0)
		elif index == shown:
			buttons[index].light(Gear.ACCENT, SHOWN + on_it)
		else:
			buttons[index].light(Gear.ACCENT, OTHER + on_it * BEAT)
	if length_button != null:
		length_button.light(LENGTH_COLOR, 1.1 + 0.7 * breath if sets_length else 0.14)


## The name of the section whose loop the pages are of, and which the
## instrument writes into (iteration 15, package A): the one heard while the
## song plays, the one chosen on the studio laptop's ARRANGE while it is
## stopped (`Song.section`). "LOOP" for a song of one loop. Since package G,
## where the loop of the instrument's tracks is shared with other sections,
## they follow it, joined by `SHARED`: "VERSE + CHORUS" (what is written
## here is heard in both), "INTRO + BUILD + 3 MORE".
func section() -> String:
	var song: Song = music.song
	# Worked out again only when the song, or the section shown, changes: it
	# is asked for every frame a screen is drawn.
	var asked: Array = [song, music.revision, song.section, song.sections.size()]
	if asked == _asked:
		return _said
	_asked = asked
	_said = song.current().name
	var others: PackedInt32Array = SectionLoops.others_of(song, song.section, own_tracks())
	if others.is_empty():
		return _said
	var names: PackedStringArray = PackedStringArray([_said])
	var named: int = others.size() if others.size() <= 2 else 1
	for at: int in named:
		names.append(song.sections[others[at]].name)
	if others.size() > named:
		names.append(MORE % (others.size() - named))
	_said = SHARED.join(names)
	return _said


## How an instrument's screen says which section it writes into: SECTION in
## small and dim, then the section's name, in a box, from the left of
## `rect`; the sections that share its loop after it (`section`), each in
## its colour on ARRANGE, the box edged in the colour of sharing.
static func draw_section(
	on: CanvasItem, rect: Rect2, called: String, small: int, big: int, color: Color = Color.WHITE
) -> void:
	var font: Font = ThemeDB.fallback_font
	var word: String = "SECTION"
	var pieces: PackedStringArray = called.split(SHARED)
	var word_width: float = font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var size: int = big
	var name_width: float = font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	if pieces.size() > 1 and word_width + name_width + 26.0 > rect.size.x:
		# The sections that share the loop come first: the word goes.
		word = ""
		word_width = -10.0
	while size > Gear.SMALLEST and word_width + name_width + 26.0 > rect.size.x:
		size -= 1
		name_width = font.get_string_size(called, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var box: Rect2 = Rect2(rect.position, Vector2(word_width + name_width + 26.0, rect.size.y))
	box.size.x = minf(box.size.x, rect.size.x)
	var edge: Color = color if pieces.size() == 1 else SHARED_TINT
	Gear.fill(on, box, Color(edge, 0.12), 5)
	Gear.outline(on, box, Color(edge, 0.55), 5, 2)
	var inner: Rect2 = box.grow_individual(-8.0, 0.0, -8.0, 0.0)
	Gear.text(on, inner, word, small, Color(color, 0.6), HORIZONTAL_ALIGNMENT_LEFT)
	var baseline: float = inner.position.y + inner.size.y / 2.0 + size * 0.36
	var x: float = inner.position.x + word_width + 10.0
	for at: int in pieces.size():
		var piece: String = pieces[at] if at == 0 else SHARED + pieces[at]
		var ink: Color = color
		if at > 0:
			var more: bool = piece.ends_with(MORE.trim_prefix("%d"))
			ink = SHARED_TINT if more else Section.color_of(pieces[at]).lightened(0.25)
		on.draw_string(font, Vector2(x, baseline), piece, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
		x += font.get_string_size(piece, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Show a bar without changing whether the page follows.
func show(index: int) -> void:
	_bar = clampi(index, 0, bars() - 1)


## Hold the next bar, or the previous one: round the ends.
func turn(by: int) -> void:
	_bar = posmod(bar() + by, bars())
	follow = false
