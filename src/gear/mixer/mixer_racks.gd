class_name MixerRacks
extends Node
## The stage mixer's two racks (iteration 7, package C): the section playing
## and the next one, and switching between them.
##
## A rack is a section of the party's song (`Music.song`): what each of the
## mixer's eight tracks plays in it, the eight drums of a drum machine or
## one synth part, and the sound each holds. Rack 1 and rack 2 take turns:
## one plays, the other is cued.
##
## A loaded song fills them (AUTO): rack 1 holds its even entries and rack 2
## its odd ones, so the section playing is in one rack and the next in the
## other, and the song plays through its arrangement by itself, exactly as
## the engine plays it (mutes and changes over time and all), each section
## coming in on its own bar line and the rack it leaves taking the one after
## (`refilled`). At its end the party goes on to the next song of the list
## (`Mixer`).
##
## The player takes the racks over by changing what one holds (a cartridge
## slammed into a mouth or pulled out of one, `put_in`, `pull_out`; a track
## muted or let back in, `set_muted`) or by switching (`switch`): AUTO goes
## off, the section playing goes round by itself
## (`SongPlayer.holds_section`), the cued rack keeps the section that was
## coming (or, past the song's last, a copy of the one playing), and the
## racks stay those two sections until the player switches again. SWITCH
## changes to the other rack on the next bar line (`lands`: `BAR`, the
## user's word), on the next phrase line (`PHRASE`, `phrase` bars from when
## the rack playing came in) or at once (`NOW`: the next step, the same place
## in the bar). A track muted in a rack is muted in that section, every bar
## of it: heard from the next bar line, and only while that rack plays. AUTO
## again (`resume`) lets the song carry on from there.
##
## The two racks are sections of one engine's song, but a track has one
## sound in it: a cartridge in the cued rack does not change what the
## playing one sounds like. Each rack keeps the sounds it holds that are not
## the song's own (`sounds`), and a switch hands the incoming rack's over
## into its section on the bar line it lands on.

## A rack started playing, as heard.
signal switched(rack: int)
## A rack now holds another section of the song than it did, by itself (in
## AUTO the rack the song left takes the section after the next): what is
## in its mouths is not in that section.
signal refilled(rack: int)
## The racks were filled from another song.
signal emptied

const RACKS: int = 2
## When a switch lands: on the next bar line (the default), the next phrase
## line, or at once.
const BAR: int = 0
const PHRASE: int = 1
const NOW: int = 2
const LANDS: PackedStringArray = ["BAR", "PHRASE", "NOW"]
## How many bars a phrase is (`phrase`, which a test may shorten).
const PHRASE_BARS: int = 8
## The kinds of cartridge each of the mixer's tracks takes, in the order of
## its strips (`Song.strips()`): two drum machines, two basses, two keys, two
## leads.
const KINDS: Array[StringName] = [
	Cartridge.DRUMS,
	Cartridge.DRUMS,
	Cartridge.BASS,
	Cartridge.BASS,
	Cartridge.KEYS,
	Cartridge.KEYS,
	Cartridge.LEAD,
	Cartridge.LEAD,
]
## What a section the mixer makes for a rack is called: "RACK 2".
const OWN_NAME: String = "RACK %d"

var music: SongPlayer
## How many bars a phrase is here.
var phrase: int = PHRASE_BARS
## The song plays through by itself, filling the racks.
var auto: bool = true
## When SWITCH lands: `BAR`, `PHRASE` or `NOW`.
var lands: int = BAR
## While the player has the racks (AUTO off): the entry of the song's
## arrangement each rack is.
var entries: PackedInt32Array = PackedInt32Array([0, 1])
## Whether the player has changed what a rack holds since the song came in.
var yours: Array[bool] = [false, false]
## The sounds each rack holds that are not the song's own, by track: a
## `Track` with its patch label and every parameter it sets.
var sounds: Array[Dictionary] = [{}, {}]
## The song's own sounds, as it came in, by track.
var home: Array[Track] = []
## A switch on its way: the rack it goes to (or -1), and the bar line it
## lands on, counted like `SongPlayer.bar_count` (-1 at once).
var queued: int = -1
var lands_at: int = -1
## Where the rack playing came in, counted like `bar_count`: phrase lines
## count from here.
var came_in: int = 0

var _strip_tracks: Array[Array] = []
## The engine has been asked for the queued switch.
var _asked: bool = false
var _playing_entry: int = -1
## A handover of sounds that goes with the switch on its way, or -1.
var _sounding: int = -1
## Sounds to put back to the song's own once AUTO has handed over the next
## section, by track.
var _restore_at: int = -1


