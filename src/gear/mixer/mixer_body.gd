class_name MixerBody
extends Node3D
## The stage's mixer as an object: a desk four metres wide at the top of the
## middle ramp, like a DJ's two decks with the mixer between them. On the
## player's left rack 1, on their right rack 2: each eight mouths for
## cartridges, laid out as a map of the stand (the drum machines' and the
## keys' in the row nearer the crowd, the basses' and the leads' behind
## them, the drums and the basses on the side where those instruments
## stand). Between the racks the eight strips, one for each of the mixer's
## tracks: a meter, FILTER, ECHO and SPACE, MUTE and a fader. In front of the
## strips, on a ledge on the player's side, the SWITCH (a big crossfader
## that slides over to the rack that is coming) and the effects' pads.
##
## Each rack says what it is doing in big words on itself, at its player's
## edge and on its face towards the crowd: PLAYING (gold), NEXT (blue),
## COMING IN (white, a switch on its way) or EMPTY. Between the racks, on
## the face, a wall of meters, one bar a track in its colour. (Polish round
## 1 took away the sign that stood over the desk: the song's place is on the
## screen, `SongStatus`.)
##
## Its origin is on the stand's floor in the middle of the desk; the player
## stands on its +Z side and faces -Z, as at every instrument (on the stand
## it is turned round, so the player faces the crowd). Every light is one
## multimesh (the rack's shader, `rack_light.gdshader`): what is lit, and the
## cartridges of the song standing in its mouths as glowing bricks.

const LIGHT_SHADER: Shader = preload("res://src/gear/rack/rack_light.gdshader")

# --- the shape, in metres ---
const WIDTH: float = 4.0
const DEPTH: float = 1.0
## The top of the desk.
const TOP: float = 0.92
## The middle of each rack, across: rack 1 on the player's left.
const RACK_X: Array[float] = [-1.2, 1.2]
const RACK_WIDTH: float = 1.56
## How far apart the mouths are across a rack, and where its two rows are:
## the crowd's side, the player's.
const PITCH: float = 0.4
const ROW_Z: Array[float] = [-0.24, 0.18]
## How high a mouth's pod stands on the desk (`GearSlot.DEPTH`).
const POD: float = 0.13
## The strips between the racks: how wide each is, and where its parts are
## along it, from the crowd's side to the player's.
const STRIP_WIDTH: float = 0.1
const STRIPS_TOP: float = TOP + 0.03
const METER_Z: Vector2 = Vector2(-0.45, -0.33)
const FILTER_Z: float = -0.27
const ECHO_Z: float = -0.17
const SPACE_Z: float = -0.07
const MUTE_Z: float = 0.03
const FADER_Z: Vector2 = Vector2(0.1, 0.42)
const KNOB_RADIUS: float = 0.026
## The ledge on the player's side of the strips: the SWITCH and the pads.
const LEDGE: Rect2 = Rect2(-0.66, 0.5, 1.32, 0.48)
const LEDGE_Y: float = TOP - 0.04
const SWITCH_Z: float = 0.6
## The row of the laptop's effects on the ledge, nearest the player.
const FX_Z: float = 0.86
const SWITCH_TRAVEL: float = 0.34
const METER_STEPS: int = 6
## How tall each rack's word is: on its face for the crowd, and on the deck
## at its player's edge.
const FACE_WORD: float = 0.15
const FACE_WORD_Y: float = 0.775
const DECK_WORD: float = 0.085
## The windows on the face, a track each under each rack.
const WINDOW: Vector3 = Vector3(0.15, 0.32, 0.012)
const WINDOW_PITCH: float = 0.19
const WINDOW_Y: float = 0.52

# --- the colours ---
const GOLD: Color = Color(1.0, 0.76, 0.22)
const CUED: Color = Color(0.55, 0.72, 1.0)
const YOURS: Color = Color(1.0, 0.45, 0.85)
const RED: Color = Color(1.0, 0.12, 0.1)
const OFF: Color = Color(0.0, 0.0, 0.0, 0.0)

