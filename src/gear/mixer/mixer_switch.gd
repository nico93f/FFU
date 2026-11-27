class_name MixerSwitch
extends GearPart
## The SWITCH of the stage's mixer: a big crossfader cap on the ledge, which
## stands over the rack that plays (rack 1 on the player's left) and, once
## a switch is asked for, slides over to the other as the phrase line
## comes, getting there as it lands; at once, it jumps. Pressing it is the
## mixer's (`MixerRacks.switch`). Its origin is the middle of its track.

const CAP: Vector3 = Vector3(0.12, 0.05, 0.07)

var travel: float = 0.34

var _cap: MeshInstance3D
var _paint: StandardMaterial3D
var _at: float = -2.0


func _init(part_id: String, half_travel: float) -> void:
	id = part_id
	travel = half_travel
	_paint = GearLook.plastic(GearLook.CAP, 0.35)
	_cap = Shapes.box(CAP, _paint)
	_cap.position = Vector3(-travel, CAP.y / 2.0, 0.0)
	add_child(_cap)
	hit = AABB(Vector3(-travel - 0.08, 0.0, -0.06), Vector3(travel * 2.0 + 0.16, 0.08, 0.12))
	touch = _cap.position + Vector3(0.0, CAP.y / 2.0, 0.0)


## Stand over the rack playing, or on the way to the one coming; lit in the
## colour of where it is going.
func light(racks: MixerRacks, now: int) -> void:
	var side: float = -1.0 if racks.playing() == 0 else 1.0
	var goal: float = side
	var tint: Color = MixerBody.GOLD
	var glow: float = 0.9
	if racks.queued >= 0:
		var whole: float = float(racks.phrase if racks.lands == MixerRacks.PHRASE else 1)
		var left: float = float(racks.bars_to_switch()) + (1.0 - racks.music.bar_phase)
		var done: float = clampf(1.0 - left / whole, 0.0, 1.0) if racks.lands_at >= 0 else 1.0
		goal = side - side * 2.0 * done
		tint = MixerBody.CUED
		glow = 1.2 + 1.2 * (0.5 + 0.5 * sin(now / 80.0))
	if held:
		glow += 1.0
	_at = goal if _at < -1.5 else lerpf(_at, goal, 0.25)
	_cap.position.x = travel * _at
	touch = _cap.position + Vector3(0.0, CAP.y / 2.0, 0.0)
	GearLook.light(_paint, tint, glow)
