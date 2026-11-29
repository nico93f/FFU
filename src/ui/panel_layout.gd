class_name PanelLayout
extends RefCounted
## Where everything sits on the groovebox's faceplate, in pixels from its top
## left corner. It knows nothing about what the song holds: only whether the
## pad matrix is out, and how many drum rows it shows.
##
## Everything that can be pressed or turned is a `Spot`: a kind, up to two
## numbers saying which one of that kind, and a rectangle. `spot("pad:3:0")`
## finds one by its id, which is how tests and the screenshot tool press
## things without knowing where they are.
##
## The faceplate is two parts. The console is always there: tracks, the
## display over its eight encoders, transport and performance controls. The
## pad matrix and the sequencer buttons beside it fold out above it.

const WIDTH: float = 1264.0
const CONSOLE_HEIGHT: float = 196.0
const MATRIX_HEIGHT: float = 440.0
const SLOTS: int = DialBank.SLOTS

## The kinds of spot. The comments say what `a` and `b` are.
## A pad of the matrix: column, row.
const PAD: StringName = &"pad"
## The pad at the left end of a row that plays the row's note or drum: row.
const KEY: StringName = &"key"
## Track select: track index.
const TRACK: StringName = &"track"
const MASTER: StringName = &"master"
## Previous or next patch: -1 or 1.
const PATCH: StringName = &"patch"
## The buttons under the display, and the display's places above them: 0-7.
const SOFT: StringName = &"soft"
const CELL: StringName = &"cell"
## The eight encoders: 0-7.
const DIAL: StringName = &"dial"
const PLAY: StringName = &"play"
const RECORD: StringName = &"record"
const KEYS: StringName = &"keys"
const PADS: StringName = &"pads"
const FX: StringName = &"fx"
const FILTER: StringName = &"filter"
## Show a bar: 0-3.
const BAR: StringName = &"bar"
## The bars the flat groovebox shows and makes: four, as before loops of
## eight bars (iteration 15, package A), which the instruments in the room
## make; a song with a longer one is paged through with the arrow keys.
const BAR_BUTTONS: int = 4
const FOLLOW: StringName = &"follow"
## Pattern length in bars: 1, 2 or 4.
const BARS: StringName = &"bars"
const DOUBLE: StringName = &"double"
## Move the rows by an octave or by one row: -1 or 1.
const OCTAVE: StringName = &"octave"
const SCROLL: StringName = &"scroll"
const FOLD: StringName = &"fold"
## The chord helper: how many notes (3, 4, 5).
const CHORD: StringName = &"chord"
## Step the key's root or scale: -1 or 1.
const ROOT: StringName = &"root"
const SCALE: StringName = &"scale"
## The VELOCITY, LENGTH and CHANCE encoders: 0-2.
const NOTE_DIAL: StringName = &"note"
const CLEAR: StringName = &"clear"
const NEW: StringName = &"new"
const LOAD: StringName = &"load"
const SAVE: StringName = &"save"

const EDGE: float = 12.0
const MATRIX_X: float = 82.0
const MATRIX_Y: float = 32.0
const PAD_WIDTH: float = 46.0
const PAD_GAP: float = 4.0
const BEAT_GAP: float = 8.0
const ROW_HEIGHT: float = 25.0
const ROW_GAP: float = 3.0
const DRUM_ROW_HEIGHT: float = 76.0
const DRUM_ROW_GAP: float = 10.0
const KEY_WIDTH: float = 62.0
const SEQ_X: float = 926.0
const SEQ_BUTTONS_X: float = 980.0
const SEQ_RIGHT: float = 1244.0
const DISPLAY_X: float = 276.0
const CELL_WIDTH: float = 86.0
const DISPLAY_HEADER: float = 24.0
const PERFORM_X: float = 978.0
const ENCODER_RADIUS: float = 22.0
const FILTER_RADIUS: float = 26.0


## Something on the faceplate that can be pressed or turned.
class Spot:
	const NONE: int = -1000

	var kind: StringName
	var rect: Rect2
	var a: int
	var b: int

	func _init(spot_kind: StringName, where: Rect2, first: int = NONE, second: int = NONE) -> void:
		kind = spot_kind
		rect = where
		a = first
		b = second

	## "play", "track:4", "pad:3:0".
	func id() -> String:
		var text: String = String(kind)
		for number: int in [a, b]:
			if number != NONE:
				text += ":%d" % number
		return text


## Lettering engraved on the plate.
class Engraving:
	var rect: Rect2
	var text: String

	func _init(where: Rect2, lettering: String) -> void:
		rect = where
		text = lettering


## The size of the whole faceplate.
var size: Vector2 = Vector2(WIDTH, CONSOLE_HEIGHT)
var spots: Array[Spot] = []
## The spots of the pad matrix (`PAD` and `KEY`), and all the others: the
## two are drawn apart, and there are many pads.
var pads: Array[Spot] = []
var controls: Array[Spot] = []
## The raised plates the controls sit on, one per section.
var plates: Array[Rect2] = []
var engravings: Array[Engraving] = []
## The glass of the main display.
var display: Rect2
## The small readouts: `patch`, `root`, `scale`, `note`, `status`, and
## `header`, the strip over the matrix that counts the beats.
var readouts: Dictionary[StringName, Rect2] = {}

