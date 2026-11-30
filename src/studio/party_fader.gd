class_name PartyFader
extends Instrument
## The fader by the studio's door (iteration 15, package S): how much of the
## party is let into the studio. At the bottom (SHUT) the studio hears none
## of it; at the top (OPEN) as much as the hall does; between, the party's
## level and nothing else, no muffling. The share of the hall's loudness is
## the fader's travel squared, as a fader's taper goes: half way up is about
## -12 dB (`share`). It is heard at once anywhere in the studio, at an
## instrument or not (`StudioSound.hear`); the door swinging open lets the
## party in on top of it, as it always did.
##
## A plate on the wall at the latch side of the door, at hand height, facing
## into the studio: THE PARTY at its top, a long slot with a cap, OPEN at the
## slot's top end and SHUT at its bottom, a scale beside it and a ladder of
## lights that shows how loud the party comes in. Walked up to and focused
## like gear (E, from in front of it): the cap is dragged with the pointer
## (`cap`), a click on the slot puts the cap there (`track`), the wheel over
## either moves it a twentieth (Shift: a hundredth), Up and Down a tenth
## (Shift: a hundredth). Tab looks out through the glass at the party.
##
## Its origin is on the floor at the wall's face, the player on its +Z side.
## The plate's face is `plate`: its own +Y out of the wall and its -Z up the
## plate, so that the parts and the lettering lie on it as on a deck (and the
## camera is square to it, iteration 17's package C: `face`). Its
## `music` is the party's (`Music`): it plays nothing, and the waiting hands
## nod to the party's beat. Docs: "As built by package S" in
## docs/specs/19-real-instruments-easy-inputs.md.

const NAME: String = "party_fader"
const CAP_ID: String = "cap"
const TRACK_ID: String = "track"
## A point along the travel, for tests and tools: `at:0.5` is half way up.
const AT: String = "at:"
## Where it stands as the game comes in: shut, the studio a quiet room.
const FIRST: float = 0.0
## The plate: across, up, and out of the wall; how high its middle is.
const PLATE: Vector3 = Vector3(0.25, 0.8, 0.03)
const MIDDLE: float = 1.25
## The travel up the plate's middle, and how far its middle is under the
## plate's (the name is over it).
const TRAVEL: float = 0.52
const TRAVEL_DROP: float = 0.03
## The cap: across, along the travel, and out of the plate.
const CAP: Vector3 = Vector3(0.1, 0.05, 0.035)
## The scale's ticks at the slot's left, and the ladder of lights at its
## right: how many lights, and what they show (the party's output as it is
## let in, in dB, from the lowest light's to the top one's).
const TICK_X: float = -0.062
const LADDER_X: float = 0.068
const LIGHTS: int = 13
const LADDER_FLOOR_DB: float = -48.0
const LADDER_TOP_DB: float = -3.0
## How fast the ladder falls back, in dB a second (it rises at once).
const LADDER_FALL: float = 40.0
## How bright a lit light of it is (unshaded: much over 1 and the tone
## mapping washes it to white).
const LADDER_GLOW: float = 1.0
## A notch of the wheel, a press of Up or Down, and either with Shift.
const NOTCH: float = 0.05
const STEP: float = 0.1
const FINE: float = 0.01
## How near the player has to be, and on which side: in front of it.
const REACH: float = 1.3
const IN_FRONT: float = 0.15
## Lettering: the name, the ends.
const NAME_LETTERS: float = 0.03
const END_LETTERS: float = 0.02
## How bright the picture light over the plate is.
const LAMP_ENERGY: float = 1.6
## The lens of the view square on to the plate, in degrees (iteration 17,
## package C).
const LENS: float = 58.0
const PLATE_COLOR: Color = Color(0.07, 0.065, 0.075)
const BRASS: Color = StudioDoor.PUSH_PLATE
const SLOT_GLOW: Color = Color(1.0, 0.72, 0.36)
const LADDER_LOW: Color = Color(0.35, 1.0, 0.5)
const LADDER_HIGH: Color = Color(1.0, 0.45, 0.25)

## How far up the cap is: 0 shut, 1 open.
var level: float = FIRST
## The plate's face, which the parts lie on (see above).
var plate: Node3D
var cap: Cap
var track: GearPart
## How many of the ladder's lights are lit, and the level it shows, in dB.
var lit: int = 0
var shown_db: float = -INF
## What its frame takes (the ladder), in microseconds, eased (for measuring:
## `dev/chords.gd`'s `chords-measure`).
var cost_usec: float = 0.0

## Where the pointer is on the screen, from the last mouse event.
var _pointer: Vector2 = Vector2.ZERO
## Where on the cap it was taken, as a share of the travel from the cap's
## middle: dragged, the cap keeps that under the pointer.
var _grip: float = 0.0
var _glow: MeshInstance3D
var _ladder: MultiMesh
var _shown_level: float = -1.0
## The brass rim round the plate: the edge of its face as the camera frames
## it.
var _rim: MeshInstance3D


