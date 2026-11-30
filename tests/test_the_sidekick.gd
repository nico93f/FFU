extends GuideCase
## The sidekick in the real game: its books on the stand, taken and opened
## with the real actions; what it says when a step is done as asked and when
## something else is pressed (once, and nothing is put aside: the user's own
## example, three kicks and then snares); the boom bap recipe from its book
## to its turn and its list of things to try, with F4; where its box sits
## and what the list shows at each instrument; what it points at; the silent
## party's tempo; and all of it in another place (the shady club).

const CLUB: String = "res://levels/shady_club.json"


func test_a_book_for_every_recipe_stands_on_the_stand() -> void:
	await _start()
	var books: GuideBooks = _guides.books
	eq(books.books.size(), Guide.library().size(), "a book a recipe")
	check(books.stand.get_parent() == _studio, "the stand is the studio's")
	check(_studio.contains(books.stand.global_position), "and stands in it")
	var house: GuideBook = books.book_of("house-loop")
	var beat: GuideBook = books.book_of("boom-bap-beat")
	check(house != null and beat != null, "the house book and the boom bap book")
	eq(house.called(), '"How to Make House Music"', "its title is what it is called")
	check(house.kind != beat.kind, "each its own book")
	check(house.kind.bounds.size.z > beat.kind.bounds.size.z, "the longer recipe the thicker book")
	for book: GuideBook in books.books:
		check(book.is_home(), "%s stands on the stand" % book.called())
		check(book in Thing.loose, "and can be taken")
		check(
			book.global_position.distance_to(books.stand.global_position) < 1.6,
			"on it, not near it"
		)
	# In nobody's way: no instrument's player stands within reach of it.
	for gear: String in GuideStep.gear_names():
		var instrument: Instrument = _guides.gear_called(gear) as Instrument
		# (The names are every synthesizer a studio may have: this one has four.)
		if instrument == null:
			continue
		var stands: Vector3 = instrument.global_transform * instrument.stand_at
		var apart: float = stands.distance_to(books.stand.global_position)
		check(apart > 1.5, "%s is played clear of the stand (%.1f m)" % [gear, apart])


func test_a_book_is_taken_opened_closed_and_put_back() -> void:
	await _start()
	var books: GuideBooks = _guides.books
	var book: GuideBook = books.book_of("boom-bap-beat")
	await _take(book)
	await _tap(Controls.INTERACT)
	check(books.is_opening(), "E with the book in the hands opens it")
	check(not _main.focused, "and focuses on nothing else")
	check(await _wait_for(_guides.is_following), "its recipe begins as it opens")
	eq(_guides.guide.id, "boom-bap-beat", "the recipe of that book")
	check(await _wait_for(func() -> bool: return book.is_home() and book.visible), "it flies home")
	check(not books.is_opening(), "and the moment is over")
	var hello: Callable = func() -> bool: return _guides.voice.box.says().contains("Boom bap")
	check(await _wait_for(hello), "the sidekick says which recipe it is, in the box")
	# One step of it, so that there is something to keep.
	_music.set_param("tempo", 90.0)
	check(await _done("slow"), "a step done")
	# Opened again while it is followed: closed.
	await _take(book)
	var closes: Callable = func() -> bool: return _main.hud.prompt().contains("E  close the book")
	check(await _wait_for(closes), "the hint says E closes it now")
	await _tap(Controls.INTERACT)
	check(
		await _wait_for(func() -> bool: return not _guides.is_following()), "opened again: put away"
	)
	check(await _wait_for(func() -> bool: return book.is_home()), "and the book goes home again")
	# The other book opens the other recipe.
	var house: GuideBook = books.book_of("house-loop")
	await _take(house)
	await _tap(Controls.INTERACT)
	check(await _wait_for(_guides.is_following), "the other book")
	eq(_guides.guide.id, "house-loop", "the other recipe")
	check(await _wait_for(func() -> bool: return house.is_home()), "home")
	# And the first again: picked up where it was.
	await _take(book)
	await _tap(Controls.INTERACT)
	var back: Callable = func() -> bool:
		return _guides.is_following() and _guides.guide.id == "boom-bap-beat"
	check(await _wait_for(back), "the first book again")
	eq(_guides.follower.marks[0], GuideFollower.Mark.DONE, "what was done of it is kept")
	eq(_guides.follower.current, 1, "and it goes on from there")
	check(await _wait_for(func() -> bool: return book.is_home()), "home once more")


