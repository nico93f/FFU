class_name Section
extends RefCounted
## One section of a song: a name, how many bars it plays for, a pattern for
## every track (which loop together over it: the loop is as long as its
## longest pattern, at most four bars, and repeats over the section), its own
## chord progression, bars on which a track is muted, and changes over time
## (a parameter set at a place in it, or swept over a stretch of it).
##
## A song plays its sections in the order of its arrangement
## (`Song.arrangement`), a section as often as it likes. A song of one loop
## is one section, `LOOP`, as long as its loop, that goes round.
##
## The sound (each track's parameters) is the song's, the same in every
## section; a section changes it over time with its changes, which hold a
## parameter at their value from where they start to the section's end, and
## then let it go back to what the song has. Bars count from 0 at the top of
## the section, and may be fractions: 7.75 is the last beat of the eighth
## bar. Data only: the running song is changed through `Music`
## (`Music.set_bar_mute`, `Music.set_changes`...).

## What a song of one loop calls its one section.
const DEFAULT_NAME: String = "LOOP"
## Names to choose from (any other will do).
const NAMES: PackedStringArray = [
	"INTRO", "VERSE", "CHORUS", "BUILD", "DROP", "BREAK", "BRIDGE", "OUTRO"
]
## The longest a section can be, in bars, and the most changes it can have:
## the engine's.
const MOST_BARS: int = 64
const MOST_CHANGES: int = 64
## The parameters of the whole song that cannot change over time: they move
## the clock itself or are not a sound. (A track's `mute` cannot either: its
## mutes are bars.)
const FIXED: PackedStringArray = ["tempo", "length", "slow", "stop"]


## A parameter set at a place in the section, or swept from one value to
## another over a stretch of it. In the engine's units (Hz, 0 to 1...).
class Change:
	## The track whose parameter it is, by index, or -1 for one of the whole
	## song's (the master filter `cutoff`, the laptop's `throw`, `gate`...).
	var track: int = -1
	var param: String = ""
	## Where it starts, in bars from the top of the section.
	var bar: float = 0.0
	## How long it sweeps for, in bars: 0 sets `to` at once.
	var bars: float = 0.0
	## What a sweep starts from (a set ignores it), and what it ends on.
	var from: float = 0.0
	var to: float = 0.0

	func is_sweep() -> bool:
		return bars > 0.0

	## Where it has finished, in bars from the top of the section.
	func end() -> float:
		return bar + maxf(bars, 0.0)

	func copy() -> Change:
		var twin: Change = Change.new()
		twin.track = track
		twin.param = param
		twin.bar = bar
		twin.bars = bars
		twin.from = from
		twin.to = to
		return twin

	func same_as(other: Change) -> bool:
		return (
			other != null
			and track == other.track
			and param == other.param
			and bar == other.bar
			and bars == other.bars
			and to == other.to
			and (not is_sweep() or from == other.from)
		)

	func _to_string() -> String:
		var what: String = param if track < 0 else "%d.%s" % [track, param]
		if is_sweep():
			return "Change(%s %s to %s, bar %s for %s)" % [what, from, to, bar, bars]
		return "Change(%s = %s, bar %s)" % [what, to, bar]


var name: String = DEFAULT_NAME
## How many bars it plays for: 0 is as long as its loop (its longest
## pattern), which is what a song of one loop has.
var bars: int = 0
## What each track plays here, in the engine's order of tracks.
var patterns: Array[TrackPattern] = []
## Its chords: what the easy instruments follow here.
var progression: Progression = Progression.new()
## For each track, a bit for each bar it is muted on (bit 0 is the first).
var mutes: PackedInt64Array = PackedInt64Array()
## Its changes over time, in the order they were given.
var changes: Array[Change] = []


## A section with an empty pattern for each of `tracks`, as long as `steps`.
func _init(tracks: Array[Track] = [], steps: int = Song.STEPS_PER_BAR) -> void:
	for track: Track in tracks:
		var pattern: TrackPattern = TrackPattern.new(track.is_drum())
		pattern.length = steps
		patterns.append(pattern)
	mutes.resize(tracks.size())


## Sets the parameter `param` to `value` at `bar` bars into the section (of
## track `track`, or with -1 of the whole song): a change to give
## `Music.set_changes` or put in `changes`.
static func set_at(param: String, value: float, bar: float, track: int = -1) -> Change:
	var change: Change = Change.new()
	change.track = track
	change.param = param
	change.bar = bar
	change.from = value
	change.to = value
	return change


## Sweeps `param` from `from` to `to`, starting `bar` bars into the section,
## for `bars` bars (of track `track`, or with -1 of the whole song). Along
## the knob's travel: a frequency evenly in octaves.
static func sweep(
	param: String, from: float, to: float, bar: float, bars: float, track: int = -1
) -> Change:
	var change: Change = Change.new()
	change.track = track
	change.param = param
	change.bar = bar
	change.bars = bars
	change.from = from
	change.to = to
	return change


## How long its loop is, in steps: its longest pattern.
func loop_steps() -> int:
	var longest: int = 1
	for pattern: TrackPattern in patterns:
		longest = maxi(longest, pattern.length)
	return longest


## How long it plays for, in steps.
func steps() -> int:
	return bars * Song.STEPS_PER_BAR if bars > 0 else loop_steps()


## How long it plays for, in bars (a loop of less than a bar is a fraction).
func length_in_bars() -> float:
	return steps() / float(Song.STEPS_PER_BAR)


## Whether `track` is muted on `bar` (from 0).
func is_muted(track: int, bar: int) -> bool:
	if track < 0 or track >= mutes.size() or bar < 0 or bar >= MOST_BARS:
		return false
	return (mutes[track] >> bar) & 1 == 1


## Mutes `track` on `bar`, or not. For a section that is not playing: the
## running song's through `Music.set_bar_mute`.
func set_muted(track: int, bar: int, on: bool) -> void:
	if track < 0 or track >= mutes.size() or bar < 0 or bar >= MOST_BARS:
		return
	if on:
		mutes[track] = mutes[track] | (1 << bar)
	else:
		mutes[track] = mutes[track] & ~(1 << bar)


## The bars `track` is muted on, in order.
func muted_bars(track: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for bar: int in MOST_BARS:
		if is_muted(track, bar):
			found.append(bar)
	return found


## Whether it is what a song of one loop has: called `LOOP`, as long as its
## loop, nothing muted and nothing changed over time.
func is_plain() -> bool:
	if name != DEFAULT_NAME or bars != 0 or not changes.is_empty():
		return false
	for bits: int in mutes:
		if bits != 0:
			return false
	return true


## An independent copy, under another name if one is given.
func copy(new_name: String = "") -> Section:
	var twin: Section = Section.new()
	twin.name = name if new_name.is_empty() else new_name
	twin.bars = bars
	for pattern: TrackPattern in patterns:
		twin.patterns.append(pattern.copy())
	twin.progression = progression.copy()
	twin.mutes = mutes.duplicate()
	for change: Change in changes:
		twin.changes.append(change.copy())
	return twin
