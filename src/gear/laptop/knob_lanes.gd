class_name KnobLanes
extends RefCounted
## The knobs the studio laptop's ARRANGE page moves over a section
## (iteration 14, package B): a track's own (its level, its filter's cutoff
## and resonance, its echo and reverb sends, its pan; a drum's decay and
## tone) and the master's (the echo's repeats, the reverb's size, darkness
## and level, the volume). A lane is one knob of one track, or of the
## master (`MASTER`), in one section: a line over the bars, where the knob
## is at each place, and the song's own value wherever nothing moves it.
##
## A lane is pieces (`Piece`): from bar `start` to bar `end` the knob goes
## from `from` to `to` (the engine's units), along its travel (a frequency
## evenly in octaves, as the engine sweeps), straight or bent (`bend`: 1
## eases in, slow first and fast at the end; -1 eases out); a piece whose
## ends are the same holds the knob there. Between pieces and after the
## last the knob is where the song has it.
##
## The section keeps them as plain changes (`Section.Change`), so a song made
## here plays and saves like any other: a straight piece is one sweep (a set,
## for a hold), a bent one `BEND_PIECES` sweeps one after the other along
## its curve; after a piece the knob is put back where the song has it (a
## set to the song's value, which `SongPlayer.set_param` keeps where the song
## has the knob), unless the next piece starts there or the section ends.
## Read back (`read`), every change of the knob is a piece, made here or not
## (a factory's, an old song's).
##
## Data only: the page hands what it writes to `SongPlayer.set_changes`.

## The master's lane, in place of a track.
const MASTER: int = -1
## The knobs of a synth track: what each is called, and its parameter.
const SYNTH_KNOBS: Array[Array] = [
	["LEVEL", "level"],
	["CUTOFF", "cutoff"],
	["RESO", "resonance"],
	["ECHO", "echo"],
	["REVERB", "reverb"],
	["PAN", "pan"],
]
## A drum's: its decay and tone are its kind's own knobs (`DRUM_OWN`).
const DRUM_KNOBS: Array[Array] = [
	["LEVEL", "level"],
	["DECAY", "decay"],
	["TONE", "tone"],
	["ECHO", "echo"],
	["REVERB", "reverb"],
	["PAN", "pan"],
]
## For each kind of drum, the parameter its DECAY and its TONE are: how long
## it rings, and what dulls or brightens it.
const DRUM_OWN: Dictionary[StringName, Array] = {
	&"kick": ["decay", "tone"],
	&"snare": ["noise_decay", "noise_high"],
	&"clap": ["decay", "tone"],
	&"hat": ["decay", "high_cut"],
	&"open_hat": ["decay", "high_cut"],
	&"tom": ["decay", "tone"],
	&"perc": ["body_decay", "noise_high"],
	&"cymbal": ["decay", "high_cut"],
}
## The master's: the echo's and the reverb's (the studio master's knobs,
## package A) and the volume. Its filter is the FILTER lane
## (`SectionLanes`).
const MASTER_KNOBS: Array[Array] = [
	["ECHO REPEATS", "echo_feedback"],
	["REVERB SIZE", "reverb_time"],
	["REVERB DARK", "reverb_damp"],
	["REVERB LEVEL", "reverb_level"],
	["VOLUME", "volume"],
]
## A bent piece is written as this many sweeps along its curve.
const BEND_PIECES: int = 4
## How far a bend goes: at 1 the knob is `along ^ BEND_POWER` of the way.
const BEND_POWER: float = 3.0
## Less bent than this is straight.
const BEND_LEAST: float = 0.04
## A notch of the wheel bends a piece this much.
const BEND_STEP: float = 0.25
## Two places closer than this are the same place, in bars.
const NEAR: float = 0.001
## Two values closer than this along the knob's travel are the same value.
const SAME: float = 0.002


