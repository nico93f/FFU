class_name PinDrum
extends Node3D
## The Crank's pin drum under its glass: a brass drum lying across the
## instrument, a pin standing out of it for every note of the arpeggio, and
## on the far side a steel comb whose teeth the pins pluck. The drum turns
## with the song while the crank is turned: its top goes away from the
## player, the pins come over it and pluck the comb, and each lights up in
## its chord's colour as it does, the tooth it plucked flicking and ringing.
##
## Rows of pins lie along the drum, from the lowest note at the left to the
## highest at the right (the root, third, fifth and seventh of each octave);
## steps go round it, `COLUMNS` to a turn. Where a pin is depends only on
## how far its note is ahead of the comb (`at`, where in the arpeggio the
## comb is): the drum is drawn as if the arpeggio went round it again and
## again, however long the arpeggio is, so it never has to be rebuilt; the
## drum itself turns by `place`.
##
## Its origin is on the drum's axis, in the middle of it; +Z is towards the
## player. Angles round the axis are measured from the top, positive
## towards the player.

const RADIUS: float = 0.105
const LENGTH: float = 0.6
const ROWS: int = CrankArp.ROWS
const ROW_PITCH: float = 0.046
## Steps to a turn of the drum.
const COLUMNS: int = 48
const STEP_ANGLE: float = TAU / COLUMNS
## Where the comb's teeth touch the drum: a little past the top, away from
## the player. A pin is plucked as it passes it.
const COMB: float = -0.27
## Pins are drawn from this many steps past the comb (going down out of
## sight on the far side) to this many ahead of it (coming up on the near
## side).
const BEHIND: float = -9.0
const AHEAD: float = 18.5
const MOST_PINS: int = 400
## A pin: how far it stands out of the drum, and how thick it is.
const PIN_HEIGHT: float = 0.017
const PIN_RADIUS: float = 0.0075
## How long a pin stays lit after it plucks, in steps of the drum.
const AFTERGLOW: float = 0.9
## A tooth of the comb: how long, wide and thick, and how it flicks: its
## spring and how far a pluck throws it.
const TOOTH: Vector3 = Vector3(0.03, 0.003, 0.085)
const TOOTH_SPEED: float = 55.0
const TOOTH_DAMPING: float = 0.08
## The longest step a tooth's spring is moved on in, in seconds.
const TOOTH_STEP: float = 1.0 / 60.0
const FLICK: float = 0.55
const TOOTH_GLOW: float = 2.4
const TOOTH_FADE: float = 3.5
## How big a spark is at its brightest.
const SPARK: float = 0.1

## How far the drum has turned, in steps: it goes up as it turns.
var place: float = 0.0
## What laying its pins and ringing its teeth took last frame, in millionths
## of a second, smoothed: for measuring.
var cost_usec: float = 0.0
## Where in the arpeggio the comb is, in steps from its start: what is
## plucked now.
var at: float = 0.0
## How many rows, from the lowest, are in the arpeggio's range.
var rows_lit: int = 8:
	set(count):
		rows_lit = count
		_drum_paint.set_shader_parameter(&"rows_lit", float(count))
## Whether every place a pin can go shows a hole (PINS).
var holes: bool = false:
	set(on):
		holes = on
		_drum_paint.set_shader_parameter(&"holes", 1.0 if on else 0.0)

var _spin: Node3D
var _drum_paint: ShaderMaterial
var _pins: MultiMesh
## The notes it shows: for each, where it is in the arpeggio in steps (its
## step plus its nudge), its row, and its chord's colour; and how long the
## arpeggio is, in steps.
var _shown: Array[Vector3] = []
var _colors: PackedColorArray = PackedColorArray()
var _loop: float = Song.STEPS_PER_BAR
## The teeth, one instance each; where each is fixed to the bar, and how it
## leans from there to the drum.
var _teeth: MultiMesh
var _tooth_roots: PackedVector3Array = PackedVector3Array()
var _tooth_lean: float = 0.0
var _tooth_length: float = 0.0
## A star of light at each tooth's tip, seen while it rings.
var _sparks: Array[MeshInstance3D] = []
## Each tooth's flick, how fast it is moving, and how lit it is, by row.
var _bend: PackedFloat32Array = PackedFloat32Array()
var _bend_speed: PackedFloat32Array = PackedFloat32Array()
var _lit: PackedFloat32Array = PackedFloat32Array()
var _tooth_color: PackedColorArray = PackedColorArray()
## Where in the arpeggio the comb was last frame, to find the pins that
## went past it.
var _last_at: float = 0.0


func _init() -> void:
	_bend.resize(ROWS)
	_bend_speed.resize(ROWS)
	_lit.resize(ROWS)
	_tooth_color.resize(ROWS)
	_build_drum()
	_build_pins()
	_build_comb()


