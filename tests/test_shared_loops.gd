extends GearCase
## Iteration 15, package G, in the game: sections that share a track's loop
## or copy it (`docs/specs/19-real-instruments-easy-inputs.md`), on the
## studio laptop's ARRANGE page with real clicks on its parts found by id.
## A chorus made with the verse's drums shared and its bass copied (COPY,
## then the kick's loop button, SHARE WITH VERSE); the drums changed once at
## the drum machine and heard changed in both sections, the bass wiped on
## SYNTH 1 in the chorus and still heard in the verse. SHARE (a section that
## shares every loop), ITS OWN, and ALL 8 DRUMS off for one drum. Saved and
## read back, the loops one again, and played on the party's engine. An easy
## machine's write, a cartridge poured and a note drawn on the piano roll
## into a shared loop, each heard in the section that shares it. FROM A
## LOOP's sections share every loop. Old song files share nothing.

const CROWD_SEED: int = 3
## A bar is a second: each section of two bars is heard in two seconds.
const TEMPO: float = 240.0
const SAVES: String = "res://.shots/tests/shared_loops_%d/"
## Where the songs for the renderer and what it costs are written.
const RENDERS: String = "res://.shots/tests/shared_loops/"
const SONG_DIRS: PackedStringArray = ["res://songs", "res://factory", "res://tests/data"]
## A drum machine's voices, by their place on it.
const CLAP_VOICE: int = 2
const PERC_VOICE: int = 6

var _studio: Studio
var _music: SongPlayer
var _laptop: StudioLaptop
var _saves: String = ""


## The verse: two bars of a one-bar loop, the kick on every beat, the hat on
## the offbeats, and (unless told) a bass note on every beat; no clap.
func _verse(with_bass: bool = true) -> Song:
	var song: Song = Song.new()
	song.name = "Verse"
	song.tempo = TEMPO
	song.sections[0].name = "VERSE"
	song.sections[0].bars = 2
	var kick: int = song.track_index(&"kick")
	var hat: int = song.track_index(&"hat")
	var bass: int = song.track_index(&"bass")
	for beat: int in 4:
		song.tracks[kick].put(Note.new(beat * 4, Note.DRUM_PITCH, 120))
		song.tracks[hat].put(Note.new(beat * 4 + 2, Note.DRUM_PITCH, 90))
		if with_bass:
			song.tracks[bass].put(Note.new(beat * 4, 45, 110, 2))
	return song


func test_a_chorus_shares_the_verse_s_drums_and_copies_its_bass() -> void:
	await _start(_verse())
	var song: Song = _music.song
	var page: ArrangePage = _laptop.arrange
	var kick: int = song.track_index(&"kick")
	var clap: int = song.track_index(&"clap")
	var bass: int = song.track_index(&"bass")
	# COPY: VERSE 2 after it, every loop its own; named CHORUS.
	_click("copy")
	eq(song.sections.size(), 2, "COPY: a second section")
	eq(page.section(), 1, "chosen")
	_click("name")
	_click("name:2")
	eq(song.sections[1].name, "CHORUS", "named CHORUS")
	check(not SectionLoops.is_shared(song, 1, kick), "a copy's loops are its own")
	# The kick's loop button: its chooser, on all eight drums.
	_click("link:%d" % kick)
	eq(page.layout.linking, kick, "the kick's loop chooser in place of the tools")
	check(page.loops.on_the_drums(), "on all eight drums at first")
	_click("share:0")
	for drum: int in song.drum_tracks():
		check(
			song.sections[1].patterns[drum] == song.sections[0].patterns[drum],
			"%s: one loop with the verse" % song.tracks[drum].title
		)
	var copied: TrackPattern = song.sections[1].patterns[bass]
	check(copied != song.sections[0].patterns[bass], "the bass a copy")
	check(SectionLoops.same(copied, song.sections[0].patterns[bass]), "of the same notes")
	eq(ArrangeLoops.shared_words(song, 1, 0), "THE DRUMS", "the chorus shares the drums")
	eq(Array(ArrangeLoops.shared_in_order(song, 1, kick)), [0], "the kick's button names VERSE")
	check(ArrangeLoops.shared_in_order(song, 1, bass).is_empty(), "the bass's names none")
	check(page.says("share:0").contains("CLICK TO MAKE IT ITS OWN"), page.says("share:0"))
	_click("link_done")
	check(_laptop.part("new").is_visible_in_tree(), "DONE: the tools back")
	# The drums changed once, at the drum machine, in the chorus: a clap on
	# beat 2.
	await _go(_studio.drums)
	eq(_studio.drums.screen.section_line(), "SECTION CHORUS + VERSE", "its screen says both")
	_click("step:%d:4" % CLAP_VOICE)
	check(song.sections[1].patterns[clap].has_note(4), "a clap in the chorus")
	check(song.sections[0].patterns[clap].has_note(4), "and the verse's has it: one loop")
	# The bass changed in the chorus: SYNTH 1's red button, twice.
	await _go(_studio.synth_1)
	check(_studio.synth_1.screen.section_line().begins_with("SECTION CHORUS   "), "its own")
	_click("wipe")
	_click("wipe")
	check(song.sections[1].patterns[bass].is_empty(), "the chorus's bass wiped")
	eq(song.sections[0].patterns[bass].notes.size(), 4, "the verse's as it was")
	_main.leave()
	await _frames(2)
	# Heard, from the top: the clap in both, the bass in the verse alone.
	var heard: Array[PackedFloat32Array] = await _heard(_music, [clap, bass], 2)
	check(heard[0][0] > 0.05, "the clap heard in the verse: %s" % heard[0])
	check(heard[0][1] > 0.05, "and in the chorus: %s" % heard[0])
	check(heard[1][0] > 0.05, "the bass in the verse: %s" % heard[1])
	check(heard[1][1] < 0.005, "and not in the chorus: %s" % heard[1])


