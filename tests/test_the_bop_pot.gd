extends GearCase
## The Bop Pot in the studio, used the way a person uses it: walked up to,
## focused on, and worked with real mouse and key events sent to where its
## parts are on the screen (see `GearCase`). Its blobs slapped in and out, its
## BUSY turned for all of them and for one, the change landing on a bar line
## and never in the middle, the studio's drum machine showing the same hits
## and a hit changed there making the beat the pot's OWN, feel, style, kit,
## play, the fill and the red button; and its books of grooves as data.
##
## The studio's song is built here in code, fast (a bar a second), with a
## note on the keys so that the pot leaves its tempo alone; the grooves are
## compared with the books, never with numbers written here.

const FAST: float = 240.0
const PARTS: Array[String] = [
	"blob:0",
	"blob:1",
	"blob:2",
	"blob:3",
	"busy",
	"feel:0",
	"feel:2",
	"style:0",
	"style:1",
	"kit",
	"play",
	"fill",
	"wipe",
	"lands:0",
	"lands:1"
]

var _studio: Studio
var _music: SongPlayer
var _pot: BopPot
var _writer: PotWriter


func test_walking_up_focusing_and_leaving() -> void:
	await _start(false, false)
	var player: Player = _main.player
	# On the way behind the sofa, a few steps off to one side.
	player.global_position = Vector3(
		Playground.STUDIO_POT_AT.x - 1.6, 0.0, Playground.STUDIO_POT_AT.z - 1.0
	)
	var off: Vector3 = _pot.global_position - player.global_position
	_main.rig.yaw = atan2(-off.x, -off.z)
	player.view_yaw = _main.rig.yaw
	await _frames(3)
	check(_main.nearest_in_reach() != _pot, "a few steps away it is out of reach")
	Input.action_press(Controls.MOVE_FORWARD)
	var near: Callable = func() -> bool: return _main.nearest_in_reach() == _pot
	check(await _until(near), "walking towards the pot brings it into reach")
	Input.action_release(Controls.MOVE_FORWARD)
	await get_tree().process_frame
	check(_main.hud.prompt().contains("Bop Pot"), "and the prompt names it")
	await _tap(Controls.INTERACT)
	check(_main.focused == _pot and _pot.focused, "the interact key focuses on it")
	var close: Vector3 = _close_place(_pot)
	var arrived: Callable = func() -> bool:
		return _main.rig.camera.global_position.distance_to(close) < 0.02
	check(await _until(arrived), "the camera moves in over the pot")
	check(_main.rig.camera.global_transform.basis.z.y > 0.75, "looking down into it")
	check(_no_hands(_pot) and not player.body.visible, "the pointer alone at it: no body, no hands")
	for id: String in PARTS:
		check(_in_picture(_pot.part(id).touch_point()), "%s is in the picture" % id)
		check(_pot.part_at(_pot.point_of(id)) == _pot.part(id), "the pointer finds %s" % id)
	await _tap(Controls.INTERACT)
	check(_main.focused == null, "the same key leaves: E is nothing on the pot")
	await _frames(3)
	var out: Vector3 = player.global_position - Playground.STUDIO_POT_AT
	check(out.z < -0.9 and _studio.contains(player.global_position), "back in front of it")
	_main.focus(_pot)
	_key(KEY_TAB)
	check(_pot.looking_at_room, "Tab looks up at the room")
	_key(KEY_ESCAPE)
	await get_tree().process_frame
	check(_main.focused == null, "Esc leaves too")