## Where a row is along the drum, from its middle.
static func row_x(row: int) -> float:
	return (row - (ROWS - 1) / 2.0) * ROW_PITCH


## The point on the drum's surface, in its space, of a row `ahead` steps
## ahead of the comb, lifted `lift` off the surface.
static func surface(row: int, ahead: float, lift: float = 0.0) -> Vector3:
	var angle: float = COMB + ahead * STEP_ANGLE
	var out: float = RADIUS + lift
	return Vector3(row_x(row), cos(angle) * out, sin(angle) * out)


## The row and how many steps ahead of the comb a point on the drum is (in
## its space), or (-1, 0) for a point off the rows.
static func cell_at(point: Vector3) -> Vector2:
	var row: int = roundi(point.x / ROW_PITCH + (ROWS - 1) / 2.0)
	if row < 0 or row >= ROWS:
		return Vector2(-1.0, 0.0)
	var angle: float = atan2(point.z, point.y)
	return Vector2(row, (angle - COMB) / STEP_ANGLE)


## Show these notes: each `Vector3(place in the arpeggio in steps, row,
## colour index)`, the colours by index, over an arpeggio `loop` steps long.
## Kept until it is given others.
func show_notes(notes: Array[Vector3], colors: PackedColorArray, loop: int) -> void:
	_shown = notes
	_colors = colors
	_loop = maxf(loop, 1.0)


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	# The top goes away from the player as the drum turns on.
	_spin.rotation.x = -place * STEP_ANGLE
	_lay_pins()
	_ring_teeth(delta)
	_last_at = at
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.1)


## Every pin that is in sight, where it is now, lit if it has just plucked
## the comb; and the comb's teeth flicked by the pins that went past it
## since the last frame.
func _lay_pins() -> void:
	var count: int = 0
	var moved: float = fposmod(at - _last_at, _loop)
	var basis_up: Vector3 = Vector3.UP
	for note: Vector3 in _shown:
		var row: int = int(note.y)
		var color: Color = _colors[int(note.z)] if int(note.z) < _colors.size() else Color.WHITE
		var ahead: float = fposmod(note.x - at - BEHIND, _loop) + BEHIND
		if moved > 0.0 and moved < _loop * 0.5 and ahead <= 0.0 and ahead > -moved:
			_pluck(row, color)
		while ahead <= AHEAD and count < MOST_PINS:
			var angle: float = COMB + ahead * STEP_ANGLE
			var out: Vector3 = Vector3(0.0, cos(angle), sin(angle))
			var turned: Basis = Basis(Quaternion(basis_up, out))
			var at: Vector3 = Vector3(row_x(row), 0.0, 0.0) + out * (RADIUS + PIN_HEIGHT * 0.5)
			_pins.set_instance_transform(count, Transform3D(turned, at))
			var lit: float = exp(ahead / AFTERGLOW * 2.5) if ahead <= 0.0 else 0.0
			if ahead > 0.0 and ahead < 0.2:
				lit = 1.0 - ahead / 0.2
			_pins.set_instance_custom_data(count, Color(color.r, color.g, color.b, lit))
			count += 1
			ahead += _loop
	_pins.visible_instance_count = count


func _pluck(row: int, color: Color) -> void:
	if row < 0 or row >= ROWS:
		return
	_bend_speed[row] += FLICK * TOOTH_SPEED
	_lit[row] = 1.0
	_tooth_color[row] = color


## The teeth: each a spring that a pluck throws up, ringing down; lit for a
## moment in the colour of what plucked it.
func _ring_teeth(delta: float) -> void:
	var step: float = minf(delta, 0.05)
	for row: int in ROWS:
		if _bend[row] == 0.0 and _bend_speed[row] == 0.0 and _lit[row] == 0.0:
			continue
		# In steps of a 60th of a second at most: a tooth this stiff moved on
		# in one long step (from about 34 ms a frame) swings wider each frame.
		var left: float = step
		while left > 0.0:
			var piece: float = minf(left, TOOTH_STEP)
			left -= piece
			var pull: float = -TOOTH_SPEED * TOOTH_SPEED * _bend[row]
			var drag: float = -2.0 * TOOTH_DAMPING * TOOTH_SPEED * _bend_speed[row]
			_bend_speed[row] += (pull + drag) * piece
			_bend[row] += _bend_speed[row] * piece
		if absf(_bend[row]) < 0.0005 and absf(_bend_speed[row]) < 0.01:
			_bend[row] = 0.0
			_bend_speed[row] = 0.0
		_lit[row] = maxf(_lit[row] - TOOTH_FADE * delta, 0.0)
		_lay_tooth(row)
		var spark: MeshInstance3D = _sparks[row]
		spark.visible = _lit[row] > 0.01
		if spark.visible:
			var color: Color = _tooth_color[row]
			spark.set_instance_shader_parameter(
				&"tint", Color(color.r, color.g, color.b, _lit[row] * _lit[row])
			)
			spark.scale = Vector3.ONE * (0.6 + 0.6 * _lit[row])


