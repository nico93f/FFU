class_name BarPager
extends RefCounted
## Which bar of the pattern a row of sixteen step pads stands for. A pattern
## is up to four bars and the pads are one: bars are pages.
##
## The page follows the bar that is playing until a bar is asked for, and
## then stays on that one. Asking for the bar that is held lets it follow
## again.
##
## It is also where an instrument sets how many bars the pattern has, on the
## same buttons: LENGTH (`toggle_length`) makes the next bar button, or the
## next of the number keys 1 to 4, choose the length instead of the page.
## `press` is a bar button either way, and `light` lights the bar buttons and
## LENGTH the same on every instrument.

## How many bars a pattern can have.
const MAX_BARS: int = Song.MAX_STEPS / Song.STEPS_PER_BAR
## The part an instrument has for it, and what it is lit in.
const LENGTH_ID: String = "length"
const LENGTH_COLOR: Color = Color(1.0, 0.35, 0.8)
## How brightly a bar button glows: the bar on show, another bar of the
## pattern, and how much the beat adds to the bar that is playing.
const SHOWN: float = 1.0
const OTHER: float = 0.12
const BEAT: float = 0.5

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

var _bar: int = 0


func _init(plays: SongPlayer) -> void:
	music = plays


## The bar on show.
func bar() -> int:
	if follow and music.playing and not frozen:
		_bar = music.bar
	return clampi(_bar, 0, music.song.bars() - 1)


## The first step of the bar on show, counted from the start of the pattern.
func first_step() -> int:
	return bar() * Song.STEPS_PER_BAR


## A bar button: show that bar and stay on it, or, if it is the one being
## held, follow the song again.
func hold(index: int) -> void:
	if index < 0 or index >= music.song.bars():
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


## Make the pattern `count` bars long, and put LENGTH out. Bars that are cut
## off keep their notes, unplayed. Bars that are added come back as they were
## left if anything is written in them, on any track; if they are empty they
## are filled by repeating what the pattern had, on every track.
func choose_length(count: int) -> void:
	sets_length = false
	var old: int = music.song.length
	var steps: int = clampi(count, 1, MAX_BARS) * Song.STEPS_PER_BAR
	music.set_length(steps, steps > old and is_empty(old, steps))


## While LENGTH is lit the number keys choose the length as well: 1 to 4.
## Returns whether the event was one of them.
func length_key(event: InputEvent) -> bool:
	if not sets_length:
		return false
	for index: int in mini(MAX_BARS, Controls.BAR_COUNTS.size()):
		if event.is_action_pressed(Controls.BAR_COUNTS[index]):
			choose_length(index + 1)
			return true
	return false


## Whether no track of the song has a note that starts on the steps from
## `from` up to, not including, `to`.
func is_empty(from: int, to: int) -> bool:
	for track: Track in music.song.tracks:
		for note: Note in track.notes:
			if note.step >= from and note.step < to:
				return false
	return true


## Light an instrument's bar buttons and its LENGTH button. `shown` is the
## bar its pads stand for. A bar the pattern does not have is dark. With
## LENGTH lit the buttons show the length instead: lit as far as the pattern
## goes, and the rest breathing, waiting to be asked for.
func light(bars: Array[GearButton], length: GearButton, shown: int) -> void:
	var count: int = music.song.bars()
	var beat: float = 1.0 - music.beat_phase
	var breath: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 110.0)
	for index: int in bars.size():
		var on_it: float = beat if music.playing and music.bar == index else 0.0
		if sets_length:
			bars[index].light(LENGTH_COLOR, 1.4 if index < count else 0.02 + 0.1 * breath)
		elif index >= count:
			bars[index].light(Color.BLACK, 0.0)
		elif index == shown:
			bars[index].light(Gear.ACCENT, SHOWN + on_it)
		else:
			bars[index].light(Gear.ACCENT, OTHER + on_it * BEAT)
	if length != null:
		length.light(LENGTH_COLOR, 1.1 + 0.7 * breath if sets_length else 0.14)


## Show a bar without changing whether the page follows.
func show(index: int) -> void:
	_bar = clampi(index, 0, music.song.bars() - 1)


## Hold the next bar, or the previous one: round the ends.
func turn(by: int) -> void:
	_bar = posmod(bar() + by, music.song.bars())
	follow = false
