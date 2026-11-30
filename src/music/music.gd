# gdlint: disable=max-public-methods, max-file-lines
# (The whole game plays, edits and reads the music through this one node, so
# it has more public functions, and lines, than the linter likes in a class.
# What can live on its own does: `Handovers`, `Param`, `Song`.)
class_name SongPlayer
extends Node
## Autoload (`Music`, the party's song; the studio has another, `Studio.music`).
## The one place the rest of the game talks to the music.
##
## It owns the song (the data), has the Rust engine play it, and publishes what
## the song is doing right now. Anything that reacts to the music reads these
## values each frame. Anything that plays or edits (a panel, an instrument
## lying in the room) calls the functions here: play a note, release a note,
## edit the song, turn a parameter, load, save. Nothing else touches the
## engine. A synthesizer's piano roll changes many notes at once
## (`change_notes`: iteration 15, package C).
##
## What is published here is what is being heard. The engine reports sound a
## little before it reaches the speakers, so its reports are held back by the
## output delay before they are published.
##
## Tracks are numbers here, in the engine's order: the eight drums and then
## the bass, the keys and the lead. Do not write the numbers down:
## `song.track_index` turns an id such as `&"keys"` into one, and
## `song.tracks` lists whatever the engine has. Parameters are the engine's
## own, by name and in its units; `describe()` lists them.
##
## Each track loops a pattern of its own length (`set_track_length`). A group
## of tracks can be handed a whole new pattern and sound to take over on a
## bar line, exactly (`hand_over`); `song` changes when that is heard. Another
## stream can be made to play to this one's clock (`lead`). See
## docs/specs/05-cartridges.md, "As built by package A".
##
## The song has a chord progression (`set_progression`, `set_chord`), a
## chord a bar as degrees of its key: what the easy machines write over.
## They write plain notes into a track, over what is there
## (`write_notes`), and nothing writes them again when the chords change
## (iteration 15, package B: until then a track could carry a chord part
## that was written again whenever they did). See
## docs/specs/19-real-instruments-easy-inputs.md, "As built by package B".
##
## Only where somebody listens does an engine play (package I of the same
## file). A player whose room nobody can hear rests (`resting`): its engine
## is not rendered at all, and what it publishes comes from the clock and the
## song's notes (`SongRest`), so that what follows it keeps moving; woken,
## its engine is moved on to where the song would be by now. And a player
## can play another's song through that one's engine (`share`): the studio,
## given the party's song, rests its own engine and is the party's until
## something is changed in it (`own`).
##
## A song can be sections played in order (`Song.sections`,
## `Song.arrangement`; see docs/specs/11-song-structure.md, "As built by
## package A"). The engine plays every section's patterns, mutes and changes
## over time exactly where they fall; this publishes where the song is (the
## entry of the arrangement, `song.section`, `section_bar`, `song_bar`) and
## keeps `song.section` on the section heard, so that whatever edits the
## song's tracks edits the section playing (or, while stopped, the one
## chosen: `choose_section`). At its end the song goes round from its top,
## or with `goes_round` off ends (`song_ended`). It can jump to an entry
## (`jump_to`), or hold the one playing (`holds_section`).

## The playhead reached a new step, as heard.
signal step_started(step: int)
## A different song is playing: everything about it may have changed.
signal song_loaded
## Something in the song changed: a note, a parameter, the key, or all of it.
signal song_changed
## Something was put right or refused: an unknown parameter, a song file that
## had to be clamped. Also printed, as a line starting "music:".
signal warned(message: String)
## A handover (`hand_over`) has taken over, as heard: `song` now has what it
## brought. `bar` is the bar line it took over on, counted like `bar_count`,
## or -1 if the loop was stopped (or starting).
signal handed_over(id: int, bar: int)
## The song's chords changed: its progression, its key (which moves every
## chord), the section shown, or the whole song. Nothing is written again
## for them: the notes stay as they are.
signal chords_changed
## It began or stopped playing another player's song (`shares`).
signal shared_changed
## A song of sections moved on to an entry of its arrangement, as heard (or,
## while stopped, one was chosen): `song.section` is now `section`, and the
## tracks show its patterns.
signal section_started(entry: int, section: int)
## A song of sections that does not go round (`goes_round`) played its last
## entry, as heard. Unless something loads another song meanwhile (the
## party goes on to the next), the loop is stopped after this.
signal song_ended
## The side of the stage heard changed, as heard (`side_heard`): on the bar
## line a switch landed on (iteration 7, package J).
signal side_switched(side: int)
## Something about the stage's instruments changed: a cartridge in or out,
## a mute, a solo, a level, a filter, a send (`stage_tracks`).
signal stage_changed

## The party starts silent (iteration 7, package J: the party waits for the
## first cartridge): the empty song, playing. `--song=PATH` on the command
## line (`tools/launch.py`'s choice, for showing people) starts it with that
## song of the list instead. A first song that is missing gives the shipped
## techno song.
const SILENT_SONG: String = "res://songs/empty.json"
## Neon coast, a song of the song factory's, read where it is (`SongList`):
## what the game booted into before it started silent.
const DEFAULT_SONG: String = "res://factory/categories/synthwave/songs/neon-coast/song.json"
const FALLBACK_SONG: String = "res://songs/techno.json"
## The command line's option for the party's first song.
const SONG_OPTION: String = "--song="
## A player that rests when still (`rests_when_still`) does so once its
## transport has been stopped and its sound under this (about -80 dB) for
## `STILL_AFTER` seconds.
const STILL_PEAK: float = 0.0001
const STILL_AFTER: float = 0.5
## For `param_info`: the parameters of the whole song, not of one track.
const GLOBAL: int = -1
const SHUT_DOWN_TIMEOUT_MSEC: int = 2000
## The engine's mix peaks near full scale. This leaves some room below it.
const VOLUME_DB: float = -6.0
## `level()` measures each track against the loudest it has been lately. This
## is how long that memory takes to fade by half, in seconds.
const CEILING_HALF_LIFE: float = 8.0
## The least a track is measured against, so that silence is not divided by
## nothing. Far below anything audible.
const CEILING_FLOOR: float = 0.001
## Parameters in this group are played, not written into the song.
const PERFORM_GROUP: String = "perform"
## The stage mixer's strips (`drums1_fader`...): the mixer's, played like
## the laptop's effects and never written into the song either.
const STRIP_GROUP: String = "strip"
const PLAYED_GROUPS: PackedStringArray = [PERFORM_GROUP, STRIP_GROUP]
## The groups of the song's own knobs that are its master (the studio's
## master box, the booth's MASTER page): of the whole song's knobs, the ones
## a hand records (`turn_knob`).
const MASTER_GROUPS: PackedStringArray = ["master", "echo", "reverb", "tape"]
## No knob moving (`moving_knobs`): one empty dictionary, never written to.
const NOTHING: Dictionary = {}
## The track parameter that silences a track.
const MUTE: String = "mute"
## What `set_param` takes no changes over time along for
## (`lanes_follow_knobs`): what cannot change over time.
const FOLLOWS_NOT: PackedStringArray = ["tempo", "swing", "length", MUTE]
## How near a change's value must be to a knob's old value to go with it,
## as a share of the knob's range: the same number (a lane writes the
## song's value as it is, and a file writes both alike), give or take the
## last digits.
const FOLLOW_NEAR: float = 0.0000001
## A recorded note is written a moment after its step has gone by, so the
## pattern does not play it on top of the hand that is still playing it.
const RECORD_MARGIN: float = 0.05
## Steps between two hits of a roll, for each value of the `roll_rate`
## parameter (1/4, 1/8, 1/8T, 1/16, 1/16T, 1/32, 1/32T, 1/64).
const ROLL_SPACINGS: Array[float] = [4.0, 2.0, 4.0 / 3.0, 1.0, 2.0 / 3.0, 0.5, 1.0 / 3.0, 0.25]
## Every song player in the tree is in this group (see `shut_down`).
const PLAYERS: StringName = &"song_players"
## For `hand_over`: the first bar line the engine has not reached yet.
const NEXT_BAR: int = -1
## For `hand_over`: the kit's label, which it may take as well as the song's
## parameters by name.
const KIT_LABEL: String = "kit"


## A note played by hand while recording, on its way into the pattern.
class Take:
	var track: int
	var pitch: int
	var velocity: int
	## The step it will be written on.
	var step: int
	## When the key went down, and when the pattern can take the note, in
	## seconds on the clock `_now` reads.
	var pressed_at: float
	var due_at: float
	## In steps. 0 while the key is still down.
	var length: int = 0
	## The section it was played in.
	var section: int = 0


## A roll that is being held.
class Roll:
	var pitch: int
	var velocity: int
	## How far its hits have been written into the pattern while recording:
	## a place in the pattern in steps, not wrapped at the loop point. NAN
	## while nothing is being recorded.
	var written_to: float = NAN


## Whether REC records knobs turned by hand as well as notes (iteration 16,
## package E: `turn_knob`), on every song player: the god mode panel's
## switch. Off, a knob turned with REC on is turned as with REC off.
static var records_knobs: bool = true

## The song that is playing. Read anything; change it through the functions
## below.
var song: Song = Song.new()
## Index of the track the groovebox is pointed at. Published so that the world
## can mirror it. Setting it wraps round: one past the last track is the first.
var selected: int = 0:
	set(track):
		selected = posmod(track, song.tracks.size())
## Whether the loop is running, as last asked for.
var playing: bool = true
## Record: while this is on and the loop is running, notes played by hand
## (`note_on`, `note_off`, `play_note`) are also written into the pattern, on
## the nearest step and for as long as they were held. They add to what is
## there. Turning it off, or stopping the loop, writes what is still held.
var recording: bool = false:
	set(on):
		recording = on
		if not on:
			_finish_takes([], true)
		_let_go_of_knobs()
## The tracks an instrument's own REC is on for (iteration 15, package A):
## each real instrument (a synthesizer, the drum machine) arms its own
## track or tracks with `arm`, and a note played by hand on one of them is
## written as `recording` writes on every track. `records(track)` is either.
## Not saved; kept by a song loaded (tracks are the engine's, the same in
## every song).
var armed: Dictionary[int, bool] = {}
## The tracks the instruments placed with it play, by index, whether they
## have notes or not: the studio's synthesizers' (iteration 15, package D2)
## and, since iteration 18's package C, its drum machines' too (a second's
## set), which the studio sets (`StudioGear`); none for the party's. With the
## first set and every track with notes, what its song uses (`tracks_used`,
## `synths_used`): what the studio's laptop, ARRANGE's rows, FROM A LOOP and
## the guided recipes work on. (`synthesizers` until then.)
var placed: Array[int] = []

## The song as it is being heard right now: its step, 0 to `song.length - 1`.
## A track shorter than the song is at this step modulo its own length
## (`track_step`).
var step: int = 0
## Which bar of the song `step` is in, from 0.
var bar: int = 0
## How many bar lines have gone by since the loop started: 0 in the first
## bar, and it does not go back at the loop point. `hand_over` counts bars
## this way. Rests at 0 while stopped.
var bar_count: int = 0
var beat_phase: float = 0.0
var bar_phase: float = 0.0
## How open the master filter is, 0 (closed, muffled) to 1 (open).
var filter_open: float = 1.0
## How much the held effect has taken over, 0 to 1.
var fx: float = 0.0
## Whether a knob of the song's sound set to another value takes along the
## changes over time that let go of it, or open up to it, where the song had
## it (`_follow_knob`; iteration 14, package B): so a lane drawn on the
## studio laptop's ARRANGE page goes back to where the song has the knob
## now, after a starting point pressed on the master or a knob turned on an
## instrument. The studio's song player has it on (`StudioLaptop`); the
## party's has not, where the laptop's FILTER sets the song's cutoff every
## frame while it closes.
var lanes_follow_knobs: bool = false
## Whether the step being heard is part of a fill (see `set_fill`).
var filling: bool = false
## How loud the engine's output peaked in the block heard, 0 to 1, after the
## master: for a meter on the gear (the studio's master box). 0 while the
## engine rests.
var output_peak: float = 0.0
## How many frames of the engine's output have been heard, which is what the
## values here are of. 0 until the engine has mixed something: right after
## the game starts, every level and voice count is 0 though the song is
## about to sound.
var frames_heard: int = 0
## The song file it starts with, and the audio bus it plays on. Set before
## it enters the tree; the bus can be changed at any time.
var first_song: String = SILENT_SONG
var bus: StringName = &"Master":
	set(to):
		bus = to
		if _player != null:
			_player.bus = to
## The song player whose song this one plays, through that one's engine,
## or null: see `share`. While it is set this one's own engine rests, what it
## publishes is that one's, and notes played by hand on it sound on that
## one's engine. The first change made here (any edit, the transport, a
## song loaded, a handover) makes the song this one's own, where it is
## (`own`).
var shares: SongPlayer = null
## The song player whose clock this one always plays to, or null: the
## studio's song is always on the party's bar (iteration 7, package H).
## While that one plays and its engine runs, this one's engine follows its
## clock (`follow`): its tempo, its steps and bar lines, joined again every
## time this one's engine wakes; while that one is stopped this one plays
## alone. Its notes, its sounds and whether it plays at all stay its own.
var locked_to: SongPlayer = null
## While on, it keeps a clock of its own though `locked_to` plays: a song of
## sections heard from where it was asked for (its top, a section), which on
## the other's clock would start wherever that one's count put it (an
## engine that follows is at its leader's steps since its top, and takes no
## jump). The studio laptop's ARRANGE page sets it as its PLAY, FROM HERE
## and LOOP IT start the song (iteration 14, package B); stopping puts it
## back on the clock it is locked to.
var plays_alone: bool = false:
	set(on):
		plays_alone = on
		if _stream != null and locked_to != null and shares == null and not resting:
			if _locks_now() != _stream.is_following():
				_lock(_locks_now())
## Counts the changes to the song (every `song_changed`): a player that
## shares this one's song knows by it when its copy is old.
var revision: int = 0
## The `revision` of `shares` when its song was last copied here.
var shared_revision: int = -1
## Whether nobody can hear it: its room's sound is silent (`StudioSound`
## says, for the room the player is not in). It rests meanwhile.
var unheard: bool = false
## Whether it also rests while its transport is stopped and it has gone
## quiet: the studio's song, waiting to be played, renders nothing. A note
## played by hand, or PLAY, wakes it.
var rests_when_still: bool = false
## Whether its engine rests: not rendered at all, while it is `unheard`,
## still (`rests_when_still`), or plays another's song (`shares`). Meanwhile
## it keeps the song's place by the clock and publishes the song as data
## (`SongRest`). Woken, the engine is moved on to where the song would be
## by now (`GrooveboxStream.skip`), and the notes that would be sounding
## there are struck.
var resting: bool = false:
	set(on):
		if on != resting:
			resting = on
			_rest_engine(on)
## Where a song of sections is, as heard: the entry of its arrangement
## (`song.section` is its section), how many steps and bars into the entry,
## and how many from the song's top. A song of one loop is always in entry
## 0, and its places are the loop's. While stopped, the start of the entry.
var entry: int = 0
var section_step: int = 0
var section_bar: int = 0
var song_place: int = 0
var song_bar: int = 0
## A song that does not go round has played to its end (`song_ended`):
## until it starts again.
var ended: bool = false
## Whether a song of sections goes round from its top after its last entry
## (the studio's do), or ends there (the party's will, to go on to the next
## song). A song of one loop always goes round.
var goes_round: bool = true:
	set(on):
		goes_round = on
		if _stream != null:
			_stream.set_ends(not on)
