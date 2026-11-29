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
## The list is the level's own rig (`ClubLook.rig()`) and, since iteration
## 13, a light for every thing the player has hung in a socket
## (`src/lights/`): `add` and `remove` put one entry in and take one out
## without touching the others.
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
## Room for this many cones more than the list has, so that a light added
## does not make the cones again.
const SPARE_CONES: int = 32
## The beams that hop on hits (`ShowLight.Kind.DANCER`): the figures they go
## through, in this order, and how quickly they get to the next (a second's
## share). A hit is the part's level rising this much over where it fell to.
const FIGURES: PackedInt32Array = [0, 4, 1, 2, 5, 3, 0, 1, 4, 3, 2, 5]
const HOP: float = 22.0
const HIT_RISE: float = 0.2
## A mirror ball's dots go round once in this many bars; its rays lean this
## far under level, in turn (radians).
const BALL_BARS: float = 8.0
const RAY_LEANS: PackedFloat32Array = [0.2, 0.62, 1.05]

## Where the moving spots land on the floor this frame, lit: x and z of the
## middle, the pool's radius, how bright (iteration 9, package F: whoever
## stands in one is drawn in full detail by the far crowd, `FarCrowd`).
static var pools: PackedVector4Array = PackedVector4Array()

static var _dots: ImageTexture = null

## The lights of the show. Give it another list (or change one and call
## `rebuild()`) and the hall is lit by that; `add` and `remove` change it by
## one light.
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
## How much of a line of light is on (0 to 1), and its colour: the edge of
## light on every body takes it meanwhile.
var _lining: float = 0.0
var _line_colour: Color = Color.RED
var _beams: ClubBeams
var _haze: FogMaterial
## What each entry of the list is playing with.
var _playing: Array[Playing] = []
var _sounding: PackedFloat32Array = PackedFloat32Array()
var _bar_seen: int = -1
var _armed: bool = false
var _section_fired: bool = false
var _clock: float = 0.0
var _frame: int = 0


## What an entry of the list is playing with: its lamps, its flash if it
## fires, and for the beams that hop the hits they have heard and where each
## beam is now.
class Playing:
	extends RefCounted
	var lamps: Array = []
	var flash: float = 0.0
	var steps: int = 0
	var low: float = 0.0
	var poses: PackedVector2Array = PackedVector2Array()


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
	_frame += 1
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
	_lining = 0.0
	pools.clear()
	_beams.begin()
	for index: int in lights.size():
		var light: ShowLight = lights[index]
		var state: Playing = _playing[index]
		state.flash = maxf(state.flash - delta * light.fades, 0.0)
		var bright: float = 0.0
		if light.on:
			bright = (light.rest + light.hit * _drive(index)) * showing * steady
			# What fires is the music's already; the rest comes up with it. A
			# line of light fires on a bar, not on a kick: only with music.
			if light.kind == ShowLight.Kind.LASER:
				bright *= smoothstep(0.0, 0.3, ClubLook.heat)
			elif light.every_bars == 0 and light.with_music:
				bright *= ClubLook.alive()
		shown[light.name] = bright
		_light(index, bright, delta)
	_beams.end()
	if blinder_lamps != null:
		# The row of lamps itself: as bright as ever at the house lights, low
		# in the dark and flashing with the blinders.
		var glow: float = ClubLook.BLINDER_REST + ClubLook.BLINDER_FLASH * _blinding * steady
		blinder_lamps.emission_energy_multiplier = lerpf(blinder_house, glow, showing)
	_tell_shaders()


## The list changed: the lamps are made again for it.
func rebuild() -> void:
	for state: Playing in _playing:
		for lamp: Variant in state.lamps:
			(lamp as Node).queue_free()
	_playing.clear()
	shown.clear()
	for light: ShowLight in lights:
		_playing.append(_build(light))
		shown[light.name] = 0.0
	if _beams != null:
		_beams.queue_free()
		_beams = null
	_fit_cones()


## One more light, at the end of the list: the others go on as they were.
func add(light: ShowLight) -> void:
	lights.append(light)
	_playing.append(_build(light))
	shown[light.name] = 0.0
	_fit_cones()


## A light out of the list, and its lamps gone: the others go on as they
## were.
func remove(light: ShowLight) -> void:
	var index: int = lights.find(light)
	if index < 0:
		return
	for lamp: Variant in _playing[index].lamps:
		(lamp as Node).queue_free()
	lights.remove_at(index)
	_playing.remove_at(index)
	shown.erase(light.name)


## The light called `called`, or null.
func find(called: StringName) -> ShowLight:
	for entry: ShowLight in lights:
		if entry.name == called:
			return entry
	return null


