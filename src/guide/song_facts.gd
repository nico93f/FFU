class_name SongFacts
extends RefCounted
## Facts about a song, read from its notes and knobs: small named checks,
## each answering one question ("is there a kick on every beat?", "does the
## bass play in every bar?"). A guided recipe's steps name them
## (`GuideStep.facts`), and anything else that needs to know what a song
## holds can ask the same ones: the groove meter (docs/groove-meter.md) is
## designed on facts like these.
##
## A fact is a dictionary, as it stands in a recipe's file: its name under
## `"fact"`, and its arguments beside it.
##
##     {"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}
##
## `holds(song, fact)` says whether it is true, `progress(song, fact)` how
## far along it is, 0 to 1 (three kicks of four: 0.75), and `problems(fact)`
## what is wrong with how it is written.
##
## They read a `Song` and nothing else, so a test checks one on a song built
## in code. The one thing that is not in the notes is whether the loop is
## running: whoever asks says (`playing`).
##
## To add a fact: a function below that takes the song, the fact's arguments
## and whether the loop plays, and returns how far along it is (0 to 1; 1 is
## true); and one line in `_register`. Recipes can name it at once.
##
## Tracks are named by their ids in the song (`kick`, `open_hat`, `bass`...),
## and `drums` stands for the eight drums together. Steps are steps of a bar,
## 0 to 15: step 0 is beat one, 4 beat two, and 2 the "and" of one. A track
## shorter than the others goes round under them, as it does in the song, so
## a one-bar kick is there in every bar of a two-bar clap.
##
## The same file gives the readings a taste step watches (`reading`): a
## number that changes when that side of the song does (`sound:bass`,
## `notes:lead`, `swing`); every one of them at once (`readings`), to tell
## what a change to the song was about; what a fact is about, as readings
## (`about`); and how much more than a fact asks for is there (`spare`: a
## fifth kick beside the four).

## What a recipe may write for every drum at once.
const DRUMS: String = "drums"
## What a taste step may watch, before the colon.
const READINGS: PackedStringArray = [
	"tempo", "swing", "key", "chords", "sound", "notes", "level", "length", "colour"
]
## The readings that are about one track: `sound:bass`.
const TRACK_READINGS: PackedStringArray = ["sound", "notes", "level", "length", "colour"]
## A track's knobs that are its place in the mix, not its sound.
const MIX_KNOBS: PackedStringArray = ["level", "pan", "mute", "echo", "reverb"]


## One fact, as registered: what it asks in plain words, the arguments it
## must be given and the ones it may be, and the function that answers.
class Fact:
	extends RefCounted
	var asks: String
	var needs: PackedStringArray
	var takes: PackedStringArray
	var check: Callable


static var _table: Dictionary[String, Fact] = {}
## The ids of the song's own eight drums, read once.
static var _drum_ids: PackedStringArray = PackedStringArray()


## Every fact there is, by name.
static func table() -> Dictionary[String, Fact]:
	if _table.is_empty():
		_register()
	return _table


static func _register() -> void:
	_add("playing", "the loop is running", [], [], _playing)
	_add("tempo_between", "the tempo is from min to max", ["min", "max"], [], _tempo_between)
	_add(
		"param_between",
		"a knob of the song, or of a track, is from min to max",
		["param", "min", "max"],
		["track"],
		_param_between
	)
	_add("scale_is", "the song's scale is one of these", ["scales"], [], _scale_is)
	_add(
		"hits_on",
		"on each of these steps of every bar, one of the tracks has a note",
		["tracks", "steps"],
		[],
		_hits_on
	)
	_add(
		"loop_bars",
		"what the tracks play is at least so many bars long",
		["tracks", "at_least"],
		[],
		_loop_bars
	)
	_add(
		"bars_vary",
		"a later bar is mostly the first bar, with something changed",
		["tracks"],
		[],
		_bars_vary
	)
	_add(
		"chords_change",
		"the chords are at least so many bars, with at least so many different ones",
		[],
		["bars", "different"],
		_chords_change
	)
	_add(
		"plays_every_bar",
		"the track starts a note in every bar of the loop",
		["tracks"],
		[],
		_plays_every_bar
	)
	_add(
		"roots_under_chords",
		"in every bar the track plays the root of that bar's chord",
		["tracks"],
		[],
		_roots_under_chords
	)
	_add(
		"chords_every_bar",
		"in every bar the track plays at least so many different notes",
		["tracks"],
		["notes"],
		_chords_every_bar
	)
	_add(
		"notes_at_least",
		"the tracks have at least so many notes, of at least so many pitches",
		["tracks", "count"],
		["different"],
		_notes_at_least
	)
	# The exact ones, for a recipe that asks for just that (iteration 11, B).
	_add(
		"note_at",
		"on each of these steps of the pattern (0 to 63), one of the tracks has a note",
		["tracks", "steps"],
		[],
		_note_at
	)
	_add("chords_are", "the chords are exactly these degrees", ["chords"], [], _chords_are)
	_add(
		"groove_is", "the track plays that groove of the Lug's", ["track", "groove"], [], _groove_is
	)
	_add(
		"rhythm_is",
		"the track plays that rhythm of the Chord Bar's",
		["track", "rhythm"],
		[],
		_rhythm_is
	)
	_add("patch_is", "the track has the sound of that name", ["track", "patch"], [], _patch_is)


