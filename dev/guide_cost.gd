extends Node
## Dev-only: what a guided recipe costs a frame while it is followed
## (iteration 11). The game, the house recipe open, the player at the drum
## machine with the loop going round and three kicks of four in (so that
## the box, its marks and a ring over a pad are all drawn), and every tenth
## frame a knob of the song turned, so that the song is read again as it is
## when somebody plays.
##
##     tools/shot.sh --frames 900 res://dev/guide_cost.tscn
##
## writes `.shots/guide_cost.txt`: the follower and the conversation
## (`Guides._process`: a frame, and the dearest one, in which the song had
## changed), the voice finding where to point, and the box drawing itself;
## and how long reading the song once takes, timed on its own.

const MAIN: PackedScene = preload("res://src/main.tscn")
const OUT: String = "res://.shots/guide_cost.txt"
## Frames: the recipe opened, the drums focused and played, the kicks put in,
## and from then to the end measured.
const SET_UP: Array[int] = [5, 20, 30, 40]
const FROM: int = 300
const UNTIL: int = 880

var _main: Node3D
var _guides: Guides
var _frame: int = 0
var _sums: Dictionary[String, float] = {}
var _frames: int = 0
var _draws_before: int = 0


func _ready() -> void:
	_main = MAIN.instantiate()
	add_child(_main)
	_guides = _main.get("guides")


func _process(_delta: float) -> void:
	_frame += 1
	var studio: Studio = _main.get("studio")
	var music: SongPlayer = studio.music
	if _frame == SET_UP[0]:
		_guides.start("house-loop")
	elif _frame == SET_UP[1]:
		_main.call("focus", studio.drums)
		(_main.get("rig") as CameraRig).snap()
	elif _frame == SET_UP[2]:
		music.set_playing(true)
	elif _frame == SET_UP[3]:
		for step: int in [0, 4, 8]:
			music.put_note(music.song.track_index(&"kick"), step, Note.DRUM_PITCH)
	if _frame < FROM or _frame > UNTIL:
		return
	if _frame == FROM:
		_guides.cost_most_usec = 0.0
	if _frame == FROM:
		_draws_before = _guides.voice.box.draws
	# A wrong kick put in and taken out again, over and over: the player at
	# work on the step that is on the table, the song changing six times a second.
	if _frame % 10 == 0:
		var kick: int = music.song.track_index(&"kick")
		if music.song.tracks[kick].has_note(3):
			music.remove_note(kick, 3)
		else:
			music.put_note(kick, 3, Note.DRUM_PITCH)
	_frames += 1
	_add("follow and talk, a frame", _guides.cost_usec)
	_add("pointing (the voice), a frame", _guides.voice.cost_usec)
	if _frame == UNTIL:
		# The box draws itself only as often as it moves: every other frame at rest.
		var box: SidekickBox = _guides.voice.box
		_sums["drawing the box, a frame"] = box.cost_usec * (box.draws - _draws_before)
		_write(music.song)


func _add(what: String, usec: float) -> void:
	_sums[what] = _sums.get(what, 0.0) + usec


func _write(song: Song) -> void:
	var lines: PackedStringArray = PackedStringArray()
	for what: String in _sums:
		lines.append("%s: %.4f ms" % [what, _sums[what] / _frames / 1000.0])
	lines.append("the dearest frame of following: %.4f ms" % (_guides.cost_most_usec / 1000.0))
	# Reading the song once, as the follower does when it has changed: every
	# reading of it, and every open step's facts.
	var started: int = Time.get_ticks_usec()
	var rounds: int = 200
	for round: int in rounds:
		SongFacts.readings(song)
		for step: GuideStep in _guides.guide.steps:
			step.progress(song, true)
	var each: float = (Time.get_ticks_usec() - started) / float(rounds) / 1000.0
	lines.append(
		(
			"reading the song once (readings and all %d steps): %.4f ms"
			% [_guides.guide.steps.size(), each]
		)
	)
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