## A stretch of a lane: from bar `start` to bar `end` (bars count from 0 at
## the section's top), the knob from `from` to `to`, bent by `bend`.
class Piece:
	var start: float = 0.0
	var end: float = 1.0
	var from: float = 0.0
	var to: float = 0.0
	var bend: float = 0.0

	func _init(
		from_bar: float = 0.0,
		to_bar: float = 1.0,
		from_value: float = 0.0,
		to_value: float = 0.0,
		bent: float = 0.0
	) -> void:
		start = from_bar
		end = to_bar
		from = from_value
		to = to_value
		bend = bent

	## Whether it holds the knob at one value.
	func holds() -> bool:
		return is_equal_approx(from, to)

	## Whether it covers a bar (from 0): touches any of it.
	func covers(bar: int) -> bool:
		return start < bar + 1.0 - NEAR and end > bar + NEAR

	func copy() -> Piece:
		return Piece.new(start, end, from, to, bend)

	func _to_string() -> String:
		return "Piece(%s-%s: %s to %s, bend %s)" % [start, end, from, to, bend]


## The knobs a lane of `track` (or `MASTER`) can move, in order: each
## `[label, parameter]`.
static func knobs(song: Song, track: int) -> Array[Array]:
	if track == MASTER:
		return MASTER_KNOBS
	if track < 0 or track >= song.tracks.size():
		return []
	var of: Track = song.tracks[track]
	if not of.is_drum():
		return SYNTH_KNOBS
	var own: Array = DRUM_OWN.get(of.kind, ["decay", "tone"])
	var found: Array[Array] = []
	for knob: Array in DRUM_KNOBS:
		match knob[0]:
			"DECAY":
				found.append(["DECAY", own[0]])
			"TONE":
				found.append(["TONE", own[1]])
			_:
				found.append(knob)
	return found


## What a knob is called on the page: its name in the list of `knobs`, or
## (for one only a song's file moves) the engine's group and label.
static func label_of(music: SongPlayer, track: int, param: String) -> String:
	for knob: Array in knobs(music.song, track):
		if knob[1] == param:
			return knob[0]
	var info: Dictionary = music.param_info(param, track)
	if info.is_empty():
		return param.to_upper()
	var label: String = String(info["label"]).to_upper()
	var group: String = String(info["group"]).to_upper()
	return label if label.begins_with(group) else "%s %s" % [group, label]


## Every knob a section's changes move, but the five effects' lanes
## (`SectionLanes`), each as `[track, parameter]` in the order first met.
static func moved(changes: Array[Section.Change]) -> Array[Array]:
	var found: Array[Array] = []
	for change: Section.Change in changes:
		if change.track < 0 and change.param in SectionLanes.PARAMS:
			continue
		var key: Array = [change.track, change.param]
		if not found.has(key):
			found.append(key)
	return found


## The pieces of one knob's lane in a section's changes: the knob `param`
## of `track` (`MASTER` the song's own). `rest` is where the song has it,
## `bars` how long the section plays for, `info` the knob's description.
static func read(
	changes: Array[Section.Change],
	track: int,
	param: String,
	rest: float,
	bars: float,
	info: Dictionary
) -> Array[Piece]:
	var mine: Array[Section.Change] = []
	for change: Section.Change in changes:
		if change.track == track and change.param == param:
			mine.append(change)
	mine.sort_custom(func(a: Section.Change, b: Section.Change) -> bool: return a.bar < b.bar)
	var made: Array[Piece] = []
	for index: int in mine.size():
		var change: Section.Change = mine[index]
		var next_at: float = mine[index + 1].bar if index + 1 < mine.size() else bars
		next_at = minf(next_at, bars)
		if next_at - change.bar < NEAR:
			continue
		if change.is_sweep():
			var end: float = minf(change.end(), next_at)
			var to: float = change.to
			if end < change.end() - NEAR:
				to = _between(change.from, change.to, (end - change.bar) / change.bars, info)
			made.append(Piece.new(change.bar, end, change.from, to))
			if end < next_at - NEAR and not same(to, rest, info):
				made.append(Piece.new(end, next_at, to, to))
		elif not same(change.to, rest, info):
			made.append(Piece.new(change.bar, next_at, change.to, change.to))
	return _bent(made, info)


