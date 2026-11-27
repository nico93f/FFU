class_name RackBody
extends Node3D
## The rack as an object: a tall cabinet of shelves, four of them, one for
## each of the party's instruments (the drum machine at the bottom, then
## the bass, the keys and the lead on top), each with a slot for every
## section of the song, eight across, and over them a header with each
## section's number, its bars and the buttons that set how long it is. On
## the left a wing with the instruments' names, the big PLAY and LOOP. It
## builds all of that and lights it, every frame, from the rack's song and
## from `Music`; what the buttons do is `Rack`'s.
##
## Its origin is on the floor in the middle of its width, at the front of
## its shelves; the player stands on the +Z side and faces -Z. Seen by them,
## section 1 is on the left.
##
## Cheap on purpose: thirty-two slots, their lights and a hundred buttons
## would cost a draw call and a material each. The cabinet is one mesh, the
## lights one multimesh (`rack_light.gdshader`), the buttons one
## `GearPadField`; only the lettering is a node of its own each, and the
## small lettering is not drawn from far away.

# --- the shape, in metres ---
## How far apart the sections are.
const PITCH: float = 0.45
## The mouths of the slots of each row, over the floor: drums, bass, keys,
## lead.
const ROW_Y: Array[float] = [0.4, 0.82, 1.24, 1.66]
const ROW_PITCH: float = 0.42
## How deep a cartridge stands, back from the front of its shelf.
const MOUTH_Z: float = -0.1
## The front of the shelves, and of the back panel.
const FRONT_Z: float = 0.07
const BACK_Z: float = -0.26
## The left wing (the names, PLAY, LOOP) and the post on the right.
const WING: float = 0.42
const POST: float = 0.08
const WIDTH: float = WING + RackSong.COLUMNS * PITCH + POST
## The header over the top row, and the top of the rack.
const HEADER_Y: float = 1.95
const TOP: float = 2.42
## Rows of the header, over the floor: the bars of each section, its number
## and the buttons for how long it is.
const STRIP_Y: float = 2.005
const NUMBER_Y: float = 2.13
const LENGTH_Y: float = 2.29
## The marquee on top: a big light for each section, which fills as the
## section plays, so that the whole room sees where the song is.
const MARQUEE_Y: float = TOP + 0.12
const MARQUEE_TALL: float = 0.36
## The pedal on the floor in front of the wing: jump on it to play.
const PEDAL: Vector2 = Vector2(0.5, 0.4)
const PEDAL_Z: float = 0.8

# --- the buttons ---
const STOP_PAD: Vector3 = Vector3(0.09, 0.012, 0.05)
const SECTION_PAD: Vector2 = Vector2(3.4, 2.9)
const LENGTH_PAD: Vector2 = Vector2(0.8, 0.9)
const PLAY_PAD: Vector2 = Vector2(4.0, 3.4)
const LOOP_PAD: Vector2 = Vector2(4.0, 0.9)

# --- the look ---
const SHELF: Color = Color(0.075, 0.075, 0.095)
const BACK: Color = Color(0.03, 0.03, 0.04)
const TRIM: Color = Color(0.2, 0.2, 0.24)
const GOLD: Color = Color(1.0, 0.78, 0.32)
const GREEN: Color = Color(0.25, 1.0, 0.45)
const AMBER: Color = Color(1.0, 0.6, 0.15)
const STOP_RED: Color = Color(1.0, 0.12, 0.1)
## Small lettering is not drawn from further than this, in metres.
const SMALL_PRINT_FROM: float = 7.0
## From further than this, in metres, or turned away from it, the camera
## sees its lights change only every few frames.
const NEAR_FROM: float = 12.0
const FAR_EVERY: int = 3
## How an empty slot glows: barely, in its row's colour.
const EMPTY_GLOW: float = 0.012

## How long lighting it has taken, in microseconds, for whoever measures it.
static var spent_usec: int = 0

var rack: Rack
## The lettering of each section's number.
var numbers: Array[Label3D] = []
var _play_label: Label3D