func test_busy_is_heard_at_once_where_the_bar_is() -> void:
	await _start()
	check(_writer.at_once, "NOW is how the pot starts")
	_key(KEY_1)
	check(not _writer.is_waiting(), "BUSY 1 is written at once")
	eq(_writer.heard(0), 1, "BOOM plays BUSY 1")
	check(_writer.is_empty(3), "and SHAKE nothing: lo-fi's BUSY 1 has no shaker")
	# BUSY 1 made the loop two bars long, from one. `step` is what is heard,
	# a mix or two after it is written, and counts through the loop as heard:
	# until the two bars are heard it is still counted on the one, and in an
	# odd bar it moves on a bar when they are. So where the bar is is taken
	# once the loop heard is the one written: once its second bar is heard.
	var two_bars: Callable = func() -> bool: return _music.step >= Song.STEPS_PER_BAR
	check(await _until(two_bars), "(BUSY 1's two bars are heard)")
	var early: Callable = func() -> bool: return _music.bar_phase > 0.1 and _music.bar_phase < 0.4
	check(await _until(early), "(early in a bar)")
	var turned_in: int = _music.bar_count
	var step_was: int = _music.step
	_key(KEY_4)
	check(not _writer.is_waiting(), "BUSY 4 is not waiting for anything")
	_check_groove([4, 4, 4, 4], "every blob plays BUSY 4 straight away")
	var shaker: Callable = func() -> bool:
		return _music.level(&"perc") > 0.0 or _music.bar_count != turned_in
	check(await _until(shaker), "(something is heard)")
	check(_music.level(&"perc") > 0.0, "the shaker is heard")
	eq(_music.bar_count, turned_in, "in the bar it was turned in, before its bar line")
	var gone: int = posmod(_music.step - step_was, _music.song.length)
	check(gone < Song.STEPS_PER_BAR, "the bar goes on where it was, not from the top: %d" % gone)


func test_in_bar_mode_busy_lands_on_the_next_bar_line() -> void:
	await _start()
	check(_writer.drums_empty(), "the studio's drums start empty")
	_click("lands:1")
	check(not _writer.at_once, "the switch's BAR makes changes wait for the bar line")
	var early: Callable = func() -> bool: return _music.bar_phase > 0.1 and _music.bar_phase < 0.4
	check(await _until(early), "(early in a bar)")
	var turned_in: int = _music.bar_count
	var landed_on: Array[int] = []
	_music.handed_over.connect(func(_id: int, bar: int) -> void: landed_on.append(bar))
	_wheel("busy", 1)
	eq(_writer.level, 4, "a click of the wheel turns BUSY from 3 to 4")
	check(_writer.drums_empty() and _writer.is_waiting(), "nothing changes in the middle of a bar")
	check(await _landed(), "it lands")
	check(not landed_on.is_empty() and landed_on[0] > turned_in, "on a bar line after the turn")
	_check_groove([4, 4, 4, 4], "every blob plays BUSY 4")
	eq(_music.song.kit, _writer.book().kit, "on the style's kit")
	near(_music.song.swing, _writer.book().swings[_writer.feel], 0.001, "with its feel's swing")
	near(_music.song.tempo, FAST, 0.01, "and the tempo is left alone: the keys play")
	var heard: Callable = func() -> bool: return _music.level(&"kick") > 0.0
	check(await _until(heard), "and it is heard")

	# The studio's drum machine shows it, hit by hit.
	var drums: DrumMachine = _studio.drums
	_music.set_playing(false)
	await _frames(3)
	var first: int = drums.pager.first_step()
	for id: StringName in [&"kick", &"snare", &"hat"]:
		var track: int = _music.song.track_index(id)
		var voice: int = drums.tracks().find(track)
		for column: int in Song.STEPS_PER_BAR:
			var hit: bool = _music.song.tracks[track].note_at(first + column) != null
			var glow: float = drums.body.step_pad(voice, column).glow()
			check(
				glow > 0.2 if hit else glow < 0.2,
				"%s %d: %s on the drum machine" % [id, column, hit]
			)


