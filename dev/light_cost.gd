class_name LightCost
extends Node
## Dev-only, for `res://dev/rave.tscn` (`rave-light-cost=BLOCK:CYCLES`): what
## each kind of light that is a thing costs a frame once it hangs, measured
## inside one run so that a busy machine does not hide it. For every kind in
## turn (and for all of them together): no light hung for BLOCK frames, then
## only that kind hung (in every socket meant for it) for BLOCK frames, and
## so on CYCLES times; the frames of each state are averaged (the first
## `SETTLE` after a change left out) and the difference is what the kind
## costs: the frame's wall time, the process frame (every script), the
## renderer on the processor and on the graphics card. Written to
## `.shots/light_cost.txt` when it is done, a line a kind.
##
##     tools/shot.sh --frames 4500 --arg alien-seed=3 --arg song=res://songs/house.json \
##         --arg rave-place=floor --arg rave-light-cost=90:3 res://dev/rave.tscn

const OUT: String = "res://.shots/light_cost.txt"
const SETTLE: int = 20
const KINDS: PackedStringArray = ["all", "mover", "wash", "blinder", "laser", "dancer", "ball"]

var _game: Node3D
var _block: int = 90
var _cycles: int = 3
var _frame: int = -1
var _last: int = 0
## For the state being measured: the sums of the frame, the process frame,
## the renderer on the processor and on the card, and how many frames.
var _sums: PackedFloat64Array = [0.0, 0.0, 0.0, 0.0]
var _count: int = 0
## For each kind: the means without it and with it, and how many of it hung.
var _without: Dictionary[String, PackedFloat64Array] = {}
var _with: Dictionary[String, PackedFloat64Array] = {}
var _hung: Dictionary[String, int] = {}
var _lines: PackedStringArray = PackedStringArray()


func _init(game: Node3D, block: int, cycles: int) -> void:
	_game = game
	_block = maxi(block, SETTLE + 10)
	_cycles = maxi(cycles, 1)
	process_priority = 1000


func _ready() -> void:
	RaveBench.time_the_renderer(get_viewport())


func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var took: float = (now - _last) / 1000.0
	_last = now
	_frame += 1
	# The room settles first.
	var at: int = _frame - 240
	if at < 0:
		return
	var states: int = KINDS.size() * _cycles * 2
	var state: int = at / _block
	var within: int = at % _block
	if state >= states:
		_finish()
		return
	var kind: String = KINDS[state / (_cycles * 2)]
	var hung: bool = state % 2 == 1
	if within == 0:
		_close(state - 1)
		RaveLights.only(_game, kind if hung else "none")
		if hung:
			_hung[kind] = (_game.get("lights") as Lights).lit()
	elif within >= SETTLE:
		var times: Vector2 = RaveBench.render_times(get_viewport())
		_sums[0] += took
		_sums[1] += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
		_sums[2] += times.x
		_sums[3] += times.y
		_count += 1


## The state that has just ended is added to its kind's means.
func _close(state: int) -> void:
	if state < 0 or _count == 0:
		return
	var kind: String = KINDS[state / (_cycles * 2)]
	var into: Dictionary[String, PackedFloat64Array] = _with if state % 2 == 1 else _without
	if not into.has(kind):
		into[kind] = PackedFloat64Array([0.0, 0.0, 0.0, 0.0])
	for index: int in 4:
		into[kind][index] += _sums[index] / _count / _cycles
	_sums.fill(0.0)
	_count = 0


func _finish() -> void:
	if not _lines.is_empty():
		return
	_close(KINDS.size() * _cycles * 2 - 1)
	_lines.append(
		"kind  lights  frame  process  render_cpu  render_gpu   (ms a frame: with it, less without)"
	)
	for kind: String in KINDS:
		if not _with.has(kind) or not _without.has(kind):
			continue
		var cost: PackedStringArray = PackedStringArray()
		for index: int in 4:
			cost.append("%+.2f" % (_with[kind][index] - _without[kind][index]))
		_lines.append(
			(
				"%-8s %3d   %s   (the frame without: %.2f, with: %.2f)"
				% [kind, _hung.get(kind, 0), "   ".join(cost), _without[kind][0], _with[kind][0]]
			)
		)
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_lines) + "\n")
	set_process(false)