## The cap that is dragged: a pale block on the slot with a dark line across
## it, as a mixing desk's.
class Cap:
	extends GearPart

	const BODY: Color = Color(0.66, 0.63, 0.58)

	var _paint: StandardMaterial3D

	func _init(part_id: String, size: Vector3) -> void:
		id = part_id
		_paint = GearLook.plastic(BODY, 0.45)
		var block: MeshInstance3D = Shapes.box(Vector3(size.x, size.z, size.y), _paint)
		block.position.y = size.z / 2.0
		add_child(block)
		var line: MeshInstance3D = Shapes.box(
			Vector3(size.x * 0.9, 0.002, 0.008), Shapes.paint(Color(0.05, 0.05, 0.06), 0.0, 0.5)
		)
		line.position.y = size.z + 0.001
		add_child(line)
		hit = (
			AABB(Vector3(-size.x / 2.0, 0.0, -size.y / 2.0), Vector3(size.x, size.z, size.y))
			. grow(0.006)
		)
		touch = Vector3(0.0, size.z, 0.0)
		_show()

	func _process(_delta: float) -> void:
		_show()

	func _hover_changed() -> void:
		_show()

	func _show() -> void:
		var glow: float = 0.35 if held else (0.18 if hovered else 0.06)
		if _paint.emission_energy_multiplier != glow:
			GearLook.light(_paint, BODY, glow)


func _init() -> void:
	super(Music)
	add_to_group(GodBook.GROUP)
	gear_name = NAME
	reach = REACH
	# Standing in front of it, a little to the door's side, the plate at the
	# left of the picture and the party through the glass at its right.
	close_view = View.new(Vector3(-0.1, 1.45, 1.4), Vector3(0.36, 1.2, 0.0), 50.0, 1.0)
	# Tab: out through the glass at the party.
	room_view = View.new(Vector3(0.6, 1.6, 0.75), Vector3(1.5, 1.3, -6.0), 64.0, 0.0)
	stand_at = Vector3(-0.05, 0.0, 0.62)
	exit_at = Vector3(-0.2, 0.0, 0.85)
	_build()
	# Square on to the plate on the wall (iteration 17, package C: `GearFace`),
	# the whole plate in the picture; through a wider lens than an
	# instrument's, so that the camera stands near enough not to have SYNTH 3
	# in front of it.
	face = GearFace.new(self, plate, [plate])
	face.drawn.append(_rim)
	face.view.fov = LENS
	close_view = face.view
	var low: float = MIDDLE - 0.42
	hands = GearHands.new(Vector3(-0.2, low, 0.26), Vector3(0.2, low, 0.26), 0.9)
	hands.visible = false
	add_child(hands)
	set_level(FIRST)


func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null:
		_pointer = mouse.position
	super(event)


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	_light_ladder(delta)
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)


# --- for the studio, tests and the screenshot tool ---


## How much of the party is heard in the studio, as a share of how loud it is
## in the hall: 0 at the bottom, 1 at the top, the travel squared between.
func share() -> float:
	return level * level


## Put the cap at `to` (0 shut to 1 open).
func set_level(to: float) -> void:
	level = clampf(to, 0.0, 1.0)
	if level == _shown_level:
		return
	_shown_level = level
	cap.position = Vector3(0.0, 0.0, _z_of(level))
	# The slot glows from its bottom up to the cap: how open it is.
	var open: float = level * TRAVEL
	_glow.visible = open > 0.001
	_glow.scale = Vector3(1.0, 1.0, maxf(open, 0.001))
	_glow.position = Vector3(0.0, 0.0035, _z_of(0.0) - open / 2.0)


## How much of the party comes in, in a few words.
func says() -> String:
	return words_for(level)


## For the line under the hint: its cap and its slot both say how much of
## the party comes in.
func _names(_on: GearPart) -> String:
	return "THE PARTY IN HERE  %s" % says()


## The words for a place of the cap: SHUT, -12 dB, OPEN.
static func words_for(at: float) -> String:
	if at * at < StudioSound.SILENT:
		return "SHUT"
	if at >= 0.999:
		return "OPEN"
	return "%d dB" % roundi(linear_to_db(at * at))


func prompt() -> String:
	return "E  the fader: let the party in"


func hint() -> String:
	if looking_at_room:
		return "THE PARTY IN HERE: %s      Tab  back to the fader      E  leave" % says()
	return (
		"THE PARTY IN HERE: %s      drag the fader  up lets it in" % says()
		+ "      wheel, Up, Down  a step      Tab  look out      E  leave"
	)


## Only from in front of it: not through the wall from the hall.
func in_range(spot: Vector3) -> bool:
	return to_local(spot).z > IN_FRONT and super(spot)