var _lights: MultiMesh
var _field: GearPadField
## The buttons, by row and column, by section, by section and length.
var _stops: Array[Array] = []
var _sections: Array[GearCell] = []
var _lengths: Array[Array] = []
var _play: GearCell
var _loop: GearCell
var _face: Node3D
## Which light is which, by row and column.
var _back: Array[PackedInt32Array] = []
var _lips: Array[PackedInt32Array] = []
var _strips: Array[PackedInt32Array] = []
var _dividers: PackedInt32Array = PackedInt32Array()
var _plates: PackedInt32Array = PackedInt32Array()
var _pedal: int = -1
var _panels: PackedInt32Array = PackedInt32Array()
var _fills: PackedInt32Array = PackedInt32Array()
## How far each marquee light was last filled, 0 to 1.
var _filled: PackedFloat32Array = PackedFloat32Array()
var _count: int = 0
## The lengths the bar strips were laid out for.
var _laid: PackedInt32Array = PackedInt32Array()
var _lane: Array[Color] = []
var _frames: int = 0
var _play_ink: Color = Color.BLACK
var _number_inks: Array[Color] = []
## Lights as they were last sent, so that only what changed is sent.
var _sent: PackedColorArray = PackedColorArray()


func _init(of: Rack) -> void:
	rack = of
	for row: StringName in RackSong.ROWS:
		_lane.append(CartridgeKinds.color_of(row))
	_build_cabinet()
	_build_lights()
	_build_face()
	_build_solid()


func _process(_delta: float) -> void:
	_frames += 1
	if _frames % FAR_EVERY != 0 and not _near():
		return
	var from: int = Time.get_ticks_usec()
	_lay_out_strips()
	_light_up()
	spent_usec += Time.get_ticks_usec() - from


## Whether the camera is near enough and turned towards it to see its lights
## change every frame; otherwise they are lit every few frames.
func _near() -> bool:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return true
	var to: Vector3 = global_position - camera.global_position
	var facing: float = to.normalized().dot(-camera.global_transform.basis.z)
	return to.length() < NEAR_FROM and facing > 0.0


# --- where things are ---


## The middle of a section's column, across the rack.
static func column_x(column: int) -> float:
	return -WIDTH / 2.0 + WING + (column + 0.5) * PITCH


## The section whose column is nearest `x`, across the rack, or -1 if `x` is
## off the side of the slots.
static func column_at(x: float) -> int:
	var from_left: float = (x + WIDTH / 2.0 - WING) / PITCH
	if from_left < -0.2 or from_left > RackSong.COLUMNS + 0.2:
		return -1
	return clampi(floori(from_left), 0, RackSong.COLUMNS - 1)


## Where a row's slot is in a section, in the rack's space: the middle of
## its mouth.
static func slot_at(row: int, column: int) -> Vector3:
	return Vector3(column_x(column), ROW_Y[row], MOUTH_Z)


## Whether a point on the floor (in the rack's space) is on the pedal.
static func on_pedal(at: Vector3) -> bool:
	var middle: Vector2 = Vector2(-WIDTH / 2.0 + WING / 2.0, PEDAL_Z)
	return absf(at.x - middle.x) < PEDAL.x / 2.0 and absf(at.z - middle.y) < PEDAL.y / 2.0


# --- building ---


