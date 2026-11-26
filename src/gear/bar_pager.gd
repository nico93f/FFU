class_name BarPager
extends RefCounted
## Which bar of the pattern a row of sixteen step pads stands for. A pattern
## is up to four bars and the pads are one: bars are pages.
##
## The page follows the bar that is playing until a bar is asked for, and
## then stays on that one. Asking for the bar that is held lets it follow
## again.

## Whether the page follows the bar that is playing.
var follow: bool = true
## Set while something on the page is being pointed at: the page then stays
## where it is though it follows, so that a pad does not change under a
## finger on its way down.
var frozen: bool = false

var _bar: int = 0


## The bar on show.
func bar() -> int:
	if follow and Music.playing and not frozen:
		_bar = Music.bar
	return clampi(_bar, 0, Music.song.bars() - 1)


## The first step of the bar on show, counted from the start of the pattern.
func first_step() -> int:
	return bar() * Song.STEPS_PER_BAR


## A bar button: show that bar and stay on it, or, if it is the one being
## held, follow the song again.
func hold(index: int) -> void:
	if index < 0 or index >= Music.song.bars():
		return
	if not follow and _bar == index:
		follow = true
	else:
		_bar = index
		follow = false


## Show a bar without changing whether the page follows.
func show(index: int) -> void:
	_bar = clampi(index, 0, Music.song.bars() - 1)


## Hold the next bar, or the previous one: round the ends.
func turn(by: int) -> void:
	_bar = posmod(bar() + by, Music.song.bars())
	follow = false