func _init(player: SongPlayer = null) -> void:
	music = player if player != null else Music


func _ready() -> void:
	music.song_loaded.connect(_on_song_loaded)
	music.section_started.connect(_on_section_started)
	_on_song_loaded()


func _exit_tree() -> void:
	# The song player outlives the stage (it is an autoload). (Between two
	# games the next one's racks may be here already: they put it right
	# again in their next frame.)
	music.holds_section = false


func _process(_delta: float) -> void:
	# The player's section goes round while they have the racks.
	if music.holds_section == auto:
		music.holds_section = not auto
	if music.bar_count < came_in:
		came_in = 0
	if queued >= 0 and not _asked and lands_at >= 0 and music.bar_count >= lands_at - 1:
		_ask_for_switch()
	if _restore_at >= 0 and music.bar_count >= _restore_at - 1:
		_restore_home(_restore_at)
		_restore_at = -1


# --- what the racks hold ---


## The rack playing now (0 or 1).
func playing() -> int:
	if auto:
		return music.entry % RACKS
	for rack: int in RACKS:
		if entries[rack] == music.entry:
			return rack
	return 0


## The rack that is not playing.
func cued() -> int:
	return 1 - playing()


## The entry of the arrangement a rack is, or -1 if it holds nothing (in
## AUTO, past the song's last entry).
func entry_of(rack: int) -> int:
	if not auto:
		return entries[rack] if entries[rack] < music.song.arrangement.size() else -1
	var at: int = music.entry
	var entry: int = at if at % RACKS == rack else at + 1
	return entry if entry < music.song.arrangement.size() else -1


## The section a rack is, or -1.
func section_of(rack: int) -> int:
	var entry: int = entry_of(rack)
	return music.song.arrangement[entry] if entry >= 0 else -1


## What a rack is called on the mixer: its section's name, or "" for none.
func name_of(rack: int) -> String:
	var section: int = section_of(rack)
	return music.song.sections[section].name if section >= 0 else ""


## How many bars a rack's section plays for.
func bars_of(rack: int) -> int:
	var section: int = section_of(rack)
	return maxi(ceili(music.song.sections[section].length_in_bars()), 1) if section >= 0 else 0


## Whether a mixer track (a strip, 0 to 7) has anything to play in a rack.
func has_notes(rack: int, strip: int) -> bool:
	var section: int = section_of(rack)
	if section < 0:
		return false
	var patterns: Array[TrackPattern] = music.song.sections[section].patterns
	for track: int in tracks_of(strip):
		if not patterns[track].is_empty():
			return true
	return false


## The tracks a mixer track plays through (the same in every song: the
## engine's), kept.
func tracks_of(strip: int) -> Array[int]:
	if _strip_tracks.is_empty():
		for each: int in KINDS.size():
			_strip_tracks.append(music.song.strip_tracks(each))
	return _strip_tracks[strip]


## How many bars until the queued switch lands (0 in its last bar), or -1.
func bars_to_switch() -> int:
	if queued < 0:
		return -1
	if lands_at < 0:
		return 0
	return maxi(lands_at - music.bar_count - 1, 0)


## The next phrase line after the bar playing.
func next_phrase() -> int:
	var into: int = music.bar_count - came_in
	return came_in + (floori(into / float(phrase)) + 1) * phrase


# --- changing them ---


## A cartridge goes into a mixer track (`strip`) of a rack: from the next
## bar line if that rack plays (A's handover: its notes and its sound), or
## into the section the rack is if it is cued (its notes now, its sound when
## it comes in). The player has the racks from now on. False if it does not
## go there.
func put_in(rack: int, strip: int, cartridge: Cartridge) -> bool:
	if cartridge == null or KINDS[strip] != cartridge.kind:
		return false
	take_over()
	yours[rack] = true
	var pourer: CartridgeSlot = _pourer(strip)
	# Into a stage where nothing plays, a drum cartridge sets the time.
	pourer.brings_song_params = cartridge.is_drums() and _silent()
	var tracks: Array[int] = pourer.tracks_for(cartridge)
	if tracks.is_empty():
		return false
	var staged: Song = pourer.staged(cartridge)
	for track: int in tracks:
		sounds[rack][track] = staged.tracks[track].copy()
	if rack == playing():
		var busy: bool = tracks.any(music.is_handing_over)
		if busy or pourer.pour_on_bar(cartridge) < 0:
			# Its tracks are on their way in another handover: at once.
			music.put_patterns(music.song.section, staged, tracks)
			_sound_now(rack, tracks)
	else:
		music.put_patterns(section_of(rack), staged, tracks)
	return true