## Where on the screen a part is, or a point along the travel (`at:0.5`, on
## the cap's face, where a drag takes it).
func point_of(id: String) -> Vector2:
	if not id.begins_with(AT):
		return super(id)
	var camera: Camera3D = get_viewport().get_camera_3d()
	var at: Vector3 = plate.to_global(Vector3(0.0, CAP.z, _z_of(id.trim_prefix(AT).to_float())))
	if camera == null or camera.is_position_behind(at):
		return Vector2.INF
	return camera.unproject_position(at)


## In the god mode panel (`GodBook`), on its MUSIC page: the fader from
## anywhere.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section(
		"The party in the studio",
		true,
		"The fader by the studio's door: how much of the party is heard in there."
	)
	book.slider(&"studio.party_in", "Let in", 0.0, 1.0, _level, set_level).shown(_words).said(
		"At the bottom none of the party in the studio; at the top as loud as in the hall."
	)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	var along: float = _along(_pointer)
	if is_nan(along):
		return
	if pressed == cap:
		_grip = along - level
	elif pressed == track:
		# A click on the slot puts the cap there, and it is held from then on.
		_grip = 0.0
		set_level(along)
		active = cap
		hold(POINTER, [cap])


func _drag(held: GearPart, _by: Vector2, _fine: bool) -> bool:
	if held != cap and held != track:
		return false
	var along: float = _along(_pointer)
	if not is_nan(along):
		set_level(along - _grip)
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if over == cap or over == track:
		set_level(level + notches * (FINE if fine else NOTCH))


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key == null or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	var way: int = 0
	if key.physical_keycode == KEY_UP:
		way = 1
	elif key.physical_keycode == KEY_DOWN:
		way = -1
	if way == 0:
		return false
	if key.pressed:
		set_level(level + way * (FINE if key.shift_pressed else STEP))
		poke(cap)
	return true


# --- inside ---


func _level() -> float:
	return level


func _words(at: float) -> String:
	var said: String = words_for(at)
	return said if said.ends_with("dB") else said.to_lower()


## Where along the face a place of the cap is (its -Z is up).
func _z_of(at: float) -> float:
	return TRAVEL_DROP + TRAVEL / 2.0 - at * TRAVEL


## Where along the travel a point of the screen is (0 its bottom, 1 its top,
## past either end beyond them), on the plane of the cap's face; NAN if the
## pointer's ray misses it.
func _along(screen: Vector2) -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return NAN
	var out: Vector3 = plate.global_basis.y.normalized()
	var on: Plane = Plane(out, plate.global_position + out * CAP.z)
	var hit_at: Variant = on.intersects_ray(
		camera.project_ray_origin(screen), camera.project_ray_normal(screen)
	)
	if hit_at == null:
		return NAN
	var local: Vector3 = plate.to_local(hit_at)
	return (_z_of(0.0) - local.z) / TRAVEL


## The ladder: the party's output as it is let in, as a meter's lights.
func _light_ladder(delta: float) -> void:
	var peak: float = Music.output_peak * share()
	var db: float = linear_to_db(peak) if peak > 0.00001 else -INF
	shown_db = db if db > shown_db else maxf(shown_db - LADDER_FALL * delta, db)
	var along: float = inverse_lerp(LADDER_FLOOR_DB, LADDER_TOP_DB, shown_db)
	var count: int = clampi(ceili(along * LIGHTS), 0, LIGHTS) if shown_db > -INF else 0
	if count == lit:
		return
	lit = count
	for index: int in LIGHTS:
		_ladder.set_instance_color(index, _ladder_colour(index, index < lit))


# --- building ---


