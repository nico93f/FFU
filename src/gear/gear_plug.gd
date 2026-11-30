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
##
## The cable (iteration 15, package E: `GearCable`) is what plugs it in and
## pulls it out. Pulled out (`pull_out`), it is `loose`: it writes nowhere
## (`send` and `sent` do nothing), its machine takes no press (`refuses`,
## which the machine hands its `Instrument.refuses`) and says so, and
## `instrument` is still the one it was last in, so that whatever reads its
## track goes on reading something. Plugged in again (`plug_into`) into the
## same one, what it sent there is still known.
##
## Since iteration 15's package F it keeps every note it sent, per section
## (`PlugSent`), so that each note its instrument plays can be told as sent
## or changed there by hand (`by_hand`: orange on the machine's screen), and
## what each press replaced (`PlugTakeBack`), so that TAKE BACK puts it back
## (`take_back`). A machine says a press begins with `writing` and ends with
## `send` or `sent`.

## Something else was plugged in, or the cable was pulled out or put back.
signal replugged
## It wrote into its instrument: notes went down the cable.
signal wrote
## A press on its machine was refused: its cable is plugged into nothing.
signal refused
## A press was taken back (TAKE BACK): what it replaced is back.
signal took_back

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
## Its cable is plugged into nothing: it writes nowhere.
const LOOSE: int = 4
## The keys an easy machine whose cable is out still takes: leaving it, and
## looking up at the room.
const STILL_TAKEN: Array[StringName] = [Controls.INTERACT, Controls.CANCEL, Controls.GEAR_VIEW]

## The song player it writes into: the easy machine's.
var music: SongPlayer
## The real instrument it is plugged into, or null: then the usual tracks.
## While `loose`, the one it was last plugged into.
var instrument: Instrument = null:
	set(into):
		instrument = into
		forget()
		replugged.emit()
## Its cable is plugged into nothing (`pull_out`): it writes nowhere.
var loose: bool = false
## The tracks it writes when nothing is plugged in, by id (`bass`, or the
## eight drums).
var usual: Array[StringName] = []
## Whether what it writes knows nothing of the chords (the drums): it is
## never `OLD_CHORDS`.
var chordless: bool = false
## What it sent, per section and per note.
var memory: PlugSent = PlugSent.new()
## What each press replaced: TAKE BACK.
var history: PlugTakeBack = PlugTakeBack.new()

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
## MACHINE (DRUM MACHINE 2 where there are two), or the track's title with
## nothing plugged in.
func title() -> String:
	if instrument is SynthKeyboard:
		return (instrument as SynthKeyboard).called()
	if instrument is DrumMachine:
		var drums: DrumMachine = instrument as DrumMachine
		return drums.title if not drums.title.is_empty() else "DRUM MACHINE"
	var at: int = track()
	return music.song.tracks[at].title if at >= 0 else ""


## What it is plugged into, for its machine's plate: as `title`, or NOTHING
## while its cable is out.
func into() -> String:
	return "NOTHING" if loose else title()


## Its cable goes into that instrument (iteration 15, package E). Into the
## one it was last in, what it sent there is still known; into another, it
## starts afresh.
func plug_into(into_this: Instrument) -> void:
	var same: bool = into_this == instrument
	loose = false
	_seen = []
	if same:
		replugged.emit()
	else:
		instrument = into_this


## Its cable comes out: from now on it writes nowhere, until `plug_into`.
func pull_out() -> void:
	if loose:
		return
	loose = true
	_seen = []
	replugged.emit()


## Whether its machine refuses an input event (`Instrument.refuses`, bound
## to the machine): while its cable is out, every press of a part, every
## turn of the wheel on one and every key but leaving and looking up, and it
## says so (`refused`). Letting go, the pointer moving and Shift are taken
## as ever.
func refuses(event: InputEvent, gear: Instrument) -> bool:
	if not loose or not event.is_pressed():
		return false
	var button: InputEventMouseButton = event as InputEventMouseButton
	if button != null:
		if gear.part_at(button.position) == null:
			return false
	elif event is InputEventKey or event is InputEventAction:
		for kept: StringName in STILL_TAKEN:
			if event.is_action(kept):
				return false
		var key: InputEventKey = event as InputEventKey
		if key != null and key.physical_keycode in [KEY_SHIFT, KEY_CTRL, KEY_ALT]:
			return false
	else:
		return false
	if not event.is_echo():
		refused.emit()
	return true


## A press of its machine begins that is about to write into its tracks (or
## some of them): what it replaces is kept for TAKE BACK. `gesture` makes
## several writes one (the Crank's beats while it is turned); `memo` is
## what the machine wants back if the press is taken back. Nothing while its
## cable is out.
func writing(gesture: StringName = &"", memo: Variant = null) -> void:
	if not loose:
		history.open(music.song, tracks(), memory, gesture, memo)