func test_a_slap_takes_a_sound_out_and_brings_it_back() -> void:
	await _start()
	_key(KEY_3)
	check(await _landed(), "BUSY 3 is written")
	var kick: int = _music.song.track_index(&"kick")
	var blob: PotBlob = _pot.body.blobs[0]
	_press("blob:0")
	check(_music.is_muted(kick), "a slap on BOOM takes the kick out at once")
	await _frames(5)
	check(blob.squash() < 0.7, "the blob squashes flat: %f" % blob.squash())
	# No hand slaps it (iteration 17, package A): the pointer holds it, lit.
	check(blob.held and _outlined(blob), "the pointer holds it down, outlined")
	check(_no_hands(_pot), "and no hand")
	_release("blob:0")
	var most: float = 0.0
	var until: int = Time.get_ticks_msec() + 300
	while Time.get_ticks_msec() < until:
		await get_tree().process_frame
		most = maxf(most, blob.squash())
	check(most > 1.03, "let go, it wobbles back up past where it rests: %f" % most)
	await wall_seconds(0.8)
	near(blob.squash(), 1.0, 0.03, "and settles")
	check(_music.is_muted(kick), "the kick stays out")
	_click("blob:0")
	check(not _music.is_muted(kick), "another slap brings it back")

	var snare: int = _music.song.track_index(&"snare")
	var clap: int = _music.song.track_index(&"clap")
	_click("blob:1")
	check(_music.is_muted(snare) and _music.is_muted(clap), "TAK takes the snare and the clap out")
	_key(KEY_S)
	check(not _music.is_muted(snare) and not _music.is_muted(clap), "and its key brings them in")

	# On BAR, a slap while a change is on its way stands when it lands.
	_key(KEY_B)
	check(not _writer.at_once, "B switches to BAR")
	_key(KEY_4)
	_key(KEY_F)
	var perc: int = _music.song.track_index(&"perc")
	check(_music.is_muted(perc), "SHAKE is out")
	check(await _landed(), "BUSY 4 lands")
	check(_music.is_muted(perc), "and SHAKE is still out")
	_check_groove([4, 4, 4, 4], "the grooves are all BUSY 4 all the same")


func test_holding_a_blob_and_turning_busy_changes_only_that_sound() -> void:
	await _start()
	_key(KEY_3)
	check(await _landed(), "BUSY 3 is written")
	var kick: int = _music.song.track_index(&"kick")
	_key(KEY_A, true)
	check(_music.is_muted(kick), "A slaps BOOM out")
	eq(_pot.held_blobs(), [0] as Array[int], "and holds it")
	eq(_pot.body.knob.dial.text(), "3", "the knob shows the held blob's BUSY")
	_key(KEY_5)
	_key(KEY_A, false)
	eq(_writer.levels, PackedInt32Array([5, 3, 3, 3]), "5 with A held turns only BOOM")
	check(not _music.is_muted(kick), "and brings it back in")
	eq(_writer.level, 3, "the knob itself stays where it was")
	check(await _landed(), "it lands")
	_check_groove([5, 3, 3, 3], "the kick plays BUSY 5 and the rest BUSY 3")

	# Dragged up on a blob, its BUSY goes up a step every so far.
	_press("blob:3")
	_move("blob:3", Vector2(0.0, -BopPot.DRAG_STEP * 2.2))
	_release("blob:3")
	eq(_writer.levels[3], 5, "dragging SHAKE up turns it to 5")
	check(_writer.is_in(3), "and it is in")
	# The wheel over a blob turns only that blob.
	_wheel("blob:2", -2)
	eq(_writer.levels[2], 1, "the wheel down twice over TSS turns it to 1")
	check(await _landed(), "it lands")
	_check_groove([5, 3, 1, 5], "each blob plays its own BUSY")
	_key(KEY_2)
	check(await _landed(), "BUSY 2 with nothing held")
	_check_groove([2, 2, 2, 2], "turns every blob")
	# On BAR, two blobs turned a few frames apart in the same bar both land:
	# the first is not forgotten while the second is on its way.
	_click("lands:1")
	_key(KEY_A, true)
	_key(KEY_4)
	_key(KEY_A, false)
	await _frames(5)
	_key(KEY_D, true)
	_key(KEY_1)
	_key(KEY_D, false)
	check(await _landed(), "both land")
	_check_groove([4, 2, 1, 2], "BOOM at 4 and TSS at 1")


