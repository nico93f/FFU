class_name ChordPart
extends RefCounted
## What an easy instrument plays, written against the chords instead of as
## pitches: "the root on beat one, the fifth on the and of two", not "A on
## beat one, E on the and of two". A synth track can carry one
## (`Track.chord_part`, given with `SongPlayer.set_part`); while it follows,
## the track's notes are written from it for the chords it follows, and
## written again whenever those chords change (the song's progression, the
## key, or its own chords).
##
## What it follows (`source`): the song's progression (`SONG`, the default,
## the laptop's) or chords of its own (`OWN`, `own`). Its notes (`hits`) are
## a pattern of `bars` bars, each hit a step, a role and the rest of a
## note: velocity, length, chance, nudge, repeats. The track it writes is as
## long as the longer of the pattern and the chords (so a one-bar groove over
## four chords is four bars, a bar on each chord), at most four bars.
##
## A role is which note of the chord a hit plays:
## - a number of scale steps above the chord's root: `ROOT` (0), `THIRD`
##   (2), `FIFTH` (4), `SEVENTH` (6), `OCTAVE` (7) and on (`FIFTH + OCTAVE`
##   is the fifth an octave up); below it is negative (`ROOT - OCTAVE`). The
##   root is placed at `low` or the first pitch above it, so roots stay in a
##   register an octave wide however the chords go. In between, `SECOND`,
##   `FOURTH`, `SIXTH`: any note of the key, counted from the chord.
## - `BELOW_NEXT` and `ABOVE_NEXT`: a note leading into the next bar's chord,
##   a half step under its root, or the note of the key over it.
## - `voice(k)`: the k-th note from the bottom of the chord as a keyboard
##   player voices it (`Chord.voiced`), in the part's `colour`, within
##   `voicing`, each bar led from the bar before (and the first from the
##   last, round the loop). A voice the chord does not have (the fourth of a
##   triad) plays nothing.
##
## None of this depends on the key or the song: a part is data that could be
## carried anywhere (a cartridge one day) and poured into a song, and it
## would follow that song's chords (`to_data`, `from_data`).
##
## Data only. Change it, then hand it to `SongPlayer.set_part`, which keeps a
## copy and writes the notes. See "As built by package B" in
## docs/specs/08-easy-instruments.md.

## What it follows.
const SONG: StringName = &"song"
const OWN: StringName = &"own"

## Roles: scale steps above the chord's root.
const ROOT: int = 0
const SECOND: int = 1
const THIRD: int = 2
const FOURTH: int = 3
const FIFTH: int = 4
const SIXTH: int = 5
const SEVENTH: int = 6
const OCTAVE: int = 7
const NINTH: int = 8
## The most scale steps a role reaches either way: three octaves.
const MOST_STEPS: int = 21
## Roles: into the next bar's chord.
const BELOW_NEXT: int = 100
const ABOVE_NEXT: int = 101
## Roles: `VOICE + k`, the k-th voice of the voiced chord (`voice(k)`).
const VOICE: int = 200
const VOICES: int = 6
## Where its roots go and where it voices chords, unless it says otherwise:
## roots from C3, voices from E3 to C5.
const LOW: int = 48
const VOICING: Vector2i = Vector2i(52, 72)


