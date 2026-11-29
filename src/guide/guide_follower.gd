class_name GuideFollower
extends RefCounted
## Follows a guided recipe (`Guide`) on a song: which step the player is on,
## what is done, what was left behind, and what just happened, worked out
## from the song's changes and nothing else. It only reads the song; whoever
## owns it calls `look` every frame with the song as it is.
##
## **Steps.** The step on the table (`current`) is the first one still open.
## A structure step is done the moment its facts hold, whichever instrument
## made them true, and whether or not it is the one on the table: every open
## step is read each time the song changes. A taste step is the player's: it
## is done when they say so (`agree`), or once something it watches has
## changed and then been left alone for `TASTE_SETTLE` seconds. Done stays
## done: taking a kick away again un-ticks nothing. A new song (the studio
## started again, empty) starts the recipe over.
##
## **What just happened** is told by `landed`, with how each step came true
## (`How`): just as asked, the player's own way (more notes than asked for on
## the tracks it names, or at another instrument than the step's), ahead of
## its turn, or after having been left behind.
##
## **Drift.** The player is never held to a step. When they leave the step
## on the table unfinished and work on something else, the follower says so
## once (`drifted`), puts that step aside and goes on to the next: it is
## never a fail, and a step put aside still comes true later if the song
## says so (`How.CAME_ROUND`). What counts, with the numbers at the top to
## tune:
##
## - a change to the song is sorted by what it touched (`SongFacts.readings`
##   before and after): the step's own subject (`GuideStep.about`), or
##   something else;
## - a change to something else is a stray when the step on the table is
##   partly done, or when it is progress on no step at all (doing a later
##   step first is not drifting);
## - strays are counted in gestures: a knob dragged is one, however many
##   frames it took (`GESTURE_GAP`), a pad pressed is one each;
## - `DRIFT_STRAYS` gestures (`DRIFT_STRAYS_COLD` while the step is not even
##   begun) and it has drifted; progress on the step forgets them, and
##   nothing counts for `DRIFT_GRACE` seconds after a step comes up;
## - a taste step left for other things is simply kept as it is.
##
## And once, after `NUDGE_AFTER` seconds in which nothing changed, `stuck`.

## A step came true (`steps`, their indices), each in its way (`how`, a
## `How` each).
signal landed(steps: PackedInt32Array, how: PackedInt32Array)
## The player left that step unfinished for their own thing: it is put aside.
signal drifted(step: int)
## Nothing has happened for a long while on that step.
signal stuck(step: int)
## Another step is on the table (or none: -1, the recipe is over).
signal moved_on(step: int)
## Every step is done or put aside. `own`: some were put aside.
signal finished(own: bool)
## The song was replaced: every step is open again.
signal started_over
## A strict recipe: the step on the table went on to another beat (`Beat`).
signal beat_changed(step: int, beat: int)
## A strict recipe, "it is yours": the player changed what the step wrote, a
## little or (`big`) into something else. Once each a step.
signal changed_it(step: int, big: bool)
## A strict recipe: the step was put back as the recipe wrote it.
signal was_put_back(step: int)

enum How { NAILED, OWN_WAY, ALREADY, CAME_ROUND, TASTE, SAID_SO }
enum Mark { OPEN, DONE, ASIDE }
## The three beats of a step of a strict recipe (`Guide.strict`): do it (only
## what the step asks for works), hear it (held to listen), it is yours
## (anything goes, until the player says "next").
enum Beat { DO, HEAR, YOURS }

## Strict: how far from what the step wrote is a change at all, and how far
## is something else altogether (`GuideSnapshot.far`).
const SMALL_CHANGE: float = 0.01
const BIG_CHANGE: float = 0.5
## Strict: the song has to be left alone this long before a step counts as
## done (a knob still being turned), and before a change is remarked on.
const DONE_SETTLE: float = 0.35
const REACT_SETTLE: float = 1.2
## Strict: listening ends by the clock if the song's bars do not come, this
## many bars late.
const HEAR_LATE: float = 1.5

## Gestures elsewhere before it has drifted: with the step on the table
## partly done, and with it not begun.
const DRIFT_STRAYS: int = 2
const DRIFT_STRAYS_COLD: int = 4
## Seconds after a step comes up in which nothing counts as a stray: the
## player is still reading, or finishing what they were at.
const DRIFT_GRACE: float = 1.5
## Changes to the same knobs closer together than this are one gesture.
const GESTURE_GAP: float = 0.6
## A taste step is done once what it watches has been left alone this long
## after a change.
const TASTE_SETTLE: float = 3.0
## Seconds without any change before the one nudge of a step.
const NUDGE_AFTER: float = 45.0
## Progress has to grow by more than this to count.
const GAIN: float = 0.001