func test_a_book_dropped_lies_there_until_everything_is_put_back() -> void:
	await _start()
	var book: GuideBook = _guides.books.book_of("house-loop")
	_guides.start("house-loop")
	await _take(book)
	await _tap(Controls.LET_GO)
	var lying: Callable = func() -> bool: return not book.held and not book.freeze
	check(await _wait_for(lying), "R: dropped, it is a thing on the floor")
	check(not book.is_home(), "not on the stand")
	check(_guides.is_following(), "and dropping it ends nothing")
	await _tap(Controls.PUT_BACK)
	check(await _wait_for(book.is_home), "H: back on the stand")
	check(_guides.is_following(), "with the recipe still followed")
	# With one in the hands, too.
	await _take(book)
	await _tap(Controls.PUT_BACK)
	check(await _wait_for(book.is_home), "H with it in the hands: back on the stand")
	check(_guides.books.held() == null, "and out of them")


func test_done_just_as_asked_it_says_so_and_goes_on_by_itself() -> void:
	await _start()
	_guides.start("house-loop")
	await _go(_studio.drums)
	var box: SidekickBox = _guides.voice.box
	eq(box.place, SidekickBox.Place.TOP_RIGHT, "at the drum machine the box is over its slot")
	check(_plate_in_picture(box), "all of it in the picture")
	_key(KEY_SPACE)
	check(await _said("nailed"), "SPACE: it says the step is done")
	check(await _briefed("kick"), "then the kicks are on the table")
	check(box.says().contains("FOUR ON THE FLOOR"), "the box says which step")
	check(box.says().contains("pads 1, 5, 9, 13"), "what to do")
	check(box.says().contains("four on the floor"), "and one plain fact")
	check(not box.says().contains("F2"), "and names no key to go on with")
	# The rings are on the pads that still want a kick.
	eq(await _rings(), 4, "four pads ringed")
	await _pad(0, 0)
	await _pad(0, 4)
	eq(await _rings(), 2, "two to go")
	near(_guides.follower.progress(1), 0.5, 0.001, "half way")
	await _pad(0, 8)
	await _pad(0, 12)
	check(await _done("kick"), "four on the floor: done by itself")
	var done: Callable = func() -> bool:
		return _guides.talk.said.back().text in _guides.guide.steps[1].nailed
	check(await _wait_for(done), "and said in the step's own plain words")
	# The next instruction follows without a key.
	var next: Callable = func() -> bool: return box.says().contains("TEMPO")
	check(await _wait_for(next), "then the next instruction, by itself")
	eq(await _rings(), 1, "the TEMPO knob ringed")


func test_the_users_example_three_kicks_then_snares_puts_nothing_aside() -> void:
	await _start()
	_guides.start("house-loop")
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _briefed("kick"), "the kicks are on the table")
	for pad: int in [0, 4, 8]:
		await _pad(0, pad)
	# (A person takes longer than the moment in which nothing is remarked on.)
	await wall_seconds(GuideFollower.DRIFT_GRACE + 0.3)
	await _pad(1, 4)
	check(await _said("hold_on"), "a snare with a kick missing: not this step")
	eq(_guides.talk.said.back().text, "Not this step.", "said plainly")
	await _pad(1, 12)
	await _pad(1, 6)
	await wall_seconds(1.0)
	eq(_count_said("hold_on"), 1, "more snares: said once, and no more")
	var kick: int = _guides.guide.index_of("kick")
	eq(_guides.follower.marks[kick], GuideFollower.Mark.OPEN, "the kicks are still asked for")
	eq(_guides.follower.current, kick, "and still on the table")
	eq(_guides.follower.count(GuideFollower.Mark.ASIDE), 0, "nothing is put aside")
	eq(
		_guides.follower.marks[_guides.guide.index_of("clap")],
		GuideFollower.Mark.OPEN,
		"and a snare is not the clap the book asks for"
	)
	check(_music.song.track(&"snare").has_note(4), "nothing was undone: the snares are there")
	check(await _briefed("kick"), "the box asks for the kicks again")
	eq(await _rings(), 1, "with the last pad ringed")
	await _pad(0, 12)
	check(await _done("kick"), "the fourth kick: done")
	for line: GuideTalk.Line in _guides.talk.said:
		check(not line.kind in ["drifted", "drifted_again", "came_round"], "no such line")


