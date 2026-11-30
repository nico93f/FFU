class_name CrankRoll
extends Node3D
## The Crank's paper roll (iteration 15, package F, as page 04 of
## `auditions/2026-11-29-easy-inputs/` draws it): the loop of the
## synthesizer it is plugged into, as a player piano's roll, standing over
## the back of the box on a board between two wooden rollers. Its notes are
## holes punched in the paper, as high as they are and as long, under the
## song's chord of each bar: dark where the synthesizer had them, lit in the
## synthesizer's colour where the Crank just punched them (the beats turned
## with REC), orange where they were changed on the synthesizer by hand. The
## paper rolls by as the loop plays, under the PUNCH at a third of the way
## across, which drops onto the paper while the synthesizer's REC is on: each
## beat turned through is punched there. Up, nothing is written.
##
## Under the paper, on the same board, the lamps and TAKE BACK
## (`PlugPanel`).
##
## Its origin is the middle of the board's bottom edge; the board leans back
## from there by `TILT` (its top towards -Z), faces the player (+Z). The
## paper's picture (`PIXELS`, the whole loop once) is drawn again only when
## the notes change; it rolls by moving where the picture starts.

## The board, and the paper on it: across and up, and where the paper's
## bottom edge is up the board.
const BOARD: Vector2 = Vector2(0.86, 0.33)
const PAPER: Vector2 = Vector2(0.74, 0.235)
const PAPER_FROM: float = 0.075
## Each lamp under the paper, across.
const LAMPS_WIDE: float = 0.2
const TILT: float = 0.95
const PIXELS: Vector2i = Vector2i(1024, 326)
## Where the PUNCH is across the paper (from its left), and how far it drops.
const PUNCH_AT: float = 0.34
const PUNCH_DROP: float = 0.016
## The rollers either side of the paper.
const ROLLER: float = 0.024
## How many semitones the holes show at least.
const SPAN: int = 24
const PAPER_COLOUR: Color = Color(0.95, 0.9, 0.78)
const HOLE: Color = Color(0.2, 0.13, 0.08)
const LINES: Color = Color(0.55, 0.45, 0.32, 0.25)

var paper: MeshInstance3D
var punch: Node3D
var lamps: PlugPanel
## How many times the paper's picture was drawn, for measuring.
var drawn: int = 0

var _crank: Crank
var _viewport: SubViewport
var _face: Face
var _picture: StandardMaterial3D
var _rollers: Array[Node3D] = []
var _turned: float = 0.0


## What draws the paper: the loop once.
class Face:
	extends Control
	var roll: CrankRoll
	var shown: Array = []

	func _process(_delta: float) -> void:
		var wanted: Array = roll.state()
		if wanted != shown:
			shown = wanted
			queue_redraw()

	func _draw() -> void:
		var started: int = Time.get_ticks_usec()
		roll.draw_paper(self)
		PlugLook.drew(started)


func _init(crank: Crank) -> void:
	_crank = crank
	rotation.x = TILT
	_build_board()
	_build_paper()
	_build_punch()
	lamps = PlugPanel.new(crank, crank.plug, LAMPS_WIDE, true)
	lamps.position = Vector3(-0.07, 0.004, -PAPER_FROM + 0.012)
	add_child(lamps)


func _process(delta: float) -> void:
	var music: SongPlayer = _crank.music
	var mine: Track = music.song.tracks[_crank.track]
	var steps: float = float(_loop_steps(mine))
	var at: float = 0.0
	if music.playing:
		at = (
			float(music.track_step(_crank.track))
			+ clampf(music.beat_phase * 4.0 - floorf(music.beat_phase * 4.0), 0.0, 1.0)
		)
	# The step heard under the PUNCH: the picture starts that far before it.
	var start: float = at / steps - PUNCH_AT
	_picture.uv1_offset = Vector3(start, 0.0, 0.0)
	var turned: float = start * PAPER.x / ROLLER
	if not is_equal_approx(turned, _turned):
		_turned = turned
		for roller: Node3D in _rollers:
			roller.rotation.z = turned
	var down: bool = music.records(_crank.track) and not _crank.plug.loose
	var wanted: float = -PUNCH_DROP if down else 0.0
	punch.position.y = move_toward(punch.position.y, wanted, 0.2 * delta)