var guide: Guide
## Every step's mark, by index.
var marks: Array[Mark] = []
## The step on the table, or -1 when the recipe is over.
var current: int = -1
## The studio's gear the player is at (a variable of `Studio`), or "" on
## foot: whoever owns the follower says. It decides whether a step was done
## where it was asked for.
var at_gear: String = ""
## How many steps have been put aside since the start.
var drifts: int = 0
## Strict: the beat the step on the table is in; the song's bar count, said
## by whoever owns the follower (the listening is counted in the song's
## bars); how many bars have been listened to (-1: waiting for the bar
## line); and the song as it was when the listening ended.
var beat: Beat = Beat.DO
var bar: int = 0
var heard: int = 0
var snapshot: GuideSnapshot = null

var _hear_bar: int = 0
var _hear_clock: float = 0.0
var _hear_time: float = 0.0
## Strict, "it is yours": the song changed and has not been looked at, and
## what has been said about it on this step.
var _dirty: bool = false
var _said_small: bool = false
var _said_big: bool = false
## Strict: the readings as the step on the table came up.
var _base: Dictionary[String, int] = {}

var _song: Song = null
var _revision: int = -1
var _playing: bool = false
var _progress: PackedFloat32Array = PackedFloat32Array()
var _before: Dictionary[String, int] = {}
var _clock: float = 0.0
## When the step on the table came up, and when the song last changed.
var _shown_at: float = 0.0
var _changed_at: float = 0.0
## Strays on the step on the table: how many gestures, what the last one
## touched and when.
var _strays: int = 0
var _stray_touched: PackedStringArray = PackedStringArray()
var _stray_at: float = -100.0
## The taste step on the table: whether something it watches has changed,
## and when last.
var _tasted: bool = false
var _tasted_at: float = 0.0
var _nudged: bool = false
var _over: bool = false


func _init(follows: Guide) -> void:
	guide = follows
	_reset()


# --- for whoever owns it ---


## Once a frame: read the song if it changed (`revision` is the song
## player's, which counts every change), and let time pass.
func look(delta: float, song: Song, playing: bool, revision: int) -> void:
	_clock += delta
	if song != _song and _song != null:
		_reset()
		started_over.emit()
	var first: bool = _song == null
	if song != _song or revision != _revision or playing != _playing:
		_song = song
		_revision = revision
		_playing = playing
		if guide.strict:
			_read_strict()
		else:
			_read(first)
	if guide.strict:
		_pass_time_strict(delta)
	else:
		_pass_time()


## The player says the taste step on the table is good as it is. Returns
## whether there was one. In a strict recipe: "next step", which only counts
## once the step is theirs (done and heard).
func agree() -> bool:
	if guide.strict:
		if current < 0 or beat != Beat.YOURS:
			return false
		_land_one(current, How.SAID_SO)
		return true
	if current < 0 or not guide.steps[current].is_taste():
		return false
	_land_one(current, How.SAID_SO)
	return true


## Strict: leave the step on the table as it is and go on, whatever beat it
## is in (a way out of a step that cannot be done).
func skip() -> void:
	if guide.strict and current >= 0:
		_land_one(current, How.SAID_SO)


## Strict, "it is yours": put the song back as it was when the step had been
## done and heard, through its song player. Returns whether there was
## anything to put back.
func put_back(music: SongPlayer) -> bool:
	if not guide.strict or current < 0 or beat != Beat.YOURS or snapshot == null:
		return false
	snapshot.restore(music)
	was_put_back.emit(current)
	return true


func is_over() -> bool:
	return _over


## How far along a step is, 0 to 1: 1 for one that is done.
func progress(step: int) -> float:
	if step < 0 or step >= marks.size():
		return 0.0
	if marks[step] == Mark.DONE:
		return 1.0
	if guide.strict and step == current and beat != Beat.DO:
		var bars: int = maxi(guide.steps[step].hear, 1)
		return 1.0 if beat == Beat.YOURS else clampf(float(heard) / float(bars), 0.0, 1.0)
	if guide.strict and guide.steps[step].is_taste():
		return 0.0
	if guide.steps[step].is_taste():
		return 0.5 if step == current and _tasted else 0.0
	return _progress[step]


