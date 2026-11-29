extends GearCase
## The studio's easy instruments in the mix (iteration 14, package A): the
## Chord Bar's held chords came in about 10 dB over the rest and the Crank's
## lead about 5 dB (found building the first guided recipe). Each now gives
## its sounds a level of its own (`ChordBar.SOUNDS`, `Crank.LEVELS_DB`), and
## the studio's empty song has its keys at the Chord Bar's level. Pressed on
## the real instruments; and a loop made the way the studio makes one (the
## Lug's OFFBEAT, the Chord Bar's HOLD, the Crank's arpeggio in its music
## box, over four on the floor) written before and after to
## `res://.shots/tests/levels/` for `tools/render.sh`, which says how loud
## each part is to the ear.

const OUT: String = "res://.shots/tests/levels/"
const CROWD_SEED: int = 3

var _studio: Studio
var _music: SongPlayer


func test_the_chord_bar_plays_its_sounds_at_its_own_level() -> void:
	await _start()
	var keys: int = _music.song.track_index(&"keys")
	var dusty: Patch = Patch.find(Track.SYNTH, "Dusty keys")
	near(
		_music.get_param("level", keys),
		dusty.params["level"] * db_to_linear(-8.0),
		0.005,
		"the studio's empty song has its keys at the Chord Bar's level for them"
	)
	await _go(_studio.chord_bar)
	for index: int in ChordBar.SOUNDS.size():
		_click("sound:%d" % index)
		var patch: Patch = Patch.find(Track.SYNTH, ChordBar.SOUNDS[index][1])
		eq(_music.song.tracks[keys].patch, patch.name, "SOUND %d: %s" % [index, patch.name])
		near(
			_music.get_param("level", keys),
			patch.params["level"] * db_to_linear(ChordBar.SOUNDS[index][2]),
			0.0001,
			"at the Chord Bar's level for it"
		)
		await _frames(1)


func test_the_crank_plays_its_sounds_at_its_own_level() -> void:
	await _start()
	var lead: int = _music.song.track_index(&"lead")
	await _go(_studio.crank)
	for family: int in Crank.FAMILIES.size():
		_click("sound:%d" % family)
		var name: String = _music.song.tracks[lead].patch
		check(Crank.LEVELS_DB.has(name), "%s has a level of the Crank's" % name)
		var patch: Patch = Patch.find(Track.SYNTH, name)
		near(
			_music.get_param("level", lead),
			patch.params["level"] * db_to_linear(Crank.LEVELS_DB.get(name, 0.0)),
			0.0001,
			"%s at the Crank's level for it" % name
		)
		await _frames(1)
	for family: Array in Crank.SOUNDS:
		for name: String in family:
			check(
				Crank.LEVELS_DB.has(name), "every sound the Crank offers has its level: %s" % name
			)


func test_a_new_songs_first_turn_puts_the_music_box_on_at_the_cranks_level() -> void:
	await _start()
	var lead: int = _music.song.track_index(&"lead")
	await _go(_studio.crank)
	_key(KEY_C, true)
	var dressed: Callable = func() -> bool: return _music.song.tracks[lead].patch == "Music box"
	check(await _until(dressed), "turned, the empty song's lead takes the music box")
	_key(KEY_C, false)
	var patch: Patch = Patch.find(Track.SYNTH, "Music box")
	near(
		_music.get_param("level", lead),
		patch.params["level"] * db_to_linear(Crank.LEVELS_DB["Music box"]),
		0.0001,
		"at the Crank's level for it"
	)


func test_a_studio_loop_before_and_after_for_the_ears() -> void:
	await _start()
	DirAccess.make_dir_recursive_absolute(OUT)
	_loop()
	var keys: int = _music.song.track_index(&"keys")
	var lead: int = _music.song.track_index(&"lead")
	# Before: the keys and the lead at their sounds' own levels, as the
	# studio had them.
	_music.apply_patch(keys, Patch.find(Track.SYNTH, "Dusty keys"))
	_music.apply_patch(lead, Patch.find(Track.SYNTH, "Music box"))
	check(not _music.save_song(OUT.path_join("before.json")).is_empty(), "before, kept")
	# After: the same sounds put on by the instruments' own buttons.
	await _go(_studio.chord_bar)
	_click("sound:1")
	# (The lead's sound as the empty song has it, so that MUSIC BOX starts at
	# its first.)
	_music.apply_patch(lead, Patch.find(Track.SYNTH, "Soft lead"))
	await _go(_studio.crank)
	_click("sound:0")
	eq(_music.song.tracks[lead].patch, "Music box", "the music box on the lead")
	check(not _music.save_song(OUT.path_join("after.json")).is_empty(), "after, kept")
	# And the Chord Bar's every sound, in two rhythms, for the numbers.
	await _go(_studio.chord_bar)
	for index: int in ChordBar.SOUNDS.size():
		_click("sound:%d" % index)
		for rhythm: int in [ChordBarStyle.HOLD, ChordBarStyle.LAZY_TWO]:
			_studio.chord_bar.set_rhythm(rhythm)
			_music.save_song(OUT.path_join("keys-%d-%d.json" % [index, rhythm]))
		await _frames(1)


# --- helpers ---


func _start() -> void:
	await get_tree().process_frame
	var song: Song = Song.new()
	song.name = "Party"
	Music.load_song(song)
	Music.set_playing(false)
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_music.open_song(Studio.SONG)
	await get_tree().process_frame
	await get_tree().physics_frame


func _go(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## The house recipe's loop, as the studio's instruments write it by
## default: four on the floor and a clap, TOP FOUR in C minor at 124, the
## Lug's OFFBEAT, the Chord Bar's HOLD, the Crank's first arpeggio.
func _loop() -> void:
	_music.set_param("tempo", 124.0)
	_music.set_key(0, "minor")
	_music.set_progression(Progression.new([0, 5, 3, 6]))
	var kick: int = _music.song.track_index(&"kick")
	var clap: int = _music.song.track_index(&"clap")
	var open_hat: int = _music.song.track_index(&"open_hat")
	for beat: int in 4:
		_music.put_note(kick, beat * 4, Note.DRUM_PITCH, 110)
		_music.put_note(open_hat, beat * 4 + 2, Note.DRUM_PITCH, 96)
	for at: int in [4, 12]:
		_music.put_note(clap, at, Note.DRUM_PITCH, 104)
	var bass: int = _music.song.track_index(&"bass")
	var low: int = LugGrooves.low_for(_music.song.key)
	var groove: ChordPart = LugGrooves.write(LugGrooves.OFFBEAT, null, low)
	_music.write_notes(bass, groove.render(_music.song), groove.steps_in(_music.song))
	_studio.chord_bar.set_rhythm(ChordBarStyle.HOLD)
	var lead: int = _music.song.track_index(&"lead")
	var arp: ChordPart = _studio.crank.arp.part(4)
	_music.write_notes(lead, arp.render(_music.song), arp.steps_in(_music.song))
