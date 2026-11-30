extends MusicCase
## The sounds made in iteration 16 put into the game (package F): each of
## the synthesizer's new sounds loads, is in the family the SOUNDS page shows
## it in, says how rare it is, has every knob of the synth written down and
## is marked NEW; the new drum sounds and kits are marked too; each new sound
## is heard on a held chord and on a bass line, neither silent nor clipping;
## and no sound or kit the game had before changed.

## Every shipped sound and kit as it was before (`.shots/sounds16f/snapshot.py`
## in package F's worktree): a sound's family, rarity and each knob not at
## the engine's default.
const BEFORE: String = "res://tests/data/sounds_before_16f.json"
## The synthesizer's new sounds, and the family each is in: every one marked
## NEW. A sound the user keeps on the listening page loses its mark (its
## tag) and leaves this list; one thrown leaves the game.
const NEW_SYNTHS: Dictionary[String, String] = {
	"Thin pad": "pad",
	"Choir on A": "choir",
	"Telephone lead": "lead",
	"Ya lead": "lead",
	"Talking arp": "pluck",
	"Wah bass": "bass",
	"Driven reese": "bass",
	"Dirty acid": "bass",
	"Fold growl": "bass",
	"Sub you can hear": "bass",
	"Wobble on every note": "bass",
	"Pad that breathes": "pad",
	"Vibrato that comes in": "lead",
	"Acid whose accents talk": "bass",
	"Pluck that follows your touch": "pluck",
	"Lead that says ee-ah": "lead",
	"Texture that drifts": "pad",
	"Pad that opens through its table": "pad",
	"Two stacks of saws": "lead",
	"Wide square chords": "chords",
	"Growl over a sub": "bass",
	"Chip lead whose duty flips": "lead",
	"Pad that darkens up the keys": "pad",
	"Lead of fifths": "lead",
	"Hoover from stacks": "lead",
	"Mouth choir": "choir",
	"Ya choir": "choir",
	"Giant choir": "choir",
}
const NEW_DRUMS: Dictionary[String, StringName] = {
	"Tambourine": &"perc", "Tambourine shake": &"perc"
}
const NEW_KITS: Array[String] = ["Disco", "Soul"]
## An old sound filed under another family since: the game's first choir.
const MOVED: Dictionary[String, String] = {"Alien choir": "choir"}
## Every set's bass, keys and lead: twelve sounds heard at once, the left
## side's silent in the mix but measured all the same.
const SYNTH_TRACKS: Array[StringName] = [
	&"bass",
	&"keys",
	&"lead",
	&"bass_2",
	&"keys_2",
	&"lead_2",
	&"bass_3",
	&"keys_3",
	&"lead_3",
	&"bass_4",
	&"keys_4",
	&"lead_4",
]
## A track's peak, as the engine reports it: over this it is heard, from
## this it clips. The new sounds peaked at 0.09 to 0.39 here (2026-11-30).
const HEARD: float = 0.02
const CLIPS: float = 1.0
## A held chord of four (Am7 round A3), and a bass line (A1, E2, G1).
const CHORD: Array[int] = [57, 60, 64, 67]
const BASS_LINE: Array[Array] = [[0, 33, 112, 3], [4, 33, 96, 2], [8, 40, 104, 3], [12, 31, 100, 3]]
## How long each is listened to: under the bar of a loop of one at 120.
const LISTEN_SECONDS: float = 1.8