func test_a_hit_changed_on_the_drum_machine_makes_the_beat_its_own() -> void:
	await _start()
	_key(KEY_3)
	check(await _landed(), "BUSY 3 is written")
	check(not _writer.is_own(), "the beat is the pot's")
	eq(_pot.body.own.text, "BUSY", "and the knob says BUSY")

	var drums: DrumMachine = _studio.drums
	_main.focus(drums)
	_main.rig.snap()
	_gear = drums
	await _frames(2)
	var kick: int = _music.song.track_index(&"kick")
	var voice: int = drums.tracks().find(kick)
	var first: int = drums.pager.first_step()
	var empty: int = -1
	for column: int in Song.STEPS_PER_BAR:
		if empty < 0 and _music.song.tracks[kick].note_at(first + column) == null:
			empty = column
	_click("step:%d:%d" % [voice, empty])
	check(_music.song.tracks[kick].note_at(first + empty) != null, "a kick put on the drum machine")
	eq(_writer.heard(0), PotWriter.OWN, "makes BOOM play its own beat")
	eq(_writer.heard(1), 3, "TAK still plays the pot's BUSY 3")
	check(_writer.is_own(), "the beat is its own")

	_main.focus(_pot)
	_main.rig.snap()
	_gear = _pot
	await _frames(3)
	eq(_pot.body.own.text, "OWN", "the pot shows OWN by its knob")
	await wall_seconds(1.2)
	check(_music.song.tracks[kick].note_at(first + empty) != null, "the hit is kept, bar after bar")
	_key(KEY_4)
	check(await _landed(), "until BUSY is turned")
	check(not _writer.is_own(), "and the beat is the pot's again")
	_check_groove([4, 4, 4, 4], "BUSY 4")
	await _frames(2)
	eq(_pot.body.own.text, "BUSY", "and the knob says BUSY again")


func test_feel_style_and_kit_at_once_or_on_the_bar_line() -> void:
	await _start()
	_key(KEY_3)
	check(await _landed(), "BUSY 3 is written")
	var book: GrooveBook = _writer.book()
	var snare: Track = _music.song.track(&"snare")
	_click("feel:2")
	check(not _writer.is_waiting(), "LAZY is not waiting for anything")
	eq(_writer.feel, 2, "FEEL is LAZY")
	near(_music.song.swing, book.swings[2], 0.001, "the song swings as LAZY does")
	snare = _music.song.track(&"snare")
	near(snare.params["offset"], book.lates[2].get(&"snare", 0.0), 0.001, "the snare a hair late")
	check(book.lates[2].get(&"snare", 0.0) > 0.0, "(it is late)")
	_click("feel:0")
	check(await _landed(), "STRAIGHT lands")
	near(_music.song.swing, 0.0, 0.001, "straight")
	near(_music.song.track(&"snare").params["offset"], 0.0, 0.001, "the snare on time")
	_check_groove([3, 3, 3, 3], "the notes never moved")

	_click("style:1")
	var house: GrooveBook = _writer.books[1]
	check(not _writer.is_waiting(), "a style is heard at once")
	eq(_writer.style, 1, "the style is HOUSE")
	eq(_music.song.kit, house.kit, "on its kit")
	_check_groove([3, 3, 3, 3], "its BUSY 3")
	near(_music.song.tempo, FAST, 0.01, "the tempo stays: the keys play")

	var before: String = _music.song.kit
	_click("kit")
	check(await _landed(), "the next kit lands")
	check(_music.song.kit != before, "the kit is another: %s" % _music.song.kit)
	var kit: Kit = Kit.find(_music.song.kit)
	var patch: Patch = Patch.find(&"kick", kit.patches[&"kick"])
	var kick: Track = _music.song.track(&"kick")
	for param: String in patch.params:
		near(kick.params[param], patch.params[param], 0.001, "the kick's %s is the kit's" % param)
	_check_groove([3, 3, 3, 3], "and the notes stay")

	_key(KEY_Z)
	eq(_writer.feel, 1, "Z steps FEEL")
	_key(KEY_X)
	eq(_writer.style, 2, "X steps STYLE: the one after HOUSE")
	_check_groove([3, 3, 3, 3], "its BUSY 3")

	# On BAR a style waits for the bar line, and all of it comes together.
	_key(KEY_B)
	var early: Callable = func() -> bool: return _music.bar_phase > 0.1 and _music.bar_phase < 0.4
	check(await _until(early), "(early in a bar)")
	var before_style: String = _music.song.kit
	_click("style:0")
	check(_writer.is_waiting(), "LO-FI waits for the bar line")
	eq(_music.song.kit, before_style, "nothing of it is heard in the middle of the bar")
	check(await _landed(), "LO-FI lands")
	eq(_music.song.kit, _writer.books[0].kit, "on its kit")
	_check_groove([3, 3, 3, 3], "LO-FI's BUSY 3")

	# A song that is loaded again is recognised: the pot knows its grooves.
	_writer.levels = PackedInt32Array([1, 1, 1, 1])
	_music.load_song(_music.song.copy())
	await _frames(2)
	for blob: int in PotWriter.BLOBS:
		eq(_writer.heard(blob), 3, "blob %d is read back as BUSY 3" % blob)
	eq(_writer.feel, 1, "and the feel as BOUNCY")