func _build_cabinet() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var depth: float = FRONT_Z - BACK_Z
	var middle_z: float = (FRONT_Z + BACK_Z) / 2.0
	var grid_left: float = -WIDTH / 2.0 + WING
	var grid: float = RackSong.COLUMNS * PITCH
	# The plinth, the back panel, the posts, the top.
	_box(tool, Vector3(0.0, 0.07, middle_z - 0.02), Vector3(WIDTH, 0.14, depth + 0.08), BACK)
	_box(tool, Vector3(0.0, TOP / 2.0, BACK_Z - 0.025), Vector3(WIDTH, TOP, 0.05), BACK)
	for side: float in [-1.0, 1.0]:
		var x: float = side * (WIDTH / 2.0 - 0.03)
		_box(tool, Vector3(x, TOP / 2.0, middle_z), Vector3(0.06, TOP, depth + 0.04), TRIM)
	_box(tool, Vector3(0.0, TOP + 0.04, middle_z), Vector3(WIDTH + 0.06, 0.08, depth + 0.1), TRIM)
	# The marquee's housing, over the sections.
	var marquee: Vector3 = Vector3(grid + 0.04, MARQUEE_TALL + 0.06, 0.1)
	_box(
		tool,
		Vector3(grid_left + grid / 2.0, MARQUEE_Y + MARQUEE_TALL / 2.0, FRONT_Z - 0.07),
		marquee,
		TRIM
	)
	# The wing: a panel flush with the fronts of the shelves.
	var wing_x: float = -WIDTH / 2.0 + WING / 2.0
	_box(tool, Vector3(wing_x, TOP / 2.0, FRONT_Z - 0.03), Vector3(WING, TOP, 0.06), SHELF)
	# The header over the top row, and the right post's face.
	var header: float = TOP - HEADER_Y
	var header_middle: Vector3 = Vector3(grid_left + grid / 2.0, HEADER_Y + header / 2.0, -0.01)
	_box(tool, header_middle, Vector3(grid, header, 0.06), SHELF)
	# A shelf for each row, a mouth in it for each section.
	for row: int in RackSong.ROWS.size():
		var top: float = ROW_Y[row]
		_box(
			tool,
			Vector3(grid_left + grid / 2.0, top - GearSlot.DEPTH / 2.0, middle_z),
			Vector3(grid, GearSlot.DEPTH, depth),
			SHELF
		)
		var mouth: Vector2 = _mouth(row)
		for column: int in RackSong.COLUMNS:
			_box(
				tool,
				Vector3(column_x(column), top + 0.0015, MOUTH_Z),
				Vector3(mouth.x, 0.004, mouth.y),
				Color.BLACK
			)
	tool.generate_normals()
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.5
	var cabinet: MeshInstance3D = MeshInstance3D.new()
	cabinet.mesh = tool.commit()
	cabinet.material_override = paint
	add_child(cabinet)


## How big a row's mouths are, across and deep: cut for its cartridges.
func _mouth(row: int) -> Vector2:
	var size: Vector3 = (
		CartridgeKinds.DRUM_SIZE
		if RackSong.ROWS[row] == Cartridge.DRUMS
		else CartridgeKinds.SYNTH_SIZE
	)
	return Vector2(size.x + GearSlot.PLAY * 2.0, size.z + GearSlot.PLAY)


func _build_lights() -> void:
	var places: Array[Transform3D] = []
	var plate: Vector3 = Vector3(PITCH - 0.05, ROW_PITCH - GearSlot.DEPTH - 0.03, 0.012)
	for row: int in RackSong.ROWS.size():
		var backs: PackedInt32Array = PackedInt32Array()
		var lips: PackedInt32Array = PackedInt32Array()
		var mouth: Vector2 = _mouth(row)
		for column: int in RackSong.COLUMNS:
			var x: float = column_x(column)
			backs.append(places.size())
			places.append(
				_place(Vector3(x, ROW_Y[row] + 0.01 + plate.y / 2.0, BACK_Z + 0.008), plate)
			)
			lips.append(places.size())
			places.append(
				_place(
					Vector3(x, ROW_Y[row] + 0.004, MOUTH_Z + mouth.y / 2.0 + 0.012),
					Vector3(mouth.x + 0.02, 0.008, 0.014)
				)
			)
		_back.append(backs)
		_lips.append(lips)
	for column: int in RackSong.COLUMNS:
		var strip: PackedInt32Array = PackedInt32Array()
		for bar: int in RackSong.LENGTHS[-1]:
			strip.append(places.size())
			places.append(_place(Vector3(column_x(column), STRIP_Y, 0.025), Vector3.ZERO))
		_strips.append(strip)
	var grid_left: float = -WIDTH / 2.0 + WING
	for edge: int in RackSong.COLUMNS + 1:
		_dividers.append(places.size())
		places.append(
			_place(
				Vector3(grid_left + edge * PITCH, (HEADER_Y + TOP) / 2.0, 0.026),
				Vector3(0.012, TOP - HEADER_Y - 0.02, 0.01)
			)
		)
	var wing_x: float = -WIDTH / 2.0 + WING / 2.0
	for row: int in RackSong.ROWS.size():
		_plates.append(places.size())
		places.append(
			_place(
				Vector3(wing_x, ROW_Y[row] + 0.07, FRONT_Z + 0.004),
				Vector3(WING - 0.07, 0.15, 0.01)
			)
		)
	_pedal = places.size()
	places.append(_place(Vector3(wing_x, 0.006, PEDAL_Z), Vector3(PEDAL.x, 0.012, PEDAL.y)))
	for column: int in RackSong.COLUMNS:
		var panel: Vector3 = Vector3(PITCH - 0.05, MARQUEE_TALL, 0.012)
		_panels.append(places.size())
		places.append(
			_place(Vector3(column_x(column), MARQUEE_Y + MARQUEE_TALL / 2.0, FRONT_Z - 0.01), panel)
		)
		_fills.append(places.size())
		places.append(_place(Vector3(column_x(column), MARQUEE_Y, FRONT_Z - 0.003), Vector3.ZERO))
	_filled.resize(RackSong.COLUMNS)
	_filled.fill(-1.0)
	_count = places.size()
	var cube: BoxMesh = BoxMesh.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = preload("res://src/gear/rack/rack_light.gdshader")
	cube.material = material
	_lights = MultiMesh.new()
	_lights.transform_format = MultiMesh.TRANSFORM_3D
	_lights.use_colors = true
	_lights.mesh = cube
	_lights.instance_count = _count
	for index: int in _count:
		_lights.set_instance_transform(index, places[index])
		_lights.set_instance_color(index, Color(0.0, 0.0, 0.0, 0.0))
	_sent.resize(_count)
	_sent.fill(Color(0.0, 0.0, 0.0, 0.0))
	var shown: MultiMeshInstance3D = MultiMeshInstance3D.new()
	shown.multimesh = _lights
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
	_laid.resize(RackSong.COLUMNS)
	_laid.fill(0)