## Fires the light called `called` now, as its bar would (one that fires:
## `every_bars`), or as a hit of what it follows.
func fire(called: StringName) -> void:
	for index: int in lights.size():
		if lights[index].name == called:
			_playing[index].flash = 1.0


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


## The axes of something that looks along `aim`: x its right, y its up, -z
## the way it looks.
static func frame(aim: Vector3) -> Basis:
	return Basis.looking_at(aim, Vector3.BACK if absf(aim.y) > 0.95 else Vector3.UP)


## Room in the cones for every light of the list, and some to spare.
func _fit_cones() -> void:
	var cones: int = 0
	for light: ShowLight in lights:
		cones += light.cones()
	if _beams != null and cones <= _beams.multimesh.instance_count:
		return
	if _beams != null:
		_beams.queue_free()
	_beams = ClubBeams.new(cones + SPARE_CONES)
	add_child(_beams)


func _build(light: ShowLight) -> Playing:
	var state: Playing = Playing.new()
	var made: Array = state.lamps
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
			# lobby beside the stand and short of the studio's glass. One in a
			# socket looks the way its socket does.
			var flash: SpotLight3D = _spot(light.reach, 62.0, 0.8)
			flash.position = light.at
			var down_the_hall: Vector3 = Vector3(0.0, -0.38, 1.0).normalized()
			flash.basis = frame(light.aim if light.hung() else down_the_hall)
			flash.light_volumetric_fog_energy = light.fog
			made.append(flash)
		ShowLight.Kind.FOLLOW:
			var over: SpotLight3D = _spot(light.at.y + 2.0, 20.0, 0.3)
			over.rotation.x = -PI / 2.0
			over.spot_angle_attenuation = 1.8
			over.light_volumetric_fog_energy = light.fog
			made.append(over)
		ShowLight.Kind.DANCER:
			state.poses.resize(light.count)
			state.poses.fill(Vector2.ZERO)
		ShowLight.Kind.BALL:
			made.append(_dots_under(light))
	return state


func _spot(range_of: float, angle: float, attenuation: float) -> SpotLight3D:
	var spot: SpotLight3D = SpotLight3D.new()
	spot.spot_range = range_of
	spot.spot_angle = angle
	spot.spot_attenuation = attenuation
	spot.shadow_enabled = false
	spot.light_energy = 0.0
	add_child(spot)
	return spot


## A mirror ball's dots: light laid over whatever is under the ball (the
## floor, and whoever dances on it), as far out as `reach` and never past a
## wall of the hall. It lights like a lamp and is none.
func _dots_under(light: ShowLight) -> Decal:
	var box: AABB = PartyRoom.hall().grow(-INSIDE)
	var out: float = light.reach
	for axis: int in [0, 2]:
		out = minf(out, light.at[axis] - box.position[axis])
		out = minf(out, box.end[axis] - light.at[axis])
	out = maxf(out, 0.5)
	var high: float = maxf(light.at.y - box.position.y, 1.0)
	var dots: Decal = Decal.new()
	dots.size = Vector3(out * 2.0, high + 1.0, out * 2.0)
	dots.position = Vector3(light.at.x, light.at.y - (high + 1.0) * 0.5, light.at.z)
	dots.texture_emission = dots_texture()
	dots.emission_energy = 0.0
	dots.upper_fade = 0.02
	dots.lower_fade = 0.02
	dots.normal_fade = 0.35
	dots.visible = false
	add_child(dots)
	return dots


## The picture of a mirror ball's dots, made once: rings of soft dots round
## the middle, each a little its own colour.
static func dots_texture() -> ImageTexture:
	if _dots != null:
		return _dots
	var size: int = 512
	var image: Image = Image.create(size, size, true, Image.FORMAT_RGBA8)
	image.fill(Color(0.0, 0.0, 0.0, 1.0))
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = 8
	var middle: Vector2 = Vector2(size, size) * 0.5
	for ring: int in range(1, 9):
		var out: float = ring / 8.5 * size * 0.48
		var around: int = 4 + ring * 4
		var turn: float = dice.randf() * TAU
		for dot: int in around:
			if dice.randf() < 0.18:
				continue
			var angle: float = turn + dot * TAU / around + dice.randf_range(-0.08, 0.08)
			var at: Vector2 = middle + Vector2(cos(angle), sin(angle)) * out
			var tint: Color = Color.from_hsv(dice.randf(), dice.randf_range(0.0, 0.35), 1.0)
			_dot(image, at, dice.randf_range(4.5, 7.5), tint)
	image.generate_mipmaps()
	_dots = ImageTexture.create_from_image(image)
	return _dots


