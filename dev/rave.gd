extends Node
## Dev-only: the real game (the room, the player, the gear, the crowd) with
## a few things an agent needs to look at the aliens and to measure them.
##
##     tools/shot.sh --realtime --arg alien-seed=3 --arg rave-view=booth res://dev/rave.tscn
##     tools/shot.sh --frames 400 --arg aliens=300 --arg rave-measure res://dev/rave.tscn
##
## The crowd reads `--arg alien-seed=N`, `--arg aliens=N` and
## `--arg alien-plain` itself, here and in the game (see `Crowd`). This scene
## adds:
## - `rave-view=NAME`: a camera of its own instead of the player's: `top`
##   (down on the dance floor), `corner` (the room from a corner), `booth`
##   (what the booth sees: the crowd's faces), `floor` (low, among them),
##   `side` (across the floor from beside it).
## - `rave-camera=X,Y,Z,X,Y,Z`: a camera at the first point looking at the
##   second.
## - `rave-fov=DEGREES`: that camera's lens.
## - `rave-stop=FRAME`, `rave-play=FRAME`: stop the music at that frame, and
##   start it again.
## - `rave-set=FRAME:NAME=VALUE`: set a parameter of the song at that frame,
##   as often as you like: `rave-set=200:fx=1` holds the effect,
##   `rave-set=200:cutoff=300` shuts the filter.
## - `rave-mute=FRAME:TRACK`, `rave-unmute=FRAME:TRACK`: mute a track, to
##   see who listens to it.
## - `rave-measure`: every second, write what a frame costs to
##   `.shots/rave_measure.txt`. Run it without `--realtime`.
##
## The player is driven with `--input` as in the game.

const MAIN: PackedScene = preload("res://src/main.tscn")
const VIEWS: Dictionary[String, Array] = {
	"top": [Vector3(0.0, 11.0, 7.5), Vector3(0.0, 0.0, 1.0)],
	"corner": [Vector3(8.6, 4.6, 7.9), Vector3(-1.0, 0.6, 0.5)],
	"booth": [Vector3(0.0, 2.5, -4.6), Vector3(0.0, 0.7, 2.5)],
	"floor": [Vector3(0.4, 1.0, 6.2), Vector3(0.0, 0.9, 0.0)],
	"side": [Vector3(-7.5, 1.6, 1.5), Vector3(0.0, 0.8, 1.5)],
}
const OUT: String = "res://.shots/rave_measure.txt"

var _game: Node3D
var _crowd: Crowd
var _camera: Camera3D = null
var _frame: int = 0
var _stop_at: int = -1
var _play_at: int = -1
## What to do at which frame: each a `[frame, kind, name, value]`.
var _cues: Array[Array] = []
var _measure: bool = false
var _frames: int = 0
var _since: int = 0
var _ran: int = 0
var _spent: int = 0


func _ready() -> void:
	_game = MAIN.instantiate()
	add_child(_game)
	for child: Node in _game.get_children():
		if child is PartyRoom:
			_crowd = (child as PartyRoom).crowd
	var from: Vector3 = Vector3.INF
	var to: Vector3 = Vector3.ZERO
	var fov: float = 60.0
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"rave-view":
				if VIEWS.has(value):
					from = VIEWS[value][0]
					to = VIEWS[value][1]
				else:
					push_error("rave-view: no view called %s" % value)
			"rave-camera":
				var numbers: PackedFloat64Array = value.split_floats(",")
				if numbers.size() == 6:
					from = Vector3(numbers[0], numbers[1], numbers[2])
					to = Vector3(numbers[3], numbers[4], numbers[5])
				else:
					push_error("rave-camera wants six numbers")
			"rave-fov":
				fov = value.to_float()
			"rave-stop":
				_stop_at = value.to_int()
			"rave-play":
				_play_at = value.to_int()
			"rave-set":
				var cue: PackedStringArray = value.split(":", true, 1)
				var what: PackedStringArray = cue[1].split("=") if cue.size() > 1 else []
				if what.size() == 2:
					_cues.append([cue[0].to_int(), "set", what[0], what[1].to_float()])
				else:
					push_error("rave-set wants FRAME:NAME=VALUE")
			"rave-mute", "rave-unmute":
				var cue: PackedStringArray = value.split(":", true, 1)
				if cue.size() == 2:
					_cues.append([cue[0].to_int(), pieces[0], cue[1], 0.0])
				else:
					push_error("%s wants FRAME:TRACK" % pieces[0])
			"rave-measure":
				_measure = true
				_since = Time.get_ticks_usec()
	if from != Vector3.INF:
		_camera = Camera3D.new()
		_camera.fov = fov
		add_child(_camera)
		_camera.look_at_from_position(from, to)
		_camera.make_current()


func _process(_delta: float) -> void:
	_frame += 1
	if _frame == _stop_at:
		Music.set_playing(false)
	elif _frame == _play_at:
		Music.set_playing(true)
	for cue: Array in _cues:
		if cue[0] != _frame:
			continue
		var track: int = Music.song.track_index(StringName(cue[2]))
		match cue[1]:
			"set":
				Music.set_param(cue[2], cue[3])
			"rave-mute":
				Music.set_mute(track, true)
			"rave-unmute":
				Music.set_mute(track, false)
	if _measure and _crowd != null:
		_measure_frame()


## Average over a second what a frame costs, and write it down.
func _measure_frame() -> void:
	_frames += 1
	_ran += _crowd.ran
	_spent += _crowd.spent
	if _frames < 60:
		return
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _since) / 1000.0 / _frames
	var lines: PackedStringArray = [
		"aliens: %d%s" % [_crowd.aliens.size(), " (plain: no tricks)" if _crowd.plain else ""],
		"frame: %.2f ms (%.0f a second)" % [frame_ms, 1000.0 / frame_ms],
		"of it the crowd's script: %.2f ms" % (_spent / 1000.0 / _frames),
		"aliens run a frame: %.1f" % (_ran / float(_frames)),
		"bodies lent: %d" % _crowd.bodies_lent(),
		"draw calls: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects drawn: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"triangles: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"nodes: %d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	]
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	_frames = 0
	_ran = 0
	_spent = 0
	_since = now
