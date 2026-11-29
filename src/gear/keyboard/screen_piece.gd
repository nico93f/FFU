class_name ScreenPiece
extends Control
## One piece of a page of a synthesizer's big screen (iteration 15, package
## D): a card of the SOUNDS page, a section of the SHAPE page. It is drawn
## again only when what it shows changes (`state`, a hash), by `paint`
## (given the piece to draw on), so that pointing at a card or turning a
## knob draws that card or that section again, not the whole page.
##
## It covers the whole picture and draws only where its piece is: the page
## that makes it places nothing.

## How long drawing it has taken, all told, and how often.
var spent_usec: int = 0
var draws: int = 0

var _state: Callable
var _paint: Callable
var _drawn_for: int = 0


func _init(state: Callable, paint: Callable) -> void:
	_state = state
	_paint = paint
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(_delta: float) -> void:
	var now: int = _state.call()
	if now != _drawn_for or draws == 0:
		_drawn_for = now
		queue_redraw()


func _draw() -> void:
	var started: int = Time.get_ticks_usec()
	_paint.call(self)
	spent_usec += Time.get_ticks_usec() - started
	draws += 1
