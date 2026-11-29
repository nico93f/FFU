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
##
## Since iteration 14's package C a track can also play only on the
## section's first bar or its last, or the first or last of every so many
## (`only`: the crash on a block's top, a fill every eight bars), said once
## and kept as the section's length changes; and be muted on a beat, not
## only a bar, as can the whole song (`beats`: the beat of silence before a
## drop, which silences the echo and the room as well).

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
## Where a track that plays only once a stretch plays (`only`): its first
## bar, or its last; and none, every bar.
const EVERY_BAR: int = 0
const FIRST: int = 1
const LAST: int = 2
## The whole song, where a track is asked for: its beats are the ones the
## whole song is silent on.
const WHOLE: int = -1
const BEATS_PER_BAR: int = 4
## Beats are kept a bit each, in this many words of 64 a track.
const BEAT_WORDS: int = 4
## The colours of sections, by the first word of their names, on the studio
## laptop's ARRANGE and wherever a section is named (`color_of`). Others get
## one of their own from the name.
const COLORS: Dictionary[String, Color] = {
	"INTRO": Color(0.2, 0.78, 0.86),
	"VERSE": Color(0.33, 0.52, 1.0),
	"RIDDIM": Color(0.33, 0.52, 1.0),
	"GROOVE": Color(0.33, 0.52, 1.0),
	"CHORUS": Color(1.0, 0.76, 0.2),
	"HOOK": Color(1.0, 0.76, 0.2),
	"MELODY": Color(1.0, 0.76, 0.2),
	"BUILD": Color(1.0, 0.5, 0.16),
	"DROP": Color(1.0, 0.24, 0.42),
	"BREAK": Color(0.64, 0.4, 1.0),
	"DUB": Color(0.64, 0.4, 1.0),
	"BRIDGE": Color(0.36, 0.88, 0.42),
	"THIN": Color(0.36, 0.88, 0.42),
	"OUTRO": Color(0.46, 0.6, 0.72),
	"LOOP": Color(0.62, 0.62, 0.68),
}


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
## What each track plays here, in the engine's order of tracks: its loop. A
## loop may be another section's too, the same object (shared, iteration
## 15's package G: `SectionLoops`); one of its own is a copy.
var patterns: Array[TrackPattern] = []
## Its chords: what the easy instruments follow here.
var progression: Progression = Progression.new()
## For each track, a bit for each bar it is muted on (bit 0 is the first).
var mutes: PackedInt64Array = PackedInt64Array()
## Its changes over time, in the order they were given.
var changes: Array[Change] = []
## The tracks that play only on some of its bars, by track:
## `Vector2i(FIRST or LAST, every)`, `every` 0 for the section's own first
## or last bar, or N for the first (last) of every N bars, counted from its
## top (from its end, so that the last bar always has it). Its other bars
## are muted (`heard_mutes`), however long the section is made.
var only: Dictionary[int, Vector2i] = {}
## For each track, and after the tracks' the whole song (`WHOLE`), a bit for
## each beat it is muted on, from 0 at the section's top: `BEAT_WORDS` words
## each (`beat_words`).
var beats: PackedInt64Array = PackedInt64Array()


## A section with an empty pattern for each of `tracks`, as long as `steps`.
func _init(tracks: Array[Track] = [], steps: int = Song.STEPS_PER_BAR) -> void:
	for track: Track in tracks:
		var pattern: TrackPattern = TrackPattern.new(track.is_drum())
		pattern.length = steps
		patterns.append(pattern)
	fit(tracks.size())


## Room for the mutes of `count` tracks.
func fit(count: int) -> void:
	mutes.resize(count)
	beats.resize((count + 1) * BEAT_WORDS)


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


## The colour of a section by its name: DROP and DROP 2 alike.
static func color_of(called: String) -> Color:
	var first: String = called.get_slice(" ", 0)
	if COLORS.has(first):
		return COLORS[first]
	return Color.from_hsv(float(hash(first) % 360) / 360.0, 0.55, 0.95)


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
	if name != DEFAULT_NAME or bars != 0 or not changes.is_empty() or not only.is_empty():
		return false
	for bits: int in mutes:
		if bits != 0:
			return false
	for word: int in beats:
		if word != 0:
			return false
	return true