var mixer: Mixer
## Each rack's word (PLAYING, NEXT, COMING IN, EMPTY): on its face for the
## crowd, and on its deck at the player's edge.
var states: Array[Label3D] = []
var player_states: Array[Label3D] = []
## The cap of the SWITCH, which slides to the rack that plays.
var switch_cap: MixerSwitch

var _lights: MultiMesh
var _count: int = 0
var _places: Array[Transform3D] = []
var _shown: PackedColorArray = PackedColorArray()
## Indices of the lights, by what they are.
var _plates: PackedInt32Array = PackedInt32Array()
var _edges: PackedInt32Array = PackedInt32Array()
var _bricks: Array[PackedInt32Array] = []
var _brick_at: Array[Array] = []
var _meters: Array[PackedInt32Array] = []
var _walls: PackedInt32Array = PackedInt32Array()
var _windows: Array[PackedInt32Array] = []
var _cables: PackedInt32Array = PackedInt32Array()
var _wall_heights: PackedFloat32Array = PackedFloat32Array()
## When a cartridge last went into each mouth (`flash`), and when a rack
## last came in: flashes, as `Time.get_ticks_msec`.
var _went_in: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
var _switched_at: int = -100000


func _init(of: Mixer) -> void:
	mixer = of
	name = "Body"
	_build_desk()
	_build_lettering()


func _ready() -> void:
	_build_lights()


## Where a mouth is (the middle of its top), in the mixer's space.
static func mouth_at(rack: int, strip: int) -> Vector3:
	var place: Vector2i = place_of(strip)
	var x: float = RACK_X[rack] + (place.x - 1.5) * PITCH
	return Vector3(x, TOP + POD, ROW_Z[place.y])


## Where a mixer track's mouth is in a rack: its column (0 to 3, from the
## player's left) and its row (0 the crowd's side). The drum machines and
## the basses on the left, the keys and the leads on the right, as they
## stand on the stand; the front row's instruments in the front row.
static func place_of(strip: int) -> Vector2i:
	var kind: int = strip / 2
	var which: int = strip % 2
	var row: int = 0 if kind == 0 or kind == 2 else 1
	var column: int = (0 if kind < 2 else 2) + which
	return Vector2i(column, row)


## The middle of a strip, across.
static func strip_x(strip: int) -> float:
	return (strip - 3.5) * STRIP_WIDTH


## Which rack a point over the desk (in the mixer's space) is over: the
## nearer half.
static func rack_at(x: float) -> int:
	return 0 if x < 0.0 else 1


func _build_desk() -> void:
	var chassis: StandardMaterial3D = Shapes.paint(GearLook.CHASSIS, 0.0, 0.5)
	var desk: MeshInstance3D = Shapes.box(Vector3(WIDTH, TOP, DEPTH), chassis)
	desk.position.y = TOP / 2.0
	add_child(desk)
	var deck: StandardMaterial3D = Shapes.paint(GearLook.DECK, 0.0, 0.6)
	var middle: MeshInstance3D = Shapes.box(
		Vector3(STRIP_WIDTH * 8.0 + 0.04, STRIPS_TOP - TOP, DEPTH - 0.04), deck
	)
	middle.position = Vector3(0.0, (TOP + STRIPS_TOP) / 2.0, 0.0)
	add_child(middle)
	var ledge: MeshInstance3D = Shapes.box(Vector3(LEDGE.size.x, 0.06, LEDGE.size.y), chassis)
	ledge.position = Vector3(0.0, LEDGE_Y - 0.03, LEDGE.position.y + LEDGE.size.y / 2.0)
	add_child(ledge)
	var track: MeshInstance3D = Shapes.box(
		Vector3(SWITCH_TRAVEL * 2.0 + 0.06, 0.004, 0.035), Shapes.paint(Color.BLACK, 0.0, 0.9)
	)
	track.position = Vector3(0.0, LEDGE_Y + 0.002, SWITCH_Z)
	add_child(track)
	# The fader tracks: dark grooves along the strips.
	var groove: StandardMaterial3D = Shapes.paint(Color.BLACK, 0.0, 0.9)
	for strip: int in 8:
		var slot: MeshInstance3D = Shapes.box(Vector3(0.012, 0.003, FADER_Z.y - FADER_Z.x), groove)
		slot.position = Vector3(strip_x(strip), STRIPS_TOP + 0.0015, (FADER_Z.x + FADER_Z.y) / 2.0)
		add_child(slot)
	# Something to walk into: the desk and the ledge.
	var solid: StaticBody3D = StaticBody3D.new()
	for box: Array in [
		[Vector3(WIDTH, TOP + 0.3, DEPTH), Vector3(0.0, (TOP + 0.3) / 2.0, 0.0)],
		[
			Vector3(LEDGE.size.x, LEDGE_Y, LEDGE.size.y),
			Vector3(0.0, LEDGE_Y / 2.0, LEDGE.position.y + LEDGE.size.y / 2.0)
		],
	]:
		var shape: BoxShape3D = BoxShape3D.new()
		shape.size = box[0]
		var collider: CollisionShape3D = CollisionShape3D.new()
		collider.shape = shape
		collider.position = box[1]
		solid.add_child(collider)
	add_child(solid)
	var lamp: SpotLight3D = GearLook.lamp(30.0, 2.2)
	lamp.position = Vector3(0.0, 5.0, 0.4)
	add_child(lamp)


