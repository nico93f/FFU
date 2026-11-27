extends MusicCase
## The cartridges made from the songs (iteration 7, package G,
## `tools/make_song_cartridges.py`): a sample of them, a drum loop, a bass
## line, chords and a lead of every genre, poured together into the party's
## song through the real `Music`: each comes in whole, with its own sound
## and every knob, and plays notes. And the collection as a whole: hundreds,
## every genre and every kind.
##
## (Named to sort after `test_music.gd`: it loads songs.)

## Every genre the game has, as the cartridges are tagged.
const GENRES: Array[String] = [
	"lofi", "boom-bap", "dub", "house", "techno", "synthwave", "drum-and-bass"
]
const FROM_SONGS: String = "res://cartridges/songs"


func test_hundreds_of_every_genre_and_kind() -> void:
	var found: Array[Cartridge] = Cartridge.found()
	check(found.size() >= 200, "hundreds of found cartridges (%d)" % found.size())
	for genre: String in GENRES:
		for kind: StringName in Cartridge.KINDS:
			var count: int = (
				found
				. filter(func(c: Cartridge) -> bool: return c.genre == genre and c.kind == kind)
				. size()
			)
			check(count >= 3, "%s %s: %d" % [genre, kind, count])
	# No two the same, and none named twice.
	var names: Dictionary[String, bool] = {}
	var held: Dictionary[String, String] = {}
	for cartridge: Cartridge in found:
		check(not names.has(cartridge.name), "%s is named once" % cartridge.name)
		names[cartridge.name] = true
		var same: String = _what_it_holds(cartridge)
		check(not held.has(same), "%s is not %s again" % [cartridge.name, held.get(same, "")])
		held[same] = cartridge.name


func test_a_sample_of_every_genre_pours_and_plays_with_its_sound() -> void:
	var found: Array[Cartridge] = Cartridge.found()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for genre: String in GENRES:
		var song: Song = Song.new()
		var picked: Array[Cartridge] = []
		for kind: StringName in Cartridge.KINDS:
			var choice: Cartridge = _pick(found, genre, kind, rng)
			check(choice != null, "%s: a %s cartridge from a song" % [genre, kind])
			if choice != null:
				picked.append(choice)
		if picked.size() < Cartridge.KINDS.size():
			continue
		song.key = SongKey.new(picked[1].key.root, picked[1].key.scale)
		await _start(song)
		var slot: CartridgeSlot = CartridgeSlot.new()
		for cartridge: Cartridge in picked:
			check(slot.pour(cartridge), "%s pours" % cartridge.name)
			eq(slot.warnings, PackedStringArray(), "%s pours whole" % cartridge.name)
			_has_its_sound(cartridge)
		# Every one of them plays notes.
		var tracks: Array[StringName] = [_loudest_drum(picked[0]), &"bass", &"keys", &"lead"]
		var bar: float = 60.0 / Music.song.tempo * 4.0
		var peaks: Dictionary[StringName, float] = await _peaks(bar * 2.2 + 1.0, tracks)
		for index: int in tracks.size():
			check(
				peaks[tracks[index]] > 0.0,
				"%s plays (%s: %.2f)" % [picked[index].name, tracks[index], peaks[tracks[index]]]
			)
	Music.set_playing(false)
	Music.open_song(Music.DEFAULT_SONG)


## One cartridge made from a song, of that genre and kind, whose first note
## is in its first bar (so that it is heard soon).
func _pick(
	found: Array[Cartridge], genre: String, kind: StringName, rng: RandomNumberGenerator
) -> Cartridge:
	var fitting: Array[Cartridge] = []
	for cartridge: Cartridge in found:
		if cartridge.genre != genre or cartridge.kind != kind:
			continue
		if not cartridge.path.begins_with(FROM_SONGS):
			continue
		var first: int = Song.STEPS_PER_BAR
		for id: StringName in cartridge.parts:
			for note: Note in cartridge.parts[id].notes:
				if note.chance == Note.MAX_CHANCE:
					first = mini(first, note.step)
		if first < Song.STEPS_PER_BAR / 2:
			fitting.append(cartridge)
	if fitting.is_empty():
		return null
	return fitting[rng.randi_range(0, fitting.size() - 1)]


## The track it pours into has its sound: its name and every knob.
func _has_its_sound(cartridge: Cartridge) -> void:
	for id: StringName in cartridge.parts:
		var track: int = Music.song.track_index(id)
		var part: Cartridge.Part = cartridge.parts[id]
		eq(Music.song.tracks[track].patch, part.patch, "%s: the %s sound" % [cartridge.name, id])
		var off: PackedStringArray = PackedStringArray()
		for param: String in part.params:
			if absf(Music.get_param(param, track) - part.params[param]) > 0.0001:
				off.append(param)
		eq(off, PackedStringArray(), "%s: every %s knob as it holds" % [cartridge.name, id])
		eq(Music.song.tracks[track].length, cartridge.steps(), "%s: its length" % cartridge.name)


## The drum with the most hits in a drum cartridge.
func _loudest_drum(drums: Cartridge) -> StringName:
	var best: StringName = &"kick"
	var most: int = -1
	for id: StringName in drums.parts:
		if drums.parts[id].notes.size() > most:
			most = drums.parts[id].notes.size()
			best = id
	return best


func _what_it_holds(cartridge: Cartridge) -> String:
	var copy: Cartridge = cartridge.copy()
	copy.name = ""
	copy.genre = ""
	copy.changes = ""
	return copy.to_json()