## The front of the rack, where its buttons and lettering are: a node whose
## +Y is the rack's +Z, so that what lies flat on it faces the player.
func _build_face() -> void:
	_face = Node3D.new()
	_face.rotation.x = PI / 2.0
	add_child(_face)
	var count: int = (
		RackSong.ROWS.size() * RackSong.COLUMNS
		+ RackSong.COLUMNS * (1 + RackSong.LENGTHS.size())
		+ 2
	)
	_field = GearPadField.new(count, STOP_PAD)
	_face.add_child(_field)
	for row: int in RackSong.ROWS.size():
		var name_y: float = ROW_Y[row] + 0.07
		var wing_x: float = -WIDTH / 2.0 + WING / 2.0
		var row_name: Label3D = _print(
			String(RackSong.ROWS[row]).to_upper(), Vector2(wing_x, name_y), FRONT_Z + 0.011, 0.05
		)
		row_name.modulate = GearLook.DARK_INK
		var under: float = ROW_Y[row] - GearSlot.DEPTH / 2.0
		# What the small buttons under the slots are, once for the shelf.
		_print("STOP", Vector2(wing_x, under), FRONT_Z + 0.004, 0.022, true)
		var line: Array[GearCell] = []
		for column: int in RackSong.COLUMNS:
			var at: Vector3 = _on_face(column_x(column), under, FRONT_Z)
			line.append(_field.add_pad(rack, "stop:%d:%d" % [row, column], at))
		_stops.append(line)
	for column: int in RackSong.COLUMNS:
		var x: float = column_x(column)
		var number_at: Vector3 = _on_face(x, NUMBER_Y, 0.02)
		_sections.append(_field.add_pad(rack, "section:%d" % column, number_at, SECTION_PAD, 0.01))
		numbers.append(_print("%d" % (column + 1), Vector2(x, NUMBER_Y), 0.034, 0.075))
		var big: Label3D = _print(
			"%d" % (column + 1), Vector2(x, MARQUEE_Y + MARQUEE_TALL / 2.0), FRONT_Z + 0.006, 0.2
		)
		big.modulate = Color(0.04, 0.04, 0.07, 0.85)
		var choices: Array[GearCell] = []
		for index: int in RackSong.LENGTHS.size():
			var bars: int = RackSong.LENGTHS[index]
			var along: float = x + (index - 2) * 0.078
			var length_at: Vector3 = _on_face(along, LENGTH_Y, 0.02)
			choices.append(
				_field.add_pad(rack, "bars:%d:%d" % [column, bars], length_at, LENGTH_PAD, 0.006)
			)
			_print("%d" % bars, Vector2(along, LENGTH_Y), 0.034, 0.02, true)
		_lengths.append(choices)
	var wing_middle: float = -WIDTH / 2.0 + WING / 2.0
	var play_at: Vector3 = _on_face(wing_middle, NUMBER_Y - 0.01, FRONT_Z)
	_play = _field.add_pad(rack, "play", play_at, PLAY_PAD, 0.01)
	_play_label = _print("PLAY", Vector2(wing_middle, NUMBER_Y - 0.01), FRONT_Z + 0.014, 0.05)
	_loop = _field.add_pad(rack, "loop", _on_face(wing_middle, LENGTH_Y, FRONT_Z), LOOP_PAD, 0.006)
	_print("LOOP", Vector2(wing_middle, LENGTH_Y), FRONT_Z + 0.014, 0.022)


