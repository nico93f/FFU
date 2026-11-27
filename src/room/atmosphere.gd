class_name Atmosphere
extends WorldEnvironment
## The air of the room: fog, bloom and colour grading, all driven by the song.
## Closing the master filter makes the room dim, foggy and washed out, the way
## it makes the sound muffled. The held effect pushes colour the other way.

const OPEN_FOG: Color = Color(0.5, 0.42, 0.75)
const CLOSED_FOG: Color = Color(0.12, 0.25, 0.6)

var _kick: float = 0.0


func _init() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.025)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.34, 0.62)
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	env.glow_bloom = 0.12
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = 40.0
	env.adjustment_enabled = true
	environment = env
	_apply(0.0)


func _process(delta: float) -> void:
	_apply(delta)


func _apply(delta: float) -> void:
	var closed: float = 1.0 - Music.filter_open
	_kick = lerpf(_kick, Music.level(&"kick"), 1.0 - exp(-30.0 * delta))
	var env: Environment = environment
	# The fog is the party's air, and stays there. What is done to the whole
	# picture is not done while the camera is away from the party.
	env.volumetric_fog_density = lerpf(0.028, 0.09, closed)
	env.volumetric_fog_albedo = OPEN_FOG.lerp(CLOSED_FOG, closed)
	var party: float = 1.0 - PostFx.away
	var fx: float = Music.fx * party
	closed *= party
	env.glow_intensity = lerpf(0.85, 0.5, closed) + _kick * 0.35 * party + fx * 0.6
	env.adjustment_brightness = lerpf(1.0, 0.62, closed)
	env.adjustment_saturation = lerpf(1.1, 0.45, closed) + fx * 0.9
	env.adjustment_contrast = 1.0 + fx * 0.25