## While on, the entry playing goes round by itself instead of moving on:
## for working on a section, or holding one at a party.
var holds_section: bool = false:
	set(on):
		holds_section = on
		if _stream != null:
			_stream.set_holds(on)
## The stage's instruments (iteration 7, package J), for the DAW: see
## `stage_tracks`. Only the party's has any.
var stage: Stage
## What the laptop's whole-song effects are doing, as heard, by name: see
## `deck()`.
var _deck: Dictionary[StringName, float] = {}
var _deck_names: Array[StringName] = []

var _stream: GrooveboxStream
## Where notes played by hand sound: its own engine, or the one of the
## player whose song it shares.
var _live: GrooveboxStream
var _player: AudioStreamPlayer
var _description: Dictionary = {}
## Parameter descriptions by name: of the whole song, and of each track.
var _globals: Dictionary[String, Dictionary] = {}
var _track_params: Array[Dictionary] = []
var _levels: PackedFloat32Array = PackedFloat32Array()
## How loud each track is as the engine says, whichever side is heard.
var _loudness: PackedFloat32Array = PackedFloat32Array()
## The side of the stage heard (`Track.LEFT`, `Track.RIGHT`), as heard.
var _side: int = Track.RIGHT
var _ceilings: PackedFloat32Array = PackedFloat32Array()
var _notes: PackedInt32Array = PackedInt32Array()
var _voices: PackedInt32Array = PackedInt32Array()
## Where each track reads its wavetable, or -1 (`wave_position`).
var _wave_positions: PackedFloat32Array = PackedFloat32Array()
## What moves each synth track's newest voice (`motion`), every track's in a
## row.
var _motion: PackedFloat32Array = PackedFloat32Array()
## Engine reports waiting to be published, oldest first.
var _reports: Array[Dictionary] = []
## How many frames the engine had made when the song was last loaded: a
## report of a block made before then is of the song before, and says
## nothing of where this one is.
var _loaded_at_frame: int = -1
## When the values above were last published, on the clock `_now` reads.
var _published_at: float = 0.0
## Whether the game is being recorded by Godot's Movie Maker
## (`tools/clip.sh`): then the audio is mixed a frame's worth after each frame
## is drawn, in game time, however long the frame took to make, and nothing
## plays it. `_now` is the game's clock then, and nothing is held back for an
## output device, so the picture keeps step with the sound written beside it.
var _in_movie: bool = not Engine.get_write_movie_path().is_empty()
## Notes being recorded that are not in the pattern yet.
var _takes: Array[Take] = []
## The rolls being held, by track.
var _rolls: Dictionary[int, Roll] = {}
## The tracks that are soloed. While there are any, the others are silent.
var _solo: Dictionary[int, bool] = {}
## Handovers on their way.
var _handovers: Handovers
var _quitting: bool = false
## The step the engine last reported, counted from the transport's start,
## and from the song's top (its section's, in a song of sections): where a
## loop of steps that runs free is (`track_step`).
var _count: int = 0
var _free: int = 0
## While resting: the clock, and the song as data.
var _rest: SongRest = SongRest.new()
## Woken, and the engine has not mixed anything new yet (it has rendered no
## more than `_woke_at` frames): what it reports is from before it rested,
## so the player shared with (`_mirror`) or the clock is published instead.
var _waking: bool = false
var _woke_at: int = 0
var _mirror: SongPlayer = null
## Following another engine for a moment, to take the song where it is.
var _joining: bool = false
## A change made by sharing a song, not by somebody playing.
var _syncing: bool = false
## Who it takes the song from as it wakes (`own`), if anybody, and whether
## it moves the song on by the time it rested.
var _wake_from: SongPlayer = null
var _wake_skips: bool = true
## How long the transport has been stopped and the sound quiet, in seconds.
var _still_for: float = 0.0
## Tracks whose lane, and whether the fill, were held on the engine of the
## player shared with, by this one.
var _lanes_lent: Dictionary[int, bool] = {}
var _fill_lent: bool = false
## Showing another section, which is not an edit.
var _switching: bool = false
## The entry the song starts from when the loop starts, asked for while it
## was stopped (`jump_to`), or -1 for its top.
var _start_entry: int = -1
## Knobs in a hand, and what they record (iteration 16, package E:
## `turn_knob`).
var _knobs: KnobTakes = KnobTakes.new()
## Where the section heard holds each knob its changes move, as worked out
## for the frame `_moved_at` (`moving_knobs`): by track, then parameter.
var _moved: Dictionary[int, Dictionary] = {}
var _moved_at: int = -1
## The section heard's changes in order of where they start, for the song's
## `revision` and section `_moved_of`.
var _moved_order: Array[Section.Change] = []
var _moved_of: int = -1


func _init() -> void:
	stage = Stage.new(self)


func _ready() -> void:
	_stream = GrooveboxStream.new()
	_live = _stream
	_handovers = Handovers.new(_stream)
	song_changed.connect(_on_song_changed)
	_read_description()
	var count: int = _stream.get_track_count()
	_levels.resize(count)
	_loudness.resize(count)
	_ceilings.resize(count)
	_voices.resize(count)
	_notes.resize(count)
	_notes.fill(-1)

	_player = AudioStreamPlayer.new()
	_player.stream = _stream
	_player.volume_db = VOLUME_DB
	_player.bus = bus
	add_child(_player)
	_player.play()
	add_to_group(PLAYERS)
	get_tree().auto_accept_quit = false
	# The party's first song may be given on the command line.
	if get_parent() == get_tree().root:
		for arg: String in OS.get_cmdline_user_args():
			if arg.begins_with(SONG_OPTION):
				first_song = arg.trim_prefix(SONG_OPTION)
	var first: String = first_song if FileAccess.file_exists(first_song) else FALLBACK_SONG
	var starting: Song = SongList.song_at(first)
	load_song(starting if starting != null else Song.new())
	set_playing(playing)


func _notification(what: int) -> void:
	# Only the autoload quits the game; it stops the other players first.
	if what == NOTIFICATION_WM_CLOSE_REQUEST and not _quitting and get_parent() == get_tree().root:
		_quitting = true
		await shut_down()
		get_tree().quit()


func _process(delta: float) -> void:
	var now: float = _now()
	if shares != null:
		_publish_from(shares)
	elif resting:
		_publish_resting(now)
		# Stopped and resting, it is silent: still, so that it does not wake
		# to render silence when it can be heard again.
		if not playing:
			_still_for += delta
	else:
		var state: Dictionary = _stream.get_state()
		if _waking and state["frames_rendered"] <= _woke_at:
			if _mirror != null:
				_publish_from(_mirror)
			else:
				_publish_resting(now)
		else:
			_waking = false
			_mirror = null
			_hear(state, now, delta)
	_write_takes(now)
	_write_rolls(now, 0.0)
	_knob_frame(now)
	var still: bool = rests_when_still and not playing and _still_for >= STILL_AFTER
	# A handover is heard landing only by an engine that renders: one on its
	# way keeps the engine going until it has, heard by the player or not (a
	# cartridge poured into the studio while nobody hears it lands, and the
	# studio's engine rests again).
	var wanted: bool = shares != null or ((unheard or still) and not _handovers.waiting())
	if wanted != resting:
		resting = wanted
	if (
		locked_to != null
		and shares == null
		and not resting
		and _locks_now() != _stream.is_following()
	):
		_lock(_locks_now())


## What the engine reports (`state`, read now), published once it is heard.
func _hear(state: Dictionary, now: float, delta: float) -> void:
	_reports.append({"at": now, "state": state})
	var quiet: bool = not playing and float(state["peak"]) < STILL_PEAK
	_still_for = _still_for + delta if quiet else 0.0
	var heard_at: float = now - _output_delay()
	# A frame can be longer than a mix block, and then more than one report
	# has come due. The newest is published, but with the loudest level of
	# all of them, so a short hit is never skipped.
	var loudest: PackedFloat32Array = PackedFloat32Array(_reports[0]["state"]["levels"])
	while _reports.size() > 1 and _reports[1]["at"] <= heard_at:
		_reports.pop_front()
		var levels: PackedFloat32Array = _reports[0]["state"]["levels"]
		for index: int in loudest.size():
			loudest[index] = maxf(loudest[index], levels[index])
	_publish(_reports[0]["state"], loudest, delta)
	_published_at = now
	for flight: Handovers.Flight in _handovers.heard(_reports[0]["state"]["frames_rendered"]):
		_take(flight)
	# Joined the engine it took the song from: on its own from here (or on
	# the clock it is locked to).
	if _joining and _reports[-1]["state"]["following"]:
		_joining = false
		_lock(_locks_now())


# --- reading the song as it plays ---


## How loud a part is right now, 0 to 1, measured against the loudest it has
## been lately. So a quiet track, or one that only plays soft notes, moves
## the world as much as a loud one, and its own accents still stand out.
## A part of the first set (`kick`, `bass`) is the loudest of its track and
## its twins in the other sets, the stage's other instruments of the kind
## (`kick_2`, `bass_2`, `keys_3`): what the room follows. One of another
## set's by its id is that track alone. One track exactly is `track_level`.
## The side of the stage not heard reads as silent (iteration 7, package
## J; `track_loudness` is how loud it plays). Unknown tracks read as silent.
func level(track: StringName) -> float:
	var index: int = _loudest(song.track_index(track))
	return _levels[index] if index >= 0 else 0.0


## How loud one track is right now, by its index, as `level` measures it:
## an instrument lights itself by this. 0 on the side not heard.
func track_level(index: int) -> float:
	return _levels[index] if index >= 0 and index < _levels.size() else 0.0


## How loud one track plays right now as the engine says (its notes, its
## level and its strip's fader), whether its side is heard or not: for a
## meter. 0 to about 1.
func track_loudness(index: int) -> float:
	return _loudness[index] if index >= 0 and index < _loudness.size() else 0.0


## For a track of the first set, whichever of it and its twins in the
## other sets is loudest now (only the side heard has a level); any other is
## itself.
func _loudest(index: int) -> int:
	if index < 0 or song.tracks[index].set_index > 0:
		return index
	var loudest: int = index
	var twin: int = song.tracks[index].twin
	while twin > index and twin < _levels.size():
		if _levels[twin] > _levels[loudest]:
			loudest = twin
		twin = song.tracks[twin].twin
	return loudest


## Where the note a part last played sits in the track's home register:
## 0 at `Track.home_pitch`, 1 two octaves above it, 0.5 before any note. A
## part of the first set is its louder track's, as in `level`.
func pitch(track: StringName) -> float:
	var index: int = _loudest(song.track_index(track))
	if index < 0 or _notes[index] < 0:
		return 0.5
	var above: float = _notes[index] - song.tracks[index].home_pitch
	return clampf(above / Track.HOME_SPAN, 0.0, 1.0)


## What a whole-song effect of the laptop is doing right now, as heard, 0 to
## 1 (see `DECK_VALUES` in the engine's `deck.rs`): `lows`, `highs`, `crush`
## (how far each has taken over), `gate` (chopping) and `gate_open` (how open
## it is this moment), `throw` (the echo's send) and `echo` (how loud its
## repeats are), `freeze`, `rewind` (how much of the music it has taken away)
## and `spin`, `slow` and `stop` (how far each has gone) and `speed` (the
## whole song's, 1 normal and 0 stopped). Unknown names read as 0.
func deck(effect: StringName) -> float:
	return _deck.get(effect, 0.0)


## How many notes a part is sounding right now: 3 for a triad being held.
## Drum tracks read 1 while a hit rings. A part of the first set is its
## louder track's, as in `level`.
func voices(track: StringName) -> int:
	var index: int = _loudest(song.track_index(track))
	return _voices[index] if index >= 0 else 0


## How many notes one track is sounding right now, by its index (not its
## twins': `voices(&"keys")` is the loudest of `keys` and `keys_3`...).
func track_voices(index: int) -> int:
	return _voices[index] if index >= 0 and index < _voices.size() else 0


## Every track its song uses, in the engine's order: the first set's, its
## instruments' (`placed`) and any other with notes (`SongTracks`).
func tracks_used() -> Array[int]:
	return SongTracks.used(song, placed)


## The synth tracks of those: the bass, keys and lead, its synthesizers'
## and any other synth track with notes.
func synths_used() -> Array[int]:
	return SongTracks.synths(song, placed)


# --- the stage: two sides, and every instrument's strip (package J) ---


## Every instrument of the stage, left side first, then right: a
## dictionary each with `id` (its strip's name, `drums1`), `side`
## (`Track.LEFT` 0, `Track.RIGHT` 1), `kind` (`drums`, `bass`, `keys`,
## `lead`, or `synth` for the second keyboard, which takes any synth part),
## `name` ("DRUMS", "DRUMS 2", "BASS", "KEYS", "LEAD", "SYNTH"), `gear` (the
## instrument's name for the tools), `has_cartridge` and `cartridge` (its
## name, or ""). Empty where there is no stage (the studio).
func stage_tracks() -> Array[Dictionary]:
	return stage.describe()


## A stage track's fader, 0 to 1 (1 is as the song has it; the gain is its
## square).
func set_stage_level(id: StringName, level: float) -> void:
	stage.set_level(id, level)


func stage_level(id: StringName) -> float:
	return stage.level(id)


func set_stage_mute(id: StringName, on: bool) -> void:
	stage.set_mute(id, on)


func stage_muted(id: StringName) -> bool:
	return stage.is_muted(id)


## Solo within its side: the side's other tracks go silent while any of its
## tracks is soloed.
func set_stage_solo(id: StringName, on: bool) -> void:
	stage.set_solo(id, on)


func stage_soloed(id: StringName) -> bool:
	return stage.is_soloed(id)


## -1 a low-pass closed, 0 open (nothing), 1 a high-pass open.
func set_stage_filter(id: StringName, amount: float) -> void:
	stage.set_filter(id, amount)


## `send` is `&"echo"` or `&"space"` (the reverb), 0 to 1.
func set_stage_send(id: StringName, send: StringName, amount: float) -> void:
	stage.set_send(id, send, amount)


## How loud a stage track plays now, 0 to 1 (decibels, -48 to full),
## whether its side is heard or not.
func stage_meter(id: StringName) -> float:
	return stage.meter(id)


## The side of the stage heard, as heard: `Track.LEFT` (0) or `Track.RIGHT`
## (1). Both sides play in time all along.
func side_heard() -> int:
	return _side


## Switch the side heard: on the next bar line the engine has not reached,
## or at once with `at_once`. Again before it lands calls it off.
func switch_side(at_once: bool = false) -> void:
	if switch_waiting():
		set_param("side_lands", 0.0)
		set_param("side", _side)
		return
	set_param("side_lands", 1.0 if at_once else 0.0)
	set_param("side", Track.LEFT if _side == Track.RIGHT else Track.RIGHT)


## Make a side heard at once (a song from the list plays on the right).
func hear_side(side: int) -> void:
	set_param("side_lands", 1.0)
	set_param("side", side)