## A place on the face, `out` towards the player from the rack's origin, in
## the face's own space.
func _on_face(x: float, y: float, out: float) -> Vector3:
	return Vector3(x, out, -y)


## Lettering on the face at `at` (across and up), standing `out` from the
## rack's origin; small lettering is only drawn near.
func _print(text: String, at: Vector2, out: float, height: float, small: bool = false) -> Label3D:
	var label: Label3D = GearLook.print_on(text, height)
	label.position = Vector3(at.x, out, -at.y)
	label.double_sided = false
	if small:
		label.visibility_range_end = SMALL_PRINT_FROM
		label.visibility_range_end_margin = 1.0
		label.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	_face.add_child(label)
	return label


## Something to walk into, and for things to bounce off: the cabinet.
func _build_solid() -> void:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(WIDTH, TOP + 0.08, FRONT_Z - BACK_Z + 0.05)
	var collider: CollisionShape3D = CollisionShape3D.new()
	collider.shape = shape
	collider.position = Vector3(0.0, shape.size.y / 2.0, (FRONT_Z + BACK_Z - 0.05) / 2.0)
	var solid: StaticBody3D = StaticBody3D.new()
	solid.add_child(collider)
	add_child(solid)


# --- the bars of each section ---


## Each section's strip has as many lights as it has bars.
func _lay_out_strips() -> void:
	for column: int in RackSong.COLUMNS:
		var bars: int = rack.song.bars[column]
		if _laid[column] == bars:
			continue
		_laid[column] = bars
		var room: float = PITCH - 0.07
		var gap: float = 0.006 if bars > 8 else 0.01
		var wide: float = (room - gap * (bars - 1)) / bars
		for bar: int in RackSong.LENGTHS[-1]:
			var size: Vector3 = Vector3(wide, 0.03, 0.01) if bar < bars else Vector3.ZERO
			var x: float = column_x(column) - room / 2.0 + wide / 2.0 + bar * (wide + gap)
			_lights.set_instance_transform(
				_strips[column][bar], _place(Vector3(x, STRIP_Y, 0.025), size)
			)


# --- lighting ---