func _build_lettering() -> void:
	for rack: int in 2:
		var x: float = RACK_X[rack]
		# For the crowd: the rack's word on its face, over its windows.
		var state: Label3D = _sign("", FACE_WORD)
		state.position = Vector3(x, FACE_WORD_Y, -DEPTH / 2.0 - 0.012)
		add_child(state)
		states.append(state)
		# For whoever works it: the same word on the deck at its edge.
		var mine: Label3D = GearLook.print_on("", DECK_WORD, Color.WHITE)
		mine.position = Vector3(x, TOP + 0.014, DEPTH / 2.0 - 0.065)
		mine.outline_size = 10
		mine.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
		add_child(mine)
		player_states.append(mine)
		var label: Label3D = GearLook.print_on("RACK %d" % (rack + 1), 0.05, GearLook.INK)
		label.position = Vector3(x, TOP + 0.014, -DEPTH / 2.0 + 0.04)
		label.rotation = Vector3(-PI / 2.0, 0.0, 0.0)
		add_child(label)
	for strip: int in 8:
		var word: String = Song.strips()[strip].to_upper().insert(
			Song.strips()[strip].length() - 1, " "
		)
		var label: Label3D = GearLook.print_on(word.replace(" ", "\n"), 0.016, GearLook.INK)
		label.position = Vector3(strip_x(strip), STRIPS_TOP + 0.002, FADER_Z.y + 0.035)
		add_child(label)
		for knob: Array in [["FILTER", FILTER_Z], ["ECHO", ECHO_Z], ["SPACE", SPACE_Z]]:
			var under: Label3D = GearLook.print_on(knob[0], 0.009, GearLook.INK)
			under.position = Vector3(strip_x(strip), STRIPS_TOP + 0.002, knob[1] + 0.04)
			add_child(under)
	var switch_word: Label3D = GearLook.print_on(
		"RACK 1      SWITCH      RACK 2", 0.034, GearLook.INK
	)
	switch_word.position = Vector3(0.0, LEDGE_Y + 0.002, SWITCH_Z + 0.075)
	add_child(switch_word)
	var when: Label3D = GearLook.print_on("ON THE NEXT BAR    SPACE", 0.018, GearLook.INK)
	when.position = Vector3(0.0, LEDGE_Y + 0.002, SWITCH_Z + 0.12)
	add_child(when)


## Upright lettering on the face, read from the crowd's side.
func _sign(text: String, tall: float) -> Label3D:
	var label: Label3D = GearLook.print_on(text, tall, Color.WHITE)
	label.rotation = Vector3(0.0, PI, 0.0)
	label.double_sided = false
	label.outline_size = 8
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.8)
	return label