## Write notes over its track, as `SongPlayer.write_notes` does (all of it,
## or only `bars`), and keep what it sent. Nothing while its cable is out.
func send(
	notes: Array[Note],
	steps: int,
	bars: PackedInt32Array = PackedInt32Array(),
	gesture: StringName = &""
) -> void:
	var at: int = track()
	if at < 0 or loose:
		return
	writing(gesture)
	music.write_notes(at, notes, steps, bars)
	sent()


## What its tracks play now (or those of `only`) is what the easy machine
## sent, over the chords as they are: after it wrote into them some other
## way (a pad recorded, a beat of the crank, the pot's grooves). A light
## goes down the cable.
func sent(only: Array[int] = []) -> void:
	if loose:
		history.drop()
		return
	memory.keep(music.song, only if not only.is_empty() else tracks())
	history.close(music.song)
	_seen = []
	wrote.emit()


## A light goes down the cable, and nothing else: the Bop Pot's change on
## its way to the next bar line, sent now (`sent` or `done` when it lands).
func pulse() -> void:
	if not loose:
		wrote.emit()


## A press is done that wrote nothing kept here (the Bop Pot's kit or feel
## alone): it can be taken back, and a light goes down the cable.
func done() -> void:
	if loose:
		history.drop()
		return
	history.close(music.song)
	_seen = []
	wrote.emit()


## Whether TAKE BACK would put something back now: the last press in the
## section shown, its tracks still playing what it left.
func can_take_back() -> bool:
	return not loose and history.can(music.song)


## TAKE BACK: what the last press replaced is put back (its notes and
## length, and the sound, chords, swing, tempo and kit if it changed them),
## and what was kept of what had been sent before it. Returns what the
## machine gave to remember with it (`writing`'s `memo`), or null if there
## was nothing to take back.
func take_back() -> Variant:
	if not can_take_back():
		return null
	var made: PlugTakeBack.Write = history.pop(music.song)
	for at: int in made.notes:
		var kept: Array = made.notes[at]
		music.write_notes(at, kept[0], kept[1])
	for at: int in made.sounds:
		_sound_back(at, made.sounds[at])
	var song: Song = music.song
	if made.chords != null:
		music.set_progression(made.chords)
	if not is_equal_approx(song.swing, made.swing):
		music.set_param("swing", made.swing)
	if not is_equal_approx(song.tempo, made.tempo):
		music.set_param("tempo", made.tempo)
	if song.kit != made.kit:
		music.set_kit_label(made.kit)
	if made.sent == null:
		memory.sections.erase(made.section)
	else:
		memory.sections[made.section] = made.sent
	_seen = []
	wrote.emit()
	took_back.emit()
	return made.memo if made.memo != null else true


## Whether a note of its track (in the section shown) is not what it sent
## there: added or changed by hand on the instrument. Orange on every face.
func by_hand(at: int, note: Note) -> bool:
	return memory.by_hand(music.song, at, note)


## The notes it sent into a track (in the section shown) that are no longer
## there: taken away or changed by hand.
func gone(at: int) -> Array[Note]:
	return memory.gone(music.song, at)


## Forget what was sent, and what TAKE BACK could put back: a song loaded,
## another instrument plugged in.
func forget() -> void:
	memory.forget()
	history.forget()
	_seen = []


## Whether the instrument still plays what was sent: `NOTHING`, `SENT`,
## `OLD_CHORDS` or `CHANGED`; `LOOSE` while its cable is out. Worked out
## again only when the song has changed since it was last asked.
func state() -> int:
	if loose:
		return LOOSE
	var now: Array = [music.revision, music.song.section, music.song.progression.chords]
	if now != _seen:
		_seen = now
		_state = _work_out()
	return _state


# --- inside ---


func _work_out() -> int:
	var kept: PlugSent.Kept = memory.shown(music.song)
	if kept == null or kept.hashes.is_empty():
		return NOTHING
	if memory.changed(music.song):
		return CHANGED
	if chordless:
		return SENT
	var key: Array = [music.song.key.root, music.song.key.scale]
	if music.song.progression.chords != kept.chords or key != kept.key:
		return OLD_CHORDS
	return SENT


## A track's sound back as it was: every knob that differs, and its name.
func _sound_back(at: int, was: Array) -> void:
	var item: Track = music.song.tracks[at]
	var knobs: Dictionary = was[1]
	for param: String in knobs:
		if not is_equal_approx(item.params.get(param, NAN), knobs[param]):
			music.set_param(param, knobs[param], at)
	for param: String in item.params.keys():
		if not knobs.has(param) and param != "mute":
			music.set_param(param, music.param_info(param, at).get("default", 0.0), at)
	var named: Patch = Patch.new()
	named.name = was[0]
	named.kind = item.kind
	music.apply_patch(at, named)