func test_every_new_sound_is_in_its_family_and_marked_new() -> void:
	var marked: Array[String] = []
	for sound: Patch in Patch.library(Track.SYNTH):
		if sound.is_new():
			marked.append(sound.name)
	marked.sort()
	var wanted: Array[String] = []
	for name: String in NEW_SYNTHS:
		wanted.append(name)
	wanted.sort()
	eq(marked, wanted, "the sounds marked NEW are iteration 16's")
	var families: SoundFamilies = SoundFamilies.new()
	check(
		families.families.size() <= SoundsLayout.MOST_FAMILIES,
		"every family has a tile: %d" % families.families.size()
	)
	var knobs: Array[String] = _synth_knobs()
	var fresh: int = 0
	for name: String in NEW_SYNTHS:
		var sound: Patch = Patch.find(Track.SYNTH, name)
		check(sound != null, "%s loads" % name)
		if sound == null:
			continue
		eq(sound.group, NEW_SYNTHS[name], "%s is filed under its family" % name)
		check(sound.rarity in Patch.RARITIES, "%s says how rare it is: %s" % [name, sound.rarity])
		var at: Vector2i = families.find(name)
		check(at.x >= 0, "%s is on the SOUNDS page" % name)
		if at.x >= 0:
			eq(families.families[at.x].id, NEW_SYNTHS[name], "%s shown in its family" % name)
		check(SoundFamilies.NEW_WORD in SoundFamilies.marks(sound), "%s is marked NEW" % name)
		var written: Dictionary = _read(sound.path).get("params", {})
		var missing: Array[String] = []
		for knob: String in knobs:
			if not written.has(knob):
				missing.append(knob)
		check(
			missing.is_empty(), "%s has every knob of the synth written down: %s" % [name, missing]
		)
	for family: SoundFamilies.Family in families.families:
		fresh += family.fresh()
	eq(fresh, NEW_SYNTHS.size(), "the families' tiles count them all")
	var choirs: int = families.index_of("choir")
	check(choirs >= 0, "a family of choirs")
	if choirs >= 0:
		eq(families.families[choirs].title, "CHOIRS", "called CHOIRS")
		var names: Array[String] = []
		for sound: Patch in families.families[choirs].sounds:
			names.append(sound.name)
		for name: String in ["Alien choir", "Mouth choir", "Ya choir", "Giant choir", "Choir on A"]:
			check(name in names, "%s among the choirs: %s" % [name, names])
	eq(
		SoundPhrase.notes_of("choir", SongKey.new(9, "minor")).size(),
		1,
		"a choir sings a held chord"
	)
	# An old sound is not new, and the player's own never is.
	var warm: Patch = Patch.find(Track.SYNTH, "Warm pad")
	check(warm != null and not warm.is_new(), "Warm pad is not NEW")
	eq(SoundFamilies.marks(warm), PackedStringArray(), "and has no mark (a common sound)")
	var mine: Patch = Patch.new()
	mine.tags = PackedStringArray([Patch.NEW])
	mine.path = Patch.user_path(Track.SYNTH, "night keys")
	check(not mine.is_new(), "a sound of the player's own is never NEW")
	# The drums' new sounds and kits carry the mark too.
	for name: String in NEW_DRUMS:
		var drum: Patch = Patch.find(NEW_DRUMS[name], name)
		check(drum != null and drum.is_new(), "%s is marked NEW" % name)
	for name: String in NEW_KITS:
		var kit: Kit = Kit.find(name)
		check(kit != null and kit.is_new(), "the %s kit is marked NEW" % name)
	check(not Kit.find("Dusty").is_new(), "an old kit is not")


func test_no_sound_or_kit_of_before_changed() -> void:
	var before: Dictionary = _read(BEFORE)
	var sounds: Dictionary = before.get("sounds", {})
	check(sounds.get("synth", {}).size() >= 95, "every synth sound of before is listed")
	for kind: String in sounds:
		var track: int = _track_of(StringName(kind))
		var named: Dictionary = sounds[kind]
		var changed: Array[String] = []
		for name: String in named:
			var was: Dictionary = named[name]
			var now: Patch = Patch.find(StringName(kind), name)
			if now == null:
				changed.append("%s is gone" % name)
				continue
			var group: String = MOVED.get(name, was["group"])
			if now.group != group or now.rarity != was["rarity"] or now.is_new():
				changed.append("%s: %s, %s" % [name, now.group, now.rarity])
			var knobs: Dictionary = was["params"]
			for param: String in knobs:
				if not now.params.has(param) or not _same(now.params[param], knobs[param]):
					changed.append("%s: %s" % [name, param])
			for param: String in now.params:
				var engine: Variant = Music.param_info(param, track).get("default")
				if not knobs.has(param) and not _same(now.params[param], engine):
					changed.append("%s: %s" % [name, param])
		check(
			changed.is_empty(),
			"no %s sound of before changed (%d): %s" % [kind, named.size(), changed]
		)
	var kits: Dictionary = before.get("kits", {})
	check(kits.size() >= 12, "every kit of before is listed")
	var moved: Array[String] = []
	for name: String in kits:
		var was: Dictionary = kits[name]
		var now: Kit = Kit.find(name)
		var same: bool = now != null and now.group == was["group"] and now.rarity == was["rarity"]
		if same:
			var patches: Dictionary = {}
			for drum: StringName in now.patches:
				patches[String(drum)] = now.patches[drum]
			same = patches == was["patches"] and not now.is_new()
		if not same:
			moved.append(name)
	check(moved.is_empty(), "no kit of before changed: %s" % [moved])