## What the paper shows, as data: when it changes it is drawn again.
func state() -> Array:
	var music: SongPlayer = _crank.music
	return [
		music.revision,
		music.song.section,
		_crank.track,
		music.song.progression.chords,
		music.song.key.label(),
		_crank.punched.size(),
		_crank.plug.state(),
	]


## Every hole shown, as (step, pitch, how: 0 had, 1 just punched, 2 by hand).
func holes() -> Array[Vector3i]:
	var found: Array[Vector3i] = []
	var mine: Track = _crank.music.song.tracks[_crank.track]
	for note: Note in mine.notes:
		if note.step >= mine.length:
			continue
		var how: int = 0
		if _crank.plug.by_hand(_crank.track, note):
			how = 2
		elif _crank.punched.has(note.step):
			how = 1
		found.append(Vector3i(note.step, note.pitch, how))
	return found


## The loop once across the paper: a block a bar of the song's chords along
## its top, and the holes.
func draw_paper(on: CanvasItem) -> void:
	var size: Vector2 = Vector2(PIXELS)
	on.draw_rect(Rect2(Vector2.ZERO, size), PAPER_COLOUR)
	var music: SongPlayer = _crank.music
	var mine: Track = music.song.tracks[_crank.track]
	var steps: int = _loop_steps(mine)
	var bars: int = maxi(steps / Song.STEPS_PER_BAR, 1)
	var column: float = size.x / steps
	var head: float = 44.0
	for bar: int in bars:
		var chord: Chord = Chord.new(music.song.key, music.song.progression.at(bar))
		var block: Rect2 = Rect2(
			bar * Song.STEPS_PER_BAR * column + 3.0,
			4.0,
			Song.STEPS_PER_BAR * column - 6.0,
			head - 8.0
		)
		Gear.fill(on, block, chord.color(), 5)
		Gear.text(on, block, chord.name(), 28, Gear.DARK_TEXT)
		var x: float = bar * Song.STEPS_PER_BAR * column
		on.draw_rect(Rect2(x - 1.0, head, 2.0, size.y - head), Color(0.35, 0.25, 0.15, 0.55))
	var area: Rect2 = Rect2(0.0, head + 8.0, size.x, size.y - head - 16.0)
	for row: int in 7:
		var y: float = area.position.y + area.size.y * (row + 0.5) / 7.0
		on.draw_rect(Rect2(0.0, y, size.x, 1.0), LINES)
	var span: Vector2i = _span(mine)
	var tint: Color = mine.color
	for note: Note in mine.notes:
		if note.step >= mine.length:
			continue
		var high: float = clampf(float(note.pitch - span.x) / maxf(span.y - span.x, 1.0), 0.0, 1.0)
		var y: float = area.end.y - 10.0 - high * (area.size.y - 20.0)
		var wide: float = maxf(minf(note.length, steps - note.step) * column - 4.0, 18.0)
		var hole: Rect2 = Rect2(note.step * column + 1.0, y - 9.0, minf(wide, 44.0), 18.0)
		var colour: Color = HOLE
		if _crank.plug.by_hand(_crank.track, note):
			colour = PlugLook.BY_HAND
		elif _crank.punched.has(note.step):
			colour = tint.lightened(0.2)
		Gear.fill(on, hole, colour, 6)
	for note: Note in _crank.plug.gone(_crank.track):
		if note.step < steps:
			var high: float = clampf(
				float(note.pitch - span.x) / maxf(span.y - span.x, 1.0), 0.0, 1.0
			)
			var y: float = area.end.y - 10.0 - high * (area.size.y - 20.0)
			Gear.outline(
				on, Rect2(note.step * column + 2.0, y - 7.0, 14.0, 14.0), PlugLook.BY_HAND, 6, 2
			)


static func _loop_steps(mine: Track) -> int:
	return maxi(mine.length, Song.STEPS_PER_BAR)