# --- the lights ---


func _build_lights() -> void:
	for rack: int in 2:
		_plates.append(
			_add(Vector3(RACK_X[rack], TOP + 0.004, 0.0), Vector3(RACK_WIDTH, 0.008, DEPTH - 0.06))
		)
		_edges.append(
			_add(
				Vector3(RACK_X[rack], TOP - 0.03, -DEPTH / 2.0 - 0.006),
				Vector3(RACK_WIDTH, 0.05, 0.01)
			)
		)
		var bricks: PackedInt32Array = PackedInt32Array()
		var at: Array[Transform3D] = []
		for strip: int in 8:
			var size: Vector3 = CartridgeKinds.DRUM_SIZE if strip < 2 else CartridgeKinds.SYNTH_SIZE
			var mouth: Vector3 = mouth_at(rack, strip)
			var middle: Vector3 = mouth + Vector3(0.0, -GearSlot.SINK + size.y / 2.0, 0.0)
			bricks.append(_add(middle, Vector3.ZERO))
			at.append(Transform3D(Basis.from_scale(size), middle))
		_bricks.append(bricks)
		_brick_at.append(at)
	for strip: int in 8:
		var steps: PackedInt32Array = PackedInt32Array()
		var span: float = (METER_Z.y - METER_Z.x) / METER_STEPS
		for step: int in METER_STEPS:
			var z: float = METER_Z.y - (step + 0.5) * span
			steps.append(
				_add(
					Vector3(strip_x(strip), STRIPS_TOP + 0.003, z), Vector3(0.06, 0.006, span * 0.7)
				)
			)
		_meters.append(steps)
		_walls.append(_add(Vector3(strip_x(strip), 0.1, -DEPTH / 2.0 - 0.008), Vector3.ZERO))
	for rack: int in 2:
		var windows: PackedInt32Array = PackedInt32Array()
		for strip: int in 8:
			var x: float = RACK_X[rack] + (strip - 3.5) * WINDOW_PITCH
			windows.append(_add(Vector3(x, WINDOW_Y, -DEPTH / 2.0 - 0.008), WINDOW))
		_windows.append(windows)
	_wall_heights.resize(8)
	_wall_heights.fill(0.0)
	var cube: BoxMesh = BoxMesh.new()
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = LIGHT_SHADER
	cube.material = material
	_lights = MultiMesh.new()
	_lights.transform_format = MultiMesh.TRANSFORM_3D
	_lights.use_colors = true
	_lights.mesh = cube
	_lights.instance_count = _count
	_shown.resize(_count)
	for index: int in _count:
		_lights.set_instance_transform(index, _places[index])
		_lights.set_instance_color(index, OFF)
		_shown[index] = OFF
	var lit: MultiMeshInstance3D = MultiMeshInstance3D.new()
	lit.multimesh = _lights
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lit)


## A light on the floor of the stand from the mixer to an instrument it
## feeds: `from` and `to` in the mixer's space. Lit like the rest, from the
## track it carries. Returns its index.
func add_cable(from: Vector3, to: Vector3) -> void:
	var along: Vector3 = to - from
	along.y = 0.0
	var length: float = along.length()
	var basis: Basis = Basis(Vector3.UP, atan2(along.x, along.z))
	basis = basis * Basis.from_scale(Vector3(0.09, 0.01, length))
	var middle: Vector3 = (from + to) / 2.0
	middle.y = 0.012
	_cables.append(_places.size())
	_places.append(Transform3D(basis, middle))
	_count += 1
	if _lights != null:
		_lights.instance_count = _count
		_shown.resize(_count)
		for index: int in _count:
			_lights.set_instance_transform(index, _places[index])
			_lights.set_instance_color(index, _shown[index])


func _add(at: Vector3, size: Vector3) -> int:
	_places.append(Transform3D(Basis.from_scale(size), at))
	_count += 1
	return _count - 1


