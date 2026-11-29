class_name LightCost
extends Node
## Dev-only, for `res://dev/rave.tscn` (`rave-light-cost=BLOCK:CYCLES`): what
## each kind of light that is a thing costs a frame once it hangs, measured
## inside one run so that a busy machine does not hide it. For every kind in
## turn (and for all of them together): no light hung for BLOCK frames, then
## only that kind hung (in every socket meant for it) for BLOCK frames, and
## so on CYCLES times. The frames of each block are averaged (the first
## `SETTLE` after a change left out), each pair gives a difference, and the
## middle one of a kind's differences is what the kind costs: the frame's
## wall time, the renderer on the processor and on the graphics card. Short
## blocks side by side and the middle of many keep a burst of other work on
## the machine out of it. Written to `.shots/light_cost.txt` when it is
## done, a line a kind.
##
##     tools/shot.sh --frames 5000 --arg alien-seed=3 --arg song=res://songs/house.json \
##         --arg rave-place=floor --arg rave-light-cost=40:8 res://dev/rave.tscn

const OUT: String = "res://.shots/light_cost.txt"
const SETTLE: int = 10
const WARM: int = 240
const KINDS: PackedStringArray = ["all", "mover", "wash", "blinder", "laser", "dancer", "ball"]

var _game: Node3D
var _block: int = 40
var _cycles: int = 8
var _frame: int = -1
var _last: int = 0
## For the block being measured: the sums of the frame, the renderer on the
## processor and on the card, and how many frames; and the means of the
## block before it (the same kind, no light hung).
var _sums: PackedFloat64Array = [0.0, 0.0, 0.0]
var _count: int = 0
var _without: PackedFloat64Array = [0.0, 0.0, 0.0]
## For each kind: every pair's differences, by what was measured; the frame
## without it; and how many of it hung.
var _costs: Dictionary[String, Array] = {}
var _base: Dictionary[String, float] = {}
var _hung: Dictionary[String, int] = {}
var _done: bool = false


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
	var at: int = _frame - WARM
	if at < 0 or _done:
		return
	var block: int = at / _block
	var within: int = at % _block
	if within == 0:
		_close(block - 1)
		if block >= KINDS.size() * _cycles * 2:
			_finish()
			return
		var kind: String = KINDS[block / (_cycles * 2)]
		var hung: bool = block % 2 == 1
		RaveLights.only(_game, kind if hung else "none")
		if hung:
			_hung[kind] = (_game.get("lights") as Lights).lit()
	elif within >= SETTLE:
		var times: Vector2 = RaveBench.render_times(get_viewport())
		_sums[0] += took
		_sums[1] += times.x
		_sums[2] += times.y
		_count += 1


## The block that has just ended: a block without lights is kept, and one
## with them gives the pair's differences.
func _close(block: int) -> void:
	if block < 0 or _count == 0:
		return
	var kind: String = KINDS[block / (_cycles * 2)]
	var means: PackedFloat64Array = PackedFloat64Array()
	for sum: float in _sums:
		means.append(sum / _count)
	_sums.fill(0.0)
	_count = 0
	if block % 2 == 0:
		_without = means
		return
	if not _costs.has(kind):
		_costs[kind] = [[], [], []]
		_base[kind] = 0.0
	for index: int in 3:
		(_costs[kind][index] as Array).append(means[index] - _without[index])
	_base[kind] += _without[0] / _cycles


func _finish() -> void:
	_done = true
	var lines: PackedStringArray = PackedStringArray()
	lines.append(
		"kind  lights  frame  render_cpu  render_gpu   (ms a frame more with it: the middle pair)"
	)
	for kind: String in KINDS:
		if not _costs.has(kind):
			continue
		var cost: PackedStringArray = PackedStringArray()
		for index: int in 3:
			var pairs: Array = _costs[kind][index]
			pairs.sort()
			cost.append("%+.2f" % pairs[pairs.size() / 2])
		var frames: Array = _costs[kind][0]
		lines.append(
			(
				"%-8s %3d   %s   (frame without: %.2f; the pairs from %+.2f to %+.2f)"
				% [kind, _hung.get(kind, 0), "   ".join(cost), _base[kind], frames[0], frames[-1]]
			)
		)
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	set_process(false)