func test_play_on_an_empty_pot_writes_its_groove_and_the_fill_is_held() -> void:
	await _start(false)
	check(_writer.drums_empty() and not _music.playing, "stopped, with nothing in the drums")
	_click("play")
	check(_music.playing, "PLAY starts the studio's loop")
	check(await _landed(), "and the pot's groove is in at once")
	_check_groove([3, 3, 3, 3], "BUSY 3")
	_press("fill")
	check(_music.fill_held(), "holding the mushroom holds the fill")
	await _frames(4)
	check(_pot.body.fill.squash() < 0.8, "it squashes")
	_release("fill")
	check(not _music.fill_held(), "and lets go of it")
	_key(KEY_ENTER, true)
	check(_music.fill_held(), "Enter holds it too")
	_key(KEY_ENTER, false)
	check(not _music.fill_held(), "until it comes up")
	_key(KEY_SPACE)
	check(not _music.playing, "Space stops the loop")


func test_the_first_groove_in_an_empty_song_brings_its_kit_tempo_and_feel() -> void:
	await _start(false, true, false)
	_key(KEY_3)
	check(await _landed(), "BUSY 3 lands at once while stopped")
	var book: GrooveBook = _writer.book()
	near(_music.song.tempo, book.tempo, 0.01, "at the style's tempo: nothing else is in the song")
	eq(_music.song.kit, book.kit, "on its kit")
	near(_music.song.swing, book.swings[book.default_feel], 0.001, "with its feel")
	_click("style:1")
	check(await _landed(), "HOUSE lands")
	near(_music.song.tempo, _writer.books[1].tempo, 0.01, "and brings its own tempo")


func test_the_red_button_wipes_the_drums_and_nothing_else() -> void:
	await _start()
	_key(KEY_3)
	check(await _landed(), "BUSY 3 is written")
	_click("wipe")
	check(_pot.is_wiping(), "one press arms it")
	check(_pot.hint().contains("WIPE"), "and the hint line asks: %s" % _pot.hint())
	check(not _writer.drums_empty(), "nothing is wiped yet")
	_click("wipe")
	check(_writer.drums_empty(), "a second press empties every drum")
	check(not _music.song.track(&"keys").notes.is_empty(), "and leaves the keys")
	for blob: int in PotWriter.BLOBS:
		eq(_writer.heard(blob), PotWriter.EMPTY, "blob %d plays nothing" % blob)


func test_the_switch_says_when_a_change_is_heard() -> void:
	await _start()
	var now: GearButton = _pot.part("lands:0") as GearButton
	var bar: GearButton = _pot.part("lands:1") as GearButton
	await _frames(2)
	check(now.glow() > 0.5 and bar.glow() < 0.5, "NOW is lit to begin with")
	_click("lands:1")
	await _frames(2)
	check(not _writer.at_once and bar.glow() > 0.5 and now.glow() < 0.5, "BAR, clicked, is lit")
	_key(KEY_B)
	check(_writer.at_once, "B flips it back to NOW")
	_key(KEY_B)
	check(not _writer.at_once, "and to BAR again")
	check(_pot.hint().contains("B  now, bar"), "the hint line names the key")
	_main.leave()
	await _frames(2)
	_main.focus(_pot)
	_main.rig.snap()
	await _frames(2)
	check(not _writer.at_once, "the choice is kept after leaving the pot")

	# On BAR a change waits; switched to NOW meanwhile, it is heard at once.
	var early: Callable = func() -> bool: return _music.bar_phase > 0.1 and _music.bar_phase < 0.4
	check(await _until(early), "(early in a bar)")
	_key(KEY_4)
	check(_writer.is_waiting() and _writer.drums_empty(), "BUSY 4 waits for the bar line")
	_click("lands:0")
	check(not _writer.is_waiting(), "NOW brings it in at once")
	_check_groove([4, 4, 4, 4], "BUSY 4")