## Where a tooth is, flicked up by its bend, and how lit.
func _lay_tooth(row: int) -> void:
	var turned: Basis = Basis(Vector3.RIGHT, _tooth_lean - clampf(_bend[row], -0.5, 0.5))
	var thinner: Basis = Basis.from_scale(Vector3(1.0 - row * 0.025, 1.0, 1.0))
	var along: Vector3 = turned * Vector3(0.0, 0.0, _tooth_length / 2.0)
	_teeth.set_instance_transform(row, Transform3D(turned * thinner, _tooth_roots[row] + along))
	var color: Color = _tooth_color[row]
	_teeth.set_instance_custom_data(row, Color(color.r, color.g, color.b, _lit[row]))


func _build_drum() -> void:
	_spin = Node3D.new()
	add_child(_spin)
	_drum_paint = CrankLook.drum()
	_drum_paint.set_shader_parameter(&"columns", float(COLUMNS))
	_drum_paint.set_shader_parameter(&"rows", float(ROWS))
	_drum_paint.set_shader_parameter(&"row_pitch", ROW_PITCH)
	var drum: MeshInstance3D = Shapes.cylinder(RADIUS, LENGTH, _drum_paint)
	(drum.mesh as CylinderMesh).radial_segments = 64
	# A cylinder stands along y; this one lies along x.
	drum.rotation.z = -PI / 2.0
	_spin.add_child(drum)
	# Brass rims at its ends, and the axle through them.
	for side: float in [-1.0, 1.0]:
		var rim: MeshInstance3D = Shapes.cylinder(RADIUS + 0.006, 0.012, CrankLook.brass())
		rim.rotation.z = -PI / 2.0
		rim.position.x = side * (LENGTH / 2.0 + 0.006)
		_spin.add_child(rim)
	var axle: MeshInstance3D = Shapes.cylinder(0.012, LENGTH + 0.1, CrankLook.dark_brass())
	axle.rotation.z = -PI / 2.0
	add_child(axle)


func _build_pins() -> void:
	var nub: CylinderMesh = CylinderMesh.new()
	nub.top_radius = PIN_RADIUS * 0.75
	nub.bottom_radius = PIN_RADIUS
	nub.height = PIN_HEIGHT
	nub.radial_segments = 8
	nub.rings = 1
	_pins = MultiMesh.new()
	_pins.transform_format = MultiMesh.TRANSFORM_3D
	_pins.use_custom_data = true
	_pins.mesh = nub
	_pins.instance_count = MOST_PINS
	_pins.visible_instance_count = 0
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = _pins
	drawn.material_override = CrankLook.pin()
	drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(drawn)


## The comb on the far side: a steel bar, and a tooth for every row reaching
## from it to where the pins pass, all the teeth one MultiMesh.
func _build_comb() -> void:
	var tip: Vector3 = surface(0, 0.0, PIN_HEIGHT * 0.6)
	var root: Vector3 = Vector3(0.0, tip.y - 0.03, tip.z - TOOTH.z * 0.95)
	var bar: MeshInstance3D = Shapes.box(Vector3(LENGTH + 0.02, 0.022, 0.03), CrankLook.steel())
	bar.position = root + Vector3(0.0, -0.006, -0.012)
	add_child(bar)
	var reach: Vector3 = Vector3(0.0, tip.y - root.y, tip.z - root.z)
	# Turned about x so that its length, along z, points from the bar to the
	# drum.
	_tooth_lean = -atan2(reach.y, reach.z)
	_tooth_length = reach.length()
	var blade: BoxMesh = BoxMesh.new()
	blade.size = Vector3(TOOTH.x, TOOTH.y, _tooth_length)
	_teeth = MultiMesh.new()
	_teeth.transform_format = MultiMesh.TRANSFORM_3D
	_teeth.use_custom_data = true
	_teeth.mesh = blade
	_teeth.instance_count = ROWS
	var drawn: MultiMeshInstance3D = MultiMeshInstance3D.new()
	drawn.multimesh = _teeth
	drawn.material_override = CrankLook.tooth()
	add_child(drawn)
	for row: int in ROWS:
		_tooth_roots.append(Vector3(row_x(row), root.y, root.z))
		_lay_tooth(row)
		var spark: MeshInstance3D = MeshInstance3D.new()
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2.ONE * SPARK
		spark.mesh = quad
		spark.material_override = CrankLook.spark()
		spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Over the tooth's tip, so that it is seen from either side.
		spark.position = surface(row, 0.0, PIN_HEIGHT * 2.0)
		spark.visible = false
		add_child(spark)
		_sparks.append(spark)