## What is in a mixer track of a rack is pulled out: it goes quiet there (at
## once, if the rack plays).
func pull_out(rack: int, strip: int) -> void:
	take_over()
	yours[rack] = true
	var tracks: Array[int] = music.song.strip_tracks(strip)
	for track: int in tracks:
		sounds[rack].erase(track)
	if rack == playing():
		music.clear_tracks(tracks)
	else:
		music.put_patterns(section_of(rack), Song.new(), tracks)


## The player takes the racks from the song: it stops moving on by itself,
## the section playing goes round, and the next is the cued rack's. The
## cued rack is made a section of its own if it would be the same as the
## one playing, or if the song has no next one.
func take_over() -> void:
	if not auto:
		return
	auto = false
	var at: int = music.entry
	var playing_rack: int = at % RACKS
	entries[playing_rack] = at
	music.holds_section = true
	var arrangement: PackedInt32Array = music.song.arrangement
	var next: int = at + 1
	if next >= arrangement.size() or arrangement[next] == arrangement[at]:
		next = _own_section_after(at)
	entries[1 - playing_rack] = next
	_playing_entry = at


## Switch to the other rack: on the next phrase line, or at once with
## `lands`. Pressed again before it lands, it is called off.
func switch() -> void:
	if queued >= 0:
		_call_off()
		return
	take_over()
	var to: int = cued()
	if entry_of(to) < 0:
		return
	queued = to
	_asked = false
	match lands:
		NOW:
			lands_at = -1
			_ask_for_switch()
		PHRASE:
			lands_at = next_phrase()
			if music.bar_count >= lands_at - 1:
				_ask_for_switch()
		_:
			# The engine jumps on the next bar line it has not reached.
			lands_at = music.bar_count + 1
			_ask_for_switch()


## Whether a mixer track is muted in a rack: in that rack's section.
func is_muted(rack: int, strip: int) -> bool:
	var section: int = section_of(rack)
	if section < 0:
		return false
	return music.song.sections[section].mutes[tracks_of(strip)[0]] != 0


## Mute a mixer track in a rack, or let it back in: every bar of that
## rack's section (A's mutes on bars), so it is heard from the next bar line
## and comes back with the rack. The player has the racks from now on.
func set_muted(rack: int, strip: int, on: bool) -> void:
	take_over()
	yours[rack] = true
	var section: int = section_of(rack)
	if section < 0:
		return
	var mutes: PackedInt64Array = music.song.sections[section].mutes.duplicate()
	for track: int in tracks_of(strip):
		mutes[track] = -1 if on else 0
	music.set_mutes(section, mutes)


func toggle_mute(rack: int, strip: int) -> void:
	set_muted(rack, strip, not is_muted(rack, strip))


## AUTO again: the song carries on by itself from the section playing, the
## racks filled as it goes; the sounds the player brought give way to the
## song's own when the next section comes in.
func resume() -> void:
	if auto:
		return
	_call_off()
	auto = true
	yours = [false, false]
	sounds = [{}, {}]
	music.holds_section = false
	var left: int = music.section_bars() - music.section_bar
	_restore_at = music.bar_count + maxi(left, 1)
	refilled.emit(cued())


# --- inside ---


func _pourer(strip: int) -> CartridgeSlot:
	var tracks: Array[int] = music.song.strip_tracks(strip)
	var of_set: int = music.song.tracks[tracks[0]].set_index if not tracks.is_empty() else 0
	var pourer: CartridgeSlot = CartridgeSlot.new(music, of_set)
	return pourer


## Whether nothing plays in either rack.
func _silent() -> bool:
	for rack: int in RACKS:
		for strip: int in KINDS.size():
			if has_notes(rack, strip):
				return false
	return true


## A section of its own for the cued rack, right after entry `at`: a copy
## of the one playing. Returns its entry.
func _own_section_after(at: int) -> int:
	var playing_section: int = music.song.arrangement[at]
	var bars: int = music.song.sections[playing_section].bars
	var name: String = OWN_NAME % ((at + 1) % RACKS + 1)
	var arrangement: PackedInt32Array = music.song.arrangement
	var repeated: bool = at + 1 < arrangement.size() and arrangement[at + 1] == playing_section
	var made: int = music.add_section(name, bars, playing_section, at + 1)
	if made < 0:
		return at
	if repeated:
		# The section played again after it is this one now.
		var kept: PackedInt32Array = music.song.arrangement.duplicate()
		kept.remove_at(at + 2)
		music.set_arrangement(kept)
	# The song was of one loop: the engine now plays an arrangement, held on
	# the entry it was playing.
	music.jump_to(at, true)
	return at + 1