var _by_id: Dictionary[String, Spot] = {}


## Lay the faceplate out: with the matrix out or folded away, and with that
## many drum rows on it (0 for the sixteen rows of a synth track).
func build(expanded: bool, drum_rows: int) -> void:
	spots.clear()
	pads.clear()
	controls.clear()
	plates.clear()
	engravings.clear()
	readouts.clear()
	_by_id.clear()
	var top: float = MATRIX_HEIGHT if expanded else 0.0
	size = Vector2(WIDTH, top + CONSOLE_HEIGHT)
	if expanded:
		_build_matrix(drum_rows)
		_build_sequencer()
	_build_tracks(top)
	_build_encoders(top)
	_build_perform(top)
	for spot: Spot in spots:
		_by_id[spot.id()] = spot
		if spot.kind == PAD or spot.kind == KEY:
			pads.append(spot)
		else:
			controls.append(spot)


## The spot with that id, or null.
func spot(id: String) -> Spot:
	return _by_id.get(id)


## The spot under a point, or null.
func spot_at(point: Vector2) -> Spot:
	for spot: Spot in spots:
		if spot.rect.has_point(point):
			return spot
	return null


## The left edge of a column of the matrix. Beats are set a little apart.
static func column_x(column: int) -> float:
	var beat: int = column / Song.STEPS_PER_BEAT
	return MATRIX_X + column * (PAD_WIDTH + PAD_GAP) + beat * BEAT_GAP


func _add(kind: StringName, rect: Rect2, a: int = Spot.NONE, b: int = Spot.NONE) -> void:
	spots.append(Spot.new(kind, rect, a, b))


func _engrave(rect: Rect2, text: String) -> void:
	engravings.append(Engraving.new(rect, text))


func _build_matrix(drum_rows: int) -> void:
	var right: float = column_x(NoteGrid.COLUMNS - 1) + PAD_WIDTH
	plates.append(Rect2(6.0, 6.0, right + 2.0, MATRIX_HEIGHT - 8.0))
	readouts[&"header"] = Rect2(MATRIX_X, 10.0, right - MATRIX_X, 18.0)
	var rows: int = NoteGrid.ROWS
	var row_height: float = ROW_HEIGHT
	var gap: float = ROW_GAP
	var y: float = MATRIX_Y
	if drum_rows > 0:
		# A few big rows, in the middle of where the sixteen would be: as
		# tall as they like while they fit, lower when there are many.
		row_height = minf(DRUM_ROW_HEIGHT, rows * ROW_HEIGHT / drum_rows)
		gap = DRUM_ROW_GAP if row_height == DRUM_ROW_HEIGHT else DRUM_ROW_GAP / 2.0
		y += (rows * ROW_HEIGHT - drum_rows * row_height) / 2.0
		rows = drum_rows
	for row: int in rows:
		var pad_size: Vector2 = Vector2(PAD_WIDTH, row_height - gap)
		_add(KEY, Rect2(EDGE, y, KEY_WIDTH, pad_size.y), row)
		for column: int in NoteGrid.COLUMNS:
			_add(PAD, Rect2(Vector2(column_x(column), y), pad_size), column, row)
		y += row_height