func test_share_makes_a_section_with_every_loop_shared_and_its_own_undoes_one() -> void:
	await _start(_verse())
	var song: Song = _music.song
	var page: ArrangePage = _laptop.arrange
	var kick: int = song.track_index(&"kick")
	var hat: int = song.track_index(&"hat")
	var clap: int = song.track_index(&"clap")
	var bass: int = song.track_index(&"bass")
	_key(KEY_S)
	eq(song.sections.size(), 2, "S: SHARE, a second section")
	eq(song.sections[1].name, "VERSE 2", "named as COPY names")
	for track: int in song.tracks.size():
		check(SectionLoops.is_shared(song, 1, track), "%s shared" % song.tracks[track].id)
	eq(song.sections[1].bars, 2, "as long")
	check(song.sections[1].progression != song.sections[0].progression, "its chords its own")
	# The bass made its own in one gesture, a double click on its button: a
	# copy, the same notes.
	_click("link:%d" % bass)
	_press("link:%d" % bass, true)
	_release("link:%d" % bass)
	check(not SectionLoops.is_shared(song, 1, bass), "a double click: the bass a copy")
	eq(page.loops.choosing, bass, "its chooser showing it")
	_click("own")
	check(not SectionLoops.is_shared(song, 1, bass), "ITS OWN again changes nothing")
	var own: TrackPattern = song.sections[1].patterns[bass]
	check(SectionLoops.same(own, song.sections[0].patterns[bass]), "of the same notes")
	check(SectionLoops.is_shared(song, 1, kick), "the drums still shared")
	# ALL 8 DRUMS off: the kick alone made its own, the hat still shared.
	_click("link:%d" % kick)
	_click("all_drums")
	check(not page.loops.on_the_drums(), "ALL 8 DRUMS off: the kick alone")
	_click("own")
	check(not SectionLoops.is_shared(song, 1, kick), "the kick its own")
	check(SectionLoops.is_shared(song, 1, hat), "the hat still shared")
	# Back on: every drum made its own, then a clap in VERSE 2 only.
	_click("all_drums")
	_click("own")
	for drum: int in song.drum_tracks():
		check(not SectionLoops.is_shared(song, 1, drum), "%s its own" % song.tracks[drum].id)
	_click("link_done")
	await _go(_studio.drums)
	eq(_studio.drums.screen.section_line(), "SECTION VERSE 2", "its screen: VERSE 2 alone")
	_click("step:%d:4" % CLAP_VOICE)
	check(song.sections[1].patterns[clap].has_note(4), "a clap in VERSE 2")
	check(song.sections[0].patterns[clap].is_empty(), "the verse has none")
	_main.leave()
	await _frames(2)
	var heard: Array[PackedFloat32Array] = await _heard(_music, [clap], 2)
	check(heard[0][0] < 0.005, "no clap in the verse: %s" % heard[0])
	check(heard[0][1] > 0.05, "a clap in VERSE 2: %s" % heard[0])
	# The god mode panel's line, and its button.
	# (SYNTH 4's track too, empty: the studio's synthesizers are the song's,
	# iteration 15's package D2.)
	eq(
		_main.god.says(&"arrange.loops"),
		"Shared loops: KEYS, LEAD, KEYS 3: VERSE, VERSE 2",
		"the keys and the lead still shared"
	)
	check(_main.god.press(&"arrange.own_all"), "every loop its own")
	eq(_main.god.says(&"arrange.loops"), "Shared loops: none", "nothing shared")