static func _dot(image: Image, at: Vector2, radius: float, tint: Color) -> void:
	var reach_px: int = ceili(radius) + 1
	for y: int in range(int(at.y) - reach_px, int(at.y) + reach_px + 1):
		for x: int in range(int(at.x) - reach_px, int(at.x) + reach_px + 1):
			if x < 0 or y < 0 or x >= image.get_width() or y >= image.get_height():
				continue
			var off: float = Vector2(x + 0.5, y + 0.5).distance_to(at) / radius
			var share: float = 1.0 - smoothstep(0.55, 1.0, off)
			if share <= 0.0:
				continue
			var before: Color = image.get_pixel(x, y)
			image.set_pixel(
				x,
				y,
				Color(
					maxf(before.r, tint.r * share),
					maxf(before.g, tint.g * share),
					maxf(before.b, tint.b * share),
					1.0
				)
			)


## What the light at `index` follows, 0 to 1 now.
func _drive(index: int) -> float:
	var light: ShowLight = lights[index]
	var flash: float = _playing[index].flash
	if light.every_bars > 0 or light.follows == &"":
		return flash
	# A light just hung flashes once (`fire`), as on a hit of its part.
	return maxf(Music.level(light.follows), flash)


func _light(index: int, bright: float, delta: float) -> void:
	var light: ShowLight = lights[index]
	var lamps: Array = _playing[index].lamps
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
		ShowLight.Kind.LASER:
			_line(light, _playing[index], bright)
		ShowLight.Kind.DANCER:
			_hop_beams(light, _playing[index], bright, delta)
		ShowLight.Kind.BALL:
			_turn_ball(light, lamps[0], bright)


## The moving spots: each goes round under its lamp, further out and back
## over four bars, the two halves of the hall as mirrors of each other. In
## the silence they hang nearly straight down and drift. One in a socket
## goes round the way its socket looks.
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
		var row: int = lamp / columns
		var mirrored: float = mini(column, columns - 1 - column)
		var back: float = row
		var side: float = -1.0 if column * 2 < columns else 1.0
		if light.hung():
			mirrored = light.phase
			back = light.phase * 0.5
			side = -1.0 if light.at.x < PartyRoom.hall().get_center().x else 1.0
		var turn: float = bars * TAU * 0.5 + mirrored * 1.9 + back * PI * 0.5 + _clock * 0.12
		var out: float = 0.5 + 0.5 * sin(bars * TAU * 0.25 + mirrored * 1.3 + back * 2.1)
		var lean: float = light.swing * lerpf(0.35, 1.0, out) * lively
		var aim: Vector3 = Vector3(cos(turn) * lean * side, -1.0, sin(turn) * lean).normalized()
		if light.hung():
			var axes: Basis = frame(light.aim)
			var off: Vector3 = axes.x * (cos(turn) * lean * side) + axes.y * (sin(turn) * lean)
			aim = (light.aim + off).normalized()
			# The lamp itself is turned every so many frames, the lights taking
			# turns (a lamp that turns is what a light costs the renderer most);
			# its cone, which is what is seen of it, every frame.
			var every: int = maxi(ClubLook.LAMPS_TURN_EVERY, 1)
			if (_frame + int(light.phase * 16.0)) % every == 0:
				spot.basis = frame(aim)
		else:
			spot.basis = Basis.looking_at(aim, Vector3.BACK)
		light.looks = aim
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


## The line: one fat beam right across the hall, from one side of where its
## socket looks to the other over its bar (the other way the next time). Two
## cones, the line and the glow round it, and the edge of light on every
## body in its colour.
func _line(light: ShowLight, state: Playing, bright: float) -> void:
	var axes: Basis = frame(light.aim if light.hung() else Vector3.BACK)
	var way: float = 1.0 if state.steps % 2 == 0 else -1.0
	var across: float = lerpf(-light.swing, light.swing, smoothstep(0.0, 1.0, light.turned)) * way
	var aim: Vector3 = (-axes.z).rotated(axes.y, across)
	light.looks = aim
	if bright <= 0.001:
		return
	var colour: Color = _colour(light, 0)
	var far: float = reach(light.at, aim, light.long)
	_beams.add(light.at, aim, far, light.wide, colour, light.cone * bright, 1.0)
	var core: Color = colour.lerp(Color.WHITE, 0.6)
	_beams.add(light.at, aim, far, light.wide * 0.3, core, bright, 1.0)
	if bright > _lining:
		_lining = minf(bright, 1.0)
		_line_colour = colour


