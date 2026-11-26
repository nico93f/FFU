class_name NewSongButton
extends GearButton
## The red button on an instrument that wipes the whole song and starts an
## empty one: notes, sounds, kit, tempo, key, everything. It is what NEW does
## at the booth (`SongShelf.start_new`), and whether the loop is running
## stays as it was.
##
## There is no undo, so it has a guard. The first press arms it: it blinks
## for a few seconds, and the instrument's screen asks (`draw_warning`). A
## second press while it blinks does it. Waiting, pressing anything else, any
## other key, or leaving the instrument stands it down.
##
## An instrument only has to put one on its body and draw the warning on its
## screen: `Instrument` sees to the presses, the key and the standing down.
## The button lights itself.

const ID: String = "new_song"
const SIZE: Vector3 = Vector3(0.07, 0.012, 0.062)
const LETTERS: float = 0.0125
const RED: Color = Color(1.0, 0.1, 0.08)
## How long it waits for the second press.
const CONFIRM_MSEC: int = 3000
## How long it is bright, and then dim, while it waits.
const BLINK_MSEC: int = 150
const IDLE_GLOW: float = 0.6
const BRIGHT: float = 3.4
const DIM: float = 0.2
## What the screen asks while it is armed.
const ASK: String = "WIPE THE WHOLE SONG?"
const HOW: String = "PRESS NEW SONG AGAIN"
## The key that presses it, as printed over it, and what is printed under
## it.
const KEY_HINT: String = "0"
const UNDER: String = "TWICE"

var _armed_until: int = 0
## Where NEW at the booth gets its empty song from, too.
var _shelf: SongShelf = SongShelf.new()


func _init() -> void:
	super(ID, SIZE, "NEW\nSONG", LETTERS)


func _ready() -> void:
	# A song that came from anywhere else leaves nothing to ask about.
	Music.song_loaded.connect(disarm)


func _process(delta: float) -> void:
	super(delta)
	if not is_armed():
		light(RED, IDLE_GLOW)
	else:
		var bright: bool = (Time.get_ticks_msec() / BLINK_MSEC) % 2 == 0
		light(RED, BRIGHT if bright else DIM)


## Whether it is waiting for its second press.
func is_armed() -> bool:
	return Time.get_ticks_msec() < _armed_until


## How much of the wait is left, from 1 down to 0.
func time_left() -> float:
	return clampf((_armed_until - Time.get_ticks_msec()) / float(CONFIRM_MSEC), 0.0, 1.0)


## It is pressed, by the pointer or by its key: armed, or, if it was armed
## already, the song is wiped. Returns whether this press wiped the song.
func push() -> bool:
	if not is_armed():
		_armed_until = Time.get_ticks_msec() + CONFIRM_MSEC
		return false
	_armed_until = 0
	flash()
	return _shelf.start_new()


func disarm() -> void:
	_armed_until = 0


## What an instrument's screen shows while the button is armed, over whatever
## else is in `rect`: the question, what to do, and a bar that runs out with
## the time.
func draw_warning(on: CanvasItem, rect: Rect2, big: int, small: int) -> void:
	Gear.fill(on, rect, Color(0.22, 0.0, 0.01, 0.97), 8)
	Gear.outline(on, rect, RED, 8, 3)
	var inner: Rect2 = rect.grow(-12.0)
	var line: float = (inner.size.y - 8.0) / 2.0
	Gear.text(on, Rect2(inner.position, Vector2(inner.size.x, line)), ASK, big, Color.WHITE)
	var second: Rect2 = Rect2(inner.position + Vector2(0.0, line), Vector2(inner.size.x, line))
	Gear.text(on, second, HOW, small, Gear.WARN)
	var bar: Rect2 = Rect2(inner.position.x, inner.end.y - 5.0, inner.size.x * time_left(), 5.0)
	on.draw_rect(bar, RED)