## A section's changes with one knob's lane made `pieces`: every other change
## kept as it was, then the pieces written as changes (see the top).
static func write(
	changes: Array[Section.Change],
	track: int,
	param: String,
	pieces: Array[Piece],
	rest: float,
	bars: float,
	info: Dictionary
) -> Array[Section.Change]:
	var made: Array[Section.Change] = []
	for change: Section.Change in changes:
		if change.track != track or change.param != param:
			made.append(change.copy())
	var ordered: Array[Piece] = _ordered(pieces)
	for index: int in ordered.size():
		var piece: Piece = ordered[index]
		var before: Piece = ordered[index - 1] if index > 0 else null
		var joined: bool = before != null and absf(before.end - piece.start) < NEAR
		if piece.holds():
			# Held where the piece before left it, it needs no change.
			if not (joined and same(before.to, piece.from, info)):
				made.append(Section.set_at(param, piece.to, piece.start, track))
		elif absf(piece.bend) < BEND_LEAST:
			made.append(
				Section.sweep(
					param, piece.from, piece.to, piece.start, piece.end - piece.start, track
				)
			)
		else:
			var length: float = (piece.end - piece.start) / BEND_PIECES
			for part: int in BEND_PIECES:
				var at: float = piece.start + length * part
				# Its ends as they are, the joints on the curve.
				var a: float = piece.from if part == 0 else value_in(piece, at, info)
				var b: float = (
					piece.to if part == BEND_PIECES - 1 else value_in(piece, at + length, info)
				)
				made.append(Section.sweep(param, a, b, at, length, track))
		var follows: bool = (
			index + 1 < ordered.size() and absf(ordered[index + 1].start - piece.end) < NEAR
		)
		if not follows and piece.end < bars - NEAR and not same(piece.to, rest, info):
			made.append(Section.set_at(param, rest, piece.end, track))
	return made


## `pieces` with a new one from bar `start` to bar `end`, the knob going from
## `from` to `to`: what was there is cut back to make room (what is left of
## a piece keeps its line, made straight). A piece that holds the knob where
## the song has it only clears.
static func paint(
	pieces: Array[Piece],
	start: float,
	end: float,
	from: float,
	to: float,
	rest: float,
	info: Dictionary
) -> Array[Piece]:
	var made: Array[Piece] = _cleared(pieces, start, end, info)
	if not (same(from, rest, info) and same(to, rest, info)):
		made.append(Piece.new(start, end, from, to))
	return _ordered(made)


## `pieces` with the one over bar `bar` bent by `by` (-1 to 1 in all; 0 is
## straight). A piece that holds cannot bend. Unchanged if nothing is there.
static func bent(pieces: Array[Piece], bar: int, by: float) -> Array[Piece]:
	var made: Array[Piece] = []
	for piece: Piece in pieces:
		var copy: Piece = piece.copy()
		if piece.covers(bar) and not piece.holds():
			copy.bend = clampf(snappedf(piece.bend + by, 0.001), -1.0, 1.0)
		made.append(copy)
	return made


## The piece of a lane over bar `bar`, or null.
static func at(pieces: Array[Piece], bar: int) -> Piece:
	for piece: Piece in pieces:
		if piece.covers(bar):
			return piece
	return null


## Where the knob is at a place in the section (in bars): on a piece, or
## where the song has it.
static func value_at(pieces: Array[Piece], at_bar: float, rest: float, info: Dictionary) -> float:
	for piece: Piece in pieces:
		if at_bar >= piece.start - NEAR and at_bar <= piece.end + NEAR:
			return value_in(piece, at_bar, info)
	return rest