## Set a light: its colour and how brightly it glows (0 off, 1 lit, 3 and
## more blooms). Only what changes is sent.
func _glow(index: int, color: Color, glow: float) -> void:
	var wanted: Color = Color(color.r, color.g, color.b, maxf(glow, 0.0))
	if _shown[index].is_equal_approx(wanted):
		return
	_shown[index] = wanted
	_lights.set_instance_color(index, wanted)


## A cartridge went into a mouth: its window, its cable to its instrument
## and its rack's frame flash white.
func flash(rack: int, strip: int) -> void:
	_size_flashes()
	_went_in[rack][strip] = Time.get_ticks_msec()


func _size_flashes() -> void:
	if not _went_in[0].is_empty():
		return
	for rack: int in 2:
		_went_in[rack].resize(8)
		_went_in[rack].fill(-100000)


## A rack came in: its edge flashes.
func flash_switch() -> void:
	_switched_at = Time.get_ticks_msec()


## How much is left of a flash that began at `since`, 1 to 0 over `length`
## milliseconds.
static func _fade(now: int, since: int, length: float) -> float:
	return clampf(1.0 - (now - since) / length, 0.0, 1.0)


## Light everything from the racks and the song: called by the mixer once a
## frame.
func light_up(racks: MixerRacks, delta: float) -> void:
	if _lights == null:
		return
	_size_flashes()
	var music: SongPlayer = mixer.music
	var now: int = Time.get_ticks_msec()
	var switch_flash: float = _fade(now, _switched_at, 700.0)
	var beat: float = 1.0 - music.beat_phase
	var playing: int = racks.playing()
	var blink: bool = racks.queued >= 0 and racks.bars_to_switch() == 0 and (now / 120) % 2 == 0
	for rack: int in 2:
		var lit: bool = rack == playing and music.playing
		var tint: Color = GOLD if rack == playing else CUED
		if racks.queued == rack:
			tint = CUED.lerp(Color.WHITE, 0.5 + 0.5 * sin(now / 90.0))
		var glow: float = (0.5 + 0.9 * beat) if lit else 0.25
		if racks.queued == rack and blink:
			glow = 3.0
		var slammed: float = 0.0
		for strip: int in 8:
			slammed = maxf(slammed, _fade(now, _went_in[rack][strip], 500.0))
		var hot: float = maxf(slammed, switch_flash if rack == playing else 0.0)
		_glow(_plates[rack], tint.lerp(Color.WHITE, hot), glow * 0.2 + hot)
		_glow(_edges[rack], tint.lerp(Color.WHITE, hot), glow * 1.6 + hot * 4.0)
		for strip: int in 8:
			_light_brick(racks, rack, strip, lit)
			_light_window(racks, rack, strip, lit)
		_letter(racks, rack, playing, blink)
	for strip: int in 8:
		var tracks: Array[int] = racks.tracks_of(strip)
		var level: float = 0.0
		for track: int in tracks:
			level = maxf(level, music.track_level(track))
		var color: Color = music.song.tracks[tracks[0]].color
		var muted: bool = racks.is_muted(playing, strip)
		for step: int in METER_STEPS:
			var on: bool = level * METER_STEPS > step + 0.25 and not muted
			var shade: Color = color if step < METER_STEPS - 1 else Color(1.0, 0.3, 0.2)
			_glow(_meters[strip][step], shade, 2.2 if on else 0.08)
		_wall_heights[strip] = maxf(level if not muted else 0.0, _wall_heights[strip] - delta * 2.5)
		var tall: float = 0.08 + 0.62 * _wall_heights[strip]
		var wall: Transform3D = Transform3D(
			Basis.from_scale(Vector3(0.075, tall, 0.012)),
			Vector3(strip_x(strip), 0.06 + tall / 2.0, -DEPTH / 2.0 - 0.008)
		)
		if not _places[_walls[strip]].is_equal_approx(wall):
			_places[_walls[strip]] = wall
			_lights.set_instance_transform(_walls[strip], wall)
		_glow(
			_walls[strip],
			color if not muted else RED,
			(0.6 + 2.6 * _wall_heights[strip]) if not muted else 0.5
		)
	for index: int in _cables.size():
		var strip: int = index
		var tracks: Array[int] = racks.tracks_of(strip)
		var level: float = 0.0
		for track: int in tracks:
			level = maxf(level, music.track_level(track))
		var slammed: float = 0.0
		for rack: int in 2:
			slammed = maxf(slammed, _fade(now, _went_in[rack][strip], 900.0))
		var cable: Color = music.song.tracks[tracks[0]].color.lerp(Color.WHITE, slammed)
		_glow(_cables[index], cable, 0.5 + level * 2.5 + slammed * 5.0)
	switch_cap.light(racks, now)