static func _note_at(song: Song, fact: Dictionary, _playing: bool) -> float:
	var tracks: Array[Track] = _tracks(song, fact)
	var steps: Array = _numbers(fact.get("steps", []))
	if tracks.is_empty() or steps.is_empty():
		return 0.0
	var there: int = 0
	for step: Variant in steps:
		for track: Track in tracks:
			if int(step) < track.length and not track.notes_at(int(step)).is_empty():
				there += 1
				break
	return float(there) / float(steps.size())


static func _chords_are(song: Song, fact: Dictionary, _playing: bool) -> float:
	var wanted: PackedInt32Array = PackedInt32Array()
	for degree: Variant in _numbers(fact.get("chords", [])):
		wanted.append(int(degree))
	return 1.0 if song.progression.chords == wanted else 0.0


static func _groove_is(song: Song, fact: Dictionary, _playing: bool) -> float:
	var track: Track = song.track(StringName(str(fact.get("track", ""))))
	if track == null or track.chord_part == null or track.is_empty():
		return 0.0
	var wanted: int = LugGrooves.NAMES.find(str(fact.get("groove", "")))
	return 1.0 if wanted >= 0 and LugGrooves.which(track.chord_part) == wanted else 0.0


static func _rhythm_is(song: Song, fact: Dictionary, _playing: bool) -> float:
	var track: Track = song.track(StringName(str(fact.get("track", ""))))
	if track == null or track.chord_part == null or track.is_empty():
		return 0.0
	var wanted: int = ChordBarStyle.RHYTHMS.find(str(fact.get("rhythm", "")))
	if wanted < 0:
		return 0.0
	# The part as the Chord Bar would write it with that rhythm (in the
	# part's own colour, height and strum) has its hits on the same steps.
	var style: ChordBarStyle = ChordBarStyle.read(track.chord_part)
	style.rhythm = wanted
	var written: ChordPart = style.to_part(track.chord_part)
	for step: int in Song.MAX_STEPS:
		if written.hits_at(step).is_empty() != track.chord_part.hits_at(step).is_empty():
			return 0.0
	return 1.0


static func _patch_is(song: Song, fact: Dictionary, _playing: bool) -> float:
	var track: Track = song.track(StringName(str(fact.get("track", ""))))
	return 1.0 if track != null and track.patch == str(fact.get("patch", "")) else 0.0


static func _add(fact: String, asks: String, needs: Array, takes: Array, check: Callable) -> void:
	var made: Fact = Fact.new()
	made.asks = asks
	made.needs = PackedStringArray(needs)
	made.takes = PackedStringArray(takes)
	made.check = check
	_table[fact] = made


# --- asking ---


## How far along a fact is on a song, 0 to 1; 1 is true. An unknown fact is
## never true.
static func progress(song: Song, fact: Dictionary, playing: bool = false) -> float:
	var known: Fact = table().get(str(fact.get("fact", "")))
	if known == null or song == null:
		return 0.0
	var result: float = known.check.call(song, fact, playing)
	return clampf(result, 0.0, 1.0)


## Whether a fact is true of a song.
static func holds(song: Song, fact: Dictionary, playing: bool = false) -> bool:
	return progress(song, fact, playing) >= 1.0