## How many steps have that mark.
func count(mark: Mark) -> int:
	return marks.count(mark)


# --- reading the song ---


func _reset() -> void:
	marks.clear()
	marks.resize(guide.steps.size())
	marks.fill(Mark.OPEN)
	_progress = PackedFloat32Array()
	_progress.resize(guide.steps.size())
	_before = {}
	_song = null
	_over = false
	drifts = 0
	current = -1
	_come_up(0 if not guide.steps.is_empty() else -1)


## The song changed: what came true, what was the player working on.
func _read(first: bool) -> void:
	if _over:
		return
	var now: Dictionary[String, int] = SongFacts.readings(_song)
	var touched: PackedStringArray = PackedStringArray()
	for reading: String in now:
		if _before.has(reading) and _before[reading] != now[reading]:
			touched.append(reading)
	_before = now
	if not touched.is_empty():
		_changed_at = _clock
	var gained: Array[int] = []
	var true_now: Array[int] = []
	for index: int in guide.steps.size():
		var step: GuideStep = guide.steps[index]
		if marks[index] == Mark.DONE or step.is_taste():
			continue
		var reached: float = step.progress(_song, _playing)
		if reached > _progress[index] + GAIN:
			gained.append(index)
		_progress[index] = reached
		if reached >= 1.0:
			true_now.append(index)
	var was: int = current
	if not true_now.is_empty():
		var how: Array[int] = []
		for index: int in true_now:
			how.append(How.ALREADY if first else _how(index))
		_land(true_now, how)
	if current == was and current >= 0 and not touched.is_empty():
		_sort_change(touched, gained)


## How a structure step that just came true did so.
func _how(index: int) -> How:
	var step: GuideStep = guide.steps[index]
	if marks[index] == Mark.ASIDE:
		return How.CAME_ROUND
	if index != current:
		return How.ALREADY
	var elsewhere: bool = not at_gear.is_empty() and not step.at.is_empty() and at_gear != step.at
	return How.OWN_WAY if elsewhere or step.spare(_song) > 0 else How.NAILED


## A change that made nothing come true: was it the player on the step that
## is on the table, or on something else?
func _sort_change(touched: PackedStringArray, gained: Array[int]) -> void:
	var step: GuideStep = guide.steps[current]
	var subject: PackedStringArray = step.about()
	var on_it: bool = false
	for reading: String in touched:
		if reading in subject:
			on_it = true
	if step.is_taste():
		if on_it:
			_tasted = true
			_tasted_at = _clock
		elif gained.is_empty() and _clock - _shown_at >= DRIFT_GRACE:
			_stray(touched)
		return
	if gained.has(current):
		_strays = 0
		return
	if on_it or _clock - _shown_at < DRIFT_GRACE:
		return
	var partly: bool = _progress[current] > GAIN
	if partly or gained.is_empty():
		_stray(touched)


## One more change elsewhere. Enough of them and the step on the table is
## left behind.
func _stray(touched: PackedStringArray) -> void:
	var knob: bool = true
	for reading: String in touched:
		if reading.begins_with("notes:") or reading.begins_with("length:"):
			knob = false
	var same: bool = knob and touched == _stray_touched and _clock - _stray_at < GESTURE_GAP
	_stray_touched = touched
	_stray_at = _clock
	if not same:
		_strays += 1
	var step: GuideStep = guide.steps[current]
	var begun: bool = step.is_taste() or _progress[current] > GAIN
	if _strays < (DRIFT_STRAYS if begun else DRIFT_STRAYS_COLD):
		return
	if step.is_taste():
		_land_one(current, How.SAID_SO if not _tasted else How.TASTE)
		return
	var left: int = current
	marks[left] = Mark.ASIDE
	drifts += 1
	drifted.emit(left)
	_move_on()


## Time passing: a taste step settles, and a long silence is noticed once.
func _pass_time() -> void:
	if _over or current < 0:
		return
	var step: GuideStep = guide.steps[current]
	if step.is_taste():
		if _tasted and _clock - _tasted_at >= TASTE_SETTLE:
			_land_one(current, How.TASTE)
		return
	var quiet: float = _clock - maxf(_changed_at, _shown_at)
	if not _nudged and quiet >= NUDGE_AFTER:
		_nudged = true
		stuck.emit(current)


# --- moving through the steps ---