func _light_up() -> void:
	var music: SongPlayer = rack.music
	var transport: RackTransport = rack.transport
	var song: RackSong = rack.song
	var now: int = Time.get_ticks_msec()
	var beat: float = 1.0 - music.beat_phase
	var blink: bool = music.beat_phase < 0.5 if music.playing else (now / 250) % 2 == 0
	var playing: int = transport.column if transport.playing else -1
	var coming: int = transport.coming()
	var levels: PackedFloat32Array = _levels(music)
	var last: int = song.last_filled()
	var chase: float = fmod(music.bar_phase * 4.0, 1.0)
	var sounding: Array[bool] = []
	for row: int in RackSong.ROWS.size():
		var lane: Color = _lane[row]
		var heard_from: int = song.source_column(row, playing) if playing >= 0 else -1
		sounding.append(heard_from >= 0)
		# Where what each section plays comes from, worked out along the row.
		var from: int = -1
		for column: int in RackSong.COLUMNS:
			var slot: RackSlot = song.slots[row][column]
			var docked: CartridgeThing = slot.docked
			if docked != null:
				from = column
			elif song.is_stopped(row, column):
				from = -1
			var glow: float = EMPTY_GLOW
			var tint: Color = lane
			if docked != null:
				glow = 0.45
			elif from >= 0 and column <= maxi(last, playing):
				# Carried on: a faint run of light, moving on while it plays.
				var run: float = 0.5 + 0.5 * sin((chase - column * 0.25) * TAU)
				glow = 0.12 + (0.16 * run if playing >= 0 else 0.0)
			if column == playing and from >= 0:
				glow = 0.6 + 0.9 * levels[row]
			elif column == playing:
				# Silent here, but in the section playing: the column is a band of
				# light.
				tint = GOLD
				glow = 0.16
			elif column == heard_from and docked != null:
				# The cartridge that is heard, carried on into the section playing.
				glow = 0.55 + 0.6 * levels[row]
			if column == coming and (docked != null or from >= 0) and blink:
				glow += 1.2
				tint = lane.lerp(Color.WHITE, 0.4)
			var since: float = (now - slot.went_in_at) / 1000.0
			if since < 0.4:
				tint = tint.lerp(Color.WHITE, 1.0 - since / 0.4)
				glow += 4.0 * (1.0 - since / 0.4)
			_shine(_back[row][column], tint, glow)
			_light_lip(row, column, slot, now)
			_light_stop(row, column, playing, coming, blink)
	_light_header(playing, coming, last, blink, beat)
	for row: int in RackSong.ROWS.size():
		_shine(_plates[row], _lane[row], 0.45 + (0.7 * levels[row] if sounding[row] else 0.0))
	var play_glow: float = 0.75 + 0.5 * beat if transport.playing else 0.3
	var play_tint: Color = GREEN
	if now - transport.refused_at < 600:
		play_tint = STOP_RED
		play_glow = 2.5 if ((now - transport.refused_at) / 100) % 2 == 0 else 0.2
	_play.light(play_tint, play_glow)
	var ink: Color = GearLook.DARK_INK if play_glow > 0.6 else GearLook.INK
	if ink != _play_ink:
		_play_ink = ink
		_play_label.modulate = ink
	_loop.light(AMBER, 1.6 if transport.looping else 0.12)
	_shine(_pedal, play_tint, play_glow * 0.8)
	_light_marquee(playing, coming, last, blink, levels)
	rack.light_ghost()


func _light_lip(row: int, column: int, slot: RackSlot, now: int) -> void:
	var tint: Color = _lane[row]
	var glow: float = 0.15
	if now - slot.refused_at < 600:
		tint = STOP_RED
		glow = 3.0 if ((now - slot.refused_at) / 100) % 2 == 0 else 0.2
	elif slot == rack.aimed:
		tint = Color.WHITE
		glow = 1.5 + 1.5 * (0.5 + 0.5 * sin(now / 90.0))
	elif slot.docked != null:
		glow = 1.4
	_shine(_lips[row][column], tint, glow)


func _light_stop(row: int, column: int, playing: int, coming: int, blink: bool) -> void:
	var cell: GearCell = _stops[row][column]
	if not rack.song.is_stopped(row, column):
		cell.light(STOP_RED, 0.0)
		return
	var glow: float = 1.0
	if column == playing:
		glow = 2.2
	elif column == coming and blink:
		glow = 2.6
	cell.light(STOP_RED, glow)


func _light_header(playing: int, coming: int, last: int, blink: bool, beat: float) -> void:
	var song: RackSong = rack.song
	var into: int = rack.transport.bar_in_section()
	for column: int in RackSong.COLUMNS:
		var tint: Color = Color(0.85, 0.88, 1.0)
		var glow: float = 0.35 if column <= last else 0.06
		if column == playing:
			tint = GOLD
			glow = 0.95 + 0.45 * beat
		elif column == coming:
			tint = GOLD
			glow = 2.4 if blink else 0.3
		_sections[column].light(tint, glow)
		var ink: Color = GearLook.DARK_INK if glow > GearLook.LIT_ENOUGH else GearLook.INK
		if _number_inks.size() <= column:
			_number_inks.resize(RackSong.COLUMNS)
		if _number_inks[column] != ink:
			_number_inks[column] = ink
			numbers[column].modulate = ink
		for index: int in RackSong.LENGTHS.size():
			var chosen: bool = RackSong.LENGTHS[index] == song.bars[column]
			var choice: GearCell = _lengths[column][index]
			choice.light(Color(0.5, 0.85, 1.0), 0.9 if chosen else 0.06)
		for bar: int in song.bars[column]:
			var lit: float = 0.12 if column <= last else 0.04
			var shade: Color = Color(0.8, 0.85, 1.0)
			if column == playing:
				shade = GOLD
				if bar < into:
					lit = 0.7
				elif bar == into:
					lit = 1.6 + 1.6 * beat
				else:
					lit = 0.18
			_shine(_strips[column][bar], shade, lit)
	for edge: int in RackSong.COLUMNS + 1:
		var lit_edge: bool = playing >= 0 and (edge == playing or edge == playing + 1)
		_shine(_dividers[edge], GOLD, 1.4 + beat if lit_edge else 0.1)