func _span(mine: Track) -> Vector2i:
	var low: int = 1000
	var high: int = -1000
	for note: Note in mine.notes:
		low = mini(low, note.pitch)
		high = maxi(high, note.pitch)
	if high < low:
		return Vector2i(CrankArp.LOW, CrankArp.LOW + SPAN)
	var middle: int = (low + high) / 2
	var half: int = maxi(SPAN / 2, (high - low) / 2 + 2)
	return Vector2i(middle - half, middle + half)


# --- building ---


## The board: dark wood, a brass rail at its foot, the two rollers either
## side of the paper, and the posts that hold it.
func _build_board() -> void:
	var board: MeshInstance3D = Shapes.box(Vector3(BOARD.x, 0.012, BOARD.y), CrankLook.dark_wood())
	board.position = Vector3(0.0, -0.008, -BOARD.y / 2.0)
	add_child(board)
	var rail: MeshInstance3D = Shapes.box(Vector3(BOARD.x + 0.02, 0.02, 0.02), CrankLook.brass())
	rail.position = Vector3(0.0, 0.0, 0.0)
	add_child(rail)
	for side: float in [-1.0, 1.0]:
		var roller: Node3D = Node3D.new()
		roller.position = Vector3(
			side * (PAPER.x / 2.0 + ROLLER * 0.6), ROLLER * 0.5, -PAPER_FROM - PAPER.y / 2.0
		)
		add_child(roller)
		var wood: MeshInstance3D = Shapes.cylinder(ROLLER, PAPER.y + 0.006, CrankLook.wood())
		wood.rotation.x = PI / 2.0
		roller.add_child(wood)
		for end: float in [-1.0, 1.0]:
			var cap: MeshInstance3D = Shapes.cylinder(ROLLER * 1.25, 0.01, CrankLook.brass())
			cap.rotation.x = PI / 2.0
			cap.position = Vector3(0.0, 0.0, end * (PAPER.y / 2.0 + 0.002))
			roller.add_child(cap)
		_rollers.append(roller)
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## The paper: a picture of the loop, repeating, rolling by.
func _build_paper() -> void:
	_viewport = SubViewport.new()
	_viewport.size = PIXELS
	_viewport.disable_3d = true
	_viewport.transparent_bg = false
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_face = Face.new()
	_face.roll = self
	_face.size = Vector2(PIXELS)
	_face.draw.connect(_on_drawn)
	_viewport.add_child(_face)
	add_child(_viewport)
	_picture = StandardMaterial3D.new()
	_picture.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_picture.albedo_texture = _viewport.get_texture()
	_picture.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_picture.texture_repeat = true
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = PAPER
	paper = MeshInstance3D.new()
	paper.mesh = plane
	paper.material_override = _picture
	paper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paper.position = Vector3(0.0, 0.002, -PAPER_FROM - PAPER.y / 2.0)
	add_child(paper)


## The PUNCH: a brass head on a bar over the paper, a third of the way
## across, its needle down to the paper while REC is on, and a line of light
## down the paper where it punches.
func _build_punch() -> void:
	var x: float = -PAPER.x / 2.0 + PAPER.x * PUNCH_AT
	var bar: MeshInstance3D = Shapes.box(
		Vector3(0.012, 0.012, PAPER.y + 0.03), CrankLook.dark_brass()
	)
	bar.position = Vector3(x, 0.04, -PAPER_FROM - PAPER.y / 2.0)
	add_child(bar)
	punch = Node3D.new()
	add_child(punch)
	var head: MeshInstance3D = Shapes.box(Vector3(0.085, 0.03, 0.04), CrankLook.brass())
	head.position = Vector3(x, 0.05, -PAPER_FROM - PAPER.y + 0.012)
	punch.add_child(head)
	var line: MeshInstance3D = Shapes.box(
		Vector3(0.004, 0.002, PAPER.y), Shapes.paint(Color(0.85, 0.4, 1.0), 1.6, 0.5)
	)
	line.position = Vector3(x, 0.006, -PAPER_FROM - PAPER.y / 2.0)
	add_child(line)
	var word: Label3D = GearLook.print_on("PUNCH", 0.016, CrankLook.CARD_INK)
	word.position = Vector3(0.0, 0.016, 0.0)
	head.add_child(word)
	for node: Node in [bar, head, line]:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _on_drawn() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	drawn += 1