## The beams that hop: a row of thin beams about where their socket looks,
## each a colour of its own, in a new figure on every hit of what they
## follow (the hats), and bright with it.
func _hop_beams(light: ShowLight, state: Playing, bright: float, delta: float) -> void:
	var level: float = Music.level(light.follows) if light.follows != &"" else 0.0
	state.low = minf(state.low, level)
	if level - state.low > HIT_RISE:
		state.steps += 1
		state.low = level
	var axes: Basis = frame(light.aim if light.hung() else Vector3.BACK)
	var figure: int = FIGURES[state.steps % FIGURES.size()]
	var lively: float = lerpf(0.3, 1.0, ClubLook.heat)
	var ease: float = 1.0 - exp(-HOP * delta)
	var middle: Vector3 = Vector3.ZERO
	for lamp: int in light.count:
		var across: float = lamp / float(maxi(light.count - 1, 1)) * 2.0 - 1.0
		var to: Vector2 = _figure(figure, across, lamp, light.swing) * lively
		state.poses[lamp] = state.poses[lamp].lerp(to, ease)
		var pose: Vector2 = state.poses[lamp]
		var aim: Vector3 = (-axes.z).rotated(axes.y, -pose.x).rotated(axes.x, pose.y)
		middle += aim
		if bright <= 0.001:
			continue
		var hue: float = fposmod(lamp / float(light.count) + state.steps * 0.17 + light.phase, 1.0)
		var colour: Color = ClubLook.WAITING.lerp(Color.from_hsv(hue, 0.85, 1.0), ClubLook.heat)
		var from: Vector3 = light.at + axes.x * (across * light.spread.x)
		_beams.add(from, aim, reach(from, aim, light.long), light.wide, colour, light.cone * bright)
	light.looks = middle.normalized() if middle.length() > 0.01 else -axes.z


## Where beam `lamp` of a row (`across`, -1 to 1 along it) points in a
## figure: how far to the side and how far up from where the row looks
## (radians).
static func _figure(figure: int, across: float, lamp: int, swing: float) -> Vector2:
	match figure:
		0:
			return Vector2(across * swing, 0.0)
		1:
			return Vector2(-across * swing * 0.5, 0.25)
		2:
			return Vector2(-swing * 0.7 + across * 0.12, -0.1)
		3:
			return Vector2(swing * 0.7 + across * 0.12, -0.1)
		4:
			return Vector2(across * swing * 0.6, 0.35 if lamp % 2 == 0 else -0.2)
	return Vector2(across * 0.15, 0.4)


## The mirror ball: its dots go round under it with the bars, and thin rays
## go round with them in the haze.
func _turn_ball(light: ShowLight, dots: Decal, bright: float) -> void:
	var bars: float = Music.bar_count + Music.bar_phase
	var turn: float = bars * TAU / BALL_BARS + _clock * 0.05 + light.phase
	light.turned = fposmod(turn / TAU, 1.0)
	dots.visible = bright > 0.001
	if not dots.visible:
		return
	var colour: Color = Color.WHITE.lerp(_colour(light, 0), 0.35)
	dots.rotation.y = turn
	dots.emission_energy = bright
	dots.modulate = colour
	var full: float = minf(bright / maxf(light.rest + light.hit, 0.001), 1.0)
	for ray: int in light.count:
		var round: float = turn * 1.5 + ray * TAU / light.count
		var lean: float = RAY_LEANS[ray % RAY_LEANS.size()]
		var aim: Vector3 = Vector3(cos(round) * cos(lean), -sin(lean), sin(round) * cos(lean))
		var tint: Color = Color.WHITE.lerp(_colour(light, ray), 0.5)
		_beams.add(
			light.at, aim, reach(light.at, aim, light.long), light.wide, tint, light.cone * full
		)


## The colour a light is in now (its first lamp's).
func colour_of(light: ShowLight) -> Color:
	return _colour(light, 0)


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
## listens for it. A line of light is on for the whole of its bar, kick or
## none.
func _watch_the_bar() -> void:
	var new_bar: bool = Music.bar_count != _bar_seen
	if new_bar:
		_bar_seen = Music.bar_count
		_armed = true
	var kicked: bool = _armed and Music.level(&"kick") > FIRES_AT
	if Music.bar_phase > FIRES_WITHIN:
		_armed = false
	for index: int in lights.size():
		var light: ShowLight = lights[index]
		if light.every_bars <= 0:
			continue
		var state: Playing = _playing[index]
		var its_bar: bool = posmod(_bar_seen, light.every_bars) == light.bar_of % light.every_bars
		if light.kind == ShowLight.Kind.LASER:
			if its_bar and Music.playing:
				state.steps += 1 if new_bar else 0
				state.flash = 1.0
				light.turned = Music.bar_phase
			continue
		if kicked and its_bar:
			state.flash = 1.0
		if _section_fired and light.on_sections:
			state.flash = 1.0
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
	# While a line of light is on, every body's edge is in its colour.
	if _lining > 0.0:
		tint = tint.lerp(_line_colour, _lining * ClubLook.LINE_TINT)
		edge = maxf(edge, 0.0) + _lining * ClubLook.LINE_EDGE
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