func test_the_boom_bap_recipe_to_its_turn_and_its_list() -> void:
	await _start()
	await _open_the_book("boom-bap-beat")
	var follower: GuideFollower = _guides.follower
	var box: SidekickBox = _guides.voice.box
	await _build_the_boom_bap_beat()
	check(follower.yours, "four steps, and the beat is built")
	eq(_count_said("hold_on"), 0, "done as asked, nobody is told otherwise")
	check(await _said("turn"), "the sidekick says so")
	check(await _listed(), "and the box becomes the list")
	eq(box.listed().size(), 4, "four things to try")
	check(box.says().contains("0/4"), "none done")
	check(box.says().contains("F4"), "and the key that puts the beat back")
	check(_plate_in_picture(box), "all of it in the picture")
	var built: Song = _music.song.copy()
	# The drum machine's own M and S for one voice are not the instrument's.
	_click("mute:0")
	_click("solo:1")
	await wall_seconds(0.4)
	eq(_ticks(), 0, "a voice muted and one soloed: neither item")
	_click("mute:0")
	_click("solo:1")
	# The pair is.
	_click(GearMix.SOLO_ID)
	check(await _tried("solo"), "SOLO on the drum machine")
	check("x SOLO the drum machine" in box.listed() or await _ticked_in_box("SOLO"), "ticked")
	_click(GearMix.SOLO_ID)
	_wheel("swing", 4)
	check(await _tried("swing"), "the SWING knob")
	eq(_ticks(), 2, "two done")
	check(await _wait_for(func() -> bool: return box.says().contains("2/4")), "and counted")
	# F4: back as built, and that ticks nothing.
	check(_music.song.swing > 0.0, "the beat swings now")
	_key(KEY_F4)
	check(await _said("put_back"), "F4: it says the beat is back")
	check(
		await _wait_for(func() -> bool: return _music.song.swing == built.swing),
		"and it is: no swing"
	)
	await wall_seconds(1.0)
	eq(_ticks(), 2, "the putting back ticks nothing")
	check(follower.yours and _guides.is_following(), "and ends nothing")
	# What is tried after it counts as before.
	await _pad(4, 5)
	check(await _tried("hits"), "an open hat added: its item")
	_click(GearMix.MUTE_ID)
	check(await _tried("mute"), "MUTE on the drum machine")
	_click(GearMix.MUTE_ID)
	eq(_ticks(), 4, "all four")
	# F3 puts it away; it comes back as it was.
	_key(KEY_F3)
	await _frames(2)
	check(not _guides.is_following(), "F3: put away")
	_key(KEY_F3)
	await _frames(3)
	check(_guides.follower.yours, "F3 again: still theirs")
	eq(_ticks(), 4, "with what was tried")