func _land_one(step: int, how: How) -> void:
	var steps: Array[int] = [step]
	var ways: Array[int] = [how]
	_land(steps, ways)


func _land(steps: Array[int], how: Array[int]) -> void:
	for index: int in steps:
		marks[index] = Mark.DONE
	landed.emit(PackedInt32Array(steps), PackedInt32Array(how))
	_move_on()


## The first open step comes up, if it is another; none left is the end.
func _move_on() -> void:
	var next: int = marks.find(Mark.OPEN)
	if next == current:
		return
	_come_up(next)
	moved_on.emit(next)
	if next < 0 and not _over:
		_over = true
		finished.emit(marks.has(Mark.ASIDE))


func _come_up(step: int) -> void:
	current = step
	_shown_at = _clock
	_strays = 0
	_stray_touched = PackedStringArray()
	_tasted = false
	_nudged = false
	beat = Beat.DO
	snapshot = null
	_dirty = false
	_said_small = false
	_said_big = false
	_base = _before.duplicate()
	if guide.strict and step >= 0 and _song != null:
		_progress[step] = guide.steps[step].progress(_song, _playing)


# --- a strict recipe: do it, hear it, it is yours ---


## The song changed. Only the step on the table is read: nothing else ticks,
## and nothing is ever put aside.
func _read_strict() -> void:
	if _over or current < 0:
		return
	var now: Dictionary[String, int] = SongFacts.readings(_song)
	var touched: bool = false
	for reading: String in now:
		if _before.has(reading) and _before[reading] != now[reading]:
			touched = true
	_before = now
	if _base.is_empty():
		_base = now.duplicate()
	if touched:
		_changed_at = _clock
	var step: GuideStep = guide.steps[current]
	match beat:
		Beat.DO:
			if step.is_taste():
				for reading: String in step.watch:
					if _base.get(reading, 0) != now.get(reading, 0):
						_tasted = true
			else:
				_progress[current] = step.progress(_song, _playing)
		Beat.YOURS:
			_dirty = _dirty or touched


func _pass_time_strict(delta: float) -> void:
	if _over or current < 0:
		return
	var step: GuideStep = guide.steps[current]
	var still: float = _clock - _changed_at
	match beat:
		Beat.DO:
			var done: bool = _tasted if step.is_taste() else _progress[current] >= 1.0
			if done and still >= DONE_SETTLE:
				_to_hear(step)
			elif not _nudged and _clock - maxf(_changed_at, _shown_at) >= NUDGE_AFTER:
				_nudged = true
				stuck.emit(current)
		Beat.HEAR:
			_listen(step, delta)
		Beat.YOURS:
			if _dirty and still >= REACT_SETTLE:
				_dirty = false
				_remark()


## The step is done: the player is held to listen (or, with nothing to hear,
## it is theirs at once).
func _to_hear(step: GuideStep) -> void:
	if step.hear <= 0:
		_to_yours()
		return
	beat = Beat.HEAR
	# Playing, the count starts on the next bar line; stopped, now.
	heard = -1 if _playing else 0
	_hear_bar = bar
	_hear_clock = 0.0
	_hear_time = 0.0
	beat_changed.emit(current, beat)


## Listening, counted in the song's bars (or by the clock while it stands).
func _listen(step: GuideStep, delta: float) -> void:
	var bar_seconds: float = 240.0 / maxf(_song.tempo if _song != null else 120.0, 30.0)
	_hear_clock += delta
	if _playing:
		if bar != _hear_bar:
			_hear_bar = bar
			heard += 1
	else:
		_hear_time += delta
		if _hear_time >= bar_seconds:
			_hear_time = 0.0
			heard = maxi(heard, 0) + 1
	if heard >= step.hear or _hear_clock >= (step.hear + HEAR_LATE) * bar_seconds:
		_to_yours()


func _to_yours() -> void:
	beat = Beat.YOURS
	snapshot = GuideSnapshot.new(_song) if _song != null else null
	_dirty = false
	beat_changed.emit(current, beat)


## "It is yours": the song changed and has been left alone a moment. How far
## is it from what the step wrote?
func _remark() -> void:
	if snapshot == null or _song == null:
		return
	var far: float = snapshot.far(_song)
	if far >= BIG_CHANGE and not _said_big:
		_said_big = true
		changed_it.emit(current, true)
	elif far >= SMALL_CHANGE and far < BIG_CHANGE and not _said_small and not _said_big:
		_said_small = true
		changed_it.emit(current, false)