func test_shared_loops_are_saved_read_back_and_played_at_the_party() -> void:
	await _start(_verse())
	var song: Song = _music.song
	var kick: int = song.track_index(&"kick")
	var clap: int = song.track_index(&"clap")
	var bass: int = song.track_index(&"bass")
	_click("copy")
	_click("name")
	_click("name:2")
	_click("link:%d" % kick)
	_click("share:0")
	_click("link_done")
	var path: String = _saves + "chorus-shares-the-verse-drums.json"
	eq(_music.save_song(path), path, "saved")
	var text: String = FileAccess.get_file_as_string(path)
	eq(text.count('"%s": "VERSE"' % SectionLoops.KEY), 9, "the chorus's nine drums say so")
	check(not text.contains('{"id": "bass", "shares"'), "the bass does not")
	var loaded: Song = Song.load_file(path)
	check(loaded != null and loaded.warnings.is_empty(), "read back without a word")
	if loaded == null:
		return
	for drum: int in loaded.drum_tracks():
		check(
			loaded.sections[1].patterns[drum] == loaded.sections[0].patterns[drum],
			"%s: one loop again" % loaded.tracks[drum].id
		)
	check(loaded.sections[1].patterns[bass] != loaded.sections[0].patterns[bass], "a copy again")
	var twin: Song = loaded.copy()
	check(twin.sections[1].patterns[kick] == twin.sections[0].patterns[kick], "a copy keeps them")
	# On the party's engine: a clap put in the chorus, heard in the verse too.
	Music.load_song(loaded)
	Music.set_playing(false)
	await _frames(2)
	check(Music.choose_section(1), "the chorus shown")
	check(Music.put_note(clap, 12, Note.DRUM_PITCH, 120) != null, "a clap on its beat 4")
	check(Music.song.sections[0].patterns[clap].has_note(12), "the verse's too")
	# And the kick emptied in the chorus, as a red button does: in both.
	Music.clear_tracks([kick])
	check(Music.song.sections[0].patterns[kick].is_empty(), "the verse's kick gone too")
	var heard: Array[PackedFloat32Array] = await _heard(Music, [clap, kick], 2)
	check(heard[0][0] > 0.05 and heard[0][1] > 0.05, "heard in both at the party: %s" % heard[0])
	check(heard[1][0] < 0.005 and heard[1][1] < 0.005, "no kick in either: %s" % heard[1])
	Music.load_song(Song.new())
	Music.set_playing(false)


