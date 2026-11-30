class_name StudioSynths
extends RefCounted
## The studio's synthesizers (iteration 15, packages A and D2): their names,
## and their lines in the god mode panel. Since iteration 18's package B
## they are the `synth` pieces of the studio's file (made by `StudioGear`,
## SYNTH N the Nth in the file, up to six, the tracks dealt by
## `StudioFacts`); the static line-up they were made from went.
##
## A synthesizer has no fixed role (its sound makes it a bass, keys or a
## lead): each plays one synth track of the studio's song, is named on its
## body, and stands along the window facing the glass. SYNTH 1, 2 and 3 start
## on the song's bass, keys and lead, in a row from left to right as the easy
## machines that write those tracks stand behind the sofa (the Lug, the Chord
## Bar, the Crank), each across the room from its own; SYNTH 4 stands right
## of SYNTH 3, in the corner by the YOURS bay, on `keys_3`: a synth track of
## the third set, which the studio's engine hears (the side of the stage it
## hears is the first and third sets'), and which the stage's second keyboard
## of the side heard plays, so a song made with it plays its fourth part
## there. Its gold is the engine's colour of that track.
##
## The rest of the game knows a synthesizer by its track alone: the studio's
## song player is told which tracks its instruments play
## (`SongPlayer.placed`), and the laptop, FROM A LOOP, the guided recipes and
## the god mode panel take the song's tracks from it (`SongTracks`). So a
## fifth is a piece more in the studio's file.
##
## The Nth is SYNTH N on its body and its screen (its piece's `label` in its
## place, if it has one: iteration 18's package C), `studio_synth_N` to the
## tools, `synth_N` to the guided recipes and the dev scenes (`Studio`'s
## variables `synth_1` to `synth_4`; past those, `studio.get("synth_5")`):
## named by `StudioFacts`. A seventh stands dark (`DarkGear`) and is none of
## these lines.

## How the guided recipes and the dev scenes name the Nth.
const RECIPE_NAME: String = "synth_%d"
## The most synthesizers a studio plays (the synth tracks its engine hears).
const MOST: int = 6

var studio: Studio
## The synthesizers that play, in the file's order.
var made: Array[SynthKeyboard] = []


func _init(of: Studio, synths: Array[SynthKeyboard]) -> void:
	studio = of
	made = synths


## Which synthesizer a recipe's name for gear is (`synth_2` is 1), or -1.
static func index_of(name: String) -> int:
	if not name.begins_with(RECIPE_NAME.trim_suffix("%d")):
		return -1
	var number: String = name.trim_prefix(RECIPE_NAME.trim_suffix("%d"))
	if not number.is_valid_int():
		return -1
	var at: int = number.to_int() - 1
	return at if at >= 0 and at < MOST else -1


## The recipes' names of every synthesizer a studio may have, in order:
## `synth_1` to `synth_6` (a studio without one has nothing by that name).
static func recipe_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for index: int in MOST:
		names.append(RECIPE_NAME % (index + 1))
	return names


# --- the god mode panel ---