## Whether a switch has been asked for and not heard landing yet.
func switch_waiting() -> bool:
	return int(get_param("side")) != _side


# --- transport ---


## Start or stop the loop. Starting always begins at the first step, with new
## dice for the notes that have a chance. Notes played by hand sound either
## way.
func set_playing(on: bool) -> void:
	if shares != null and not _syncing:
		own()
	var starting: bool = on and not _stream.is_playing()
	var first: int = 0
	if starting:
		_stir()
		_stream.set_seed(randi())
		ended = false
		# It starts at its top, or where a jump asked for while stopped says:
		# the instruments show that section from now.
		first = _start_entry if _start_entry >= 0 else 0
		_start_entry = -1
		_arrive(first, song.arrangement[mini(first, song.arrangement.size() - 1)])
	playing = on
	# With the mixer held, a stream that follows this one (`lead`) cannot be
	# mixed between hearing of the start and this stream starting.
	AudioServer.lock()
	_stream.set_playing(on)
	AudioServer.unlock()
	# What the rest's clock says is published while the engine rests, and
	# while it has woken and not yet been heard (`_waking`: a still one is
	# woken by `_stir` above, before its transport starts). Either way it
	# starts here, where the song does. Resting, the song goes on by it;
	# woken, it stands at the start until the engine, which starts the song
	# on the first block it mixes, is heard, as a player that never rested
	# shows its start until then (`SongRest.held`).
	if starting and (resting or _waking):
		_rest.restart(_now(), _frames_rendered(), song.entry_start(first), _waking)
	if not on:
		# Started again, it is on the clock it is locked to, unless asked.
		plays_alone = false
		_finish_takes()
		_let_go_of_knobs()
		for roll: Roll in _rolls.values():
			roll.written_to = NAN


## An instrument's own REC (iteration 15, package A): arm its tracks, or take
## them off, so that a note played on one of them by hand is written while
## the loop plays (`armed`). Taken off, what is still held on them is
## written as it stands, as turning `recording` off does.
func arm(tracks: Array[int], on: bool) -> void:
	for track: int in tracks:
		if on:
			armed[track] = true
		else:
			armed.erase(track)
	if not on:
		_finish_takes(tracks, true)
	# A knob in the hand on them goes on as it was taken, recording or not:
	# it is let go of, and the next turn takes it as REC is now.
	_let_go_of_knobs(tracks)


## Whether a note played by hand on a track is written while the loop plays:
## REC for every track (`recording`), or the track's own (`armed`).
func records(track: int) -> bool:
	return recording or armed.has(track)


## Hold or let go of the fill. While it is held, the last steps of every bar
## (as many as the `fill_length` parameter says) are played as a drum fill
## instead of what the pattern has there: on the snare and the tom, building
## towards the bar line, which is then marked with a cymbal and a kick. Every
## fill is different. It is played, not written into the song; `filling`
## says when one is being heard.
func set_fill(on: bool) -> void:
	if on:
		_stir()
	for stream: GrooveboxStream in _streams():
		stream.set_global("fill", 1.0 if on else 0.0)
	_fill_lent = on and _live != _stream


## Whether the fill is being held.
func fill_held() -> bool:
	return _live.get_global("fill") >= 0.5


# --- playing by hand ---


## A key goes down: the note sounds until `note_off`, whether or not the loop
## is running. On a drum track it is a hit and the pitch does not matter.
## Returns false if the engine could not take it.
func note_on(track: int, midi_pitch: int, velocity: int = Note.DEFAULT_VELOCITY) -> bool:
	_stir()
	if not _live.note_on(track, midi_pitch, velocity):
		return false
	# A drum hit has no length to wait for.
	_begin_take(track, midi_pitch, velocity, 1 if song.tracks[track].is_drum() else 0)
	return true


## The key comes back up. Notes the pattern is playing are not affected.
func note_off(track: int, midi_pitch: int) -> bool:
	var now: float = _now()
	for take: Take in _takes:
		if take.track == track and take.pitch == midi_pitch and take.length == 0:
			take.length = _steps_held(take, now)
	if _live != _stream:
		_stream.note_off(track, midi_pitch)
	return _live.note_off(track, midi_pitch)


## A note that lets go by itself after `steps` sixteenths: the sound of a pad
## being tapped, or of a note just placed.
func play_note(
	track: int, midi_pitch: int, velocity: int = Note.DEFAULT_VELOCITY, steps: int = 1
) -> bool:
	_stir()
	if not _live.play_note(track, midi_pitch, velocity, steps):
		return false
	_begin_take(track, midi_pitch, velocity, maxi(steps, 1))
	return true


## Sound a note that is never recorded, even with record on: for hearing a
## note that was just written into the pattern some other way, such as by
## pressing its pad.
func preview_note(
	track: int, midi_pitch: int, velocity: int = Note.DEFAULT_VELOCITY, steps: int = 1
) -> bool:
	_stir()
	return _live.play_note(track, midi_pitch, velocity, steps)


## Lets go of every sounding note on every track, and ends every roll.
func all_notes_off() -> void:
	for stream: GrooveboxStream in _streams():
		stream.all_notes_off()
	_rolls.clear()


## Hold a track's pad with repeat on: the track is hit again and again until
## `roll_off`, at the rate of the `roll_rate` parameter (a division of the
## beat: `set_param("roll_rate", ...)`). While the loop runs the hits are on
## that grid of the song, exact to the sample, from the next grid line on;
## while it is stopped they begin at once. Calling it again while the roll is
## held changes how hard it hits (for a pad that feels pressure) and keeps
## the time. On a synth track `midi_pitch` is the note that is struck. With
## record on, the hits are written into the pattern as they are heard.
## Returns false if the engine could not take it.
func roll_on(
	track: int, velocity: int = Note.DEFAULT_VELOCITY, midi_pitch: int = Note.DRUM_PITCH
) -> bool:
	_stir()
	if not _live.roll_on(track, midi_pitch, velocity):
		return false
	var roll: Roll = _rolls.get(track)
	if roll == null:
		roll = Roll.new()
		_rolls[track] = roll
		if records(track) and playing and _live.is_playing():
			if _roll_hits_per_step() == 0:
				_warn("a roll at this rate cannot be written into the pattern")
			# The engine starts on the first grid line after it is told to,
			# and it runs ahead of what is heard by the output delay.
			roll.written_to = _heard_place(_now()) + _output_delay() / _step_seconds()
	roll.pitch = midi_pitch
	roll.velocity = velocity
	return true


## Let go of a roll.
func roll_off(track: int) -> bool:
	if _rolls.has(track):
		# What the engine has already played of it has not all been heard.
		_write_rolls(_now(), _output_delay() / _step_seconds())
		_rolls.erase(track)
	if _live != _stream:
		_stream.roll_off(track)
	return _live.roll_off(track)


## Whether a roll is being held on a track.
func is_rolling(track: int) -> bool:
	return _rolls.has(track)


## Give a track a lane: notes that it plays instead of its pattern while the
## lane is held (`hold_lane`), on the same grid as the pattern and exact to
## the sample, looping `steps` steps from the top of the song. Played, never
## written into the song or recorded: an arpeggio turned out of the Crank.
## Each step is replaced by itself, so a lane held meanwhile never plays
## empty.
func set_lane(track: int, notes: Array[Note], steps: int) -> void:
	if not _has_track(track):
		return
	var by_step: Array[Array] = []
	for at_step: int in Song.MAX_STEPS:
		var none: Array[Note] = []
		by_step.append(none)
	for note: Note in notes:
		if note.step >= 0 and note.step < mini(steps, Song.MAX_STEPS):
			by_step[note.step].append(note)
	for stream: GrooveboxStream in _streams():
		for at_step: int in Song.MAX_STEPS:
			var arrays: Array[PackedInt32Array] = Handovers.note_fields(by_step[at_step])
			stream.set_lane_notes(
				track, at_step, arrays[0], arrays[1], arrays[2], arrays[3], arrays[4], arrays[5]
			)
		stream.set_lane_length(track, clampi(steps, 1, Song.MAX_STEPS))


## Hold a track's lane, or let go of it. Held, from the next step the engine
## reads (a step ahead of what is heard) the track plays its lane instead of
## its pattern; let go, its pattern again. The step already read plays as it
## was read: a lane comes in, and stops, on a step.
func hold_lane(track: int, on: bool) -> void:
	if not _has_track(track):
		return
	if on:
		_stir()
	for stream: GrooveboxStream in _streams():
		stream.hold_lane(track, on)
	if on and _live != _stream:
		_lanes_lent[track] = true
	else:
		_lanes_lent.erase(track)


## Whether a track's lane is held.
func lane_held(track: int) -> bool:
	return _has_track(track) and _live.is_lane_held(track)


# --- editing the song ---


## Put a note in the pattern, replacing the one that starts on the same step
## at the same pitch (on a drum track: the hit on that step, and pitch and
## length are ignored). Returns the note as stored, or null if it does not
## fit: no such track, a step outside the track's own pattern
## (`Track.length`), or a step that already starts as many notes as it can.
## It does not play the note; call `play_note` for that.
##
## `nudge` moves the note off its step, in hundredths of a step from -50
## (early) to 50 (late). `repeat` is how many times it is hit inside its
## step, 1 to 8, evenly spaced: 2 is a drag, 3 a triplet, more a roll. Both
## work on drums and on synth notes.
func put_note(
	track: int,
	at_step: int,
	midi_pitch: int = Note.DRUM_PITCH,
	velocity: int = Note.DEFAULT_VELOCITY,
	length: int = 1,
	chance: int = Note.MAX_CHANCE,
	nudge: int = 0,
	repeat: int = 1
) -> Note:
	if not _has_track(track) or at_step < 0 or at_step >= song.tracks[track].length:
		return null
	var wanted: Note = Note.new(at_step, midi_pitch, velocity, length, chance, nudge, repeat)
	var stored: Note = song.tracks[track].put(wanted)
	if stored == null:
		return null
	_push_step(track, at_step)
	song_changed.emit()
	return stored


## Take away the note that starts on a step at a pitch (on a drum track: the
## hit on that step). If it is sounding right now it still plays to its end.
## Returns whether there was one.
func remove_note(track: int, at_step: int, midi_pitch: int = Note.DRUM_PITCH) -> bool:
	if not _has_track(track) or not song.tracks[track].remove(at_step, midi_pitch):
		return false
	_push_step(track, at_step)
	song_changed.emit()
	return true


## Take away every note of a track.
func clear_track(track: int) -> void:
	clear_tracks([track])


## Take away every note of several tracks at once, in every bar: what the
## red button of an instrument does to the tracks it writes. Nothing else
## about the song changes, and `song_changed` is emitted once. Tracks the
## song does not have are skipped.
func clear_tracks(tracks: Array[int]) -> void:
	var cleared: bool = false
	for track: int in tracks:
		if _has_track(track):
			song.tracks[track].clear()
			# In every section that shares the loop (iteration 15, package G).
			for index: int in _loop_sections(track):
				_stream.clear_section_track(index, track)
			cleared = true
	if cleared:
		song_changed.emit()


## Write what some tracks play into a section of the running song, which
## may be another than the one heard (the stage's mixer builds the next
## section while one plays): each of `tracks` takes the notes and the
## length `source` shows for it. Their sound stays as it is.
## Heard whenever that section plays.
func put_patterns(index: int, source: Song, tracks: Array[int]) -> void:
	if index < 0 or index >= song.sections.size():
		_warn("the song has no section %d" % index)
		return
	var shown: int = song.section
	var changed: bool = false
	song.section = index
	for track: int in tracks:
		if not _has_track(track):
			continue
		song.tracks[track].pattern.take(source.tracks[track].pattern)
		_push_notes(track)
		for sharer: int in _loop_sections(track):
			_stream.set_section_length(sharer, track, song.tracks[track].length)
		changed = true
	song.section = shown
	if changed:
		song_changed.emit()


## Change the pattern length of every track, in steps. Notes past a shorter
## end are kept, not played, and come back if the pattern is made longer
## again. With `repeat`, a longer pattern is filled by repeating what was
## there, the way doubling a pattern works on most grooveboxes.
func set_length(steps: int, repeat: bool = false) -> void:
	var fitted: int = int(Param.fit(_globals["length"], steps))
	for index: int in song.tracks.size():
		_resize(index, fitted, repeat)
	_push_lengths()
	song_changed.emit()


## Change one track's pattern length, in steps (1 to `Song.MAX_STEPS`, eight
## bars; the instruments offer whole bars), as `set_length` does for all of
## them. The track loops that
## many steps from the top of the song, and the song is as long as its
## longest track (`song.length`), so a one-bar drum loop plays four times
## under a four-bar chord progression.
func set_track_length(track: int, steps: int, repeat: bool = false) -> void:
	if not _has_track(track):
		_warn("there is no track %d" % track)
		return
	var fitted: int = int(Param.fit(_globals["length"], steps))
	_resize(track, fitted, repeat)
	_push_lengths()
	song_changed.emit()


## Where a track is in its own loop, as heard: `step` modulo its length. A
## loop that is not a whole number of bars runs free from the song's top
## (from its section's, in a song of sections: iteration 16, package D), so
## it is at the steps since then, modulo its length.
func track_step(track: int) -> int:
	if not _has_track(track):
		return 0
	var length: int = song.tracks[track].length
	if length % Song.STEPS_PER_BAR != 0:
		return _free % length
	return step % length


## Which bar of its own loop a track is in, from 0.
func track_bar(track: int) -> int:
	return track_step(track) / Song.STEPS_PER_BAR


## Change the key. It changes what is highlighted, what the chord helper
## builds, and the song's chords (degrees of the key: chord 2 of C major is
## Dm, of A minor Bdim), which the easy machines write over the next time
## they are used. The notes stay where they are.
func set_key(root: int, scale: String) -> void:
	if not SongKey.SCALES.has(scale):
		_warn('there is no scale "%s"' % scale)
		return
	song.key = SongKey.new(root, scale)
	chords_changed.emit()
	song_changed.emit()


# --- the song's chords, and writing over a track ---


## Give the section the song is on a new chord progression: one to four
## bars, a chord a bar (`Progression`, degrees of the key). What the easy
## machines write over from then on; nothing already written changes
## (iteration 15, package B: the notes stay, and an easy machine used again
## writes over them on the new chords). Then `chords_changed`.
func set_progression(chords: Progression) -> void:
	if chords == null:
		return
	song.progression = chords.copy()
	chords_changed.emit()
	song_changed.emit()


## Change the chord of one bar of the song's progression to a degree of the
## key (0 to 6: chord 1 to chord 7). A bar past its end makes it longer, the
## new bars repeating it from its top (`Progression.with_chord`).
func set_chord(at_bar: int, degree: int) -> void:
	set_progression(song.progression.with_chord(at_bar, degree))


## Which bar of the song's progression is being heard: the song's bar,
## round the progression's length, as a track loops.
func chord_bar() -> int:
	return posmod(bar, song.progression.size())


## A chord of the song's progression in a colour (`Chord.PLAIN`...): the one
## on `at_bar`, or with -1 the one being heard.
func chord(at_bar: int = -1, colour: StringName = Chord.PLAIN) -> Chord:
	var which: int = chord_bar() if at_bar < 0 else at_bar
	return Chord.new(song.key, song.progression.at(which), colour)