## One note of the pattern, as a role of the chord.
class Hit:
	## The step in the pattern, 0 to `bars` × 16 - 1.
	var step: int
	## Which note of the chord: see `ChordPart`.
	var role: int
	var velocity: int
	var length: int
	var chance: int
	var nudge: int
	var repeat: int

	func _init(
		at: int,
		plays: int,
		hit_velocity: int = Note.DEFAULT_VELOCITY,
		steps_held: int = 1,
		chance_percent: int = Note.MAX_CHANCE,
		nudged: int = 0,
		repeats: int = 1
	) -> void:
		step = clampi(at, 0, Song.MAX_STEPS - 1)
		role = plays
		velocity = clampi(hit_velocity, Note.MIN_VELOCITY, Note.MAX_VELOCITY)
		length = clampi(steps_held, 1, Song.MAX_STEPS)
		chance = clampi(chance_percent, 1, Note.MAX_CHANCE)
		nudge = clampi(nudged, -Note.MAX_NUDGE, Note.MAX_NUDGE)
		repeat = clampi(repeats, 1, Note.MAX_REPEAT)

	func copy() -> Hit:
		return Hit.new(step, role, velocity, length, chance, nudge, repeat)

	## As written in a song file: `[step, role, velocity, length]`, then the
	## chance, the nudge and the repeats as far as the last that is not its
	## default, as a note is.
	func to_array() -> Array[int]:
		var fields: Array[int] = [step, role, velocity, length, chance, nudge, repeat]
		var plain: Array[int] = [Note.MAX_CHANCE, 0, 1]
		while fields.size() > 4 and fields[-1] == plain[fields.size() - 5]:
			fields.pop_back()
		return fields


## `SONG` or `OWN`.
var source: StringName = SONG
## Its own chords, for `OWN`; null until it has had any (the first switch to
## `OWN` takes a copy of the song's, so that nothing changes but the switch).
var own: Progression = null
## How full its voiced chords are, and the chords' names on the part that
## shows it: one of `Chord.COLOURS`.
var colour: StringName = Chord.PLAIN
## The lowest pitch its roots are placed at: they sit from here up to an
## octave above (MIDI pitches).
var low: int = LOW
## Where its voiced chords go, lowest and highest pitch both included.
var voicing: Vector2i = VOICING
## How many bars its pattern is, 1 to 4.
var bars: int = 1:
	set(count):
		bars = clampi(count, 1, Progression.MOST)
## Its notes, sorted by step and then by role.
var hits: Array[Hit] = []
## Whether the track's notes are still what it writes: `SongPlayer` sets it.
## False once the track was edited by hand (the keyboard, the drum machine,
## the booth): the notes stay as they were left, and the part is kept so
## that the instrument can show what it was and write it again if asked.
var following: bool = true


## The k-th voice of the chord, from the bottom (0 to `VOICES` - 1).
static func voice(index: int) -> int:
	return VOICE + clampi(index, 0, VOICES - 1)


## Whether a role is a valid one.
static func is_role(role: int) -> bool:
	return (
		absi(role) <= MOST_STEPS
		or role == BELOW_NEXT
		or role == ABOVE_NEXT
		or (role >= VOICE and role < VOICE + VOICES)
	)


# --- writing it ---


## Add a hit: at `step` of the pattern, playing `role`. It replaces a hit
## that plays the same role on the same step. A pattern shorter than the
## step grows to hold it. Returns the hit as stored, or null if the role is
## not one.
func add(
	step: int,
	role: int,
	velocity: int = Note.DEFAULT_VELOCITY,
	length: int = 1,
	chance: int = Note.MAX_CHANCE,
	nudge: int = 0,
	repeat: int = 1
) -> Hit:
	if not is_role(role) or step < 0 or step >= Song.MAX_STEPS:
		return null
	remove(step, role)
	var hit: Hit = Hit.new(step, role, velocity, length, chance, nudge, repeat)
	bars = maxi(bars, step / Song.STEPS_PER_BAR + 1)
	var at: int = 0
	while at < hits.size() and _before(hits[at], hit):
		at += 1
	hits.insert(at, hit)
	return hit


## Take away the hit playing `role` on `step`. Whether there was one.
func remove(step: int, role: int) -> bool:
	for index: int in hits.size():
		if hits[index].step == step and hits[index].role == role:
			hits.remove_at(index)
			return true
	return false


## Every hit that starts on `step`.
func hits_at(step: int) -> Array[Hit]:
	var found: Array[Hit] = []
	for hit: Hit in hits:
		if hit.step == step:
			found.append(hit)
	return found