func test_every_new_sound_is_heard_on_a_held_chord_and_a_bass_line() -> void:
	var names: Array[String] = []
	for name: String in NEW_SYNTHS:
		names.append(name)
	var at: int = 0
	while at < names.size():
		var some: Array[String] = []
		for index: int in range(at, mini(at + SYNTH_TRACKS.size(), names.size())):
			some.append(names[index])
		at += SYNTH_TRACKS.size()
		for chord: bool in [true, false]:
			var peaks: Array[float] = await _played(some, chord)
			var how: String = "a held chord" if chord else "a bass line"
			for index: int in some.size():
				var peak: float = peaks[index]
				check(peak > HEARD, "%s is heard on %s: %.3f" % [some[index], how, peak])
				check(peak < CLIPS, "and does not clip: %.3f" % peak)
	Music.set_playing(false)


## Plays the sounds at once, each on a synth track of its own, a held chord
## or a bass line, one bar at 120, and returns the loudest each track was.
func _played(names: Array[String], chord: bool) -> Array[float]:
	Music.recording = false
	Music.armed.clear()
	Music.set_playing(false)
	await _silence()
	var song: Song = Song.new()
	song.name = "New sounds"
	song.tempo = 120.0
	var tracks: Array[int] = []
	for index: int in names.size():
		var track: int = song.track_index(SYNTH_TRACKS[index])
		tracks.append(track)
		if chord:
			for pitch: int in CHORD:
				song.tracks[track].put(Note.new(0, pitch, 100, STEPS))
		else:
			for note: Array in BASS_LINE:
				song.tracks[track].put(Note.new(note[0], note[1], note[2], note[3]))
	Music.load_song(song)
	for index: int in names.size():
		check(Music.apply_patch(tracks[index], Patch.find(Track.SYNTH, names[index])), names[index])
	await _silence()
	Music.set_playing(true)
	var peaks: Array[float] = []
	peaks.resize(names.size())
	peaks.fill(0.0)
	var until: int = Time.get_ticks_msec() + int(LISTEN_SECONDS * 1000.0)
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		for index: int in tracks.size():
			peaks[index] = maxf(peaks[index], Music.track_loudness(tracks[index]))
	Music.set_playing(false)
	return peaks


## Every knob a synth sound writes down: the engine's, but those the song
## keeps (`Patch.NOT_IN_A_PATCH`).
func _synth_knobs() -> Array[String]:
	var found: Array[String] = []
	var keys: int = Music.song.track_index(&"keys")
	for info: Dictionary in Music.describe()["tracks"][keys]["params"]:
		if not info["name"] in Patch.NOT_IN_A_PATCH:
			found.append(info["name"])
	return found


## A track of that kind (`synth`, `kick`...), for the engine's defaults.
func _track_of(kind: StringName) -> int:
	for track: Track in Music.song.tracks:
		if track.kind == kind:
			return Music.song.track_index(track.id)
	return -1


func _read(path: String) -> Dictionary:
	var json: JSON = JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		check(false, "%s reads" % path)
		return {}
	return json.data


func _same(value: Variant, wanted: Variant) -> bool:
	if not (value is float or value is int) or not (wanted is float or wanted is int):
		return false
	return absf(float(value) - float(wanted)) <= maxf(absf(float(wanted)), 1.0) * 0.000001