## Write notes over a track, in the section shown, as an easy machine writes
## into the real instrument it is plugged into (iteration 15, package B;
## `GearPlug.send`): every note the track had goes, these take their place,
## and it is `steps` long. With `bars`, only those bars of the track's own
## loop are written over and the rest is kept (a track made longer first
## repeats what it had, as LENGTH does). Heard from the next step the engine
## reads: each step that changed is given to it by itself, so that nothing
## is left out meanwhile. The notes are the track's from then on, plain
## notes like any other: nothing writes them again when the chords change.
func write_notes(
	track: int, notes: Array[Note], steps: int, bars: PackedInt32Array = PackedInt32Array()
) -> void:
	if not _has_track(track):
		_warn("there is no track %d" % track)
		return
	var item: Track = song.tracks[track]
	var fitted: int = int(Param.fit(_globals["length"], steps))
	if item.length != fitted:
		_resize(track, fitted, not bars.is_empty())
		_push_lengths()
	var touched: Dictionary[int, bool] = {}
	var written: Array[Note] = []
	for note: Note in item.notes:
		touched[note.step] = true
		if not bars.is_empty() and not (note.step / Song.STEPS_PER_BAR) in bars:
			written.append(note)
	for note: Note in notes:
		if note.step < 0 or note.step >= fitted:
			continue
		if bars.is_empty() or (note.step / Song.STEPS_PER_BAR) in bars:
			written.append(note)
	item.rewrite(written)
	for note: Note in item.notes:
		touched[note.step] = true
	for at_step: int in touched:
		_push_step(track, at_step)
	song_changed.emit()


## Change some notes of a track at once, in the section shown, as the piano
## roll edits (iteration 15, package C): the notes that start at each of
## `taken` (as step and pitch) go, then each of `notes` is put, replacing
## the one that starts on its step at its pitch. One change, heard from the
## next step the engine reads (each step that changed given to it by
## itself), and `song_changed` once. A note on a step past the track's own
## length, or on a step that already starts as many notes as it can, is not
## put. Notes past the track's length that are left alone stay as they are
## (kept, unplayed, as a shorter loop keeps them). Returns how many of
## `notes` were put.
func change_notes(track: int, taken: Array[Vector2i], notes: Array[Note]) -> int:
	if not _has_track(track):
		_warn("there is no track %d" % track)
		return 0
	var item: Track = song.tracks[track]
	var touched: Dictionary[int, bool] = {}
	for at: Vector2i in taken:
		if item.remove(at.x, at.y):
			touched[at.x] = true
	var put: int = 0
	for note: Note in notes:
		if note.step < 0 or note.step >= item.length or item.put(note) == null:
			continue
		touched[note.step] = true
		put += 1
	for at_step: int in touched:
		_push_step(track, at_step)
	if not touched.is_empty():
		song_changed.emit()
	return put


## The step of a track a note played now belongs on, as recording writes
## it (the nearest step as heard, swing allowed for), or -1 while the loop
## is stopped: for an easy machine that writes what is played into its
## instrument's track itself (the Lug's pads). Like recording, write it once
## that step has been heard (`step_started`), or the pattern plays it again
## on top of the hand.
func nearest_step(track: int) -> int:
	if not _has_track(track) or not playing or not _live.is_playing():
		return -1
	var nearest: Vector2 = _nearest(_heard_place(_now()))
	return posmod(int(nearest.x), song.tracks[track].length)


# --- a song of sections ---


## The name of the section the song is on.
func section_name() -> String:
	return song.current().name


## How many bars the section the song is on plays for (a loop shorter than
## a bar counts as one).
func section_bars() -> int:
	return maxi(ceili(song.current().length_in_bars()), 1)


## How long the song is from its top to its end: in bars (rounded up), and
## in seconds at its tempo.
func song_bars() -> int:
	return ceili(song.total_bars())


func song_seconds() -> float:
	return song.seconds()


## Moves the song to the top of an entry of its arrangement: on the next bar
## line of the section playing, or with `at_once` from the next step, at the
## same place in its first bar (so that the beat goes on). Asked for while
## the loop is stopped, it is where the song starts, and its section is
## shown at once. `section_started` says when it is heard. Nothing for a song
## of one loop.
func jump_to(at_entry: int, at_once: bool = false) -> void:
	if at_entry < 0 or at_entry >= song.arrangement.size():
		_warn("the song has no entry %d" % at_entry)
		return
	if shares != null and not _syncing:
		own()
	_stream.jump(at_entry, at_once)
	if not playing or not _stream.is_playing():
		_start_entry = at_entry
		_arrive(at_entry, song.arrangement[at_entry])
		song_place = song.entry_start(at_entry)
		song_bar = song_place / Song.STEPS_PER_BAR


## While the loop is stopped: shows section `index` to the instruments,
## which then edit it (what the studio's laptop chooses). It does not move
## where the song starts (`jump_to` does). False while it plays, when the
## instruments edit the section heard.
func choose_section(index: int) -> bool:
	if index < 0 or index >= song.sections.size():
		return false
	if playing and _live.is_playing():
		return false
	_arrive(maxi(song.entry_of(index), 0), index)
	return true


## Plays the sections in this order (indices into `song.sections`, a
## section as often as wanted, at most `Song.MOST_ENTRIES`). Sections not
## listed are kept, and not played. Heard from the next step the engine
## reads, where the song is.
func set_arrangement(entries: PackedInt32Array) -> void:
	var kept: PackedInt32Array = PackedInt32Array()
	for index: int in entries:
		if index >= 0 and index < song.sections.size() and kept.size() < Song.MOST_ENTRIES:
			kept.append(index)
	if kept.is_empty():
		_warn("an arrangement plays at least one section")
		return
	song.arrangement = kept
	_edit_structure()


## A new section: empty (every track one bar long), or a copy of section
## `copy_of` (with `shared`, one that shares every loop of it: iteration 15,
## package G, `SectionLoops`), `bars` long (0: as long as its loop), called
## `wanted` or with a number after it (`Song.unique_name`). Put into the
## arrangement at entry `at_entry`, or at its end with -1. Returns its index
## in `song.sections`, or -1 if the song has `Song.MOST_SECTIONS`.
func add_section(
	wanted: String, bars: int = 0, copy_of: int = -1, at_entry: int = -1, shared: bool = false
) -> int:
	var index: int = song.add_section(wanted, bars, copy_of, shared)
	if index < 0:
		_warn("a song has at most %d sections" % Song.MOST_SECTIONS)
		return -1
	var shown: int = song.section
	song.section = index
	_push_patterns()
	song.section = shown
	if song.arrangement.size() < Song.MOST_ENTRIES:
		var at: int = (
			song.arrangement.size() if at_entry < 0 else mini(at_entry, song.arrangement.size())
		)
		song.arrangement.insert(at, index)
	_edit_structure()
	return index


## Takes a section away, with its entries in the arrangement: the sections
## after it move down by one. The last one stays. Returns whether it went.
func remove_section(index: int) -> bool:
	var showing: bool = index == song.section
	if not song.remove_section(index):
		return false
	# The engine keeps sections by index: every one from here is told again.
	var shown: int = song.section
	for section_index: int in range(index, song.sections.size()):
		song.section = section_index
		_push_patterns()
	song.section = shown
	entry = clampi(song.entry_of(song.section), 0, song.arrangement.size() - 1)
	_edit_structure()
	if showing:
		_switching = true
		chords_changed.emit()
		_switching = false
	return true


## Section `index`'s loops of `tracks` become section `from`'s: shared with
## it (the same loop: an edit in either, by any instrument, the piano roll,
## an easy machine or a cartridge poured, is heard in both and in every
## other section that shares it), or with `copied` a copy of it, the
## section's own from then on (iteration 15, package G: `SectionLoops`).
## What the section had of those tracks goes. Heard from the next step the
## engine reads; its mutes, chords and changes stay as they are.
func take_loops(index: int, tracks: Array[int], from: int, copied: bool = false) -> void:
	if not _has_section(index) or not _has_section(from) or index == from:
		return
	var here: Section = song.sections[index]
	for track: int in tracks:
		if _has_track(track):
			var loop: TrackPattern = song.sections[from].patterns[track]
			here.patterns[track] = loop.copy() if copied else loop
	_loops_changed(index, tracks)


## Section `index`'s loops of `tracks` made its own: a copy of the loop it
## shares, so that nothing heard changes and it is changed with no other
## section from then on (FL Studio's "make unique"); or with `emptied` a new,
## empty loop as long as it was.
func own_loops(index: int, tracks: Array[int], emptied: bool = false) -> void:
	if not _has_section(index):
		return
	var here: Section = song.sections[index]
	for track: int in tracks:
		if not _has_track(track):
			continue
		var made: TrackPattern = here.patterns[track].copy()
		if emptied:
			made.clear()
		here.patterns[track] = made
	_loops_changed(index, tracks)


func _has_section(index: int) -> bool:
	return index >= 0 and index < song.sections.size()


## A section's loops of some tracks are other objects: the song shows them,
## the engine is given their notes and lengths in that section (the others
## that share them have them already), and whoever listens hears of it.
func _loops_changed(index: int, tracks: Array[int]) -> void:
	if song.section == index:
		# The tracks show the section's patterns: these are new ones.
		song.section = index
	for track: int in tracks:
		if _has_track(track):
			_push_notes_into(index, track)
			_stream.set_section_length(index, track, song.sections[index].patterns[track].length)
	_stream.set_global("length", song.length)
	song_changed.emit()


## Gives a section another name (in capitals, made its own: "DROP 2").
## Returns the name it got.
func rename_section(index: int, wanted: String) -> String:
	if index < 0 or index >= song.sections.size():
		return ""
	song.sections[index].name = song.unique_name(wanted, index)
	_edit_structure()
	return song.sections[index].name


## How many bars a section plays for (0: as long as its loop), at most
## `Section.MOST_BARS`. Its loop repeats over them.
func set_section_bars(index: int, bars: int) -> void:
	if index < 0 or index >= song.sections.size():
		return
	var here: Section = song.sections[index]
	here.bars = clampi(bars, 0, Section.MOST_BARS)
	# A section made shorter lets go of its mutes past its new end (on bars
	# and beats): kept, the song would be saved with mutes on bars it does
	# not have (the renderer refuses such a file, and the game's reader drops
	# them with a warning). Its rules are worked out for its new length.
	here.trim()
	_edit_structure()


## Mutes a track on a bar of a section (from 0), or lets it play there: from
## the sample of the bar line no note of it that starts in the bar plays,
## and what still rings fades out at once.
func set_bar_mute(index: int, track: int, at_bar: int, on: bool) -> void:
	if index < 0 or index >= song.sections.size() or not _has_track(track):
		return
	song.sections[index].set_muted(track, at_bar, on)
	_edit_structure()


## A section's mutes all at once, in place of what it had: for each track a
## bit for each bar it is muted on (bit 0 the first), as `Section.mutes`.
## For whatever writes many at a time (the studio laptop's FROM A LOOP, a
## whole row): one word to the engine instead of one a bar.
func set_mutes(index: int, mutes: PackedInt64Array) -> void:
	if index < 0 or index >= song.sections.size():
		return
	var here: Section = song.sections[index]
	for track: int in mini(mutes.size(), here.mutes.size()):
		here.mutes[track] = mutes[track]
	_edit_structure()


## A track of a section played only on the section's first bar or its last
## (`where`: `Section.FIRST`, `LAST`), or the first (last) of every `every`
## bars (0: of the section); `Section.EVERY_BAR` lets it play on every bar
## again. Said once: its other bars are muted for as long as the section is
## (iteration 14, package C: the crash on a block's top, a fill every eight
## bars), on top of its own mutes.
func set_only(index: int, track: int, where: int, every: int = 0) -> void:
	if index < 0 or index >= song.sections.size() or not _has_track(track):
		return
	var here: Section = song.sections[index]
	if where == Section.FIRST or where == Section.LAST:
		here.only[track] = Vector2i(where, maxi(every, 0))
	else:
		here.only.erase(track)
	_edit_structure()


## Mutes a track on a beat of a section (from 0 at its top, four a bar), or
## lets it play there: from the sample of the beat line no note of it that
## starts in the beat plays. With `Section.WHOLE` for the track, the whole
## song is silent on that beat: every track muted, and the master's echo
## and room with them (the beat of silence before a drop).
func set_beat_mute(index: int, track: int, beat: int, on: bool) -> void:
	if index < 0 or index >= song.sections.size():
		return
	if track != Section.WHOLE and not _has_track(track):
		return
	song.sections[index].set_beat_muted(track, beat, on)
	_edit_structure()


## A section's changes over time, in place of what it had (`Section.set_at`
## and `Section.sweep` make them). Each is checked against its parameter
## and kept inside its range. False, warned, and nothing changed if one
## names a parameter that cannot change over time, or there are more than
## `Section.MOST_CHANGES`.
func set_changes(index: int, changes: Array[Section.Change]) -> bool:
	if index < 0 or index >= song.sections.size():
		return false
	if changes.size() > Section.MOST_CHANGES:
		_warn("a section has at most %d changes" % Section.MOST_CHANGES)
		return false
	var kept: Array[Section.Change] = []
	for change: Section.Change in changes:
		var fitted: Section.Change = _fit_change(change)
		if fitted == null:
			return false
		kept.append(fitted)
	song.sections[index].changes = kept
	_edit_structure()
	return true


## One more change over time for a section. False, and warned, as
## `set_changes`.
func add_change(index: int, change: Section.Change) -> bool:
	if index < 0 or index >= song.sections.size():
		return false
	var changes: Array[Section.Change] = song.sections[index].changes.duplicate()
	changes.append(change)
	return set_changes(index, changes)


## A copy of a change, its values inside its parameter's range; null, with a
## warning, if its parameter cannot change over time.
func _fit_change(change: Section.Change) -> Section.Change:
	var info: Dictionary = param_info(change.param, change.track if change.track >= 0 else GLOBAL)
	var fixed: bool = change.param in Section.FIXED if change.track < 0 else change.param == MUTE
	if info.is_empty() or fixed:
		var where: String = "the song" if change.track < 0 else "track %d" % change.track
		_warn('%s: "%s" cannot change over time' % [where, change.param])
		return null
	var fitted: Section.Change = change.copy()
	fitted.from = Param.fit(info, change.from)
	fitted.to = Param.fit(info, change.to)
	fitted.bar = maxf(change.bar, 0.0)
	fitted.bars = maxf(change.bars, 0.0)
	return fitted


## The arrangement, a section's bars, mutes or changes have changed: the
## engine is told, and whoever listens.
func _edit_structure() -> void:
	_push_structure()
	song_changed.emit()


## Tells the engine the song's arrangement, and every section's bars, mutes
## and changes over time: none at all for a song of one loop, which plays
## as a loop.
func _push_structure() -> void:
	if song.is_plain():
		_stream.set_arrangement(PackedInt32Array())
		return
	for index: int in song.sections.size():
		var here: Section = song.sections[index]
		_stream.set_section_bars(index, here.bars)
		for track: int in song.tracks.size():
			# Its own mutes and what its rule (`Section.only`) says.
			_stream.set_bar_mutes(index, track, here.heard_mutes(track))
			_stream.set_beat_mutes(index, track, here.beat_words(track))
		_stream.set_beat_mutes(index, Section.WHOLE, here.beat_words(Section.WHOLE))
		_push_changes(index)
	_stream.set_arrangement(song.arrangement)