## The buttons beside the matrix: what it shows, the key, the chord helper,
## the three note encoders, and the song.
func _build_sequencer() -> void:
	plates.append(Rect2(914.0, 6.0, 344.0, MATRIX_HEIGHT - 8.0))
	_engrave(Rect2(SEQ_X, 14.0, 50.0, 30.0), "BAR")
	for bar: int in BAR_BUTTONS:
		_add(BAR, Rect2(SEQ_BUTTONS_X + bar * 48.0, 14.0, 44.0, 30.0), bar)
	_add(FOLLOW, Rect2(1176.0, 14.0, 68.0, 30.0))

	_engrave(Rect2(SEQ_X, 50.0, 50.0, 28.0), "LENGTH")
	for index: int in Song.LENGTHS.size():
		var bars: int = Song.LENGTHS[index] / Song.STEPS_PER_BAR
		_add(BARS, Rect2(SEQ_BUTTONS_X + index * 48.0, 50.0, 44.0, 28.0), bars)
	_add(DOUBLE, Rect2(1128.0, 50.0, 116.0, 28.0))

	_engrave(Rect2(SEQ_X, 84.0, 50.0, 28.0), "PITCH")
	_add(OCTAVE, Rect2(SEQ_BUTTONS_X, 84.0, 62.0, 28.0), -1)
	_add(OCTAVE, Rect2(1046.0, 84.0, 62.0, 28.0), 1)
	_add(SCROLL, Rect2(1120.0, 84.0, 60.0, 28.0), -1)
	_add(SCROLL, Rect2(1184.0, 84.0, 60.0, 28.0), 1)

	_engrave(Rect2(SEQ_X, 118.0, 50.0, 28.0), "KEY")
	_add(ROOT, Rect2(SEQ_BUTTONS_X, 118.0, 26.0, 28.0), -1)
	readouts[&"root"] = Rect2(1008.0, 118.0, 36.0, 28.0)
	_add(ROOT, Rect2(1046.0, 118.0, 26.0, 28.0), 1)
	_add(SCALE, Rect2(1082.0, 118.0, 26.0, 28.0), -1)
	readouts[&"scale"] = Rect2(1110.0, 118.0, 106.0, 28.0)
	_add(SCALE, Rect2(1218.0, 118.0, 26.0, 28.0), 1)

	_add(FOLD, Rect2(SEQ_X, 152.0, 62.0, 30.0))
	_engrave(Rect2(994.0, 152.0, 52.0, 30.0), "CHORD")
	for index: int in NoteGrid.CHORDS.size():
		_add(CHORD, Rect2(1050.0 + index * 66.0, 152.0, 62.0, 30.0), NoteGrid.CHORDS[index])

	_engrave(Rect2(SEQ_X, 196.0, 50.0, 18.0), "NOTE")
	readouts[&"note"] = Rect2(SEQ_BUTTONS_X, 195.0, SEQ_RIGHT - SEQ_BUTTONS_X, 20.0)
	for index: int in 3:
		_add(NOTE_DIAL, Rect2(949.0 + index * 106.0, 232.0, 60.0, 52.0), index)

	_add(CLEAR, Rect2(SEQ_X, 318.0, 150.0, 28.0))
	_engrave(Rect2(SEQ_X, 356.0, 50.0, 32.0), "SONG")
	_add(NEW, Rect2(SEQ_BUTTONS_X, 356.0, 84.0, 32.0))
	_add(LOAD, Rect2(1068.0, 356.0, 84.0, 32.0))
	_add(SAVE, Rect2(1156.0, 356.0, 88.0, 32.0))
	readouts[&"status"] = Rect2(SEQ_X, 396.0, SEQ_RIGHT - SEQ_X, 20.0)


func _build_tracks(top: float) -> void:
	plates.append(Rect2(6.0, top + 4.0, 262.0, CONSOLE_HEIGHT - 8.0))
	# However many tracks the engine has, their buttons share this space:
	# three to a row while two rows are enough, four to a row after that.
	# (The first set's: the stage's second instruments are not on it.)
	var count: int = Music.song.set_tracks(0).size()
	var columns: int = 3 if count <= 6 else 4
	var rows: int = maxi(ceili(count / float(columns)), 2)
	var pitch: Vector2 = Vector2(258.0 / columns, 96.0 / rows)
	for index: int in count:
		var corner: Vector2 = Vector2(EDGE + (index % columns) * pitch.x, top + 12.0)
		corner.y += (index / columns) * pitch.y
		_add(TRACK, Rect2(corner, pitch - Vector2(8.0, 8.0)), index)
	_add(MASTER, Rect2(EDGE, top + 108.0, 250.0, 32.0))
	_add(PATCH, Rect2(EDGE, top + 148.0, 40.0, 34.0), -1)
	readouts[&"patch"] = Rect2(56.0, top + 148.0, 162.0, 34.0)
	_add(PATCH, Rect2(222.0, top + 148.0, 40.0, 34.0), 1)


## The display, the buttons under it and the eight encoders.
func _build_encoders(top: float) -> void:
	plates.append(Rect2(272.0, top + 4.0, 696.0, CONSOLE_HEIGHT - 8.0))
	display = Rect2(DISPLAY_X, top + 12.0, SLOTS * CELL_WIDTH, 90.0)
	for slot: int in SLOTS:
		var x: float = DISPLAY_X + slot * CELL_WIDTH
		var cell_top: float = display.position.y + DISPLAY_HEADER
		_add(CELL, Rect2(x, cell_top, CELL_WIDTH, display.end.y - cell_top), slot)
		_add(SOFT, Rect2(x + 2.0, top + 108.0, CELL_WIDTH - 4.0, 24.0), slot)
		_add(DIAL, Rect2(x + 13.0, top + 136.0, 60.0, 56.0), slot)


func _build_perform(top: float) -> void:
	plates.append(Rect2(972.0, top + 4.0, 286.0, CONSOLE_HEIGHT - 8.0))
	_add(PLAY, Rect2(PERFORM_X, top + 12.0, 133.0, 44.0))
	_add(RECORD, Rect2(1119.0, top + 12.0, 133.0, 44.0))
	_add(KEYS, Rect2(PERFORM_X, top + 64.0, 133.0, 30.0))
	_add(PADS, Rect2(1119.0, top + 64.0, 133.0, 30.0))
	_add(FX, Rect2(PERFORM_X, top + 102.0, 178.0, 82.0))
	_add(FILTER, Rect2(1170.0, top + 102.0, 76.0, 66.0))
	_engrave(Rect2(1164.0, top + 168.0, 88.0, 16.0), "FILTER  , .")
