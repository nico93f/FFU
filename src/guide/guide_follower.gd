class_name GuideFollower
extends RefCounted
## Follows a guided recipe (`Guide`) on a song: which step the player is on,
## what is done, and what just happened, worked out from the song's changes
## and nothing else. It only reads the song (the one thing it writes, through
## the song player, is the loop put back: `put_back`); whoever owns it calls
## `look` every frame with the song as it is.
##
## A recipe is followed in one of two ways.
##
## **A strict recipe** (`Guide.strict`: both shipped ones; iteration 11,
## package B) has two parts. *By the book:* the steps in a row. Each is done
## when exactly what it asks is in the song and the song has been left alone
## a moment (`GuideStep.settle`: a knob still being turned), by itself, with
## no key; a later step whose check already holds is done at once, ahead of
## its turn (`How.ALREADY`). Nothing is ever put aside or ticked for leaving
## things alone: a change to something the step is not about, which gets no
## step anywhere, is told once a step (`strayed`), and that is all. When the
## last step lands the recipe turns (`turned`, `yours`): the song is kept as
## it stands (`snapshot`). *Then it is the player's:* no steps; the recipe's
## things to try (`Guide.tries`) are each ticked the first time they are done
## (`tried`, `tried_marks`): something they watch changes, or whoever owns
## the follower says so (`did`). `put_back` gives the song back as it was at
## the turn, and ticks nothing by it. Nothing ends it.
##
## **A loose recipe** (package A's way, kept for a recipe that wants it) is
## all that follows here: steps done in any order, taste steps, drifting.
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
## A strict recipe (`Guide.strict`: by the book, then yours): its last step
## landed. The loop is the book's, and from here on it is the player's.
signal turned
## A strict recipe, part 2: one of the things to try was done for the first
## time (`Guide.tries`, by index).
signal tried(index: int)
## A strict recipe, part 1: something was changed that the step on the table
## did not ask for. Once a step; nothing is undone or held against anybody.
signal strayed(step: int)
## A strict recipe, part 2: the loop was put back as the book wrote it.
signal was_put_back

enum How { NAILED, OWN_WAY, ALREADY, CAME_ROUND, TASTE, SAID_SO }
enum Mark { OPEN, DONE, ASIDE }
## Strict, the loop being put back: not, asked for (the call is being made),
## on its way to its bar line, landed (the next change to the song is it).
enum Back { NO, ASKED, ON_ITS_WAY, LANDED }

## Strict: how long a putting back may be on its way before it is given up
## on (two bars of the slowest song, and some), and how long after landing
## its change to the song is still waited for.
const BACK_PATIENCE: float = 12.0
const BACK_SETTLE: float = 0.5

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
## Strict: whether the recipe has turned (every step done: part 2, "make it
## yours"); which of its things to try have been done (a 1 each,
## `Guide.tries`); and the loop as the book wrote it, taken at the turn.
var yours: bool = false
var tried_marks: PackedByteArray = PackedByteArray()
var snapshot: GuideSnapshot = null

## Strict: whether the one line about pressing something else has been said
## on the step on the table.
var _strayed: bool = false
## Strict: the loop being put back: how far that is, its handover, when it
## last moved on, and the handovers heard landing while it was asked for.
var _back: Back = Back.NO
var _back_id: int = -1
var _back_at: float = 0.0
var _landed_ids: PackedInt32Array = PackedInt32Array()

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
			_read_book()
		else:
			_read(first)
	if guide.strict:
		_pass_time_book()
	else:
		_pass_time()


## The player says the taste step on the table is good as it is. Returns
## whether there was one. (A strict recipe has no such step: nothing there
## waits for a key.)
func agree() -> bool:
	if guide.strict or current < 0 or not guide.steps[current].is_taste():
		return false
	_land_one(current, How.SAID_SO)
	return true


## Strict: leave the step on the table as it is and go on (a way out of a
## step whose check cannot come true).
func skip() -> void:
	if guide.strict and current >= 0:
		_land_one(current, How.SAID_SO)


## Strict, part 2: one of the things to try that is not read from the song
## (`Guide.Try.did`: "solo", "mute", "crank") was done.
func did(what: String) -> void:
	if not yours:
		return
	for index: int in guide.tries.size():
		if guide.tries[index].did == what:
			_tick(index)


## Strict, part 2: put the song back as the book wrote it (as it was at the
## turn), through its song player. The putting back is a change to the song
## like any other, and lands on a bar line: nothing is ticked by it (whoever
## owns the follower passes the song player's `handed_over` on to `handed`).
## Returns whether there was anything to put back.
func put_back(music: SongPlayer) -> bool:
	if not yours or snapshot == null:
		return false
	_back = Back.ASKED
	_back_id = snapshot.restore(music)
	# Nothing on its way (it could not be handed over, or it landed at once).
	if _back_id < 0 or _back_id in _landed_ids:
		_back = Back.LANDED
	else:
		_back = Back.ON_ITS_WAY
	_back_at = _clock
	_landed_ids.clear()
	was_put_back.emit()
	return true