## The bars a track's rule (`only`) mutes, a bit each, for the section as
## long as it is now.
func only_mutes(track: int) -> int:
	if not only.has(track):
		return 0
	var rule: Vector2i = only[track]
	return SectionRules.mutes_of(ceili(length_in_bars()), rule.x == FIRST, rule.y)


## The bars a track is heard muted on: its own mutes and its rule's.
func heard_mutes(track: int) -> int:
	var own: int = mutes[track] if track >= 0 and track < mutes.size() else 0
	return own | only_mutes(track)


## Whether a track is heard muted on a bar, by a mute or by its rule.
func silent_on(track: int, bar: int) -> bool:
	return bar >= 0 and bar < MOST_BARS and (heard_mutes(track) >> bar) & 1 == 1


## Whether a track (or with `WHOLE`, the whole song) is muted on a beat,
## from 0 at the section's top.
func is_beat_muted(track: int, beat: int) -> bool:
	var at: int = _beat_slot(track, beat)
	return at >= 0 and (beats[at] >> (beat % 64)) & 1 == 1


## Mutes a track on a beat, or lets it play there; with `WHOLE`, the whole
## song is silent on it. For a section that is not playing: the running
## song's through `Music.set_beat_mute`.
func set_beat_muted(track: int, beat: int, on: bool) -> void:
	var at: int = _beat_slot(track, beat)
	if at < 0:
		return
	if on:
		beats[at] = beats[at] | (1 << (beat % 64))
	else:
		beats[at] = beats[at] & ~(1 << (beat % 64))


## A track's (or with `WHOLE`, the whole song's) beats, as the engine takes
## them: `BEAT_WORDS` words.
func beat_words(track: int) -> PackedInt64Array:
	var at: int = _beat_slot(track, 0)
	if at < 0:
		var none: PackedInt64Array = PackedInt64Array()
		none.resize(BEAT_WORDS)
		return none
	return beats.slice(at, at + BEAT_WORDS)


## The beats a track (or the whole song) is muted on, in order.
func muted_beats(track: int) -> PackedInt32Array:
	var found: PackedInt32Array = PackedInt32Array()
	for beat: int in MOST_BARS * BEATS_PER_BAR:
		if is_beat_muted(track, beat):
			found.append(beat)
	return found


## Lets go of the mutes on bars and beats past its end: kept, the song would
## be saved with mutes it does not have (the renderer refuses such a file).
## A rule needs nothing: it is worked out for the length the section has.
func trim() -> void:
	var kept: int = ceili(length_in_bars())
	if kept >= MOST_BARS:
		return
	var below: int = (1 << kept) - 1
	for track: int in mutes.size():
		mutes[track] = mutes[track] & below
	for at: int in beats.size():
		var first: int = (at % BEAT_WORDS) * 64
		var keep: int = clampi(kept * BEATS_PER_BAR - first, 0, 64)
		if keep < 64:
			beats[at] = beats[at] & ((1 << keep) - 1)


## An independent copy, under another name if one is given. With `shared`
## its loops are this one's (iteration 15, package G: every pattern the same
## object, so that a loop changed in one is changed in the other:
## `SectionLoops`); its chords, length, mutes and changes its own all the
## same.
func copy(new_name: String = "", shared: bool = false) -> Section:
	var twin: Section = Section.new()
	twin.name = name if new_name.is_empty() else new_name
	twin.bars = bars
	for pattern: TrackPattern in patterns:
		twin.patterns.append(pattern if shared else pattern.copy())
	twin.progression = progression.copy()
	twin.mutes = mutes.duplicate()
	for change: Change in changes:
		twin.changes.append(change.copy())
	twin.only = only.duplicate()
	twin.beats = beats.duplicate()
	return twin


# --- inside ---


## Where a track's word for a beat is in `beats`, or -1.
func _beat_slot(track: int, beat: int) -> int:
	var count: int = mutes.size()
	var slot: int = count if track == WHOLE else track
	if slot < 0 or slot > count or beat < 0 or beat >= MOST_BARS * BEATS_PER_BAR:
		return -1
	var at: int = slot * BEAT_WORDS + beat / 64
	return at if at < beats.size() else -1
