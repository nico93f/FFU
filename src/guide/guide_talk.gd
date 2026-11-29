class_name GuideTalk
extends RefCounted
## The conversation of a guided recipe: it hears what the follower found
## (`GuideFollower`: a step done, and how; a press that was not the step's; a
## strict recipe's turn, a thing tried, the loop put back; a loose one's
## drifting; a long silence) and decides what the sidekick says about it, in
## what order and for how long, choosing each line from the recipe's own or
## the usual ones (`GuideLines`) so that it does not say the same thing twice
## in a row. It hands the lines, and the step on the table (or, once a strict
## recipe has turned, its list of things to try), to a `GuideVoice`.
##
## A line about what happened is said first; the step on the table follows
## when it has been read (`READ_BASE`, `READ_PER_LETTER`), or at once when
## the player asks (`skip`). Lines wait in a short queue: a "done" that has
## been overtaken by the next thing is dropped rather than read out late.
##
## Whoever owns it calls `advance` every frame.

## How long a line stays once it is all there: this, and this much a letter.
const READ_BASE: float = 1.1
const READ_PER_LETTER: float = 0.03
## The most lines waiting to be said: the oldest small talk goes first.
const WAITING_MOST: int = 2
## After the first, a line about drifting is said no more often than this.
const DRIFT_QUIET: float = 45.0
## The kinds of line that are dropped when the queue is full, or overtaken.
const SMALL_TALK: PackedStringArray = ["nailed", "own_way", "already", "taste", "said_so"]


class Line:
	extends RefCounted
	var kind: String
	var text: String
	var mood: StringName

	func _init(of: String, said: String, as_mood: StringName) -> void:
		kind = of
		text = said
		mood = as_mood


var guide: Guide
var follower: GuideFollower
var voice: GuideVoice
## Every line said, the last last: what kind and the words (for tests, and
## for whoever wants to know what the sidekick said).
var said: Array[Line] = []

var _waiting: Array[Line] = []
## The line being said, and how long it still stays once it is out.
var _saying: Line = null
var _left: float = 0.0
## Which line of each kind was said last, so that the next is another.
var _last: Dictionary[String, int] = {}
## Whether the step on the table has to be put on it (again).
var _brief_due: bool = true
var _clock: float = 0.0
var _drift_said_at: float = -1000.0
var _closed: bool = true


func _init(of: Guide, follows: GuideFollower, through: GuideVoice) -> void:
	guide = of
	follower = follows
	voice = through
	follower.landed.connect(_on_landed)
	follower.drifted.connect(_on_drifted)
	follower.stuck.connect(_on_stuck)
	follower.moved_on.connect(_on_moved_on)
	follower.finished.connect(_on_finished)
	follower.started_over.connect(_on_started_over)
	follower.turned.connect(_on_turned)
	follower.tried.connect(_on_tried)
	follower.strayed.connect(_on_strayed)
	follower.was_put_back.connect(_on_was_put_back)


# --- for whoever owns it ---


## The recipe is opened (`again`: picked up where it was left).
func open(again: bool) -> void:
	_closed = false
	_waiting.clear()
	_saying = null
	_brief_due = true
	voice.open(guide)
	_say("back" if again else "hello", GuideVoice.PLAIN)


## And put away.
func close() -> void:
	_closed = true
	_waiting.clear()
	_saying = null
	voice.close()


func advance(delta: float) -> void:
	if _closed:
		return
	_clock += delta
	_show_marks()
	if _saying != null:
		if voice.is_speaking():
			return
		_left -= delta
		if _left > 0.0:
			return
		_saying = null
	if not _waiting.is_empty():
		_start(_waiting.pop_front())
	elif _brief_due and follower.yours:
		# A strict recipe, its loop built: the list of things to try.
		_brief_due = false
		var over: PackedStringArray = GuideLines.of(guide, "yours")
		voice.offer(over[0] if not over.is_empty() else "", guide.tries, follower.tried_marks)
	elif _brief_due and follower.current >= 0:
		_brief_due = false
		voice.brief(guide.steps[follower.current], follower.current + 1, guide.steps.size())


## The player wants to read on: the line comes out at once, or, if it is
## out, the next thing is said. Returns whether there was anything to skip.
func skip() -> bool:
	if _closed or _saying == null:
		return false
	if voice.is_speaking():
		voice.hurry()
	else:
		_left = 0.0
	return true


## Whether the last word has been said: the recipe is over and its last
## line read.
func is_done() -> bool:
	return follower.is_over() and _saying == null and _waiting.is_empty()


# --- what the follower found ---