func clear() -> void:
	hits.clear()


## Its own chords on `OWN` (made from the song's the first time), so that a
## switch to `OWN` changes nothing that is heard until a chord is changed.
func go_own(song_chords: Progression) -> void:
	source = OWN
	if own == null:
		own = song_chords.copy()


# --- what it plays ---


## The chords it follows in `song`: its own on `OWN`, the song's otherwise.
func chords_in(song: Song) -> Progression:
	if source == OWN and own != null:
		return own
	return song.progression


## How many bars the track it writes is, over chords `count` bars long: the
## longer of the two, at most four.
func bars_over(count: int) -> int:
	var whole: int = bars * count / _common(bars, maxi(count, 1))
	return whole if whole <= Progression.MOST else maxi(bars, count)


## The notes it plays in `song`, for that song's key and the chords it
## follows there, in order, each bar's hits played over that bar's chord.
## Two hits that come out on the same note of the same step are one note.
func render(song: Song) -> Array[Note]:
	var progression: Progression = chords_in(song)
	var total: int = bars_over(progression.size())
	var chords: Array[Chord] = []
	for bar: int in total:
		chords.append(Chord.new(song.key, progression.at(bar), colour))
	var voiced: Array[PackedInt32Array] = _voice_all(chords)
	var out: Array[Note] = []
	var taken: Dictionary[int, bool] = {}
	for bar: int in total:
		var chord: Chord = chords[bar]
		var next: Chord = chords[(bar + 1) % total]
		var own_bar: int = bar % bars
		for hit: Hit in hits:
			if hit.step / Song.STEPS_PER_BAR != own_bar:
				continue
			var pitch: int = pitch_of(hit.role, chord, next, voiced[bar])
			if pitch < 0 or pitch > Note.MAX_PITCH:
				continue
			var at: int = bar * Song.STEPS_PER_BAR + hit.step % Song.STEPS_PER_BAR
			var cell: int = at * 128 + pitch
			if taken.has(cell):
				continue
			taken[cell] = true
			out.append(
				Note.new(at, pitch, hit.velocity, hit.length, hit.chance, hit.nudge, hit.repeat)
			)
	out.sort_custom(
		func(a: Note, b: Note) -> bool:
			return a.step < b.step or (a.step == b.step and a.pitch < b.pitch)
	)
	return out


## The pitch a role plays over `chord`, with `next` the chord after it and
## `voices` the chord as voiced for this bar. -1 for a voice it does not
## have.
func pitch_of(role: int, chord: Chord, next: Chord, voices: PackedInt32Array) -> int:
	var root: int = chord.root_pitch(low)
	if role >= VOICE:
		var index: int = role - VOICE
		return voices[index] if index < voices.size() else -1
	if role == BELOW_NEXT:
		var into: int = next.root_pitch(low)
		if into - 1 == root and next.degree != chord.degree:
			# A half step under it is where the bass already is: come from
			# above instead.
			return into + next.step(1)
		return into - 1
	if role == ABOVE_NEXT:
		var onto: int = next.root_pitch(low)
		return onto + next.step(1)
	return root + chord.step(role)


## An independent copy.
func copy() -> ChordPart:
	return from_data(to_data())


func same_as(other: ChordPart) -> bool:
	return other != null and JSON.stringify(to_data()) == JSON.stringify(other.to_data())


# --- as data ---


## Everything it is, as plain data for a file: a song's track entry has it
## under `"part"`, and anything else that carries parts can.
func to_data() -> Dictionary:
	var data: Dictionary = {
		"source": String(source),
		"colour": String(colour),
		"low": low,
		"voicing": [voicing.x, voicing.y],
		"bars": bars,
	}
	if own != null:
		data["own"] = own.to_array()
	if not following:
		data["following"] = false
	var written: Array = []
	for hit: Hit in hits:
		written.append(hit.to_array())
	data["hits"] = written
	return data