func test_where_the_box_sits_and_what_the_list_shows_at_each_instrument() -> void:
	await _start()
	_guides.start("house-loop")
	var box: SidekickBox = _guides.voice.box
	var places: Dictionary[String, SidekickBox.Place] = {
		"drums": SidekickBox.Place.TOP_RIGHT,
		"pot": SidekickBox.Place.TOP,
		"lug": SidekickBox.Place.TOP,
		"chord_bar": SidekickBox.Place.TOP,
		"crank": SidekickBox.Place.TOP,
		"synth_1": SidekickBox.Place.TOP,
		"synth_2": SidekickBox.Place.TOP,
		"synth_3": SidekickBox.Place.TOP,
		"laptop": SidekickBox.Place.LEFT,
	}
	# A step on the table: how high the box is at each instrument.
	var high: Dictionary[String, float] = {}
	for gear: String in places:
		await _go(_guides.gear_called(gear) as Instrument)
		await _frames(2)
		eq(box.place, places[gear], "at the %s the box is where it covers nothing" % gear)
		check(_plate_in_picture(box), "in the picture")
		check(await _briefed("play"), "the step is shown")
		high[gear] = box.plate().size.y
	check(box.plate().end.x < 300.0, "at the laptop, clear of its screen")
	_main.leave()
	await _frames(2)
	eq(box.place, SidekickBox.Place.BOTTOM, "on foot the box is at the bottom")
	# The loop built (its steps skipped): the list.
	while _guides.follower.current >= 0:
		_guides.follower.skip()
	check(await _listed(), "the list of things to try")
	eq(box.listed().size(), 8, "on foot, all eight")
	check(box.says().contains("Things to try"), "under its line")
	check(_plate_in_picture(box), "in the picture")
	for gear: String in places:
		await _go(_guides.gear_called(gear) as Instrument)
		check(await _listed(), "the list at the %s" % gear)
		await _frames(2)
		var shown: PackedStringArray = box.listed()
		var there: PackedStringArray = PackedStringArray()
		for each: Guide.Try in _guides.guide.tries:
			if each.is_at(gear):
				there.append(each.label)
		eq(shown, there, "at the %s: what can be done there, and nothing else" % gear)
		check(not box.says().contains("Things to try"), "with no line over it")
		check(box.says().contains("0/8"), "and how many of all eight are done")
		# No bigger than a step's box, which was placed to cover nothing.
		check(
			box.plate().size.y <= high[gear] + 1.0,
			(
				"at the %s the list is no higher than a step (%.0f, %.0f)"
				% ([gear, box.plate().size.y, high[gear]])
			)
		)
		check(_plate_in_picture(box), "in the picture")
	eq(
		box.listed(),
		PackedStringArray(["New chords: laptop, then Chord Bar"]),
		"the laptop: its one"
	)


func test_the_marker_shows_where_to_go() -> void:
	await _start()
	_guides.start("house-loop")
	var marker: GuideMarker = _guides.voice.marker
	check(
		await _wait_for(func() -> bool: return marker.aimed_at() == _studio.drums),
		"over the drum machine"
	)
	check(await _wait_for(func() -> bool: return marker.visible), "seen")
	var over: Vector3 = marker.global_position - _studio.drums.global_position
	near(Vector2(over.x, over.z).length(), 0.0, 0.01, "straight over it")
	check(over.y > 1.8, "over head height")
	eq(_guides.voice.box.place, SidekickBox.Place.BOTTOM, "on foot the box is at the bottom")
	var where: Callable = func() -> bool:
		return _guides.voice.box.says().contains("AT THE DRUM MACHINE")
	check(await _wait_for(where), "and says where the step is done")
	await _go(_studio.drums)
	check(
		await _wait_for(func() -> bool: return marker.aimed_at() == null),
		"gone once they are at it"
	)
	await _frames(2)
	check(not where.call(), "there, it says the keys instead")
	check(_guides.voice.box.says().contains("F3  put away"), "F3 puts it away")
	await _go(_studio.lug)
	check(
		await _wait_for(func() -> bool: return marker.aimed_at() == _studio.drums),
		"back from elsewhere"
	)
	eq(await _rings(), 0, "and nothing ringed on the wrong instrument")
	# F1 hides everything drawn over the picture: the box is the HUD's, and
	# the marker in the room goes with it.
	check(_guides.voice.box.get_parent() == _main.hud, "the box is drawn on the HUD")
	_key(KEY_F1)
	await _frames(2)
	check(not _main.hud.visible, "F1: the HUD is hidden, the box with it")
	check(marker.aimed_at() == null, "and the marker")
	check(_guides.is_following(), "the recipe goes on all the same")
	_key(KEY_F1)
	check(
		await _wait_for(func() -> bool: return marker.aimed_at() == _studio.drums), "F1 again: back"
	)
	# Once the loop is built there is nowhere to send them.
	while _guides.follower.current >= 0:
		_guides.follower.skip()
	check(
		await _wait_for(func() -> bool: return marker.aimed_at() == null),
		"no marker over anything while it is theirs"
	)
	eq(await _rings(), 0, "and nothing ringed")
	_key(KEY_F3)
	await _frames(2)
	check(not _guides.is_following(), "F3: the recipe is put away")
	check(marker.aimed_at() == null, "put away: no marker")