## The marquee: the section playing lit, filling as it goes, the next
## blinking, the rest of the song dim.
func _light_marquee(
	playing: int, coming: int, last: int, blink: bool, levels: PackedFloat32Array
) -> void:
	var loudest: float = 0.0
	for level: float in levels:
		loudest = maxf(loudest, level)
	var through: float = rack.transport.progress()
	for column: int in RackSong.COLUMNS:
		var glow: float = 0.22 if column <= last else 0.03
		var tint: Color = Color(0.75, 0.8, 1.0)
		var fill: float = 0.0
		if column == playing:
			glow = 0.35 + 0.6 * loudest
			tint = GOLD
			fill = maxf(through, 0.02)
		elif column == coming:
			glow = 1.8 if blink else 0.2
			tint = GOLD
		_shine(_panels[column], tint, glow)
		_shine(_fills[column], GOLD.lerp(Color.WHITE, 0.25), 0.9 + 1.4 * loudest)
		if absf(fill - _filled[column]) < 0.004:
			continue
		_filled[column] = fill
		var tall: float = MARQUEE_TALL * fill
		var size: Vector3 = Vector3(PITCH - 0.05, tall, 0.012) if fill > 0.0 else Vector3.ZERO
		var at: Vector3 = Vector3(column_x(column), MARQUEE_Y + tall / 2.0, FRONT_Z - 0.003)
		_lights.set_instance_transform(_fills[column], _place(at, size))


## How loud each row is right now, 0 to 1: the drums the loudest of the
## eight.
func _levels(music: SongPlayer) -> PackedFloat32Array:
	var levels: PackedFloat32Array = PackedFloat32Array()
	levels.resize(RackSong.ROWS.size())
	for track: Track in music.song.tracks:
		var row: int = RackSong.ROWS.find(Cartridge.DRUMS if track.is_drum() else track.id)
		if row >= 0:
			levels[row] = maxf(levels[row], music.level(track.id))
	return levels


func _shine(index: int, color: Color, glow: float) -> void:
	var shown: Color = Color(color.r, color.g, color.b, maxf(glow, 0.0))
	if _sent[index] == shown:
		return
	_sent[index] = shown
	_lights.set_instance_color(index, shown)


static func _place(at: Vector3, size: Vector3) -> Transform3D:
	return Transform3D(Basis.from_scale(size), at)


static func _box(tool: SurfaceTool, center: Vector3, size: Vector3, color: Color) -> void:
	var half: Vector3 = size / 2.0
	var corners: Array[Vector3] = []
	for index: int in 8:
		corners.append(
			(
				center
				+ Vector3(
					half.x * (1.0 if index & 1 else -1.0),
					half.y * (1.0 if index & 2 else -1.0),
					half.z * (1.0 if index & 4 else -1.0)
				)
			)
		)
	# Each face's corners go round anticlockwise seen from outside; Godot
	# takes clockwise triangles as facing it, so they are added backwards.
	var faces: Array[PackedInt32Array] = [
		PackedInt32Array([1, 3, 7, 5]),
		PackedInt32Array([4, 6, 2, 0]),
		PackedInt32Array([2, 6, 7, 3]),
		PackedInt32Array([0, 1, 5, 4]),
		PackedInt32Array([4, 5, 7, 6]),
		PackedInt32Array([0, 2, 3, 1]),
	]
	tool.set_color(color)
	for face: PackedInt32Array in faces:
		for corner: int in [0, 2, 1, 0, 3, 2]:
			tool.add_vertex(corners[face[corner]])