## A part from `to_data`'s form. What is wrong in it is put right or left
## out and listed in `warnings`, if one is given; null if it is not a part
## at all.
static func from_data(
	data: Variant, warnings: PackedStringArray = PackedStringArray()
) -> ChordPart:
	if not data is Dictionary:
		return null
	var fields: Dictionary = data
	var part: ChordPart = ChordPart.new()
	if fields.get("source") == String(OWN):
		part.source = OWN
	var colour_read: Variant = fields.get("colour", String(Chord.PLAIN))
	if colour_read is String and StringName(colour_read) in Chord.COLOURS:
		part.colour = StringName(colour_read)
	else:
		warnings.append('part: there is no colour "%s"' % [colour_read])
	if _number(fields.get("low")):
		part.low = clampi(roundi(fields["low"]), 0, Note.MAX_PITCH)
	var range_read: Variant = fields.get("voicing")
	if range_read is Array and (range_read as Array).size() == 2:
		if _number(range_read[0]) and _number(range_read[1]):
			var bottom: int = clampi(roundi(range_read[0]), 0, Note.MAX_PITCH)
			part.voicing = Vector2i(bottom, clampi(roundi(range_read[1]), bottom, Note.MAX_PITCH))
	if _number(fields.get("bars")):
		part.bars = roundi(fields["bars"])
	if fields.has("own"):
		part.own = Progression.read(fields["own"])
		if part.own == null:
			warnings.append("part: its own chords are not a progression")
	if part.source == OWN and part.own == null:
		part.own = Progression.new()
	part.following = fields.get("following", true) != false
	var listed: Variant = fields.get("hits", [])
	var dropped: int = 0
	if listed is Array:
		for entry: Variant in listed:
			if not _hit_fields(entry):
				dropped += 1
				continue
			var values: Array = entry
			var more: Array[int] = [Note.MAX_CHANCE, 0, 1]
			for index: int in range(4, values.size()):
				more[index - 4] = roundi(values[index])
			var stepped: int = roundi(values[0])
			if stepped >= part.bars * Song.STEPS_PER_BAR or not is_role(roundi(values[1])):
				dropped += 1
				continue
			part.add(
				stepped,
				roundi(values[1]),
				roundi(values[2]),
				roundi(values[3]),
				more[0],
				more[1],
				more[2]
			)
	if dropped > 0:
		warnings.append("part: %d hits did not fit and were left out" % dropped)
	return part


static func _number(value: Variant) -> bool:
	return value is float or value is int


static func _hit_fields(entry: Variant) -> bool:
	if not entry is Array or (entry as Array).size() < 4 or (entry as Array).size() > 7:
		return false
	for value: Variant in entry:
		if not _number(value):
			return false
	return roundi(entry[0]) >= 0


static func _common(a: int, b: int) -> int:
	return a if b == 0 else _common(b, a % b)


static func _before(a: Hit, b: Hit) -> bool:
	return a.step < b.step or (a.step == b.step and a.role < b.role)


## The voiced chord of every bar, each led from the one before it; the first
## from the last, so the loop goes round smoothly (voiced twice round:
## the second time the first bar knows how the last one ended).
func _voice_all(chords: Array[Chord]) -> Array[PackedInt32Array]:
	var voiced: Array[PackedInt32Array] = []
	voiced.resize(chords.size())
	var uses_voices: bool = hits.any(func(hit: Hit) -> bool: return hit.role >= VOICE)
	if not uses_voices:
		for bar: int in chords.size():
			voiced[bar] = PackedInt32Array()
		return voiced
	var previous: PackedInt32Array = PackedInt32Array()
	for lap: int in 2:
		for bar: int in chords.size():
			voiced[bar] = chords[bar].voiced(previous, voicing.x, voicing.y)
			previous = voiced[bar]
	return voiced