func _push_changes(index: int) -> void:
	var tracks: PackedInt32Array = PackedInt32Array()
	var params: PackedStringArray = PackedStringArray()
	var starts: PackedFloat32Array = PackedFloat32Array()
	var spans: PackedFloat32Array = PackedFloat32Array()
	var froms: PackedFloat32Array = PackedFloat32Array()
	var tos: PackedFloat32Array = PackedFloat32Array()
	for change: Section.Change in song.sections[index].changes:
		var fitted: Section.Change = _fit_change(change)
		# A knob in a hand is the hand's (`turn_knob`): what its lane does is
		# not heard until it is let go of.
		if fitted == null or _knobs.has(fitted.track, fitted.param):
			continue
		tracks.append(fitted.track)
		params.append(fitted.param)
		starts.append(fitted.bar * Song.STEPS_PER_BAR)
		spans.append(fitted.bars * Song.STEPS_PER_BAR)
		froms.append(fitted.from)
		tos.append(fitted.to)
	if not _stream.set_changes(index, tracks, params, starts, spans, froms, tos):
		_warn("section %d: the engine refused its changes" % index)


## The song is on another entry of its arrangement (heard, or chosen while
## stopped): its section is shown.
func _arrive(at_entry: int, at_section: int) -> void:
	var moved: bool = at_entry != entry or at_section != song.section
	entry = at_entry
	_show_section(at_section)
	if moved:
		section_started.emit(entry, at_section)


## The tracks show another section's patterns: what follows the song's notes
## and chords hears of it, as of any change, but it is not an edit.
func _show_section(index: int) -> void:
	if index == song.section or index < 0 or index >= song.sections.size():
		return
	song.section = index
	_switching = true
	chords_changed.emit()
	song_changed.emit()
	_switching = false


## A song that does not go round has been heard ending.
func _end() -> void:
	ended = true
	var was: Song = song
	song_ended.emit()
	# Unless something went on to another song meanwhile.
	if song == was and ended and playing and shares == null:
		set_playing(false)


# --- parameters ---


## Everything the engine has, as `GrooveboxStream.describe()` returns it (see
## the iteration 2 spec): `globals`, a list of parameter descriptions, and
## `tracks`, each with its own `params` list. A description is `{name, label,
## group, min, max, default, curve, unit, choices}`; here `min`, `max` and
## `default` are rounded to what a display should show. `Param` turns values
## into knob positions and back.
func describe() -> Dictionary:
	return _description


## The description of one parameter: of the whole song, or of a track if one
## is given. Empty if there is none with that name.
func param_info(param: String, track: int = GLOBAL) -> Dictionary:
	if track == GLOBAL:
		return _globals.get(param, {})
	return _track_params[track].get(param, {}) if _has_track(track) else {}


## Set a parameter, in the engine's units: of the whole song, or of a track if
## one is given. The value is clamped to the parameter's range, and the song
## remembers it. Tempo, swing and pattern length are song parameters too
## (`tempo`, `swing`, `length`: the length of every track), and so is the
## held effect (`fx`), which is played and not remembered. Returns false, and
## warns, if there is no such parameter.
##
## With `lanes_follow_knobs` on, a knob of the song's sound moved from one
## value to another takes along the changes over time that let go of it, or
## open up to it, where the song had it (`_follow_knob`).
func set_param(param: String, value: float, track: int = GLOBAL) -> bool:
	var info: Dictionary = param_info(param, track)
	if info.is_empty():
		var where: String = "the song" if track == GLOBAL else "track %d" % track
		_warn('%s has no parameter "%s"' % [where, param])
		return false
	var fitted: float = Param.fit(info, value)
	if lanes_follow_knobs and not info["group"] in PLAYED_GROUPS and not param in FOLLOWS_NOT:
		_follow_knob(param, track, get_param(param, track), fitted, info)
	if track != GLOBAL:
		song.tracks[track].params[param] = fitted
		if param == MUTE:
			_push_mute(track)
		else:
			_stream.set_track_param(track, param, fitted)
	else:
		match param:
			"tempo":
				song.tempo = fitted
			"swing":
				song.swing = fitted
			"length":
				song.length = int(fitted)
				_push_lengths()
			_:
				if not info["group"] in PLAYED_GROUPS:
					song.params[param] = fitted
		_stream.set_global(param, fitted)
	song_changed.emit()
	return true


## The song's knob `param` (of `track`, or of the whole song) goes from `old`
## to `now`: in every section, the changes over time that were the song's
## own value of it go with it (and the engine is told). That is a set to
## `old` after an earlier change of the knob in the section (a lane letting
## go of it where the song has it: `SectionLanes`, `KnobLanes`), and either
## end of a sweep at `old` (the FILTER lane opening up to the song's
## cutoff, a lane drawn from the song's own). A first change of the knob in
## a section that happens to be at `old` (a hold of its own, a factory's) is
## left where it is. Without this a starting point pressed on the studio's
## master, or a knob turned on an instrument, left every lane going back to
## the old value (iteration 14, package B; package A's gotcha).
func _follow_knob(param: String, track: int, old: float, now: float, info: Dictionary) -> void:
	if is_nan(old) or old == now:
		return
	var near: float = maxf(float(info["max"]) - float(info["min"]), 1.0) * FOLLOW_NEAR
	for index: int in song.sections.size():
		var moved: bool = false
		var earlier: float = INF
		for change: Section.Change in song.sections[index].changes:
			if change.track == track and change.param == param:
				earlier = minf(earlier, change.bar)
		for change: Section.Change in song.sections[index].changes:
			if change.track != track or change.param != param:
				continue
			if not change.is_sweep() and change.bar <= earlier:
				continue
			if absf(change.to - old) <= near:
				change.to = now
				moved = true
			if absf(change.from - old) <= near:
				change.from = now
				moved = true
		if moved and not song.is_plain():
			_push_changes(index)


## The value of a parameter of the whole song, or of a track if one is given.
## NaN if there is none with that name.
func get_param(param: String, track: int = GLOBAL) -> float:
	var info: Dictionary = param_info(param, track)
	if info.is_empty():
		return NAN
	if track != GLOBAL:
		return song.tracks[track].params.get(param, info["default"])
	if info["group"] in PLAYED_GROUPS:
		return _stream.get_global(param)
	var own: Dictionary[String, float] = {
		"tempo": song.tempo, "swing": song.swing, "length": song.length
	}
	return own.get(param, song.params.get(param, info["default"]))


## Have the engine play a knob of the whole song at `value` for now, without
## the song taking it: what is heard while a button to compare is held (the
## studio master's BYPASS). The song keeps its own value, saved and shown;
## `hear_param(param, get_param(param))` gives it back to the ears, as does
## any `set_param` of it or a song loaded. Not for the tempo, the swing or
## the length, which the song's model needs to know.
func hear_param(param: String, value: float) -> bool:
	var info: Dictionary = param_info(param)
	if info.is_empty() or param in ["tempo", "swing", "length"]:
		_warn('the song has no knob "%s" to hear' % param)
		return false
	_stream.set_global(param, Param.fit(info, value))
	return true


# --- knobs in the hand (iteration 16, package E) ---


## A knob turned by hand to `value` (what the instruments' dials do,
## `ParamDial`): while the song plays the hand has the knob from this turn
## until it is let go of (`hold_knob`, or `KnobTakes.LINGERS` after its last
## turn), and wins over what the section does with it: its changes over time
## are not heard meanwhile. With the track's REC on (`records`; the song's
## own knobs, the master's, are -1) as it takes the knob, the hand records:
## the engine hears the hand, the song keeps its own value, and once let go
## of what the hand did is written into the sections it played in, over the
## steps it moved through (`KnobTakes.written`), and played back from then
## on. With REC off it is as `set_param` (the song's value moves), and the
## knob's lane is heard again once it is let go of. Stopped, or a knob that
## cannot change over time (a stepped one, the tempo...), it is `set_param`.
func turn_knob(param: String, value: float, track: int = GLOBAL) -> bool:
	if not _takes_knob(param, track):
		return set_param(param, value, track)
	var info: Dictionary = param_info(param, track)
	var fitted: float = Param.fit(info, value)
	var hand: KnobTakes.Hand = _knobs.hand(track, param)
	if hand == null:
		var live: bool = not (records_knobs and records(track))
		if live and not _moves_anywhere(param, track):
			# Nothing over time to win over: a turn as it always was.
			return set_param(param, value, track)
		hand = _knobs.take(track, param, info, not live, _now())
		_push_moved(param, track)
	hand.value = fitted
	hand.since = _now()
	if not hand.records:
		return set_param(param, fitted, track)
	if track == GLOBAL:
		_stream.set_global(param, fitted)
	else:
		_stream.set_track_param(track, param, fitted)
	KnobTakes.note(hand, song.section, section_place())
	return true


## A drag holds a knob (`on`), or the pointer comes up from it: a hand on it
## is let go of then, and what it recorded written.
func hold_knob(param: String, track: int, on: bool) -> void:
	_knobs.hold(track, param, on)
	var hand: KnobTakes.Hand = _knobs.hand(track, param)
	if not on and hand != null:
		_let_go_of(hand)


## Where a knob is heard now: in a hand, where the hand has it; moved by the
## section playing, where its changes have it here (`moving_knobs`); else
## where the song has it (`get_param`). What a knob's ring and its value
## show, so that a knob moves by itself as its lane plays.
func knob_value(param: String, track: int = GLOBAL) -> float:
	if _nothing_moves():
		return get_param(param, track)
	var hand: KnobTakes.Hand = _knobs.hand(track, param)
	if hand != null:
		return hand.value
	var moved: Dictionary = _moved.get(track, NOTHING)
	if moved.has(param):
		return moved[param]
	return get_param(param, track)


## Whether a hand is recording a knob now (its ring shows it), or 0 for
## neither: 2 recording, 1 the section moves it by itself here.
func knob_state(param: String, track: int = GLOBAL) -> int:
	if _nothing_moves():
		return 0
	var hand: KnobTakes.Hand = _knobs.hand(track, param)
	if hand != null:
		return 2 if hand.records else 0
	return 1 if _moved.get(track, NOTHING).has(param) else 0


## The knobs of a track (or of the whole song, -1) moved now, by the hand or
## by the section playing, and where they are, by parameter: the section's
## changes worked out once a frame at the place heard (`section_place`), as
## the engine works them out.
func moving_knobs(track: int = GLOBAL) -> Dictionary:
	if _nothing_moves():
		return NOTHING
	var found: Dictionary = _moved.get(track, NOTHING)
	if _knobs.is_empty():
		return found
	var with_hands: Dictionary = found.duplicate()
	for hand: KnobTakes.Hand in _knobs.hands():
		if hand.track == track:
			with_hands[hand.param] = hand.value
	return with_hands


## Where the song is in the section heard, in steps, with the share of the
## step: `section_step` and how far into it the beat says it is.
func section_place() -> float:
	var into: float = beat_phase * Song.STEPS_PER_BEAT - float(step % Song.STEPS_PER_BEAT)
	if into < -0.5 or into >= 1.5:
		into = 0.0
	return section_step + clampf(into, 0.0, 0.999)


## Whether a hand takes a knob that is turned: the song playing, a knob that
## can change over time, turned smoothly (not stepped, which a click
## changes), a track's or the master's.
func _takes_knob(param: String, track: int) -> bool:
	if not playing or shares != null or _stream == null:
		return false
	var info: Dictionary = param_info(param, track)
	if info.is_empty() or info["curve"] == "step":
		return false
	if track != GLOBAL:
		return param != MUTE
	return info["group"] in MASTER_GROUPS and not param in Section.FIXED


## Whether any section's changes move a knob.
func _moves_anywhere(param: String, track: int) -> bool:
	for here: Section in song.sections:
		for change: Section.Change in here.changes:
			if change.track == track and change.param == param:
				return true
	return false


## The engine told every section's changes again but a knob's, which a hand
## has now (or with it again, let go of), if any section moves it.
func _push_moved(param: String, track: int) -> void:
	if song.is_plain() or not _moves_anywhere(param, track):
		return
	for index: int in song.sections.size():
		_push_changes(index)


## Once a frame: where each recording hand has its knob is noted at the
## place heard, and the hands left resting long enough are let go of.
func _knob_frame(now: float) -> void:
	if _knobs.is_empty():
		return
	for hand: KnobTakes.Hand in _knobs.hands():
		KnobTakes.note(hand, song.section, section_place())
	for hand: KnobTakes.Hand in _knobs.lingered(now):
		_let_go_of(hand)


## The hand lets go of a knob: what it recorded is written into the sections
## it played in (and the engine hears the song's own again outside it), and
## the knob's changes are heard again.
func _let_go_of(hand: KnobTakes.Hand) -> void:
	_knobs.drop(hand)
	if not hand.records:
		_push_moved(hand.param, hand.track)
		return
	if playing:
		KnobTakes.note(hand, song.section, section_place())
	var info: Dictionary = param_info(hand.param, hand.track)
	var rest: float = get_param(hand.param, hand.track)
	var wrote: bool = false
	for index: int in hand.places:
		if index < 0 or index >= song.sections.size():
			continue
		var here: Section = song.sections[index]
		var made: Array[Section.Change] = KnobTakes.written(
			here.changes,
			hand.points(index),
			hand.track,
			hand.param,
			info,
			rest,
			here.steps(),
			Section.MOST_CHANGES
		)
		if made.is_empty():
			_warn("section %d is full: the knob's movement could not be kept" % index)
			continue
		wrote = set_changes(index, made) or wrote
	if not wrote:
		_push_moved(hand.param, hand.track)
	# The engine back on the song's own, where nothing moves the knob.
	if hand.track == GLOBAL:
		_stream.set_global(hand.param, rest)
	else:
		_stream.set_track_param(hand.track, hand.param, rest)


## Every hand on a knob of `tracks` (all, if none are named) let go of.
func _let_go_of_knobs(tracks: Array[int] = []) -> void:
	if _stream == null:
		return
	for hand: KnobTakes.Hand in _knobs.hands():
		if tracks.is_empty() or hand.track in tracks:
			_let_go_of(hand)


## Whether no knob is in a hand or moved by the section heard now (what the
## section's changes do worked out first, once a frame): then every knob is
## where the song has it, the quick way.
func _nothing_moves() -> bool:
	var frame: int = Engine.get_process_frames()
	if frame != _moved_at:
		_moved_at = frame
		_work_out_moved()
	return _moved.is_empty() and _knobs.is_empty()


## The section heard's changes worked out at the place heard: what holds
## each knob (`_moved`), as the engine's overlay does.
func _work_out_moved() -> void:
	_moved.clear()
	if not playing or song.is_plain() or song.section >= song.sections.size():
		return
	var here: Section = song.sections[song.section]
	if here.changes.is_empty():
		return
	var order_of: int = hash([revision, song.section, song.get_instance_id()])
	if order_of != _moved_of:
		_moved_of = order_of
		_moved_order = KnobTakes.in_order(here.changes)
	var place: float = section_place()
	for change: Section.Change in _moved_order:
		if change.bar * Song.STEPS_PER_BAR > place + KnobTakes.NEAR:
			break
		var info: Dictionary = param_info(change.param, change.track)
		if info.is_empty():
			continue
		if not _moved.has(change.track):
			_moved[change.track] = {}
		_moved[change.track][change.param] = KnobTakes.along(change, place, info)