## What is wrong with a fact as written: no such fact, an argument missing or
## unknown, a track the song does not have. Empty if it is fine.
static func problems(fact: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var fact_name: String = str(fact.get("fact", ""))
	var known: Fact = table().get(fact_name)
	if known == null:
		found.append('there is no fact "%s"' % fact_name)
		return found
	for needed: String in known.needs:
		if not fact.has(needed):
			found.append('%s needs "%s"' % [fact_name, needed])
	for given: String in fact:
		if given != "fact" and not given in known.needs and not given in known.takes:
			found.append('%s takes no "%s"' % [fact_name, given])
	for id: String in _ids(fact):
		if id != DRUMS and not _has_track(id):
			found.append('%s: there is no track "%s"' % [fact_name, id])
	for step: Variant in _numbers(fact.get("steps", [])):
		if fact_name == "note_at":
			continue
		if int(step) < 0 or int(step) >= Song.STEPS_PER_BAR:
			found.append("%s: step %d is not a step of a bar (0 to 15)" % [fact_name, int(step)])
	return found


## How many notes there are beyond what a fact asks for, on the tracks it
## names: a fifth kick beside the four on the floor. 0 for a fact that asks
## for nothing exact, and while the fact is not true.
static func spare(song: Song, fact: Dictionary) -> int:
	if str(fact.get("fact", "")) != "hits_on" or not holds(song, fact):
		return 0
	var steps: Array = _numbers(fact.get("steps", []))
	var asked: Dictionary[int, bool] = {}
	for step: Variant in steps:
		asked[int(step)] = true
	var extra: int = 0
	for track: Track in _tracks(song, fact):
		for note: Note in track.notes:
			if note.step < track.length and not asked.has(note.step % Song.STEPS_PER_BAR):
				extra += 1
	return extra


## What a fact is about, as readings (see `reading`): a change to one of
## them is somebody working on that fact, whether or not it got nearer.
static func about(fact: Dictionary) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	match str(fact.get("fact", "")):
		"tempo_between":
			found.append("tempo")
		"scale_is":
			found.append("key")
		"chords_change", "chords_are":
			found.append_array(["chords", "key"])
		"patch_is":
			found.append("sound:%s" % fact.get("track", ""))
		"param_between":
			if fact.has("track"):
				found.append_array(["sound:%s" % fact["track"], "level:%s" % fact["track"]])
			else:
				found.append(str(fact.get("param", "")))
		"roots_under_chords":
			found.append("chords")
	for id: String in _ids(fact):
		var ids: PackedStringArray = PackedStringArray([id])
		if id == DRUMS:
			if _drum_ids.is_empty():
				var song: Song = Song.new()
				for index: int in song.drum_tracks():
					_drum_ids.append(String(song.tracks[index].id))
			ids = _drum_ids
		for each: String in ids:
			found.append("notes:%s" % each)
			found.append("length:%s" % each)
	return found


## A number that changes when one side of the song changes, for a taste step
## to watch: `tempo`, `swing`, `key`, `chords`, and of a track `sound:bass`
## (its sound: every knob but its place in the mix), `notes:lead`,
## `level:keys` (its place in the mix), `length:kick`. Something unknown reads
## as 0.
static func reading(song: Song, what: String) -> int:
	var pieces: PackedStringArray = what.split(":")
	match pieces[0]:
		"tempo":
			return hash(snappedf(song.tempo, 0.01))
		"swing":
			return hash(snappedf(song.swing, 0.001))
		"key":
			return hash([song.key.root, song.key.scale])
		"chords":
			return hash(song.progression.chords)
	var track: Track = song.track(StringName(pieces[1])) if pieces.size() > 1 else null
	return _track_reading(track, pieces[0]) if track != null else 0


## Every reading of the song's own tracks at once, by name: to see what a
## change was about, by comparing with the ones taken before it.
static func readings(song: Song) -> Dictionary[String, int]:
	var found: Dictionary[String, int] = {}
	for what: String in ["tempo", "swing", "key", "chords"]:
		found[what] = reading(song, what)
	for index: int in song.set_tracks():
		var track: Track = song.tracks[index]
		for side: String in TRACK_READINGS:
			found["%s:%s" % [side, track.id]] = _track_reading(track, side)
	return found


static func _track_reading(track: Track, side: String) -> int:
	match side:
		"sound":
			var sound: Array = [track.patch]
			for knob: String in track.params:
				if not knob in MIX_KNOBS:
					sound.append(track.params[knob])
			return hash(sound)
		"notes":
			var notes: PackedInt32Array = PackedInt32Array()
			for note: Note in track.notes:
				notes.append_array(PackedInt32Array(note.to_array()))
			return hash(notes)
		"level":
			var mix: Array = []
			for knob: String in MIX_KNOBS:
				mix.append(track.params.get(knob, 0.0))
			return hash(mix)
		"length":
			return hash(track.length)
		"colour":
			# The colour of the chords a part plays (`ChordPart.colour`): plain,
			# warm, lush, floaty. 0 for a track that follows no chords.
			return hash(String(track.chord_part.colour)) if track.chord_part != null else 0
	return 0


## What is wrong with something to watch, as written. Empty if it is fine.
static func reading_problems(what: String) -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	var pieces: PackedStringArray = what.split(":")
	if not pieces[0] in READINGS:
		found.append('nothing can watch "%s"' % what)
	elif pieces[0] in TRACK_READINGS:
		if pieces.size() != 2 or not _has_track(pieces[1]):
			found.append('"%s" wants a track: %s:bass' % [what, pieces[0]])
	return found


# --- the facts ---


static func _playing(_song: Song, _fact: Dictionary, playing: bool) -> float:
	return 1.0 if playing else 0.0


static func _tempo_between(song: Song, fact: Dictionary, _playing: bool) -> float:
	return _within(song.tempo, fact)


## A knob by its name in the engine: the song's (`swing`, `tempo`, or one of
## its parameters), or a track's if `track` is given (`duck` of the bass).
static func _param_between(song: Song, fact: Dictionary, _playing: bool) -> float:
	var param: String = str(fact.get("param", ""))
	if fact.has("track"):
		var track: Track = song.track(StringName(str(fact["track"])))
		if track == null or not track.params.has(param):
			return 0.0
		return _within(track.params[param], fact)
	match param:
		"tempo":
			return _within(song.tempo, fact)
		"swing":
			return _within(song.swing, fact)
	return _within(song.params[param], fact) if song.params.has(param) else 0.0


static func _scale_is(song: Song, fact: Dictionary, _playing: bool) -> float:
	var scales: Variant = fact.get("scales", [])
	return 1.0 if scales is Array and song.key.scale in (scales as Array) else 0.0


## Every step asked for, in every bar the tracks play: how many of them have
## a note on one of the tracks.
static func _hits_on(song: Song, fact: Dictionary, _playing: bool) -> float:
	var tracks: Array[Track] = _tracks(song, fact)
	var steps: Array = _numbers(fact.get("steps", []))
	var bars: int = _bars(tracks)
	if tracks.is_empty() or steps.is_empty():
		return 0.0
	var there: int = 0
	for bar: int in bars:
		for step: Variant in steps:
			if _any_starts(tracks, bar * Song.STEPS_PER_BAR + int(step)):
				there += 1
	return float(there) / float(bars * steps.size())


static func _loop_bars(song: Song, fact: Dictionary, _playing: bool) -> float:
	var playing: Array[Track] = []
	for track: Track in _tracks(song, fact):
		if _plays(track):
			playing.append(track)
	if playing.is_empty():
		return 0.0
	return 1.0 if _bars(playing) >= int(fact.get("at_least", 2)) else 0.0


## A bar after the first that is not a copy of it, and still mostly it: at
## least half of the first bar's hits are there too. (A bar that only has
## the first hits put in so far is not a variation yet.)
static func _bars_vary(song: Song, fact: Dictionary, _playing: bool) -> float:
	var tracks: Array[Track] = _tracks(song, fact)
	var first: Dictionary[int, bool] = _bar_hits(tracks, 0)
	if first.is_empty():
		return 0.0
	for bar: int in range(1, _bars(tracks)):
		var later: Dictionary[int, bool] = _bar_hits(tracks, bar)
		var shared: int = 0
		for cell: int in first:
			if later.has(cell):
				shared += 1
		var same: bool = shared == first.size() and later.size() == first.size()
		if not same and shared * 2 >= first.size():
			return 1.0
	return 0.0


static func _chords_change(song: Song, fact: Dictionary, _playing: bool) -> float:
	var chords: PackedInt32Array = song.progression.chords
	var different: Dictionary[int, bool] = {}
	for degree: int in chords:
		different[degree] = true
	var enough: bool = (
		chords.size() >= int(fact.get("bars", 2))
		and different.size() >= int(fact.get("different", 2))
	)
	return 1.0 if enough else 0.0


## Of the bars of the loop, how many each of the tracks starts a note in.
static func _plays_every_bar(song: Song, fact: Dictionary, _playing: bool) -> float:
	return _each_bar(
		song, fact, func(_bar: int, notes: Array[Note]) -> bool: return notes.size() > 0
	)


static func _roots_under_chords(song: Song, fact: Dictionary, _playing: bool) -> float:
	var chords: Progression = song.progression
	var has_root: Callable = func(bar: int, notes: Array[Note]) -> bool:
		var root: int = posmod(Chord.new(song.key, chords.at(bar)).root(), SongKey.NOTES_PER_OCTAVE)
		for note: Note in notes:
			if posmod(note.pitch, SongKey.NOTES_PER_OCTAVE) == root:
				return true
		return false
	return _each_bar(song, fact, has_root)


static func _chords_every_bar(song: Song, fact: Dictionary, _playing: bool) -> float:
	var wanted: int = int(fact.get("notes", 3))
	var stacked: Callable = func(_bar: int, notes: Array[Note]) -> bool:
		var pitches: Dictionary[int, bool] = {}
		for note: Note in notes:
			pitches[note.pitch] = true
		return pitches.size() >= wanted
	return _each_bar(song, fact, stacked)


static func _notes_at_least(song: Song, fact: Dictionary, _playing: bool) -> float:
	var count: int = 0
	var pitches: Dictionary[int, bool] = {}
	for track: Track in _tracks(song, fact):
		for note: Note in track.notes:
			if note.step < track.length:
				count += 1
				pitches[note.pitch] = true
	var wanted: int = maxi(int(fact.get("count", 1)), 1)
	if pitches.size() < int(fact.get("different", 1)):
		return minf(float(count) / float(wanted), 0.9)
	return float(count) / float(wanted)


# --- inside ---


static func _within(value: float, fact: Dictionary) -> float:
	var low: float = float(fact.get("min", -INF))
	var high: float = float(fact.get("max", INF))
	return 1.0 if value >= low - 0.0001 and value <= high + 0.0001 else 0.0


## The ids a fact names: `tracks` (a list, or one id), or `track`.
static func _ids(fact: Dictionary) -> PackedStringArray:
	var ids: PackedStringArray = PackedStringArray()
	var named: Variant = fact.get("tracks", fact.get("track", []))
	if named is Array:
		for id: Variant in named as Array:
			ids.append(str(id))
	elif named is String:
		ids.append(named as String)
	return ids


## The tracks a fact names, of the song's own set; `drums` is its eight.
static func _tracks(song: Song, fact: Dictionary) -> Array[Track]:
	var found: Array[Track] = []
	for id: String in _ids(fact):
		if id == DRUMS:
			for index: int in song.drum_tracks():
				found.append(song.tracks[index])
		elif song.track(StringName(id)) != null:
			found.append(song.track(StringName(id)))
	return found


static func _has_track(id: String) -> bool:
	for entry: Dictionary in Song.layout():
		if str(entry.get("id", "")) == id:
			return true
	return false


static func _numbers(value: Variant) -> Array:
	return value as Array if value is Array else []


## Whether a track has anything to play in its loop.
static func _plays(track: Track) -> bool:
	for note: Note in track.notes:
		if note.step < track.length:
			return true
	return false


## How many bars the tracks play before they are back where they began: the
## longest of the ones with notes (at least one bar).
static func _bars(tracks: Array[Track]) -> int:
	var longest: int = Song.STEPS_PER_BAR
	for track: Track in tracks:
		if _plays(track):
			longest = maxi(longest, track.length)
	return ceili(longest / float(Song.STEPS_PER_BAR))


## Whether one of the tracks starts a note on a step of the loop, each going
## round its own length.
static func _any_starts(tracks: Array[Track], step: int) -> bool:
	for track: Track in tracks:
		if track.length > 0 and not track.notes_at(step % track.length).is_empty():
			return true
	return false


## The hits of one bar of the tracks, as cells (which track, which step of
## the bar).
static func _bar_hits(tracks: Array[Track], bar: int) -> Dictionary[int, bool]:
	var cells: Dictionary[int, bool] = {}
	for index: int in tracks.size():
		var track: Track = tracks[index]
		if track.length <= 0:
			continue
		for step: int in Song.STEPS_PER_BAR:
			var at: int = (bar * Song.STEPS_PER_BAR + step) % track.length
			if not track.notes_at(at).is_empty():
				cells[index * Song.STEPS_PER_BAR + step] = true
	return cells


## Of the bars of the song's loop (as long as its chords, or as the tracks
## asked about if they are longer), the share in which `good` says yes to the
## notes the tracks start there.
static func _each_bar(song: Song, fact: Dictionary, good: Callable) -> float:
	var tracks: Array[Track] = _tracks(song, fact)
	if tracks.is_empty():
		return 0.0
	var bars: int = maxi(_bars(tracks), song.progression.size())
	var fine: int = 0
	for bar: int in bars:
		var notes: Array[Note] = []
		for track: Track in tracks:
			if track.length <= 0:
				continue
			for step: int in Song.STEPS_PER_BAR:
				notes.append_array(track.notes_at((bar * Song.STEPS_PER_BAR + step) % track.length))
		if good.call(bar, notes):
			fine += 1
	return float(fine) / float(bars)