func _build() -> void:
	var brass: StandardMaterial3D = Shapes.paint(BRASS, 0.05, 0.3)
	brass.metallic = 0.85
	_rim = Shapes.box(Vector3(PLATE.x + 0.02, PLATE.y + 0.02, 0.012), brass)
	_rim.position = Vector3(0.0, MIDDLE, 0.006)
	add_child(_rim)
	var board: MeshInstance3D = Shapes.box(PLATE, GearLook.plastic(PLATE_COLOR, 0.55))
	board.position = Vector3(0.0, MIDDLE, PLATE.z / 2.0)
	add_child(board)
	plate = Node3D.new()
	plate.position = Vector3(0.0, MIDDLE, PLATE.z)
	plate.rotation.x = PI / 2.0
	add_child(plate)
	_build_slot()
	_build_scale()
	_build_ladder()
	GearLook.print_at(
		plate, "THE PARTY", Vector2(0.0, -PLATE.y / 2.0 + 0.05), BRASS, 0, NAME_LETTERS
	)
	var top: float = _z_of(1.0) - CAP.y / 2.0 - 0.04
	var bottom: float = _z_of(0.0) + CAP.y / 2.0 + 0.04
	GearLook.print_at(plate, "OPEN", Vector2(0.0, top), GearLook.INK, 0, END_LETTERS)
	GearLook.print_at(plate, "SHUT", Vector2(0.0, bottom), GearLook.INK, 0, END_LETTERS)
	_build_lamp(brass)
	# All of it lies flat on the wall: casting shadows would only draw it
	# again for the lamps. The hands still do.
	for flat: Node in find_children("*", "GeometryInstance3D", true, false):
		(flat as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## A picture light over the plate, so that it is seen from across the room:
## a brass bar on an arm, shining down onto the plate. No shadows.
func _build_lamp(brass: StandardMaterial3D) -> void:
	var over: float = MIDDLE + PLATE.y / 2.0 + 0.07
	var arm: MeshInstance3D = Shapes.box(Vector3(0.016, 0.016, 0.14), brass)
	arm.position = Vector3(0.0, over, 0.07)
	add_child(arm)
	var bar: MeshInstance3D = Shapes.cylinder(0.022, PLATE.x, brass)
	bar.rotation.z = PI / 2.0
	bar.position = Vector3(0.0, over, 0.15)
	add_child(bar)
	var light: SpotLight3D = SpotLight3D.new()
	light.light_color = StudioLook.LAMP
	light.light_energy = LAMP_ENERGY
	light.spot_range = 1.4
	light.spot_angle = 32.0
	light.spot_attenuation = 0.7
	light.shadow_enabled = false
	light.position = Vector3(0.0, over - 0.02, 0.16)
	# Down, and back a little onto the plate.
	light.basis = Basis.looking_at(Vector3(0.0, -1.0, -0.2).normalized(), Vector3.BACK)
	add_child(light)


## The slot, the part a click on it puts the cap at, its glow and the cap.
func _build_slot() -> void:
	var length: float = TRAVEL + CAP.y
	track = GearPart.new()
	track.id = TRACK_ID
	track.hit = AABB(Vector3(-0.035, 0.0, -length / 2.0), Vector3(0.07, 0.012, length))
	track.touch = Vector3(0.0, 0.01, 0.0)
	add_part(track, plate, Vector3(0.0, 0.0, TRAVEL_DROP))
	var groove: MeshInstance3D = Shapes.box(
		Vector3(0.016, 0.003, length), Shapes.paint(Color(0.015, 0.015, 0.02), 0.0, 0.9)
	)
	groove.position.y = 0.0015
	track.add_child(groove)
	_glow = Shapes.box(Vector3(0.006, 0.002, 1.0), Shapes.paint(SLOT_GLOW, 2.2, 0.4))
	plate.add_child(_glow)
	cap = Cap.new(CAP_ID, CAP)
	add_part(cap, plate, Vector3(0.0, 0.0, _z_of(level)))


## Ticks every tenth of the travel at the slot's left, longer at the ends
## and the middle: one mesh, drawn at once.
func _build_scale() -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	for tick: int in 11:
		var long: bool = tick % 5 == 0
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.03 if long else 0.016, 0.001, 0.0022)
		var at: Vector3 = Vector3(TICK_X + (0.0 if long else 0.007), 0.0006, _z_of(tick / 10.0))
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, at))
	var marks: MeshInstance3D = MeshInstance3D.new()
	marks.mesh = tool.commit()
	marks.material_override = Shapes.paint(GearLook.INK, 0.3, 0.6)
	plate.add_child(marks)


## The ladder of lights at the slot's right, from the bottom up: one
## MultiMesh, each light's colour its own (`_light_ladder`).
func _build_ladder() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.026, 0.004, 0.022)
	_ladder = MultiMesh.new()
	_ladder.transform_format = MultiMesh.TRANSFORM_3D
	_ladder.use_colors = true
	_ladder.mesh = box
	_ladder.instance_count = LIGHTS
	for index: int in LIGHTS:
		var along: float = (index + 0.5) / LIGHTS
		var at: Vector3 = Vector3(LADDER_X, 0.002, _z_of(along))
		_ladder.set_instance_transform(index, Transform3D(Basis.IDENTITY, at))
		_ladder.set_instance_color(index, _ladder_colour(index, false))
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var lights: MultiMeshInstance3D = MultiMeshInstance3D.new()
	lights.multimesh = _ladder
	lights.material_override = paint
	plate.add_child(lights)


## A light of the ladder, lit (bright enough to bloom) or dark.
func _ladder_colour(index: int, on: bool) -> Color:
	var colour: Color = LADDER_LOW.lerp(LADDER_HIGH, float(index) / (LIGHTS - 1))
	var bright: float = LADDER_GLOW if on else 0.07
	var dark: float = 0.0 if on else 0.03
	return Color(colour.r * bright + dark, colour.g * bright + dark, colour.b * bright + dark)