## In the god mode panel (`GodBook`), on its MUSIC page, folded: the studio's
## real instruments (iteration 15, package A): what each synthesizer plays,
## every loop made so many bars at once (each real instrument's LENGTH), and
## every one's REC at once; every piano roll's HEAR and its clipboard
## (package C); the SOUNDS page's two lines (package D).
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	var which: String = "SYNTH 1 to %d" % made.size() if made.size() > 1 else "SYNTH 1"
	if made.is_empty():
		which = "No synthesizer in this studio:"
	var drums: int = studio.all(StudioFacts.DRUMS).size()
	book.section(
		"The studio's synthesizers",
		true,
		(
			"%s and the %s, each on its own tracks of the studio's song."
			% [which, "drum machines" if drums > 1 else "drum machine"]
		)
	)
	for index: int in made.size():
		var placed: StudioFacts.Placed = studio.gear.facts_of(made[index])
		var number: int = placed.number if placed != null else index + 1
		var id: StringName = StringName("studio.synth_%d" % number)
		book.info(id, made[index].called(), _synth_says.bind(index))
	var bars: PackedStringArray = PackedStringArray()
	for count: int in range(1, Song.MAX_BARS + 1):
		bars.append("%d BAR%s" % [count, "" if count == 1 else "S"])
	book.choice(&"studio.bars", "Every loop", bars, _loop_bars, _every_loop).stays().said(
		"LENGTH on every synthesizer and drum machine at once: new bars repeat."
	)
	book.switch(&"studio.rec", "REC on every one", _all_armed, _arm_all).back_to(false).said(
		"Each one's own REC, all at once: what is played on any of them is written."
	)
	# Iteration 16, package E: a knob turned with REC on is recorded too.
	book.switch(&"studio.rec.knobs", "REC records knobs", _knobs_record, _record_knobs).said(
		"A knob turned while the loop plays with REC on is written into the section and plays back."
	)
	book.info(&"studio.rec.moved", "Knobs that move here", _moved_says)
	# Package C: the piano roll on every synthesizer (N at one, or a click
	# on its screen).
	book.switch(&"studio.roll.hear", "Piano roll: notes heard", _roll_hears, _hear_roll).said(
		"Every synthesizer's piano roll sounds a note as it is drawn, clicked or moved (HEAR)."
	)
	book.info(&"studio.roll.clip", "Piano roll: copied", _roll_clip)
	# Package D: the same screen's SOUNDS page (M) and SHAPE page (I).
	SoundsGod.entries(book)


## What a synthesizer plays, for the god mode panel: its track, its sound,
## how many bars.
func _synth_says(index: int) -> String:
	var synth: SynthKeyboard = made[index]
	var track: Track = studio.music.song.tracks[synth.track]
	var sound: String = track.patch if not track.patch.is_empty() else "no name"
	return "%s, %s, %d bars" % [track.title.to_lower(), sound, synth.writer.pager.bars()]


func _knobs_record() -> bool:
	return SongPlayer.records_knobs


func _record_knobs(on: bool) -> void:
	SongPlayer.records_knobs = on


## The knobs the studio song's section shown moves over time (its lanes and
## what was recorded), for the god mode panel: "LOOP: BASS CUTOFF, KICK
## DECAY".
func _moved_says() -> String:
	var music: SongPlayer = studio.music
	var here: Section = music.song.sections[music.song.section]
	var names: PackedStringArray = PackedStringArray()
	for pair: Array in KnobLanes.moved(here.changes):
		var track: int = pair[0]
		var whose: String = "MASTER" if track < 0 else music.song.tracks[track].title
		names.append("%s %s" % [whose, KnobLanes.label_of(music, track, pair[1])])
	var moved: String = ", ".join(names) if not names.is_empty() else "nothing"
	return "%s: %s" % [here.name, moved.to_lower()]


func _roll_hears() -> bool:
	return PianoRoll.hears


func _hear_roll(on: bool) -> void:
	PianoRoll.hears = on


## What the piano rolls' clipboard holds (the same on every synthesizer).
func _roll_clip() -> String:
	var held: String = RollClipboard.says()
	return held.to_lower() if not held.is_empty() else "nothing"


## The real instruments: the synthesizers and the drum machines.
func _real() -> Array[Instrument]:
	var real: Array[Instrument] = []
	real.append_array(made)
	for drums: Variant in studio.all(StudioFacts.DRUMS):
		real.append(drums as Instrument)
	return real


func _loop_bars() -> int:
	return studio.music.song.bars() - 1


func _every_loop(index: int) -> void:
	for synth: SynthKeyboard in made:
		synth.writer.pager.choose_length(index + 1)
	for drums: Variant in studio.all(StudioFacts.DRUMS):
		(drums as DrumMachine).pager.choose_length(index + 1)


func _all_armed() -> bool:
	for instrument: Instrument in _real():
		var tracks: Array[int] = instrument.wipes()
		if not tracks.all(func(track: int) -> bool: return studio.music.armed.has(track)):
			return false
	return true


func _arm_all(on: bool) -> void:
	for instrument: Instrument in _real():
		studio.music.arm(instrument.wipes(), on)