## A strict recipe's last step landed: the turn. Every line of it is said,
## in order, and then the list of things to try comes up.
func _on_turned() -> void:
	for line: String in GuideLines.of(guide, "turn"):
		_waiting.append(Line.new("turn", line, GuideVoice.BYE))
	_brief_due = true


## One of the things to try was done: its fact is said, if it has one, and
## the list shows it ticked.
func _on_tried(index: int) -> void:
	var fact: String = guide.tries[index].fact
	_brief_due = true
	if fact.is_empty():
		return
	# Several done in a row: only the last one's fact is still waited for (the
	# list shows the others ticked), so the sidekick never runs behind.
	for at: int in range(_waiting.size() - 1, -1, -1):
		if _waiting[at].kind == "tried":
			_waiting.remove_at(at)
	_waiting.append(Line.new("tried", fact, GuideVoice.PRAISE))


## Something was pressed that the step on the table did not ask for.
func _on_strayed(step: int) -> void:
	_say("hold_on", GuideVoice.HINT, guide.steps[step])


func _on_was_put_back() -> void:
	_say("put_back", GuideVoice.PLAIN)


func _on_landed(steps: PackedInt32Array, how: PackedInt32Array) -> void:
	if steps.size() > 1:
		_say("several", GuideVoice.PRAISE, guide.steps[steps[0]], steps.size())
		return
	var step: GuideStep = guide.steps[steps[0]]
	match how[0]:
		GuideFollower.How.NAILED:
			_say("nailed", GuideVoice.PRAISE, step, 1, step.nailed)
		GuideFollower.How.OWN_WAY:
			_say("own_way", GuideVoice.OWN, step, 1, step.own_way)
		GuideFollower.How.ALREADY:
			_say("already", GuideVoice.PRAISE, step)
		GuideFollower.How.CAME_ROUND:
			_say("came_round", GuideVoice.PRAISE, step)
		GuideFollower.How.TASTE:
			_say("taste", GuideVoice.OWN, step)
		GuideFollower.How.SAID_SO:
			_say("said_so", GuideVoice.OWN, step)


## Said in full the first time; after that a short word now and then, and
## otherwise nothing: the sidekick goes along, it does not keep remarking.
func _on_drifted(step: int) -> void:
	# What came true in the same breath is not praised over the top of it.
	for index: int in range(_waiting.size() - 1, -1, -1):
		if _waiting[index].kind in ["already", "several"]:
			_waiting.remove_at(index)
	var first: bool = follower.drifts <= 1
	if first or _clock - _drift_said_at >= DRIFT_QUIET:
		_drift_said_at = _clock
		_say("drifted" if first else "drifted_again", GuideVoice.DRIFT, guide.steps[step])


func _on_stuck(step: int) -> void:
	_say("nudge", GuideVoice.HINT, guide.steps[step], 1, guide.steps[step].nudge)
	_brief_due = true


func _on_moved_on(_step: int) -> void:
	_brief_due = true


func _on_finished(own: bool) -> void:
	_say("done_own" if own else "done", GuideVoice.BYE)


func _on_started_over() -> void:
	_waiting.clear()
	_brief_due = true
	_say("fresh", GuideVoice.PLAIN)


# --- saying ---


## Queue a line of a kind: one of `own` if the step has its own, else the
## recipe's or the usual ones; never the one said last, if there is another.
func _say(
	kind: String,
	mood: StringName,
	step: GuideStep = null,
	count: int = 1,
	own: PackedStringArray = PackedStringArray()
) -> void:
	var lines: PackedStringArray = own if not own.is_empty() else GuideLines.of(guide, kind)
	if lines.is_empty() or _closed:
		return
	var key: String = kind if own.is_empty() else "%s/%s" % [kind, step.id]
	var next: int = (_last.get(key, -1) + 1) % lines.size()
	_last[key] = next
	var line: Line = Line.new(kind, GuideLines.fill(lines[next], step, count), mood)
	while _waiting.size() >= WAITING_MOST:
		var small: int = -1
		for index: int in _waiting.size():
			if _waiting[index].kind in SMALL_TALK:
				small = index
				break
		if small < 0:
			break
		_waiting.remove_at(small)
	_waiting.append(line)
	_brief_due = true


func _start(line: Line) -> void:
	_saying = line
	_left = READ_BASE + line.text.length() * READ_PER_LETTER
	said.append(line)
	voice.speak(line.text, line.mood)


func _show_marks() -> void:
	var marks: PackedInt32Array = PackedInt32Array()
	for mark: GuideFollower.Mark in follower.marks:
		marks.append(mark)
	voice.show_marks(marks, follower.current, follower.progress(follower.current))
