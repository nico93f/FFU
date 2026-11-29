class_name ClubShow
extends Node3D
## The hall's show (iteration 9, package E): it lights the hall with
## whatever is in its list of lights (`lights`, each a `ShowLight`: data),
## moves the dimmer (`ClubLook.level` after `ClubLook.dimmer`), works out
## how much music there is for the lights to come up with (`ClubLook.heat`),
## and tells the shaders how dark the hall is (the globals of
## `shaders/club.gdshaderinc`).
##
## It reads `Music` only, once a frame. The show is full in the dark and
## fades out towards the house lights (`ClubLook.show()`), where the lights
## the hall had before (`StageLights`) come back; in the silence it waits,
## low and slow (`ClubLook.alive()`); over an instrument being worked it is
## held down (`PostFx.steady`), as the room's lights always were.
##
## First among the room's children, so that what the others read this frame
## (`ClubLook.level`, `heat`) is this frame's.

const HALL_GLOBAL: StringName = &"club_hall"
const BODY_GLOBAL: StringName = &"club_body"
const RIM_GLOBAL: StringName = &"club_rim"
const MORE_GLOBAL: StringName = &"club_more"
## The parts whose sounding is the music's heat.
const HEAT_PARTS: Array[StringName] = [&"kick", &"snare", &"hat", &"bass", &"keys", &"lead"]
## How loud a kick has to be to fire what fires on the first kick of a bar,
## and how much of the bar it has to do so.
const FIRES_AT: float = 0.4
const FIRES_WITHIN: float = 0.3
## The hall the cones stay inside, as far from its walls as this.
const INSIDE: float = 0.25
## How far outside the hall its dark ends, in its doorways (`CLUB_DOOR` in
## the shaders).
const DOOR: float = 0.4

## Where the moving spots land on the floor this frame, lit: x and z of the
## middle, the pool's radius, how bright (iteration 9, package F: whoever
## stands in one is drawn in full detail by the far crowd, `FarCrowd`).
static var pools: PackedVector4Array = PackedVector4Array()

## The lights of the show. Give it another list (or change one and call
## `rebuild()`) and the hall is lit by that.
var lights: Array[ShowLight] = []:
	set(value):
		lights = value
		rebuild()
## Who the light on the player follows (`Main` says).
var follow: Node3D
## The truss's row of lamps, which the blinders flash (`PartyRoom` hands
## them over, with how bright they are at the house lights).
var blinder_lamps: StandardMaterial3D
var blinder_house: float = 3.0
## How bright each light is now, by its name: its strength after what it
## follows, the dimmer, the music and a steady picture.
var shown: Dictionary[StringName, float] = {}
## What the shaders were last told (`shaders/club.gdshaderinc`): the hall on
## the floor, what is left of a body's light there, the edge of light, and
## what is left of the keys' glow and of worn shine.
var hall: Vector4 = Vector4.ZERO
var body: Vector4 = Vector4.ONE
var rim: Vector4 = Vector4.ZERO
var more: Vector4 = Vector4.ONE
## How thick the hall's haze is now, over the room's own fog.
var haze: float = 0.0

var _blinding: float = 0.0
var _beams: ClubBeams
var _haze: FogMaterial
## Each entry's lamps, and its flash if it fires.
var _lamps: Array[Array] = []
var _flash: PackedFloat32Array = PackedFloat32Array()
var _sounding: PackedFloat32Array = PackedFloat32Array()
var _bar_seen: int = -1
var _armed: bool = false
var _section_fired: bool = false
var _clock: float = 0.0


func _init(rig: Array[ShowLight]) -> void:
	ClubLook.start()
	_sounding.resize(HEAT_PARTS.size())
	_sounding.fill(0.0)
	var air: FogVolume = FogVolume.new()
	air.size = PartyRoom.hall().size
	air.position = PartyRoom.hall().get_center()
	_haze = FogMaterial.new()
	_haze.density = 0.0
	air.material = _haze
	add_child(air)
	lights = rig


func _enter_tree() -> void:
	Music.section_started.connect(_on_section)
	_tell_shaders()


func _exit_tree() -> void:
	Music.section_started.disconnect(_on_section)
	pools.clear()
	# The globals outlive the room: no hall, nothing dark.
	RenderingServer.global_shader_parameter_set(HALL_GLOBAL, Vector4.ZERO)
	RenderingServer.global_shader_parameter_set(BODY_GLOBAL, Vector4.ONE)
	RenderingServer.global_shader_parameter_set(RIM_GLOBAL, Vector4.ZERO)
	RenderingServer.global_shader_parameter_set(MORE_GLOBAL, Vector4.ONE)