# --- mute and solo ---


## Mute or unmute a track. A muted track is silent at once, sends included,
## and no longer ducks or chokes other tracks; its notes keep their place, so
## a held chord is there again when it is unmuted. The mute is a parameter of
## the track (`mute`) and is saved with the song.
func set_mute(track: int, on: bool) -> void:
	set_param(MUTE, 1.0 if on else 0.0, track)


## Whether a track is muted in the song. Solo does not change this.
func is_muted(track: int) -> bool:
	return _has_track(track) and get_param(MUTE, track) >= 0.5


## Solo a track, or take its solo away. While any track is soloed, every
## track that is not is silent, whatever its mute says; a muted track stays
## muted even when soloed. Several tracks can be soloed together. Solo is
## played, not saved: it is forgotten when a song is loaded.
func set_solo(track: int, on: bool) -> void:
	if not _has_track(track) or on == _solo.has(track):
		return
	if on:
		_solo[track] = true
	else:
		_solo.erase(track)
	_push_mutes()
	song_changed.emit()


func is_solo(track: int) -> bool:
	return _solo.has(track)


## Take every solo away.
func clear_solo() -> void:
	if _solo.is_empty():
		return
	_solo.clear()
	_push_mutes()
	song_changed.emit()


## Whether a track is let through right now: not muted, and soloed if
## anything is.
func is_audible(track: int) -> bool:
	return _has_track(track) and not is_muted(track) and (_solo.is_empty() or _solo.has(track))


# --- patches ---


## Copy a patch's values onto a track. `Patch.library(track.kind)` lists the
## ones that fit. Returns false, and warns, if the patch
## is for another kind of track.
func apply_patch(track: int, patch: Patch) -> bool:
	if not _has_track(track) or patch == null or patch.kind != song.tracks[track].kind:
		_warn("that patch does not fit track %d" % track)
		return false
	for param: String in patch.params:
		set_param(param, patch.params[param], track)
	song.tracks[track].patch = patch.name
	song_changed.emit()
	return true


## Put a kit on the drums: every drum track the kit names gets that patch
## (`Kit.library()` lists the kits, `Kit.find("Dusty")` gets one). The song
## remembers the kit's name in `song.kit`. Returns false, and warns, if one of
## its patches is missing; the others are applied all the same.
func apply_kit(kit: Kit, of_set: int = 0) -> bool:
	if kit == null:
		_warn("there is no such kit")
		return false
	var complete: bool = true
	for index: int in song.drum_tracks(of_set):
		var track: Track = song.tracks[index]
		if not kit.patches.has(track.part_id):
			continue
		var patch: Patch = Patch.find(track.kind, kit.patches[track.part_id])
		if patch == null:
			_warn(
				(
					'kit "%s": there is no %s patch "%s"'
					% [kit.name, track.kind, kit.patches[track.part_id]]
				)
			)
			complete = false
		else:
			apply_patch(index, patch)
	# The song's kit is the first drum machine's.
	if of_set == 0:
		song.kit = kit.name
	song_changed.emit()
	return complete


## Have the engine play a sound on a track for now, without the song taking
## it: a sound heard as the pointer passes over it on a synthesizer's SOUNDS
## page (iteration 15, package D). The song keeps its own sound, saved and
## shown (`get_param`); `hear_own` gives it back to the ears, as does any
## `set_param` of a knob of it (that knob only), `apply_patch` or a song
## loaded. What the engine plays is `heard_param`. What a patch leaves to
## the song (`Patch.NOT_IN_A_PATCH`: the pan, the mute...) is not touched.
func hear_sound(track: int, params: Dictionary[String, float]) -> void:
	if not _has_track(track):
		return
	_stir()
	for param: String in params:
		var info: Dictionary = param_info(param, track)
		if info.is_empty() or param in Patch.NOT_IN_A_PATCH:
			continue
		_stream.set_track_param(track, param, Param.fit(info, params[param]))


## The engine plays a track's own sound again, every knob as the song has
## it: the end of `hear_sound`.
func hear_own(track: int) -> void:
	if not _has_track(track):
		return
	for param: String in _track_params[track]:
		if param != MUTE:
			_stream.set_track_param(track, param, get_param(param, track))


## What the engine plays a track's knob at right now: the song's own
## (`get_param`), unless a sound is being heard over it (`hear_sound`). NaN
## if there is no such knob.
func heard_param(param: String, track: int) -> float:
	if param_info(param, track).is_empty():
		return NAN
	return _stream.get_track_param(track, param)


## Where a track reads its wavetable right now, 0 to 1 (as the engine
## reports it a mix ago: its envelope, velocity and LFO included), or -1
## while none of its voices reads one. For a picture on a synthesizer's
## SHAPE page.
func wave_position(track: int) -> float:
	if resting or track < 0 or track >= _wave_positions.size():
		return -1.0
	return _wave_positions[track]


## What moves a synth track's newest voice right now (iteration 16, package
## B), as the engine reports it a mix ago, by the names of
## `describe()["motion"]`: `lfo1_phase` and `lfo2_phase` (where each LFO is
## in its cycle, 0 to 1), `lfo1_reach` and `lfo2_reach` (how far its delay
## and fade let it reach, 0 to 1), `env2` (the second envelope, 0 to 1), and
## what the modulation matrix adds to each of its targets in their units
## (`pitch` and `osc2_pitch` in semitones, `cutoff` in octaves,
## `resonance`, `level` and `wave_position` in their own, `pan`,
## `lfo1_depth`). Empty while resting or for a track there is not. For the
## pictures and the rings of a synthesizer's SHAPE page.
func motion(track: int) -> Dictionary[String, float]:
	var found: Dictionary[String, float] = {}
	var names: PackedStringArray = _description.get("motion", PackedStringArray())
	var from: int = track * names.size()
	if resting or track < 0 or names.is_empty() or from + names.size() > _motion.size():
		return found
	for index: int in names.size():
		found[names[index]] = _motion[from + index]
	return found


## The shape of a wavetable's frame at a position (0 to 1): `points` values
## over one cycle, about -1 to 1, blended between the frames either side as
## the oscillator reads it; empty for an unknown table. Read from the tables
## every engine shares: anything may ask, as often as it draws.
func wave_frame(table: int, position: float, points: int) -> PackedFloat32Array:
	return _stream.wave_frame(table, position, points)


## How many frames a wavetable has (0 for an unknown one).
func wave_frames(table: int) -> int:
	return _stream.wave_frames(table)


## How loud a synth track's filter, set by these knobs (`filter_type`,
## `filter_slope`, `cutoff`, `resonance`), lets each frequency of `hertz`
## through, in dB, as the engine works out its voices' filters (the vowel
## filter's formants where a voice's are): for a picture. Anything may ask,
## as often as it draws (iteration 16, package A).
func filter_curve(
	type: float, slope: float, cutoff: float, resonance: float, hertz: PackedFloat32Array
) -> PackedFloat32Array:
	return _stream.filter_curve(type, slope, cutoff, resonance, hertz)


## The curve a synth track's drive bends a voice by, at `drive` and its
## `drive_shape`: what comes out for `points` inputs evenly from -1 to 1, the
## level brought back as the engine brings it back; the straight line at 0.
func drive_curve(drive: float, shape: float, points: int) -> PackedFloat32Array:
	return _stream.drive_curve(drive, shape, points)


## Keep a track's sound as a patch under a name: every parameter of the sound,
## but not its place in the mix. It is written to the player's own patches
## unless a path is given; `group` is the sort of sound it is (the family it
## was made from: `Patch.GROUPS`), or none. Returns the patch, or null if it
## could not be written.
func save_patch(track: int, patch_name: String, path: String = "", group: String = "") -> Patch:
	if not _has_track(track):
		return null
	var patch: Patch = Patch.new()
	patch.name = patch_name
	patch.group = group
	patch.kind = song.tracks[track].kind
	for param: String in _track_params[track]:
		if not param in Patch.NOT_IN_A_PATCH:
			patch.params[param] = get_param(param, track)
	var target: String = Patch.user_path(patch.kind, patch_name) if path.is_empty() else path
	if patch.save_file(target) != OK:
		_warn("could not write %s" % target)
		return null
	song.tracks[track].patch = patch_name
	song_changed.emit()
	return patch


# --- songs ---


## Replace the whole song. It starts from the top if the loop is running.
## Values outside the engine's ranges are clamped and unknown parameters are
## dropped, each with a warning.
func load_song(new_song: Song) -> void:
	if shares != null and not _syncing:
		# A song of its own, from the top: nothing of the other's to keep.
		_stop_sharing(false)
	song = new_song
	selected = clampi(selected, 0, song.tracks.size() - 1)
	entry = maxi(song.entry_of(song.section), 0)
	ended = false
	_start_entry = -1
	section_step = 0
	section_bar = 0
	song_place = song.entry_start(entry)
	song_bar = song_place / Song.STEPS_PER_BAR
	for message: String in song.warnings:
		_warn(message)
	_takes.clear()
	_rolls.clear()
	_solo.clear()
	# A knob in the hand was the song before's: nothing of it is written.
	_knobs = KnobTakes.new()
	_moved_of = -1
	# The engine's reset calls off whatever was on its way.
	_handovers.forget()
	_push_song()
	_ceilings.fill(0.0)
	if playing:
		set_playing(false)
		set_playing(true)
	if resting:
		_rest.restart(_now(), _frames_rendered())
	_loaded_at_frame = _frames_rendered()
	song_loaded.emit()
	chords_changed.emit()
	song_changed.emit()


## Load a song file: a template from `Song.TEMPLATE_DIR`, or one the player
## saved in `Song.USER_DIR`. Returns false, warns and keeps the current song
## if the file is not a song.
func open_song(path: String) -> bool:
	var loaded: Song = Song.load_file(path)
	if loaded == null:
		_warn("%s is not a song file" % path)
		return false
	load_song(loaded)
	return true


## Save the song. With no path it goes to the player's own songs, in a file
## named after the song. Returns the path written, or "" if it failed.
func save_song(path: String = "") -> String:
	var target: String = path
	if target.is_empty():
		var file: String = "%s.%s" % [Song.file_name(song.name), Song.EXTENSION]
		target = Song.USER_DIR.path_join(file)
	if song.save_file(target) != OK:
		_warn("could not write %s" % target)
		return ""
	return target


## Stop the engine, and every other song player's in the tree, and wait for
## Godot's mixer to let go of them. Call before quitting: a stream still
## playing at exit is reported as a leaked instance.
func shut_down() -> void:
	var playbacks: Array[WeakRef] = []
	for player: Node in get_tree().get_nodes_in_group(PLAYERS):
		var playback: WeakRef = (player as SongPlayer)._stop()
		if playback != null:
			playbacks.append(playback)
	var deadline: int = Time.get_ticks_msec() + SHUT_DOWN_TIMEOUT_MSEC
	var held: Callable = func(playback: WeakRef) -> bool: return playback.get_ref() != null
	while playbacks.any(held) and Time.get_ticks_msec() < deadline:
		await get_tree().process_frame


## Stop the engine. Returns the playback to wait for, or null.
func _stop() -> WeakRef:
	# A player resting is paused, which is not playing, and must be stopped
	# all the same.
	if _player == null or not (_player.playing or _player.stream_paused):
		return null
	var playback: WeakRef = weakref(_player.get_stream_playback())
	_stream.set_playing(false)
	_player.stop()
	return playback


## Name the kit the drums' sounds came from. Only a label, like a track's
## patch: for whatever sets the drums' sounds itself (a cartridge does).
func set_kit_label(label: String) -> void:
	song.kit = label
	song_changed.emit()


# --- sharing a song, and resting ---


## Play `other`'s song, as it is now, through `other`'s engine: this
## player's own engine rests, what it publishes is `other`'s (its playhead,
## its levels, whether it plays), and notes played by hand on it sound on
## `other`'s engine. Its `song` is a copy of `other`'s, which the
## instruments that play this player show; calling `share` again takes it
## again (when `other.revision` has moved on). Until something is changed
## here: then the song is this player's own, where it is (`own`). The studio
## shares the party's song this way: one song, one engine, heard in both
## rooms. Null, or itself, does nothing.
func share(other: SongPlayer) -> void:
	if other == null or other == self:
		return
	var was: SongPlayer = shares
	if was != null and was != other:
		_hand_back(was)
	_syncing = true
	shares = other
	_live = other._stream
	shared_revision = other.revision
	resting = true
	playing = other.playing
	load_song(other.song.copy())
	set_playing(other.playing)
	_syncing = false
	if was != other:
		shared_changed.emit()


## Take the song that is shared (`share`) as this player's own, where it is:
## its engine wakes and joins the other's, so that it carries on in step,
## and then plays alone; the notes that would be sounding are struck.
## Whatever is held on the other's engine from here (a lane, the fill) comes
## over. Nothing if it shares nothing.
func own() -> void:
	_stop_sharing(true)


func _stop_sharing(in_step: bool) -> void:
	if shares == null:
		return
	var leader: SongPlayer = shares
	shares = null
	_live = _stream
	_hand_back(leader)
	_wake_from = leader if in_step else null
	_wake_skips = in_step
	resting = false
	_wake_from = null
	_wake_skips = true
	shared_changed.emit()


## Let go of what this player held on the engine of the one it shared with.
func _hand_back(leader: SongPlayer) -> void:
	for track: int in _lanes_lent:
		leader._stream.hold_lane(track, false)
	_lanes_lent.clear()
	if _fill_lent:
		leader._stream.set_global("fill", 0.0)
		_fill_lent = false


func _on_song_changed() -> void:
	# Another section shown is not a change to the song.
	if _switching:
		return
	revision += 1
	if shares != null and not _syncing:
		own()


## Something is about to sound on a player that rests only because it is
## still: its engine wakes first, so that it is heard.
func _stir() -> void:
	_still_for = 0.0
	if resting and shares == null and not unheard:
		resting = false


## The engines that notes played by hand go to: its own, and the one of the
## player whose song it shares.
func _streams() -> Array[GrooveboxStream]:
	var both: Array[GrooveboxStream] = [_stream]
	if _live != _stream:
		both.append(_live)
	return both


func _frames_rendered() -> int:
	return _stream.get_state()["frames_rendered"]


## The engine rests (paused: not mixed at all), keeping the song's place by
## the clock from here; or it wakes.
func _rest_engine(on: bool) -> void:
	# Not yet in the tree, or stopped for good (quitting).
	if _player == null or not (_player.playing or _player.stream_paused):
		return
	if not on:
		_wake(_wake_from, _wake_skips)
		return
	var now: float = _now()
	var into: float = _heard_place(now) - step if playing else 0.0
	var count: int = _count if playing else 0
	_rest.begin(count, into, step, now, _frames_rendered(), song.tracks.size())
	_rest.song_top = count - (song_place if playing else song.entry_start(entry))
	_waking = false
	# Resting before it has joined: it plays alone, where it is, when it wakes.
	if _joining:
		_joining = false
		_stream.follow(null)
	_player.stream_paused = true