## The song player heard a handover land (`SongPlayer.handed_over`).
func handed(id: int) -> void:
	if _back == Back.ASKED:
		_landed_ids.append(id)
	elif id == _back_id and id >= 0:
		# (Also one given up on that lands late: asked for from the hall, with
		# the studio's song at rest, it lands when the player is back.)
		_back = Back.LANDED
		_back_at = _clock
		_back_id = -1


func is_over() -> bool:
	return _over


## How far along a step is, 0 to 1: 1 for one that is done.
func progress(step: int) -> float:
	if step < 0 or step >= marks.size():
		return 0.0
	if marks[step] == Mark.DONE:
		return 1.0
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
	yours = false
	snapshot = null
	tried_marks = PackedByteArray()
	tried_marks.resize(guide.tries.size())
	_back = Back.NO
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
	if next >= 0 or _over or yours:
		return
	if guide.strict:
		# The book's loop is built: it is kept as it stands, and it is theirs.
		yours = true
		snapshot = GuideSnapshot.new(_song) if _song != null else null
		turned.emit()
	else:
		_over = true
		finished.emit(marks.has(Mark.ASIDE))


func _come_up(step: int) -> void:
	current = step
	_shown_at = _clock
	_strays = 0
	_stray_touched = PackedStringArray()
	_tasted = false
	_nudged = false
	_strayed = false


# --- a strict recipe: by the book, then yours ---


## The song changed. Part 1: every open step's check is read (the one on the
## table lands once the song has been left alone a moment, a later one at
## once, as "already"); a change to something the step on the table is not
## about is remarked on once. Nothing is put aside, nothing is undone.
## Part 2: the things to try are ticked.
func _read_book() -> void:
	var now: Dictionary[String, int] = SongFacts.readings(_song)
	var touched: PackedStringArray = PackedStringArray()
	for reading: String in now:
		if _before.has(reading) and _before[reading] != now[reading]:
			touched.append(reading)
	_before = now
	if not touched.is_empty():
		_changed_at = _clock
	if yours:
		# (Turned before any song was seen, every step skipped: the loop as
		# built is the song as it is first seen.)
		if snapshot == null:
			snapshot = GuideSnapshot.new(_song)
		_read_yours(touched)
		return
	if current < 0:
		return
	var gained: bool = false
	var early: Array[int] = []
	var how: Array[int] = []
	for index: int in guide.steps.size():
		if marks[index] == Mark.DONE:
			continue
		var reached: float = guide.steps[index].progress(_song, _playing)
		# (Getting somewhere on a later step is not a wrong press either.)
		gained = gained or reached > _progress[index] + GAIN
		_progress[index] = reached
		if reached >= 1.0 and index != current:
			early.append(index)
			how.append(How.ALREADY)
	if not early.is_empty():
		_land(early, how)
	if touched.is_empty() or current < 0 or gained or not early.is_empty():
		return
	for reading: String in touched:
		if reading in guide.steps[current].about():
			return
	if not _strayed and _clock - _shown_at >= DRIFT_GRACE:
		_strayed = true
		strayed.emit(current)


func _pass_time_book() -> void:
	# A putting back that never lands, or lands without changing anything,
	# is not waited for for ever.
	var waited: float = _clock - _back_at
	if _back == Back.ON_ITS_WAY and waited >= BACK_PATIENCE:
		_back = Back.NO
	elif _back == Back.LANDED and waited >= BACK_SETTLE:
		_back = Back.NO
	if yours or current < 0:
		return
	var step: GuideStep = guide.steps[current]
	if _progress[current] >= 1.0 and _clock - _changed_at >= step.settle:
		_land_one(current, How.NAILED)
	elif not _nudged and _clock - maxf(_changed_at, _shown_at) >= NUDGE_AFTER:
		_nudged = true
		stuck.emit(current)


## Part 2: a thing to try is done the first time something it watches
## changes. Not while the loop is being put back: what that changes is the
## book's doing, not the player's.
func _read_yours(touched: PackedStringArray) -> void:
	if touched.is_empty() or _back != Back.NO:
		# The change that follows the landing is the last of it.
		if _back == Back.LANDED and not touched.is_empty():
			_back = Back.NO
		return
	for index: int in guide.tries.size():
		for reading: String in touched:
			if reading in guide.tries[index].watch:
				_tick(index)
				break


func _tick(index: int) -> void:
	if tried_marks.size() != guide.tries.size():
		tried_marks.resize(guide.tries.size())
	if tried_marks[index] != 0:
		return
	tried_marks[index] = 1
	tried.emit(index)