func test_f2_only_reads_on_and_never_moves_the_recipe() -> void:
	await _start()
	_guides.start("house-loop")
	await _go(_studio.drums)
	for press: int in 12:
		_key(KEY_F2)
		await _frames(3)
	eq(_guides.follower.current, 0, "F2 a dozen times: the first step is still on the table")
	eq(_guides.follower.count(GuideFollower.Mark.OPEN), 11, "and every step is open")
	check(_guides.is_following(), "the recipe is not put away by it")
	check(_guides.voice.box.says().contains("PRESS PLAY"), "the box shows the step: it read on")
	# Nor once the loop is built.
	while _guides.follower.current >= 0:
		_guides.follower.skip()
	check(await _listed(), "the list")
	for press: int in 6:
		_key(KEY_F2)
		await _frames(3)
	check(_guides.is_following() and _guides.follower.yours, "F2 ends nothing there either")


func test_with_the_god_mode_panel_up_the_box_keeps_clear_and_its_keys_work() -> void:
	await _start()
	_guides.start("house-loop")
	var box: SidekickBox = _guides.voice.box
	var god: GodMode = _main.god
	await _frames(3)
	var alone: Rect2 = box.plate()
	god.open("MUSIC")
	check(god.is_open(), "the panel is up, on foot")
	await _frames(3)
	var panel: Rect2 = god.panel.get_rect()
	check(panel.position.x > 0.0 and panel.size.x > 100.0, "the panel stands at the right")
	check(not box.plate().intersects(panel), "the box keeps clear of it")
	check(box.plate().end.x <= panel.position.x, "to the left of it")
	eq(box.right_edge, panel.position.x, "it is told where the panel begins")
	check(_plate_in_picture(box), "all of it in the picture")
	near(box.plate().size.x, alone.size.x, 0.5, "as wide as it was")
	# F3, with the panel up.
	_key(KEY_F3)
	await _frames(2)
	check(not _guides.is_following(), "F3 puts the sidekick away with the panel up")
	check(god.is_open(), "and the panel stays")
	_key(KEY_F3)
	await _frames(3)
	check(_guides.is_following(), "F3 again: back")
	# F2 reads on.
	check(await _briefed("play"), "F2 reads on past the hello, with the panel up")
	# The taller box, with the list, keeps clear too; and F4 works.
	while _guides.follower.current >= 0:
		_guides.follower.skip()
	check(await _listed(), "the list")
	await _frames(2)
	eq(box.listed().size(), 8, "all eight on foot")
	check(not box.plate().intersects(panel), "the list keeps clear of the panel")
	check(_plate_in_picture(box), "in the picture")
	_key(KEY_F4)
	check(await _said("put_back"), "F4 with the panel up: the loop back as built")
	god.close()
	await _frames(3)
	eq(box.right_edge, INF, "the panel shut: the whole width is the box's again")
	near(box.plate().get_center().x, box.size.x / 2.0, 0.5, "and it is back in the middle")


func test_the_god_mode_panel_has_the_guides_entries() -> void:
	await _start()
	var god: GodMode = _main.god
	for id: StringName in [&"guide.recipe", &"guide.away", &"guide.skip", &"guide.back"]:
		check(god.book.find(id) != null, "%s is in the panel" % id)
	eq(god.book.find(&"guide.recipe").page, "MUSIC", "on the MUSIC page")
	eq(god.value(&"guide.recipe"), 0, "no recipe followed")
	check(not god.book.find(&"guide.skip").blocked().is_empty(), "no step to skip")
	check(not god.book.find(&"guide.away").blocked().is_empty(), "no sidekick to put away")
	# A recipe by name: the first of the library is the house loop.
	check(god.set_value(&"guide.recipe", 1), "the house loop chosen in the panel")
	check(_guides.is_following(), "is followed")
	eq(_guides.guide.id, "house-loop", "that one")
	eq(god.value(&"guide.recipe"), 1, "and the panel says so")
	check(god.set_value(&"guide.recipe", 2), "the other")
	eq(_guides.guide.id, "boom-bap-beat", "boom bap")
	check(not god.book.find(&"guide.back").blocked().is_empty(), "its beat is not built yet")
	check(god.press(&"guide.skip"), "the step skipped from the panel")
	eq(_guides.follower.current, 1, "the next one is on the table")
	while _guides.follower.current >= 0:
		god.press(&"guide.skip")
	check(_guides.follower.yours, "all of them skipped: the turn")
	check(not god.press(&"guide.skip"), "and no step left to skip")
	# (In the studio: its song rests while the player is out in the hall, and
	# a putting back lands only once it is heard again.)
	await _go(_studio.drums)
	_music.set_param("swing", 0.4)
	check(await _tried("swing"), "something tried")
	check(god.press(&"guide.back"), "back as built, from the panel")
	check(
		await _wait_for(func() -> bool: return _music.song.swing == 0.0), "the swing is the beat's"
	)
	check(god.press(&"guide.away"), "the sidekick put away from the panel")
	check(not _guides.is_following(), "away")
	eq(god.value(&"guide.recipe"), 0, "and the panel says none")
	check(god.press(&"guide.away"), "and brought back")
	check(_guides.is_following() and _guides.follower.yours, "where it was")
	check(god.set_value(&"guide.recipe", 0), "none chosen")
	check(not _guides.is_following(), "puts it away too")
	# "All as it was" leaves the recipe alone.
	god.set_value(&"guide.recipe", 1)
	god.all_as_it_was()
	check(_guides.is_following(), "all as it was: the recipe is still followed")