func _process(delta: float) -> void:
	_clock += delta
	ClubLook.level = lerpf(ClubLook.level, ClubLook.dimmer, 1.0 - exp(-ClubLook.EASE * delta))
	if absf(ClubLook.level - ClubLook.dimmer) < 0.002:
		ClubLook.level = ClubLook.dimmer
	_feel_the_music(delta)
	_watch_the_bar()
	var steady: float = lerpf(1.0, ClubLook.STEADY_SHARE, PostFx.steady * (1.0 - PostFx.away))
	var showing: float = ClubLook.show()
	haze = ClubLook.HAZE * showing
	_haze.density = haze
	_blinding = 0.0
	pools.clear()
	_beams.begin()
	for index: int in lights.size():
		var light: ShowLight = lights[index]
		_flash[index] = maxf(_flash[index] - delta * light.fades, 0.0)
		var bright: float = 0.0
		if light.on:
			bright = (light.rest + light.hit * _drive(index)) * showing * steady
			# What fires is the music's already; the rest comes up with it.
			if light.every_bars == 0 and light.with_music:
				bright *= ClubLook.alive()
		shown[light.name] = bright
		_light(index, bright)
	_beams.end()
	if blinder_lamps != null:
		# The row of lamps itself: as bright as ever at the house lights, low
		# in the dark and flashing with the blinders.
		var glow: float = ClubLook.BLINDER_REST + ClubLook.BLINDER_FLASH * _blinding * steady
		blinder_lamps.emission_energy_multiplier = lerpf(blinder_house, glow, showing)
	_tell_shaders()


## The list changed: the lamps are made again for it.
func rebuild() -> void:
	for made: Array in _lamps:
		for lamp: Variant in made:
			(lamp as Node).queue_free()
	_lamps.clear()
	shown.clear()
	_flash.resize(lights.size())
	_flash.fill(0.0)
	var cones: int = 0
	for light: ShowLight in lights:
		_lamps.append(_build(light))
		cones += light.cones()
		shown[light.name] = 0.0
	if _beams != null:
		_beams.queue_free()
	_beams = ClubBeams.new(cones)
	add_child(_beams)


## The light called `called`, or null.
func find(called: StringName) -> ShowLight:
	for entry: ShowLight in lights:
		if entry.name == called:
			return entry
	return null


## Fires the light called `called` now, as its bar would (one that fires:
## `every_bars`).
func fire(called: StringName) -> void:
	for index: int in lights.size():
		if lights[index].name == called:
			_flash[index] = 1.0


## Where lamp `lamp` of a group hangs: `across` in a row along x, the rows
## along z.
static func lamp_at(light: ShowLight, lamp: int) -> Vector3:
	var columns: int = maxi(light.across, 1)
	var rows: int = maxi(ceili(light.count / float(columns)), 1)
	var column: float = (lamp % columns) / float(maxi(columns - 1, 1)) if columns > 1 else 0.5
	var row: float = (lamp / columns) / float(maxi(rows - 1, 1)) if rows > 1 else 0.5
	return (
		light.at
		+ Vector3(
			lerpf(-light.spread.x, light.spread.x, column),
			0.0,
			lerpf(-light.spread.z, light.spread.z, row)
		)
	)


## How far a beam from `from` along `aim` goes before it leaves the hall, up
## to `most`.
static func reach(from: Vector3, aim: Vector3, most: float) -> float:
	var box: AABB = PartyRoom.hall().grow(-INSIDE)
	var far: float = most
	for axis: int in 3:
		if absf(aim[axis]) < 0.0001:
			continue
		var wall: float = box.end[axis] if aim[axis] > 0.0 else box.position[axis]
		far = minf(far, (wall - from[axis]) / aim[axis])
	return maxf(far, 0.0)


func _build(light: ShowLight) -> Array:
	var made: Array = []
	match light.kind:
		ShowLight.Kind.BEAMS:
			for lamp: int in light.count:
				var spot: SpotLight3D = _spot(light.long + 2.0, light.angle, 0.5)
				spot.position = lamp_at(light, lamp)
				spot.light_volumetric_fog_energy = light.fog
				made.append(spot)
		ShowLight.Kind.WASH:
			for lamp: int in light.count:
				var wash: OmniLight3D = OmniLight3D.new()
				wash.omni_range = light.reach
				wash.omni_attenuation = 1.4
				wash.shadow_enabled = false
				wash.light_volumetric_fog_energy = light.fog
				wash.position = lamp_at(light, lamp)
				wash.light_energy = 0.0
				add_child(wash)
				made.append(wash)
		ShowLight.Kind.BLINDER:
			# One light down the hall for the whole row: aimed away from the
			# lobby beside the stand and short of the studio's glass.
			var flash: SpotLight3D = _spot(light.reach, 62.0, 0.8)
			flash.position = light.at
			flash.basis = Basis.looking_at(Vector3(0.0, -0.38, 1.0).normalized(), Vector3.UP)
			flash.light_volumetric_fog_energy = light.fog
			made.append(flash)
		ShowLight.Kind.FOLLOW:
			var over: SpotLight3D = _spot(light.at.y + 2.0, 20.0, 0.3)
			over.rotation.x = -PI / 2.0
			over.spot_angle_attenuation = 1.8
			over.light_volumetric_fog_energy = light.fog
			made.append(over)
	return made