## Whether a player locked to another's clock (`locked_to`) follows it now:
## while that one plays and its engine runs, unless it `plays_alone`.
func _locks_now() -> bool:
	return locked_to != null and locked_to.playing and not locked_to.resting and not plays_alone


## Follow the clock this player is locked to, or play alone. (A paused
## engine on either side has to be joined again: they are lined up by the
## frames each has mixed.)
func _lock(on: bool) -> void:
	AudioServer.lock()
	_stream.follow(locked_to._clock_stream() if on and locked_to != null else null)
	AudioServer.unlock()


## The engine is mixed again. From `leader` (a player playing the same song,
## in step) it takes the song where that one is, by following its clock a
## moment; otherwise, if `skips`, it is moved on by the time it rested, so
## that the song is where it would have been. Either way the synth notes that
## would be sounding there are struck, since the engine only plays what is
## yet to begin.
func _wake(leader: SongPlayer, skips: bool) -> void:
	var now: float = _now()
	var frames: int = _frames_rendered()
	var at: float = _rest.song_place(now, song.tempo, playing, song.length)
	if leader != null:
		# Where the one it took the song from is: its entry and section too.
		if leader.entry < song.arrangement.size() and leader.song.section < song.sections.size():
			_arrive(leader.entry, leader.song.section)
	elif not song.is_plain() and playing:
		var counted: float = _rest.place(now, song.tempo, true)
		at = maxi(_rest_step(floori(counted)), 0) + (counted - floorf(counted))
	_woke_at = frames
	_waking = true
	_mirror = leader
	_reports.clear()
	AudioServer.lock()
	_player.stream_paused = false
	var locked: bool = leader == null and _locks_now()
	if leader != null:
		_stream.set_playing(playing)
		if playing:
			_joining = _stream.follow(leader._clock_stream())
		at = leader._heard_place(now)
	elif locked:
		# On the clock it is locked to, wherever that is now (its engine
		# joins it there; nothing to skip).
		_stream.follow(locked_to._clock_stream())
	elif skips and playing and _stream.is_playing():
		_stream.skip(_rest.frames_missed(now, AudioServer.get_mix_rate(), frames))
	AudioServer.unlock()
	if skips and not locked:
		_chase(at)


## The engine whose clock this player's song plays to.
func _clock_stream() -> GrooveboxStream:
	return shares._clock_stream() if shares != null else _stream


## Strike the synth notes that would be sounding at `at` (a place in the
## song, in steps), each for what is left of it: an engine that takes a song
## up in the middle plays only what is yet to begin, so a chord held over the
## bar would be missing until the next.
func _chase(at: float) -> void:
	if not playing:
		return
	for index: int in song.tracks.size():
		var track: Track = song.tracks[index]
		if track.is_drum() or not is_audible(index):
			continue
		var here: float = fposmod(at, track.length)
		for note: Note in track.notes:
			var into: float = fposmod(here - note.step, track.length)
			var left: float = note.length - into
			if into > 0.0 and left >= 0.75:
				_stream.play_note(index, note.pitch, note.velocity, ceili(left))


## Publish what another player publishes: the one whose song this one shares,
## or the one it took the song from while its own engine has yet to say
## anything.
func _publish_from(other: SongPlayer) -> void:
	beat_phase = other.beat_phase
	bar_phase = other.bar_phase
	bar = other.bar
	bar_count = other.bar_count
	_count = other._count
	_free = other._free
	filter_open = other.filter_open
	fx = other.fx
	filling = other.filling
	output_peak = other.output_peak
	_levels = other._levels
	_notes = other._notes
	_voices = other._voices
	for effect: StringName in other._deck:
		_deck[effect] = other._deck[effect]
	_published_at = other._published_at
	if shares != null:
		playing = other.playing
	var other_section: int = other.song.section
	if other_section < song.sections.size() and other.entry < song.arrangement.size():
		if other.entry != entry or other_section != song.section:
			_arrive(other.entry, other_section)
	section_step = other.section_step
	section_bar = other.section_bar
	song_place = other.song_place
	song_bar = other.song_bar
	if other.ended and not ended:
		ended = true
		song_ended.emit()
	ended = other.ended
	_publish_step(other.step if other.step < song.length else 0)


