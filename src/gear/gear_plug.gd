class_name GearPlug
extends RefCounted
## Where an easy machine's notes go (iteration 15, package B): the real
## instrument it is plugged into, a synthesizer or a drum machine, and what
## it last sent down the cable. The easy machines are inputs, like a MIDI
## controller: what they play is written into that instrument's tracks, as
## plain notes, over what is there (`send`), and is the instrument's from
## then on. Nothing writes it again by itself: the chords changed on the
## laptop leave it as it is, and the easy machine used again writes over it.
##
## This is the one place an easy machine learns which instrument that is:
## the studio plugs each into its usual one (the Lug into SYNTH 1, the Chord
## Bar into SYNTH 2, the Crank into SYNTH 3, the Bop Pot into the drum
## machine), and package E's cable plugs it into another (`instrument`), with
## nothing else to change. Until something is plugged in (an easy machine
## made alone) it writes the tracks of its usual ids.
##
## What it sent is kept (the notes, over which chords and in which key), to
## say whether the instrument still plays it (`state`): as sent, as sent but
## over chords that have changed since, or changed (a note moved on the
## synthesizer, a cartridge poured into it). The easy machine's face says
## so; nothing is done about it but by the player.

## Something else was plugged in.
signal replugged

## What `state` says.
## Nothing sent into the instrument's tracks in this section of this song.
const NOTHING: int = 0
## The tracks play what it sent, over the chords it sent it over.
const SENT: int = 1
## The tracks play what it sent, but the chords (or the key) have changed
## since: the easy machine used again writes over them on the new ones.
const OLD_CHORDS: int = 2
## The tracks play something else now: changed on the instrument, or
## written there some other way.
const CHANGED: int = 3

## The song player it writes into: the easy machine's.
var music: SongPlayer
## The real instrument it is plugged into, or null: then the usual tracks.
var instrument: Instrument = null:
	set(into):
		instrument = into
		forget()
		replugged.emit()
## The tracks it writes when nothing is plugged in, by id (`bass`, or the
## eight drums).
var usual: Array[StringName] = []

## What was sent: the section, the chords and key, and the notes of every
## track as they stood after it.
var _section: int = -1
var _chords: PackedInt32Array = PackedInt32Array()
var _key: Array = []
var _notes: Dictionary[int, int] = {}
var _state: int = NOTHING
## What `_state` was worked out for: the song's revision and section, and
## the chords (which a section shown changes without a revision).
var _seen: Array = []


func _init(plays: SongPlayer, usual_ids: Array[StringName]) -> void:
	music = plays
	usual = usual_ids
	music.song_loaded.connect(forget)


## The tracks it writes, as indices into the song's: the instrument's own
## (a synthesizer's one track, a drum machine's eight).
func tracks() -> Array[int]:
	if instrument != null:
		return instrument.wipes()
	var found: Array[int] = []
	for id: StringName in usual:
		var index: int = music.song.track_index(id)
		if index >= 0:
			found.append(index)
	return found


## The first of them: a synthesizer's track.
func track() -> int:
	var found: Array[int] = tracks()
	return found[0] if not found.is_empty() else -1


## What it is plugged into, as the instrument is called: SYNTH 1, DRUM
## MACHINE, or the track's title with nothing plugged in.
func title() -> String:
	if instrument is SynthKeyboard:
		return (instrument as SynthKeyboard).called()
	if instrument is DrumMachine:
		return "DRUM MACHINE"
	var at: int = track()
	return music.song.tracks[at].title if at >= 0 else ""


## Write notes over its track, as `SongPlayer.write_notes` does (all of it,
## or only `bars`), and keep what it sent.
func send(notes: Array[Note], steps: int, bars: PackedInt32Array = PackedInt32Array()) -> void:
	var at: int = track()
	if at < 0:
		return
	music.write_notes(at, notes, steps, bars)
	sent()


## What its tracks play now is what the easy machine sent, over the chords
## as they are: after it wrote into them some other way (a pad recorded, a
## beat of the crank, the pot's grooves).
func sent() -> void:
	_section = music.song.section
	_chords = music.song.progression.chords.duplicate()
	_key = [music.song.key.root, music.song.key.scale]
	_notes.clear()
	for at: int in tracks():
		_notes[at] = _hash(at)
	_seen = []


## Forget what was sent: a song loaded, another instrument plugged in.
func forget() -> void:
	_section = -1
	_notes.clear()
	_seen = []


## Whether the instrument still plays what was sent: `NOTHING`, `SENT`,
## `OLD_CHORDS` or `CHANGED`. Worked out again only when the song has
## changed since it was last asked.
func state() -> int:
	var now: Array = [music.revision, music.song.section, music.song.progression.chords]
	if now != _seen:
		_seen = now
		_state = _work_out()
	return _state


# --- inside ---


func _work_out() -> int:
	if _section < 0 or _section != music.song.section:
		return NOTHING
	for at: int in tracks():
		if _notes.get(at, -1) != _hash(at):
			return CHANGED
	var key: Array = [music.song.key.root, music.song.key.scale]
	if music.song.progression.chords != _chords or key != _key:
		return OLD_CHORDS
	return SENT


## Everything a track plays, as one number: its notes and its length.
func _hash(at: int) -> int:
	var item: Track = music.song.tracks[at]
	var fields: PackedInt32Array = PackedInt32Array([item.length])
	for note: Note in item.notes:
		fields.append_array(PackedInt32Array(note.to_array()))
	return hash(fields)