func test_an_easy_machine_a_cartridge_and_the_piano_roll_write_a_shared_loop() -> void:
	await _start(_verse(false))
	var song: Song = _music.song
	var bass: int = song.track_index(&"bass")
	var keys: int = song.track_index(&"keys")
	_key(KEY_S)
	check(SectionLoops.is_shared(song, 1, bass), "VERSE 2 shares every loop")
	eq(_laptop.arrange.section(), 1, "and is chosen")
	# The Lug's OFFBEAT, written into SYNTH 1 in VERSE 2: the verse's too.
	await _go(_studio.lug)
	_click("groove:3")
	check(not song.sections[1].patterns[bass].is_empty(), "the Lug wrote VERSE 2's bass")
	check(song.sections[0].patterns[bass] == song.sections[1].patterns[bass], "one loop")
	# A note drawn on SYNTH 2's piano roll in VERSE 2.
	await _go(_studio.synth_2)
	_key(KEY_N)
	_studio.synth_2.roll.low = 48
	_studio.synth_2.stand.settle()
	_main.rig.snap()
	await _frames(3)
	_click("cell:0:60")
	check(song.sections[0].patterns[keys].has_note(0, 60), "the verse's keys have it")
	_key(KEY_ESCAPE)
	await _frames(2)
	# A found drum cartridge into the drum machine in VERSE 2.
	var found: Cartridge = null
	for cartridge: Cartridge in Cartridge.found():
		if cartridge.kind == Cartridge.DRUMS and not cartridge.parts.is_empty():
			found = cartridge
			break
	check(found != null, "a found drum cartridge ships")
	if found == null:
		return
	await _go(_studio.drums)
	var thing: CartridgeThing = _main.cartridges.pool.take_cartridge(
		found, Transform3D(Basis.IDENTITY, _studio.drums.slot.mouth() + Vector3.UP)
	)
	check(_studio.drums.slot.insert(thing), "it goes in")
	var poured: Callable = func() -> bool: return not _studio.drums.slot.is_pouring()
	check(await _until(poured), "and pours")
	await _frames(2)
	var kick: int = song.track_index(&"kick")
	check(song.sections[0].patterns[kick] == song.sections[1].patterns[kick], "still one loop")
	var drummed: Array[int] = []
	for drum: int in song.drum_tracks():
		if not song.sections[0].patterns[drum].is_empty():
			drummed.append(drum)
	check(not drummed.is_empty(), "the cartridge's drums in the verse")
	_main.leave()
	await _frames(2)
	# Heard in the verse, which nothing was written in.
	var tracks: Array[int] = [bass, keys]
	tracks.append(drummed[0])
	var heard: Array[PackedFloat32Array] = await _heard(_music, tracks, 2)
	for index: int in tracks.size():
		check(
			heard[index][0] > 0.02,
			"%s heard in the verse: %s" % [song.tracks[tracks[index]].id, heard[index]]
		)


func test_from_a_loop_s_sections_share_every_loop() -> void:
	await _start(Song.load_file("res://songs/house.json"))
	var page: ArrangePage = _laptop.arrange
	_key(KEY_L)
	await _frames(2)
	var song: Song = _music.song
	check(song.sections.size() >= 4, "a whole song")
	for track: int in ArrangeLayout.used_tracks(song):
		eq(
			SectionLoops.sharers(song, 0, track).size(),
			song.sections.size(),
			"%s: one loop in every section" % song.tracks[track].id
		)
	# The drop's lead made its own: the others still share theirs.
	var lead: int = song.track_index(&"lead")
	var drop: int = song.index_of_section("DROP")
	page.choose(song.entry_of(drop))
	await _frames(2)
	_click("link:%d" % lead)
	_click("own")
	check(not SectionLoops.is_shared(song, drop, lead), "the drop's lead its own")
	eq(SectionLoops.sharers(song, 0, lead).size(), song.sections.size() - 1, "the rest share")
	await _go(_studio.synth_3)
	eq(_studio.synth_3.screen.section_line().get_slice("   ", 0), "SECTION DROP", "its own")
	await _go(_studio.drums)
	check(_studio.drums.screen.section_line().contains(" + "), "the drums still shared")