func _ask_for_switch() -> void:
	_asked = true
	var to: int = queued
	var entry: int = entry_of(to)
	if entry < 0:
		_call_off()
		return
	_keep_sounds(playing())
	if lands_at < 0:
		music.jump_to(entry, true)
		_sound_now(to, [])
	else:
		music.jump_to(entry)
		_sound_on(to, lands_at)


func _call_off() -> void:
	queued = -1
	lands_at = -1
	_asked = false
	if _sounding >= 0:
		music.cancel_hand_over(_sounding)
		_sounding = -1


## What a rack sounds like on a track: what it brought, or the song's own.
func _sound(rack: int, track: int) -> Track:
	var mine: Track = sounds[rack].get(track, null)
	return mine if mine != null else home[track]


## The rack leaving keeps the sounds it plays with now (knobs turned on its
## instruments included), where they are not the song's own.
func _keep_sounds(rack: int) -> void:
	for track: int in music.song.tracks.size():
		var now: Track = music.song.tracks[track]
		if _same_sound(now, home[track]):
			sounds[rack].erase(track)
		else:
			sounds[rack][track] = now.copy()


## The tracks whose sound in a rack is not what the engine plays now.
func _differing(rack: int) -> Array[int]:
	var found: Array[int] = []
	for track: int in music.song.tracks.size():
		if not _same_sound(_sound(rack, track), music.song.tracks[track]):
			found.append(track)
	return found


## The rack's sounds handed over into its section on bar line `bar`.
func _sound_on(rack: int, bar: int) -> void:
	var tracks: Array[int] = _differing(rack)
	if tracks.is_empty():
		return
	var source: Song = music.song.copy()
	source.section = section_of(rack)
	for track: int in tracks:
		source.tracks[track].take_sound(_sound(rack, track))
	_sounding = music.hand_over(source, tracks, bar, PackedStringArray(), false, section_of(rack))
	if _sounding < 0:
		# Something else is on its way for one of them: at once, then.
		_sound_now(rack, [])


## The rack's sounds at once (or only on `only`'s tracks, if given).
func _sound_now(rack: int, only: Array[int]) -> void:
	for track: int in _differing(rack):
		if only.is_empty() or track in only:
			_apply(track, _sound(rack, track))


## A track takes a sound now: its patch, then every parameter it sets.
func _apply(track: int, sound: Track) -> void:
	var patch: Patch = Patch.new()
	patch.name = sound.patch
	patch.kind = music.song.tracks[track].kind
	for info: Dictionary in music.describe()["tracks"][track]["params"]:
		var param: String = info["name"]
		var value: float = sound.params.get(param, info["default"])
		if param in Patch.NOT_IN_A_PATCH:
			music.set_param(param, value, track)
		else:
			patch.params[param] = value
	music.apply_patch(track, patch)


func _restore_home(bar: int) -> void:
	var tracks: Array[int] = []
	for track: int in music.song.tracks.size():
		if not _same_sound(home[track], music.song.tracks[track]):
			tracks.append(track)
	if tracks.is_empty():
		return
	var next: int = music.entry + 1
	if next >= music.song.arrangement.size():
		return
	var source: Song = music.song.copy()
	source.section = music.song.arrangement[next]
	for track: int in tracks:
		source.tracks[track].take_sound(home[track])
	music.hand_over(source, tracks, bar, PackedStringArray(), false, source.section)


static func _same_sound(one: Track, other: Track) -> bool:
	return one.patch == other.patch and one.params == other.params


func _on_song_loaded() -> void:
	auto = true
	entries = PackedInt32Array([0, 1])
	yours = [false, false]
	sounds = [{}, {}]
	queued = -1
	lands_at = -1
	_asked = false
	_sounding = -1
	_restore_at = -1
	# A song loaded starts from its top: bars count from there.
	came_in = 0
	_playing_entry = music.entry
	music.holds_section = false
	home.clear()
	for track: Track in music.song.tracks:
		home.append(track.copy())
	emptied.emit()


func _on_section_started(entry: int, _section: int) -> void:
	if entry == _playing_entry:
		return
	_playing_entry = entry
	came_in = music.bar_count
	var now: int = playing()
	if queued >= 0 and entry_of(queued) == entry:
		queued = -1
		lands_at = -1
		_asked = false
		_sounding = -1
	if auto:
		refilled.emit(1 - now)
	switched.emit(now)