func _spot(range_of: float, angle: float, attenuation: float) -> SpotLight3D:
	var spot: SpotLight3D = SpotLight3D.new()
	spot.spot_range = range_of
	spot.spot_angle = angle
	spot.spot_attenuation = attenuation
	spot.shadow_enabled = false
	spot.light_energy = 0.0
	add_child(spot)
	return spot


## What the light at `index` follows, 0 to 1 now.
func _drive(index: int) -> float:
	var light: ShowLight = lights[index]
	if light.every_bars > 0:
		return _flash[index]
	if light.follows == &"":
		return 0.0
	return Music.level(light.follows)


func _light(index: int, bright: float) -> void:
	var light: ShowLight = lights[index]
	var lamps: Array = _lamps[index]
	match light.kind:
		ShowLight.Kind.BEAMS:
			_swing_beams(light, lamps, bright)
		ShowLight.Kind.FAN:
			_fan_beams(light, bright)
		ShowLight.Kind.WASH:
			for lamp: int in lamps.size():
				var wash: OmniLight3D = lamps[lamp]
				wash.visible = bright > 0.001
				wash.light_energy = bright
				wash.light_color = _colour(light, lamp)
		ShowLight.Kind.BLINDER:
			var flash: SpotLight3D = lamps[0]
			flash.visible = bright > 0.001
			flash.light_energy = bright
			flash.light_color = _colour(light, 0)
			if light.on:
				_blinding = maxf(_blinding, _drive(index))
		ShowLight.Kind.FOLLOW:
			var over: SpotLight3D = lamps[0]
			var here: float = 0.0
			if follow != null and follow.is_inside_tree():
				var feet: Vector3 = follow.global_position
				here = in_hall(feet)
				over.global_position = Vector3(feet.x, feet.y + light.at.y, feet.z)
				over.spot_angle = rad_to_deg(atan(light.reach / light.at.y))
			over.visible = bright * here > 0.001
			over.light_energy = bright * here
			over.light_color = _colour(light, 0)


## The moving spots: each goes round under its lamp, further out and back
## over four bars, the two halves of the hall as mirrors of each other. In
## the silence they hang nearly straight down and drift.
func _swing_beams(light: ShowLight, lamps: Array, bright: float) -> void:
	var bars: float = Music.bar_count + Music.bar_phase
	var lively: float = lerpf(0.3, 1.0, ClubLook.heat)
	var columns: int = maxi(light.across, 1)
	for lamp: int in lamps.size():
		var spot: SpotLight3D = lamps[lamp]
		spot.visible = bright > 0.001
		if not spot.visible:
			continue
		var column: int = lamp % columns
		var mirrored: int = mini(column, columns - 1 - column)
		var row: int = lamp / columns
		var side: float = -1.0 if column * 2 < columns else 1.0
		var turn: float = bars * TAU * 0.5 + mirrored * 1.9 + row * PI * 0.5 + _clock * 0.12
		var out: float = 0.5 + 0.5 * sin(bars * TAU * 0.25 + mirrored * 1.3 + row * 2.1)
		var lean: float = light.swing * lerpf(0.35, 1.0, out) * lively
		var aim: Vector3 = Vector3(cos(turn) * lean * side, -1.0, sin(turn) * lean).normalized()
		spot.basis = Basis.looking_at(aim, Vector3.BACK)
		var colour: Color = _colour(light, column + row)
		spot.light_color = colour
		spot.light_energy = bright
		var from: Vector3 = spot.position
		# Where it lands on the floor, and how wide its pool is there.
		if aim.y < -0.05:
			var down: float = spot.global_position.y / -aim.y
			var lands: Vector3 = spot.global_position + spot.global_basis * Vector3.FORWARD * down
			pools.append(Vector4(lands.x, lands.z, down * tan(deg_to_rad(light.angle)), bright))
		# A cone at rest is still most of a cone: it is what is seen of a beam.
		var full: float = bright / maxf(light.rest + light.hit, 0.001)
		var cone: float = light.cone * minf(full * 2.0, 0.45 + 0.55 * full)
		_beams.add(from, aim, reach(from, aim, light.long), light.wide, colour, cone)