func test_old_song_files_share_nothing_and_a_wrong_share_is_put_right() -> void:
	var files: PackedStringArray = PackedStringArray()
	for dir: String in SONG_DIRS:
		_walk(dir, files)
	check(files.size() >= 30, "the song files (%d)" % files.size())
	for path: String in files:
		var song: Song = Song.load_file(path)
		if song == null:
			continue
		# A file made since package G may say a loop is shared (the factory's
		# remakes, iteration 14's package F): it is read and written so. A file
		# that does not say it shares nothing, however alike its sections.
		if FileAccess.get_file_as_string(path).contains('"%s"' % SectionLoops.KEY):
			check(SectionLoops.summary(song) != "none", "%s: its loops shared as it says" % path)
			check(song.to_json().contains('"%s"' % SectionLoops.KEY), "%s: written so" % path)
			continue
		eq(SectionLoops.summary(song), "none", "%s: no loop shared" % path)
		check(not song.to_json().contains('"%s"' % SectionLoops.KEY), "%s: written so" % path)
	# A file edited by hand: a share of a section after it, or of other notes.
	var text: String = (
		'{"format": 2, "name": "Wrong", "tempo": 120, "tracks": [], "sections": ['
		+ '{"name": "A", "length": 16, "tracks": [{"id": "kick", "shares": "B",'
		+ ' "notes": [[0, 60, 100, 1]]}]},'
		+ '{"name": "B", "length": 16, "tracks": [{"id": "kick", "shares": "A",'
		+ ' "notes": [[4, 60, 100, 1]]}]},'
		+ '{"name": "C", "length": 16, "tracks": [{"id": "kick", "shares": "A",'
		+ ' "notes": [[0, 60, 100, 1]]}]}]}'
	)
	var song: Song = Song.from_json(text)
	check(song != null, "read")
	if song == null:
		return
	eq(song.warnings.size(), 2, "two put right: %s" % song.warnings)
	var kick: int = song.track_index(&"kick")
	check(not SectionLoops.is_shared(song, 1, kick), "B plays other notes: its own")
	check(song.sections[2].patterns[kick] == song.sections[0].patterns[kick], "C is A's")


## For the renderer (`.shots/same/shared.sh`): the shipped house loop made a
## whole song by FROM A LOOP, every loop shared, and the same song with every
## loop made its own; the two files hold the same notes, and only the first
## says it shares.
func test_a_song_of_shared_loops_is_written_with_every_note() -> void:
	await _start(Song.load_file("res://songs/house.json"))
	_key(KEY_L)
	await _frames(2)
	var shared: String = RENDERS + "house-from-a-loop-shared.json"
	var own: String = RENDERS + "house-from-a-loop-own.json"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RENDERS))
	eq(_music.save_song(shared), shared, "written, shared")
	check(_main.god.press(&"arrange.own_all"), "every loop its own")
	eq(_music.save_song(own), own, "written, its own")
	var shared_text: String = FileAccess.get_file_as_string(shared)
	var own_text: String = FileAccess.get_file_as_string(own)
	check(shared_text.contains('"%s": "INTRO"' % SectionLoops.KEY), "the first says it shares")
	check(not own_text.contains('"%s"' % SectionLoops.KEY), "the second does not")
	var one: Song = Song.from_json(shared_text)
	var other: Song = Song.from_json(own_text)
	check(one != null and other != null, "both read back")
	if one == null or other == null:
		return
	eq(one.sections.size(), other.sections.size(), "as many sections")
	for index: int in one.sections.size():
		for track: int in one.tracks.size():
			var a: TrackPattern = one.sections[index].patterns[track]
			var b: TrackPattern = other.sections[index].patterns[track]
			if not SectionLoops.same(a, b):
				check(false, "%s %s: the same notes" % [one.sections[index].name, track])
	check(SectionLoops.summary(one) != "none", "read back, the first shares")
	eq(SectionLoops.summary(other), "none", "and the second does not")