## Since iteration 14's package A the game's rule, recipe or not (it was the
## guide's, while a recipe was followed): `Studio._keep_time`.
func test_a_silent_party_takes_the_studios_tempo_with_a_recipe_too() -> void:
	await _start()
	_guides.start("house-loop")
	_music.set_param("tempo", 124.0)
	check(
		await _wait_for(func() -> bool: return Music.song.tempo == 124.0),
		"a recipe followed: the silent party follows"
	)
	_music.set_param("tempo", 126.0)
	check(await _wait_for(func() -> bool: return Music.song.tempo == 126.0), "as it changes")
	# A party with music in it keeps its time.
	var song: Song = Song.new()
	song.tempo = 110.0
	song.tracks[0].put(Note.new(0))
	Music.load_song(song)
	_music.set_param("tempo", 128.0)
	await _frames(4)
	eq(Music.song.tempo, 110.0, "a party that plays something is left alone")


func test_started_from_the_command_line_the_player_is_in_the_studio() -> void:
	await _start()
	check(not _guides.start("no-such-recipe"), "a recipe there is none of")
	check(_guides.start_in_the_studio("house-loop"), "the house loop")
	await _physics(3)
	check(_studio.contains(_main.player.global_position), "the player is in the studio")
	check(_guides.is_following(), "with the recipe open")
	var ahead: Vector3 = -Basis(Vector3.UP, _main.rig.yaw).z
	var into: Vector3 = _studio.transform.basis * Vector3(0.0, 0.0, 1.0)
	check(ahead.dot(into) > 0.9, "looking into the room")


func test_in_another_place_the_shady_club() -> void:
	await _start(Level.open(CLUB))
	var books: GuideBooks = _guides.books
	check(
		_studio.contains(books.stand.global_position),
		"the stand is in the studio, where that is here"
	)
	var in_studio: Vector3 = _studio.own(books.stand.global_position)
	near(
		in_studio.distance_to(Playground.STUDIO_BOOKS_AT - Playground.STUDIO_DOOR),
		0.0,
		0.01,
		"at its place in the studio's own space"
	)
	var book: GuideBook = books.book_of("house-loop")
	check(book.is_home() and _studio.contains(book.global_position), "its books on it")
	await _take(book)
	await _tap(Controls.INTERACT)
	check(await _wait_for(_guides.is_following), "taken and opened, the recipe begins here too")
	check(await _wait_for(book.is_home), "and the book goes home")
	var marker: GuideMarker = _guides.voice.marker
	check(await _wait_for(func() -> bool: return marker.visible), "the marker shows")
	var over: Vector3 = marker.global_position - _studio.drums.global_position
	near(Vector2(over.x, over.z).length(), 0.0, 0.01, "over this studio's drum machine")
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _briefed("kick"), "the first step done at its drum machine")
	eq(await _rings(), 4, "and the pads ringed where they are on the screen")


# --- helpers ---


## Wait for the box's list to show a thing ticked, by a word of its label.
func _ticked_in_box(word: String) -> bool:
	return await _wait_for(
		func() -> bool:
			for row: String in _guides.voice.box.listed():
				if row.begins_with("x ") and row.contains(word):
					return true
			_key(KEY_F2)
			return false
	)


## Whether the whole plate of the box is inside the picture.
func _plate_in_picture(box: SidekickBox) -> bool:
	return Rect2(Vector2.ZERO, box.size).encloses(box.plate())
