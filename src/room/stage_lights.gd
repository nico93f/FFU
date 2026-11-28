class_name StageLights
extends Node3D
## The room's moving lights: ceiling spots that sweep in time with the bar and
## wash lights over the dance floor that flash with the kick.
## Origin at ceiling height, centred over the dance floor.
##
## These are the house lights' (iteration 9, package E): in the dark club
## the show's own lights take their place (`ClubShow`), and these fade out
## as the show comes in (`ClubLook.show()`).

const MOVER_COUNT: int = 4
## How far apart the moving lights hang, across and along the room, and the
## two washes, unless the room says otherwise.
const MOVER_SPREAD: float = 5.5
const MOVER_DEPTH: float = 3.5
const WASH_SPREAD: float = 2.6
const WASH_COUNT: int = 2
## How much of the lights is left while the picture is held steady, as it is
## over an instrument: a beam sweeping across pads makes them hard to read.
const STEADY_SHARE: float = 0.2

var _movers: Array[SpotLight3D] = []
var _washes: Array[OmniLight3D] = []


func _init(
	spread: float = MOVER_SPREAD, along: float = MOVER_DEPTH, washes: float = WASH_SPREAD
) -> void:
	for i: int in MOVER_COUNT:
		var spot: SpotLight3D = SpotLight3D.new()
		spot.spot_range = 14.0
		spot.spot_angle = 16.0
		spot.spot_attenuation = 0.6
		spot.light_volumetric_fog_energy = 9.0
		spot.shadow_enabled = false
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var depth: float = -1.0 if i < 2 else 1.0
		spot.position = Vector3(side * spread, -0.3, depth * along)
		add_child(spot)
		_movers.append(spot)
	for i: int in WASH_COUNT:
		var wash: OmniLight3D = OmniLight3D.new()
		wash.omni_range = 9.0
		wash.position = Vector3((i * 2 - 1) * washes, -2.2, 0.0)
		add_child(wash)
		_washes.append(wash)


func _process(_delta: float) -> void:
	var kick: float = Music.level(&"kick")
	var lead: float = Music.level(&"lead")
	var live: float = 1.0 if Music.playing else 0.25
	# Held down over an instrument in the room, not over one in the studio,
	# where they do not shine.
	live *= lerpf(1.0, STEADY_SHARE, PostFx.steady * (1.0 - PostFx.away))
	var house: float = 1.0 - ClubLook.show()
	visible = house > 0.001
	if not visible:
		return
	for i: int in MOVER_COUNT:
		var spot: SpotLight3D = _movers[i]
		var turn: float = Music.bar_phase * TAU + i * TAU / MOVER_COUNT
		# Point down and lean outwards, going round in a circle once per bar.
		var aim: Vector3 = Vector3(cos(turn) * 0.55, -1.0, sin(turn) * 0.55).normalized()
		spot.basis = Basis.looking_at(aim, Vector3.BACK)
		var hue: float = fposmod(0.5 + i * 0.13 + Music.pitch(&"lead") * 0.3, 1.0)
		spot.light_color = Color.from_hsv(hue, 0.75, 1.0)
		spot.light_energy = (2.5 + lead * 9.0) * live * house
	for i: int in WASH_COUNT:
		var wash: OmniLight3D = _washes[i]
		wash.light_color = Color.from_hsv(fposmod(0.85 + i * 0.5 + Music.bar_phase, 1.0), 0.6, 1.0)
		wash.light_energy = (0.5 + kick * 3.5 * live) * house