## The fan: a row of beams out over the crowd's heads, opening and closing
## over two bars and tipping up and down over four.
func _fan_beams(light: ShowLight, bright: float) -> void:
	if bright <= 0.001:
		return
	var bars: float = Music.bar_count + Music.bar_phase
	var lively: float = lerpf(0.25, 1.0, ClubLook.heat)
	var open: float = lerpf(0.3, 1.0, 0.5 + 0.5 * sin(bars * TAU * 0.5 + _clock * 0.1)) * lively
	for lamp: int in light.count:
		var across: float = lamp / float(maxi(light.count - 1, 1)) * 2.0 - 1.0
		var yaw: float = across * light.swing * open
		var wave: float = sin(bars * TAU * 0.25 + absf(across) * 2.4)
		var pitch: float = 0.06 + ClubLook.TRUSS_TILT * wave * lively
		var aim: Vector3 = Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
		var from: Vector3 = lamp_at(light, lamp)
		var cone: float = light.cone * bright
		_beams.add(from, aim, reach(from, aim, light.long), light.wide, _colour(light, lamp), cone)


func _colour(light: ShowLight, lamp: int) -> Color:
	if light.fixed != Color.BLACK:
		return light.fixed
	return ClubLook.colour(light.colour + (lamp if light.two_tone else 0))


## The heat: every part that sounded lately counts, and the lights follow
## slowly. And a slow breath for the silence.
func _feel_the_music(delta: float) -> void:
	var sounding: float = 0.0
	for index: int in HEAT_PARTS.size():
		var level: float = Music.level(HEAT_PARTS[index]) if Music.playing else 0.0
		_sounding[index] = maxf(level, _sounding[index] - delta / ClubLook.HEAT_HOLD)
		sounding += _sounding[index]
	var wanted: float = clampf(sounding / ClubLook.HEAT_FULL, 0.0, 1.0)
	ClubLook.heat = lerpf(ClubLook.heat, wanted, 1.0 - exp(-ClubLook.HEAT_EASE * delta))
	ClubLook.breath = 0.5 + 0.5 * sin(_clock * TAU / ClubLook.BREATH_SECONDS)


## What fires on the first kick of every so many bars is armed as that bar
## starts and fires when its kick is heard; a section starting fires what
## listens for it.
func _watch_the_bar() -> void:
	if Music.bar_count != _bar_seen:
		_bar_seen = Music.bar_count
		_armed = true
	var kicked: bool = _armed and Music.level(&"kick") > FIRES_AT
	if Music.bar_phase > FIRES_WITHIN:
		_armed = false
	for index: int in lights.size():
		var light: ShowLight = lights[index]
		if light.every_bars <= 0:
			continue
		if kicked and _bar_seen % light.every_bars == 0:
			_flash[index] = 1.0
		if _section_fired and light.on_sections:
			_flash[index] = 1.0
	if kicked:
		_armed = false
	_section_fired = false


func _on_section(_entry: int, _section: int) -> void:
	_section_fired = true


func _tell_shaders() -> void:
	var box: AABB = PartyRoom.hall()
	hall = Vector4(box.position.x, box.position.z, box.end.x, box.end.z)
	body = Vector4(
		ClubLook.blend(1.0, ClubLook.BODY_GLOW),
		ClubLook.blend(1.0, ClubLook.BODY_AMBIENT),
		ClubLook.blend(1.0, ClubLook.EYE_GLOW),
		ClubLook.blend(1.0, ClubLook.THING_GLOW)
	)
	var tint: Color = Color.BLACK
	var edge: float = 0.0
	for entry: ShowLight in lights:
		if entry.kind == ShowLight.Kind.EDGE:
			edge = shown.get(entry.name, 0.0)
			tint = _colour(entry, 0)
	rim = Vector4(tint.r * edge, tint.g * edge, tint.b * edge, 0.0)
	more = Vector4(
		ClubLook.blend(1.0, ClubLook.KEYS_GLOW, ClubLook.KEYS_STEEP),
		ClubLook.blend(1.0, ClubLook.WEAR_SHINE),
		1.0,
		1.0
	)
	RenderingServer.global_shader_parameter_set(HALL_GLOBAL, hall)
	RenderingServer.global_shader_parameter_set(BODY_GLOBAL, body)
	RenderingServer.global_shader_parameter_set(RIM_GLOBAL, rim)
	RenderingServer.global_shader_parameter_set(MORE_GLOBAL, more)


## How much a point is in the hall, 0 to 1, as the shaders have it (the
## same sums as `club_in_hall` in `shaders/club.gdshaderinc`).
static func in_hall(point: Vector3) -> float:
	var box: AABB = PartyRoom.hall()
	var low_x: float = smoothstep(box.position.x - DOOR, box.position.x, point.x)
	var low_z: float = smoothstep(box.position.z - DOOR, box.position.z, point.z)
	var high_x: float = 1.0 - smoothstep(box.end.x, box.end.x + DOOR, point.x)
	var high_z: float = 1.0 - smoothstep(box.end.z, box.end.z + DOOR, point.z)
	return low_x * low_z * high_x * high_z