func test_the_books_of_grooves() -> void:
	var books: Array[GrooveBook] = GrooveBook.library()
	check(books.size() >= 2, "there are books: %d" % books.size())
	eq(books[0].style, "lofi", "LO-FI first")
	eq(books[1].style, "house", "then HOUSE")
	for book: GrooveBook in books:
		eq(book.grooves.size(), GrooveBook.LEVELS, "%s has five grooves" % book.title)
		check(Kit.find(book.kit) != null, "%s's kit %s is there" % [book.title, book.kit])
		var last: int = 0
		for level: int in range(1, GrooveBook.LEVELS + 1):
			var name: String = "%s %d" % [book.title, level]
			var count: int = 0
			for drum: StringName in book.grooves[level - 1]:
				count += book.notes(level, drum).size()
			check(count > last, "%s is busier than the one before: %d hits" % [name, count])
			last = count
			# The backbeat never moves, whatever the BUSY.
			for step: int in [4, 12, 20, 28]:
				var backbeat: bool = false
				for drum: StringName in [&"snare", &"clap"]:
					for note: Note in book.notes(level, drum):
						backbeat = backbeat or note.step == step
				check(backbeat, "%s has its backbeat on step %d" % [name, step])
			# The closed hat never chokes the open hat on its own step.
			for note: Note in book.notes(level, &"open_hat"):
				for closed: Note in book.notes(level, &"hat"):
					check(closed.step != note.step, "%s: no closed hat on %d" % [name, note.step])
			for drum: StringName in book.grooves[level - 1]:
				for note: Note in book.notes(level, drum):
					check(note.step < GrooveBook.STEPS, "%s %s inside its two bars" % [name, drum])


# --- helpers ---


## The game, the studio's song fast with a note on the keys (or empty, with
## `keys` false), playing or not, and (unless `focus` is false) the player
## focused on the pot.
func _start(play: bool = true, focus: bool = true, keys: bool = true) -> void:
	# The studio's song plays on the party's clock (package H): the party at
	# the tempo these tests give the studio's, a plain loop.
	var party: Song = Song.new()
	party.tempo = FAST if keys else 100.0
	Music.load_song(party)
	Music.set_playing(true)
	_main = MAIN.instantiate()
	add_child(_main)
	await get_tree().process_frame
	_studio = _main.studio
	_music = _studio.music
	_pot = _studio.pot
	_writer = _pot.writer
	_gear = _pot
	var song: Song = Song.new()
	song.name = "Pot test"
	song.tempo = FAST if keys else 100.0
	if keys:
		song.track(&"keys").put(Note.new(0, 60, 70, 2))
	_music.load_song(song)
	_music.set_playing(play)
	_main.player.global_position = Playground.STUDIO_POT_AT + Vector3(0.0, 0.0, 1.2)
	if focus:
		_main.focus(_pot)
		_main.rig.snap()
		await _frames(2)


## Waits for everything the pot asked for to be heard landing.
func _landed() -> bool:
	return await _until(func() -> bool: return not _writer.is_waiting())


## Whether each blob's drums play exactly the book's groove at these levels.
func _check_groove(levels: Array, message: String) -> void:
	var book: GrooveBook = _writer.book()
	for blob: int in PotWriter.BLOBS:
		for drum: StringName in GrooveBook.BLOBS[blob]:
			var track: Track = _music.song.track(drum)
			var expected: Array[Note] = book.notes(levels[blob], drum, track.length)
			check(GrooveBook.same(track, expected), "%s: %s" % [message, drum])
		eq(_writer.heard(blob), levels[blob], "%s: blob %d is read as its BUSY" % [message, blob])