## Publish the song as data at the place the clock says (`SongRest`).
func _publish_resting(now: float) -> void:
	var step_of: Callable = Callable() if song.is_plain() else _rest_step
	var heard: int = _rest.advance(self, now, step_of)
	if heard < 0:
		# A song that does not go round, at its end.
		heard = 0
		if playing and not ended:
			_end()
			return
	_levels = _rest.levels
	_notes = _rest.notes
	_voices = _rest.voices
	_published_at = now
	filling = false
	output_peak = 0.0
	if not playing:
		beat_phase = 0.0
		bar_phase = 0.0
		bar = 0
		bar_count = 0
		_publish_step(0)
		return
	var at: float = _rest.place(now, song.tempo, true)
	_count = floori(at)
	_free = _count if song.is_plain() else section_step
	bar_count = _count / Song.STEPS_PER_BAR
	beat_phase = (heard % Song.STEPS_PER_BEAT + (at - floorf(at))) / Song.STEPS_PER_BEAT
	bar = heard / Song.STEPS_PER_BAR
	var beat: int = (heard % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT
	bar_phase = (beat + beat_phase) / (Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT)
	if song.is_plain():
		section_step = heard
		song_place = heard
	section_bar = section_step / Song.STEPS_PER_BAR
	song_bar = song_place / Song.STEPS_PER_BAR
	_publish_step(heard)


## For a song of sections resting: the step of its section's loop that step
## `count` (since the transport started) plays, moving the song on to the
## entry it falls in; -1 past the end of a song that does not go round.
func _rest_step(count: int) -> int:
	var place: int = count - _rest.song_top
	var total: int = maxi(song.total_steps(), 1)
	if place >= total:
		if not goes_round:
			return -1
		place = posmod(place, total)
	var at: Vector3i = song.locate(maxi(place, 0))
	if at.x < 0:
		return -1
	if at.x != entry or at.y != song.section:
		_arrive(at.x, at.y)
	section_step = at.z
	song_place = place
	return at.z % maxi(song.length, 1)


func _publish_step(heard: int) -> void:
	if heard != step:
		step = heard
		if playing:
			step_started.emit(step)


# --- handing over on a bar line ---


## Hand some tracks a whole new pattern and sound, to take over together
## exactly on a bar line: what a cartridge poured into an instrument, or a
## rack moving on to its next section, does. `source` is a song that is not
## the one playing; each of its `tracks` is taken whole: notes, length, every
## parameter (one it does not set is the engine's default) and patch label.
## `settings` names song-wide values to take from it too: `tempo`, `swing`,
## `kit` (the label) or any other parameter of the song but `length`. The
## tempo changes exactly on the bar line.
##
## `at_bar` counts like `bar_count`: 0 is the first bar since the loop
## started. With `NEXT_BAR` it is the first bar line the engine has not
## reached. The engine reads a step ahead of what is heard (and the output
## delay comes on top), so one asked for less than about a step before its
## bar line is heard, or for a bar that has gone by, takes over on the next
## bar line. With `restart` the song starts again from its top on that bar
## line, so every track starts its loop there. While the loop is stopped, or
## as it starts or stops, it takes over at once.
##
## A new part comes in where the song is: a four-bar part handed over on the
## song's third bar starts on its own third bar, unless `restart`. The notes
## the old part was holding end on the bar line. In a song of sections it
## comes into the section playing on its bar line (into the one shown, if it
## lands at once): that section's patterns are replaced, and the sound,
## which is the song's, everywhere.
##
## Until it is heard taking over, `song` keeps what is playing, and edits to
## those tracks are heard as usual until the bar line, then replaced; edits
## made between the bar line and `handed_over` are lost. Then `song` has
## what it brought and `handed_over` is emitted.
##
## `into_section` is the section its notes come into, if not the one shown
## now (the stage's mixer hands the sound of the section it switches to
## into that section, on the bar line the switch lands on).
##
## Returns an id for `handed_over` and `cancel_hand_over`, or -1, with a
## warning, if it cannot be done: a track or setting that is on its way in
## another handover (`is_handing_over`), or too many at once (8).
func hand_over(
	source: Song,
	tracks: Array[int],
	at_bar: int = NEXT_BAR,
	settings: PackedStringArray = PackedStringArray(),
	restart: bool = false,
	into_section: int = -1
) -> int:
	if shares != null and not _syncing:
		own()
	# A player resting because it is still wakes to take it: a handover is
	# heard landing only by an engine that renders. (One resting because it
	# is unheard wakes in its next frame, and rests again once it has landed:
	# `_process`.)
	_stir()
	var flight: Handovers.Flight = _handovers.begin()
	if flight == null:
		_warn("too many handovers on their way at once")
		return -1
	for track: int in tracks:
		if not _has_track(track) or not _hand_over_track(flight, source.tracks[track], track):
			_handovers.drop(flight)
			_warn("track %d cannot be handed over now" % track)
			return -1
	for setting: String in settings:
		if not _hand_over_setting(flight, source, setting):
			_handovers.drop(flight)
			_warn('"%s" cannot be handed over now' % setting)
			return -1
	var section_index: int = into_section if into_section >= 0 else song.section
	_handovers.queue(flight, at_bar, restart, mini(section_index, song.sections.size() - 1))
	return flight.id


## Call off a handover that has not started taking over. True if it will
## not; false if it is taking over (in the step before its bar line, or
## after) or is gone.
func cancel_hand_over(id: int) -> bool:
	return _handovers.cancel(id)


## Whether a track is on its way in a handover that has not been heard
## taking over yet: it cannot be handed over again until it has.
func is_handing_over(track: int) -> bool:
	return _handovers.holds(track)


## Have another stream play to this one's clock: at this song's tempo, on the
## same steps and the same place in the bar, starting and stopping with this
## loop, with its own notes and sounds, and never drifting. Its own
## sequencer must be started too (`set_playing(true)` on it). Start its
## `AudioStreamPlayer` (on a bus of its own) first, and call this again
## whenever that player has been stopped or paused: the two are lined up by
## the frames each has mixed. `stream.follow(null)` lets it play on its own
## again. Returns false if it could not be done.
func lead(stream: GrooveboxStream) -> bool:
	# Playing another's song, the clock it plays to is that one's.
	if shares != null:
		return shares.lead(stream)
	# Both streams' frame counts are read while nothing is being mixed.
	AudioServer.lock()
	var done: bool = stream.follow(_stream)
	AudioServer.unlock()
	return done


## Play this song to another player's clock: the party's (`Music`) or the
## studio's. Its own notes and sounds, the leader's tempo, steps and bar
## lines, starting and stopping with the leader (and only while this one is
## started too). A cartridge previewed over the loop is a player of its own
## that follows the song where the player is, and is told to follow the
## other one on going through the door. `null` plays on its own again, from
## where it is. Call it again if this player's sound was stopped or paused.
## Returns false if it could not be done (following itself, or in a circle).
func follow(leader: SongPlayer) -> bool:
	if leader == null:
		_stream.follow(null)
		return true
	return leader != self and leader.lead(_stream)


## Whether this player has been told to follow another (`follow`).
func is_following() -> bool:
	return _stream.is_following()


func _hand_over_track(flight: Handovers.Flight, from: Track, track: int) -> bool:
	var copy: Track = from.copy()
	copy.length = int(Param.fit(_globals["length"], from.length))
	_load_params(copy.params, _track_params[track], String(copy.id))
	var heard: bool = copy.params.get(MUTE, 0.0) < 0.5 and (_solo.is_empty() or _solo.has(track))
	return _handovers.add_track(flight, track, copy, heard)


func _hand_over_setting(flight: Handovers.Flight, source: Song, setting: String) -> bool:
	if setting == KIT_LABEL:
		flight.settings[setting] = source.kit
		return true
	var info: Dictionary = param_info(setting)
	if info.is_empty() or setting == "length" or info["group"] in PLAYED_GROUPS:
		return false
	var own: Dictionary[String, float] = {"tempo": source.tempo, "swing": source.swing}
	var value: float = own.get(setting, source.params.get(setting, info["default"]))
	return _handovers.add_global(flight, setting, Param.fit(info, value))


## A handover has been heard taking over: the song is what it brought, in
## the section it came into.
func _take(flight: Handovers.Flight) -> void:
	var into: int = clampi(flight.section, 0, song.sections.size() - 1)
	for index: int in flight.tracks.size():
		var track: int = flight.tracks[index]
		song.tracks[track].take_sound(flight.copies[index])
		var loop: TrackPattern = song.sections[into].patterns[track]
		loop.take(flight.copies[index].pattern)
		# The engine took it into one section: the others that share the loop
		# are given it now (none of them is playing: `into` is).
		for other: int in SectionLoops.others(song, into, track):
			_push_notes_into(other, track)
			_stream.set_section_length(other, track, loop.length)
	song.update_length()
	for setting: String in flight.settings:
		match setting:
			"tempo":
				song.tempo = flight.settings[setting]
			"swing":
				song.swing = flight.settings[setting]
			KIT_LABEL:
				song.kit = flight.settings[setting]
			_:
				song.params[setting] = flight.settings[setting]
	# A solo may have changed while it was on its way.
	_push_mutes()
	handed_over.emit(flight.id, flight.bar)
	song_changed.emit()


# --- the engine ---


## Reads what the engine has and checks that `Song` and `Note` agree with it.
## The tracks need no checking: a song is built from the same description.
func _read_description() -> void:
	_description = _stream.describe()
	assert(_description["max_steps"] == Song.MAX_STEPS, "Song.MAX_STEPS must be the engine's")
	assert(_description["notes_per_step"] == Song.NOTES_PER_STEP, "Song.NOTES_PER_STEP likewise")
	assert(_description["steps_per_bar"] == Song.STEPS_PER_BAR, "Song.STEPS_PER_BAR likewise")
	assert(_description["max_nudge"] == Note.MAX_NUDGE, "Note.MAX_NUDGE likewise")
	assert(_description["max_repeat"] == Note.MAX_REPEAT, "Note.MAX_REPEAT likewise")
	for info: Dictionary in _description["globals"]:
		_globals[info["name"]] = _tidy(info)
	var rates: PackedStringArray = _globals["roll_rate"]["choices"]
	assert(rates.size() == ROLL_SPACINGS.size(), "ROLL_SPACINGS must list the engine's roll rates")
	for effect: String in _description.get("deck", PackedStringArray()):
		_deck_names.append(StringName(effect))
	var described: Array = _description["tracks"]
	assert(described.size() == song.tracks.size(), "a song has the engine's tracks")
	for index: int in described.size():
		var by_name: Dictionary[String, Dictionary] = {}
		for info: Dictionary in described[index]["params"]:
			by_name[info["name"]] = _tidy(info)
		_track_params.append(by_name)


## The engine works in 32-bit floats, so its 0.3 arrives as 0.30000001192.
func _tidy(info: Dictionary) -> Dictionary:
	for field: String in ["min", "max", "default"]:
		info[field] = Song.tidy(info[field])
	return info


func _has_track(track: int) -> bool:
	return track >= 0 and track < song.tracks.size()


func _warn(message: String) -> void:
	print("music: ", message)
	warned.emit(message)


## Hand the whole song to the engine. A song only says where it differs from
## the engine's defaults, so the engine is reset first.
func _push_song() -> void:
	_stream.reset()
	song.tempo = _load_value(_globals["tempo"], song.tempo, "song")
	song.swing = _load_value(_globals["swing"], song.swing, "song")
	_stream.set_global("tempo", song.tempo)
	_stream.set_global("swing", song.swing)
	_load_params(song.params, _globals, "song")
	for param: String in song.params:
		_stream.set_global(param, song.params[param])
	for index: int in song.tracks.size():
		var track: Track = song.tracks[index]
		_load_params(track.params, _track_params[index], track.id)
		for param: String in track.params:
			_stream.set_track_param(index, param, track.params[param])
	# Every section's patterns, and back to the one shown.
	var shown: int = song.section
	for section_index: int in song.sections.size():
		song.section = section_index
		_push_patterns()
	song.section = shown
	_push_lengths()
	_push_structure()
	_stream.set_ends(not goes_round)
	_stream.set_holds(holds_section)
	_push_mutes()


## Gives the engine the patterns of the section shown, in that section only:
## every track's notes and length.
func _push_patterns() -> void:
	for track: Track in song.tracks:
		track.length = int(_load_value(_globals["length"], track.length, track.id))
	song.update_length()
	_push_lengths(true)
	for index: int in song.tracks.size():
		_push_notes_into(song.section, index)


## Tell the engine whether a track is to be heard: its own mute, and solo.
func _push_mute(track: int) -> void:
	_stream.set_track_param(track, MUTE, 0.0 if is_audible(track) else 1.0)


func _push_mutes() -> void:
	for index: int in song.tracks.size():
		_push_mute(index)


## Puts right the parameters of a song that is being loaded: drops the ones
## the engine does not have or that are not stored, and clamps the rest.
func _load_params(
	values: Dictionary[String, float], known: Dictionary[String, Dictionary], where: String
) -> void:
	for param: String in values.keys():
		if not known.has(param):
			_warn('%s: there is no parameter "%s"' % [where, param])
			values.erase(param)
		elif known[param]["group"] in PLAYED_GROUPS:
			_warn('%s: "%s" is played, not stored in a song' % [where, param])
			values.erase(param)
		else:
			values[param] = _load_value(known[param], values[param], where)


func _load_value(info: Dictionary, value: float, where: String) -> float:
	var fitted: float = Param.fit(info, value)
	if fitted != value:
		_warn(
			(
				"%s: %s is %s, outside %s to %s"
				% [where, info["name"], value, info["min"], info["max"]]
			)
		)
	return fitted


## Give the engine every track's length in the section shown (and in every
## section that shares its loop, unless `only_shown`), and the song's (the
## longest), which the engine needs for none of them but keeps in step.
func _push_lengths(only_shown: bool = false) -> void:
	_stream.set_global("length", song.length)
	for index: int in song.tracks.size():
		var length: int = song.tracks[index].length
		if only_shown:
			_stream.set_section_length(song.section, index, length)
			continue
		for sharer: int in _loop_sections(index):
			_stream.set_section_length(sharer, index, length)


## Make one track `steps` long, filling what is new by repeating what was
## there if asked, as `set_length` describes. Tells the engine the notes, not
## the length.
func _resize(index: int, steps: int, repeat: bool) -> void:
	var track: Track = song.tracks[index]
	var old: int = track.length
	song.set_track_length(index, steps)
	if not repeat or steps <= old:
		return
	for at_step: int in range(old, steps):
		track.clear_step(at_step)
		for note: Note in track.notes_at(at_step % old):
			track.put(note.moved_to(at_step))
	_push_notes(index)


## Give the engine every note of a track, in the section shown and in every
## section that shares its loop.
func _push_notes(track: int) -> void:
	for index: int in _loop_sections(track):
		_push_notes_into(index, track)


## Give the engine every note of a track's loop in one section.
func _push_notes_into(index: int, track: int) -> void:
	_stream.clear_section_track(index, track)
	var loop: TrackPattern = song.sections[index].patterns[track]
	var last: int = -1
	for note: Note in loop.notes:
		if note.step != last:
			last = note.step
			_push_step_into(index, track, last)


## Give the engine the notes that start on one step of a track, in the
## section shown and in every section that shares its loop.
func _push_step(track: int, at_step: int) -> void:
	for index: int in _loop_sections(track):
		_push_step_into(index, track, at_step)


func _push_step_into(index: int, track: int, at_step: int) -> void:
	var arrays: Array[PackedInt32Array] = Handovers.note_fields(
		song.sections[index].patterns[track].notes_at(at_step)
	)
	_stream.set_section_notes(
		index, track, at_step, arrays[0], arrays[1], arrays[2], arrays[3], arrays[4], arrays[5]
	)


## The sections an edit of the shown section's loop of a track is heard in:
## it, and every section that shares the loop (iteration 15, package G). The
## engine keeps each section's patterns apart, so each is told.
func _loop_sections(track: int) -> PackedInt32Array:
	if song.sections.size() == 1:
		return PackedInt32Array([song.section])
	return SectionLoops.sharers(song, song.section, track)


# --- recording ---


func _now() -> float:
	if _in_movie:
		# A fixed time a frame (`--fixed-fps`), with the audio mixed in step:
		# the frame's own length, whatever the world's speed is (the god mode's
		# toy, `Engine.time_scale`, which the audio does not follow).
		return Engine.get_process_frames() * get_process_delta_time() / Engine.time_scale
	return Time.get_ticks_usec() / 1000000.0


func _step_seconds() -> float:
	# Locked to another's clock, it plays at that one's tempo.
	var tempo: float = locked_to.song.tempo if locked_to != null and _locks_now() else song.tempo
	return 60.0 / tempo / Song.STEPS_PER_BEAT


## Start recording a note that was just played, if recording is on. `length`
## is 0 for a key that is being held.
func _begin_take(track: int, midi_pitch: int, velocity: int, length: int) -> void:
	if not records(track) or not playing or not _live.is_playing():
		return
	var now: float = _now()
	var place: Vector2 = _nearest(_heard_place(now))
	var nearest: int = int(place.x)
	var ahead: float = place.y
	var take: Take = Take.new()
	take.track = track
	take.pitch = midi_pitch
	take.velocity = velocity
	take.step = posmod(nearest, song.tracks[track].length)
	take.section = song.section
	take.pressed_at = now
	take.due_at = now + maxf(ahead, 0.0) * _step_seconds() + RECORD_MARGIN
	take.length = length
	_takes.append(take)


## The step nearest a place in the loop (in steps, as `_heard_place`), given
## that swing makes every second one late, and how far ahead of the place it
## is: (step, steps ahead).
func _nearest(heard: float) -> Vector2:
	var nearest: int = 0
	var ahead: float = INF
	for candidate: int in [floori(heard) - 1, floori(heard), floori(heard) + 1]:
		var late: float = song.swing / 3.0 if posmod(candidate, 2) == 1 else 0.0
		if absf(candidate + late - heard) < absf(ahead):
			nearest = candidate
			ahead = candidate + late - heard
	return Vector2(nearest, ahead)


## Where the loop is as heard, in steps from the start of the pattern: the
## step the playhead is on plus how far into it, read off the beat, which
## runs evenly.
func _heard_place(now: float) -> float:
	var into_beat: float = beat_phase * Song.STEPS_PER_BEAT - step % Song.STEPS_PER_BEAT
	into_beat = fposmod(into_beat + 2.0, Song.STEPS_PER_BEAT) - 2.0
	return step + into_beat + (now - _published_at) / _step_seconds()


func _steps_held(take: Take, now: float) -> int:
	return clampi(roundi((now - take.pressed_at) / _step_seconds()), 1, song.length)


## Write the recorded notes whose key is up and whose step has gone by.
func _write_takes(now: float) -> void:
	for take: Take in _takes.duplicate():
		if take.length > 0 and now >= take.due_at:
			_takes.erase(take)
			_put_take(take)


## Write every recorded note now, as long as it has been held so far: of
## these tracks, or of every track if none are given. With `unless_recorded`
## a track still recording (`records`: its own REC or the song player's)
## keeps its notes being recorded.
func _finish_takes(of_tracks: Array[int] = [], unless_recorded: bool = false) -> void:
	var now: float = _now()
	for take: Take in _takes.duplicate():
		if not of_tracks.is_empty() and not take.track in of_tracks:
			continue
		if unless_recorded and records(take.track):
			continue
		if take.length == 0:
			take.length = _steps_held(take, now)
		_takes.erase(take)
		_put_take(take)


## Writes a recorded note into the section it was played in: one played at
## the end of a section that has gone by goes there, not into the next.
func _put_take(take: Take) -> void:
	if take.section == song.section or take.section >= song.sections.size():
		put_note(take.track, take.step, take.pitch, take.velocity, take.length)
		return
	var pattern: TrackPattern = song.sections[take.section].patterns[take.track]
	var note: Note = Note.new(take.step, take.pitch, take.velocity, take.length)
	if take.step >= pattern.length or pattern.put(note) == null:
		return
	for index: int in SectionLoops.sharers(song, take.section, take.track):
		_push_step_into(index, take.track, take.step)
	song_changed.emit()


## How many hits of a roll at the current rate go into one step when it is
## written into the pattern: 1 for a rate of a step or slower (each hit is a
## note of its own, nudged where it falls between steps), 2 to 4 for a faster
## one (a note that repeats), and 0 for the one rate a pattern cannot hold:
## 1/16T is three hits over two steps, and a step has room for one.
func _roll_hits_per_step() -> int:
	var spacing: float = ROLL_SPACINGS[int(get_param("roll_rate"))]
	if spacing >= 1.0:
		return 1
	var per_step: float = 1.0 / spacing
	return roundi(per_step) if is_equal_approx(per_step, roundf(per_step)) else 0


## While recording, write the hits of the rolls being held into the pattern,
## as far as they have been heard, or `ahead` steps further than that.
func _write_rolls(now: float, ahead: float) -> void:
	if _rolls.is_empty():
		return
	var per_step: int = _roll_hits_per_step()
	if not playing or not _live.is_playing() or per_step == 0:
		for roll: Roll in _rolls.values():
			roll.written_to = NAN
		return
	var spacing: float = ROLL_SPACINGS[int(get_param("roll_rate"))]
	var length: float = song.length
	var delay: float = _output_delay() / _step_seconds()
	var heard: float = _heard_place(now)
	for track: int in _rolls:
		var roll: Roll = _rolls[track]
		# Only the tracks whose REC is on.
		if not records(track):
			roll.written_to = NAN
			continue
		if is_nan(roll.written_to):
			# Record came on while the roll was held: from here on.
			roll.written_to = heard + delay
			continue
		# How far the loop has moved on since, the short way round.
		var from: float = roll.written_to
		var moved: float = fposmod(heard + ahead - from + length / 2.0, length) - length / 2.0
		if moved <= 0.0:
			continue
		roll.written_to = from + moved
		for line: int in range(
			ceili(from / spacing - 0.001), ceili((from + moved) / spacing - 0.001)
		):
			if line % per_step != 0:
				continue
			var place: float = fposmod(line * spacing, length)
			var at_step: int = floori(place + 0.5)
			var nudge: int = roundi((place - at_step) * 100.0)
			put_note(
				track,
				posmod(at_step, song.tracks[track].length),
				roll.pitch,
				roll.velocity,
				1,
				Note.MAX_CHANCE,
				nudge,
				per_step
			)


## Seconds between the engine reporting a sound and that sound being heard:
## on average half a mix block, plus the output device's own delay.
func _output_delay() -> float:
	# Recording a movie: the sound of the frame being drawn starts where the
	# engine had got to when its newest report was read (give or take the
	# part of a mix block it is ahead), and no device delays it.
	if _in_movie:
		return 0.0
	if _reports.is_empty():
		return AudioServer.get_output_latency()
	var block_frames: int = _reports[0]["state"]["block_frames"]
	return block_frames / AudioServer.get_mix_rate() / 2.0 + AudioServer.get_output_latency()


func _publish(state: Dictionary, loudest: PackedFloat32Array, delta: float) -> void:
	var engine_step: int = state["step"]
	var new_step: int = maxi(engine_step, 0)
	beat_phase = state["beat_phase"]
	bar = new_step / Song.STEPS_PER_BAR
	_count = maxi(state["count"], 0)
	_free = maxi(state.get("free", 0), 0)
	bar_count = _count / Song.STEPS_PER_BAR
	var beat: int = (new_step % Song.STEPS_PER_BAR) / Song.STEPS_PER_BEAT
	bar_phase = (beat + beat_phase) / (Song.STEPS_PER_BAR / Song.STEPS_PER_BEAT)
	fx = state["fx"]
	filling = state["fill"]
	output_peak = state["peak"]
	frames_heard = state["frames_rendered"]
	var effects: PackedFloat32Array = state.get("deck", PackedFloat32Array())
	for index: int in mini(effects.size(), _deck_names.size()):
		_deck[_deck_names[index]] = effects[index]
	filter_open = Param.position(_globals["cutoff"], state["cutoff"])
	# The engine reports each track's level after its velocity and volume, so
	# it tops out somewhere below 1 that depends on both. Measuring it against
	# the loudest the track has been lately gives every track the whole range.
	var fade: float = pow(0.5, delta / CEILING_HALF_LIFE)
	# The side of the stage not heard plays on, silent: what the room and
	# the instruments follow is the side heard's.
	var heard_side: int = state.get("side", Track.RIGHT)
	for index: int in _levels.size():
		_loudness[index] = loudest[index]
		var heard: float = loudest[index] if song.tracks[index].side == heard_side else 0.0
		_ceilings[index] = maxf(maxf(heard, _ceilings[index] * fade), CEILING_FLOOR)
		_levels[index] = clampf(heard / _ceilings[index], 0.0, 1.0)
	_notes = state["notes"]
	_voices = state["voices"]
	_wave_positions = state.get("wave_positions", PackedFloat32Array())
	_motion = state.get("motion", PackedFloat32Array())
	_publish_sections(state, engine_step >= 0)
	if new_step != step:
		step = new_step
		if engine_step >= 0:
			step_started.emit(step)
	if state.get("ended", false) and not ended:
		_end()
	if heard_side != _side:
		_side = heard_side
		side_switched.emit(_side)


## Where a song of sections is, as the engine reports it (`playing`: a step
## is sounding); the section heard is shown.
func _publish_sections(state: Dictionary, sounding: bool) -> void:
	# Still the song before this one was loaded: this one is at its top.
	if state["frames_rendered"] <= _loaded_at_frame:
		return
	var heard_entry: int = state.get("entry", -1)
	var heard_section: int = state.get("section", -1)
	if heard_entry >= 0 and heard_section >= 0 and heard_section < song.sections.size():
		if heard_entry != entry or heard_section != song.section:
			_arrive(heard_entry, heard_section)
		section_step = state["section_step"]
		song_place = state["place"]
	elif sounding:
		section_step = maxi(state["step"], 0)
		song_place = section_step
	else:
		section_step = 0
		song_place = song.entry_start(entry)
	section_bar = section_step / Song.STEPS_PER_BAR
	song_bar = song_place / Song.STEPS_PER_BAR