## What it costs, for the record (`costs.txt` beside the renders): a bass of
## four bars written by an easy machine (`write_notes`) into a loop the
## whole song shares and into one of its own; the page's still layer drawn
## and its layout made, shared and not; what an instrument's screen asks
## (`SectionLoops.others_of`); the song written and read back. Medians of
## twelve, headless.
func test_what_sharing_costs() -> void:
	await _start(Song.load_file("res://songs/house.json"))
	_key(KEY_L)
	await _frames(2)
	var page: ArrangePage = _laptop.arrange
	var song: Song = _music.song
	var bass: int = song.track_index(&"bass")
	var drop: int = song.index_of_section("DROP")
	page.choose(song.entry_of(drop))
	await _frames(2)
	var notes: Array[Note] = []
	for bar: int in 4:
		for beat: int in 4:
			notes.append(Note.new(bar * 16 + beat * 4 + 2, 45 + bar, 100, 2))
	var lines: PackedStringArray = PackedStringArray()
	for shared: bool in [true, false]:
		if not shared:
			_main.god.press(&"arrange.own_all")
			await _frames(2)
		var sharers: int = SectionLoops.sharers(song, drop, bass).size()
		var writes: PackedFloat32Array = PackedFloat32Array()
		var drawn: PackedFloat32Array = PackedFloat32Array()
		var laid: PackedFloat32Array = PackedFloat32Array()
		var asked: PackedFloat32Array = PackedFloat32Array()
		var saved: PackedFloat32Array = PackedFloat32Array()
		var read: PackedFloat32Array = PackedFloat32Array()
		for round: int in 12:
			var began: int = Time.get_ticks_usec()
			_music.write_notes(bass, notes, 64)
			writes.append(Time.get_ticks_usec() - began)
			_laptop.screen.arrange.queue_redraw()
			await _frames(2)
			drawn.append(_laptop.screen.arrange.cost_usec)
			began = Time.get_ticks_usec()
			ArrangeLayout.new(song, page.chosen)
			laid.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			SectionLoops.others_of(song, drop, song.drum_tracks())
			asked.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			var text: String = song.to_json()
			saved.append(Time.get_ticks_usec() - began)
			began = Time.get_ticks_usec()
			Song.from_json(text)
			read.append(Time.get_ticks_usec() - began)
		var all: Array[PackedFloat32Array] = [writes, drawn, laid, asked, saved, read]
		for each: PackedFloat32Array in all:
			each.sort()
		lines.append(
			(
				(
					"%s (the bass in %d sections): write %d, still layer %d, layout %d,"
					% ["shared" if shared else "its own", sharers, writes[6], drawn[6], laid[6]]
				)
				+ (
					" a screen's question %d, to_json %d, from_json %d (usec)"
					% [asked[6], saved[6], read[6]]
				)
			)
		)
		check(writes[6] > 0.0 and drawn[6] > 0.0, "measured: %s" % lines[-1])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(RENDERS))
	Song.write_text(RENDERS + "costs.txt", "\n".join(lines) + "\n")


# --- helpers ---


func _start(song: Song) -> void:
	_saves = SAVES % OS.get_process_id()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_saves))
	var party: Song = Song.new()
	party.name = "Party"
	Music.load_song(party)
	Music.set_playing(false)
	Music.recording = false
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_laptop = _studio.laptop
	_music.armed.clear()
	await get_tree().process_frame
	await get_tree().physics_frame
	_music.load_song(song)
	_music.set_playing(false)
	await _go(_laptop)
	# ARRANGE, the camera at once where it leans in to.
	_key(KEY_A)
	_main.rig.snap()
	await _frames(3)


## Sit down at a piece of gear, the camera there at once.
func _go(gear: Instrument) -> void:
	if _main.focused != null:
		_main.leave()
		await _frames(2)
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## Plays `player`'s song from its top through `entries` entries and gives,
## for each of `tracks`, the loudest the engine said it was in each entry,
## over its second bar (what the one before left, a bass's release, a clap's
## room, rings on into its first).
func _heard(player: SongPlayer, tracks: Array[int], entries: int) -> Array[PackedFloat32Array]:
	var found: Array[PackedFloat32Array] = []
	for track: int in tracks:
		var each: PackedFloat32Array = PackedFloat32Array()
		each.resize(entries)
		found.append(each)
	player.jump_to(0)
	player.set_playing(true)
	var song: Song = player.song
	var deadline: int = (
		Time.get_ticks_msec() + roundi((song.total_bars() + 3.0) * 4.0 * 60000.0 / song.tempo)
	)
	var started: bool = false
	var last: int = -1
	while Time.get_ticks_msec() < deadline:
		await get_tree().process_frame
		if not started:
			started = (
				player.frames_heard > 0
				and player.playing
				and player.entry == 0
				and player.section_step < Song.STEPS_PER_BEAT
			)
			continue
		if player.entry < last:
			# Round from the top: heard through.
			break
		last = player.entry
		if player.entry >= entries or player.section_step < Song.STEPS_PER_BAR:
			continue
		for index: int in tracks.size():
			var now: float = player.track_loudness(tracks[index])
			found[index][player.entry] = maxf(found[index][player.entry], now)
	player.set_playing(false)
	return found


static func _walk(dir: String, into: PackedStringArray) -> void:
	for name: String in DirAccess.get_files_at(dir):
		if name.ends_with(".json") and name != "about.json" and not name.contains("presses"):
			into.append(dir.path_join(name))
	for sub: String in DirAccess.get_directories_at(dir):
		_walk(dir.path_join(sub), into)