## Where a piece has its knob at a place in it (in bars), in the engine's
## units.
static func value_in(piece: Piece, at_bar: float, info: Dictionary) -> float:
	var along: float = clampf(
		(at_bar - piece.start) / maxf(piece.end - piece.start, NEAR), 0.0, 1.0
	)
	return _between(piece.from, piece.to, curve(along, piece.bend), info)


## How far along its way a piece bent by `bend` has gone, `along` of the way
## through its bars: `along` itself when straight.
static func curve(along: float, bend: float) -> float:
	if absf(bend) < BEND_LEAST:
		return along
	return pow(clampf(along, 0.0, 1.0), pow(BEND_POWER, bend))


## Whether two values of a knob are the same, along its travel.
static func same(a: float, b: float, info: Dictionary) -> bool:
	return absf(Param.position(info, a) - Param.position(info, b)) < SAME


# --- inside ---


## The value `along` of the way from `from` to `to`, along the knob's
## travel, as the engine sweeps.
static func _between(from: float, to: float, along: float, info: Dictionary) -> float:
	var a: float = Param.position(info, from)
	var b: float = Param.position(info, to)
	return Param.value(info, lerpf(a, b, along))


static func _ordered(pieces: Array[Piece]) -> Array[Piece]:
	var ordered: Array[Piece] = pieces.duplicate()
	ordered.sort_custom(func(a: Piece, b: Piece) -> bool: return a.start < b.start)
	return ordered


## `pieces` cut back out of `start` to `end`.
static func _cleared(
	pieces: Array[Piece], start: float, end: float, info: Dictionary
) -> Array[Piece]:
	var made: Array[Piece] = []
	for piece: Piece in pieces:
		if piece.end <= start + NEAR or piece.start >= end - NEAR:
			made.append(piece.copy())
			continue
		if piece.start < start - NEAR:
			made.append(Piece.new(piece.start, start, piece.from, value_in(piece, start, info)))
		if piece.end > end + NEAR:
			made.append(Piece.new(end, piece.end, value_in(piece, end, info), piece.to))
	return made


## Runs of `BEND_PIECES` sweeps that join, of one length, along one curve
## (as `write` writes a bent piece) made one bent piece again.
static func _bent(pieces: Array[Piece], info: Dictionary) -> Array[Piece]:
	var made: Array[Piece] = []
	var index: int = 0
	while index < pieces.size():
		var run: Array[Piece] = pieces.slice(index, index + BEND_PIECES)
		var merged: Piece = _one_curve(run, info) if run.size() == BEND_PIECES else null
		if merged != null:
			made.append(merged)
			index += BEND_PIECES
		else:
			made.append(pieces[index])
			index += 1
	return made


## The pieces of `run` as one bent piece, or null if they are not one.
static func _one_curve(run: Array[Piece], info: Dictionary) -> Piece:
	var first: Piece = run[0]
	var length: float = first.end - first.start
	for index: int in run.size():
		var piece: Piece = run[index]
		if piece.holds() or absf(piece.end - piece.start - length) > NEAR:
			return null
		if index > 0:
			var before: Piece = run[index - 1]
			if absf(before.end - piece.start) > NEAR or not same(before.to, piece.from, info):
				return null
	var whole: Piece = Piece.new(first.start, run[-1].end, first.from, run[-1].to)
	var a: float = Param.position(info, whole.from)
	var b: float = Param.position(info, whole.to)
	if absf(b - a) < SAME:
		return null
	# The bend is read off the middle, and the other joints must lie on it.
	var middle: float = (Param.position(info, run[1].to) - a) / (b - a)
	if middle <= 0.001 or middle >= 0.999:
		return null
	whole.bend = clampf(log(log(middle) / log(0.5)) / log(BEND_POWER), -1.0, 1.0)
	for index: int in run.size() - 1:
		var along: float = (index + 1.0) / run.size()
		var on: float = (Param.position(info, run[index].to) - a) / (b - a)
		if absf(on - curve(along, whole.bend)) > 0.01:
			return null
	if absf(whole.bend) < BEND_LEAST:
		whole.bend = 0.0
	return whole