## A brick of the song standing in a mouth: what a rack's section plays on
## a track that has no cartridge in it.
func _light_brick(racks: MixerRacks, rack: int, strip: int, lit: bool) -> void:
	var index: int = _bricks[rack][strip]
	var shows: bool = racks.has_notes(rack, strip) and mixer.mouths[rack][strip].docked == null
	var wanted: Transform3D = (
		_brick_at[rack][strip]
		if shows
		else Transform3D(Basis.from_scale(Vector3.ZERO), _brick_at[rack][strip].origin)
	)
	if not _places[index].is_equal_approx(wanted):
		_places[index] = wanted
		_lights.set_instance_transform(index, wanted)
	if not shows:
		return
	var tracks: Array[int] = racks.tracks_of(strip)
	var color: Color = mixer.music.song.tracks[tracks[0]].color
	var level: float = 0.0
	if lit:
		for track: int in tracks:
			level = maxf(level, mixer.music.track_level(track))
	_glow(index, color, (0.16 + level * 0.8) if lit else 0.07)


## A window on the face: a track of a rack, in its colour, jumping with it
## while that rack plays; faint while it is cued; dark with nothing in it.
func _light_window(racks: MixerRacks, rack: int, strip: int, lit: bool) -> void:
	var tracks: Array[int] = racks.tracks_of(strip)
	var color: Color = mixer.music.song.tracks[tracks[0]].color
	var there: bool = racks.has_notes(rack, strip) or mixer.mouths[rack][strip].docked != null
	if not there:
		_glow(_windows[rack][strip], color, 0.03)
		return
	var level: float = 0.0
	if lit:
		for track: int in tracks:
			level = maxf(level, mixer.music.track_level(track))
	if racks.is_muted(rack, strip):
		_glow(_windows[rack][strip], RED, 0.45)
		return
	var slammed: float = _fade(Time.get_ticks_msec(), _went_in[rack][strip], 500.0)
	var shown: Color = color.lerp(Color.WHITE, slammed)
	_glow(_windows[rack][strip], shown, ((0.5 + level * 2.6) if lit else 0.22) + slammed * 4.0)


## A rack's word: PLAYING, NEXT, COMING IN (a switch on its way, blinking in
## its last bar) or EMPTY.
func _letter(racks: MixerRacks, rack: int, playing: int, blink: bool) -> void:
	var state: String = "NEXT"
	var tint: Color = CUED
	var glow: float = 1.4
	if racks.name_of(rack).is_empty():
		state = "EMPTY"
		tint = Color(0.5, 0.5, 0.6)
		glow = 0.8
	elif rack == playing:
		state = "PLAYING"
		tint = GOLD
		glow = 2.2
	elif racks.queued == rack:
		state = "COMING IN"
		tint = Color.WHITE
		glow = 2.6 if blink else 1.6
	if states[rack].text != state:
		states[rack].text = state
		player_states[rack].text = state
	var hot: Color = Color(tint.r * glow, tint.g * glow, tint.b * glow)
	states[rack].modulate = hot
	# On the deck, over its own lit plate: pale letters edged in its colour.
	player_states[rack].modulate = Color.WHITE.lerp(tint, 0.3) * minf(glow, 1.4)
	player_states[rack].outline_modulate = Color(tint.r * 0.2, tint.g * 0.2, tint.b * 0.2, 0.95)
