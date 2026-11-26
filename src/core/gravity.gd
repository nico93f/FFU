extends Node
## Autoload. The world's gravity as one value: 1 is normal, 0 is none.
##
## It sets the gravity of the physics space itself, so everything that falls
## follows without being told: every rigid body, and the player, who reads
## `get_gravity()` each physics frame. A change is smooth (`CHANGE_TIME`),
## unless asked for at once.
##
##     Gravity.set_level(Gravity.LOW)
##     Gravity.set_level(0.5, true)   # at once
##     Gravity.set_level(1.0, false, 0.5)  # over half a second
##     Gravity.level                  # where it is right now
##
## It only writes to the physics space while the level is changing, so code
## that sets the space's gravity by hand (a test, the line-up) is left alone.

## Told on every physics frame in which the level moved.
signal changed(level: float)

const NORMAL: float = 1.0
const LOW: float = 0.25
## Not quite none: whatever is let go of still comes down, slowly, and
## nothing goes to sleep in the air.
const NEARLY_NONE: float = 0.04
## How long a change takes, in seconds.
const CHANGE_TIME: float = 1.2

## Where gravity is right now, and where it is going.
var level: float = NORMAL
var wanted: float = NORMAL

var _from: float = NORMAL
var _clock: float = 0.0
var _time: float = CHANGE_TIME


func _ready() -> void:
	set_physics_process(false)


## Take gravity to `to` (0 to 1), smoothly over `seconds`, or `at_once`.
func set_level(to: float, at_once: bool = false, seconds: float = CHANGE_TIME) -> void:
	wanted = clampf(to, 0.0, 1.0)
	_time = maxf(seconds, 0.001)
	if at_once or not is_inside_tree():
		_clock = _time
		set_physics_process(false)
		if level != wanted:
			level = wanted
			_apply()
		return
	if wanted == level:
		return
	_from = level
	_clock = 0.0
	set_physics_process(true)


func is_changing() -> bool:
	return is_physics_processing()


func _physics_process(delta: float) -> void:
	_clock += delta
	var part: float = clampf(_clock / _time, 0.0, 1.0)
	level = lerpf(_from, wanted, part * part * (3.0 - 2.0 * part))
	if part >= 1.0:
		level = wanted
		set_physics_process(false)
	_apply()


func _apply() -> void:
	var usual: float = ProjectSettings.get_setting("physics/3d/default_gravity")
	var space: RID = get_viewport().find_world_3d().space
	PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, usual * level)
	changed.emit(level)
