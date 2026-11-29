extends GearCase
## The sidekick in the real game: its books on the stand, taken and opened
## with the real actions; what it says when the player does just as asked,
## drifts off (the user's own example: three kicks, then a snare), or gets
## there another way (the Bop Pot instead of the grid), with real presses on
## the instruments; where its box sits, what it points at; the silent
## party's tempo; and all of it in another place (the shady club).

const CROWD_SEED: int = 3
const CLUB: String = "res://levels/shady_club.json"
const PATIENCE: float = 8.0

var _studio: Studio
var _music: SongPlayer
var _guides: Guides
var _player: Player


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
	for gear: String in GuideStep.GEAR:
		var instrument: Instrument = _guides.gear_called(gear) as Instrument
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
	check(await _wait_for(hello), "the sidekick says hello in the box")
	# One step of it, so that there is something to keep.
	_music.set_param("tempo", 90.0)
	check(
		await _wait_for(
			func() -> bool: return _guides.follower.marks[0] == GuideFollower.Mark.DONE
		),
		"a step done"
	)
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


func test_done_just_as_asked_it_praises_and_goes_on() -> void:
	await _start()
	_guides.start("house-loop")
	await _go(_studio.drums)
	var box: SidekickBox = _guides.voice.box
	eq(box.place, SidekickBox.Place.TOP_RIGHT, "at the drum machine the box is over its slot")
	check(_plate_in_picture(box), "all of it in the picture")
	_key(KEY_SPACE)
	check(await _said("nailed"), "SPACE: praise")
	check(await _briefed("kick"), "then the kicks are on the table")
	check(box.says().contains("FOUR ON THE FLOOR"), "the box says which step")
	check(box.says().contains("pads 1, 5, 9 and 13"), "what to do")
	check(box.says().contains("heartbeat"), "and why")
	# The rings are on the pads that still want a kick.
	eq(await _rings(), 4, "four pads ringed")
	await _pad(0, 0)
	await _pad(0, 4)
	eq(await _rings(), 2, "two to go")
	near(_guides.follower.progress(1), 0.5, 0.001, "half way")
	await _pad(0, 8)
	await _pad(0, 12)
	check(await _said("nailed"), "four on the floor: praise")
	check(_last().text in _guides.guide.steps[1].nailed, "in the step's own words")
	check(await _briefed("tempo"), "and the next idea")
	eq(await _rings(), 1, "the TEMPO knob ringed")


func test_the_users_drift_three_kicks_then_a_snare() -> void:
	await _start()
	_guides.start("house-loop")
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _briefed("kick"), "the kicks are on the table")
	for pad: int in [0, 4, 8]:
		await _pad(0, pad)
	# (A person takes longer than the moment in which nothing counts.)
	await wall_seconds(GuideFollower.DRIFT_GRACE + 0.3)
	await _pad(1, 4)
	await _frames(4)
	eq(
		_guides.follower.marks[1],
		GuideFollower.Mark.OPEN,
		"one snare: the kicks are still asked for"
	)
	for line: GuideTalk.Line in _guides.talk.said:
		check(line.kind != "drifted", "and nothing is said about it")
	await _pad(1, 12)
	check(await _said("drifted"), "a second snare: the sidekick notices")
	eq(
		_last().text,
		"Okay, I guess you want to make your own version. That's cool. That's what music is about.",
		"in the user's words"
	)
	eq(_guides.follower.marks[1], GuideFollower.Mark.ASIDE, "the kicks are put aside, not failed")
	var box_says: Callable = func() -> bool: return _guides.voice.box.says().contains("own version")
	check(await _wait_for(box_says), "the box says it")
	check(
		_guides.follower.marks[3] == GuideFollower.Mark.DONE, "the backbeat counts: a snare will do"
	)
	check(await _briefed("tempo"), "and it goes along: the next idea is offered")
	# The fourth kick, later, is enjoyed.
	await _pad(0, 12)
	check(await _said("came_round"), "four on the floor after all: it notices")
	check(_last().text.contains("Four on the floor"), "by name")
	eq(_guides.follower.marks[1], GuideFollower.Mark.DONE, "and the step is done")


func test_another_way_there_the_bop_pot_instead_of_the_grid() -> void:
	await _start()
	_guides.start("house-loop")
	await _go(_studio.pot)
	eq(_guides.voice.box.place, SidekickBox.Place.TOP, "at the pot the box is under the hints")
	_click("style:1")
	await _frames(3)
	_key(KEY_1)
	check(await _said("several"), "HOUSE at BUSY 1: several steps at once, and it says so")
	for id: String in ["kick", "tempo", "clap", "hats", "two_bars"]:
		eq(
			_guides.follower.marks[_guides.guide.index_of(id)],
			GuideFollower.Mark.DONE,
			"%s came true by the pot" % id
		)
	eq(_guides.follower.current, 0, "PLAY is still on the table")
	_key(KEY_SPACE)
	check(await _said("own_way"), "PLAY at the pot, not at the drum machine: its own way, noticed")
	check(_last().text in _guides.guide.steps[0].own_way, "in the step's words for that")
	# A step done with more than was asked.
	await _go(_studio.laptop)
	eq(_guides.voice.box.place, SidekickBox.Place.LEFT, "at the laptop the box is at the side")
	check(_plate_in_picture(_guides.voice.box), "in the picture")
	check(_guides.voice.box.plate().end.x < 300.0, "clear of the laptop's screen")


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
	_key(KEY_F3)
	await _frames(2)
	check(not _guides.is_following(), "F3: the recipe is put away")
	check(marker.aimed_at() == null, "put away: no marker")


func test_a_silent_party_takes_the_studios_tempo_while_a_recipe_is_followed() -> void:
	await _start()
	_music.set_param("tempo", 124.0)
	await _frames(3)
	eq(Music.song.tempo, 100.0, "no recipe: the party keeps its own tempo, as before")
	_guides.start("house-loop")
	check(
		await _wait_for(func() -> bool: return Music.song.tempo == 124.0),
		"a recipe: the silent party follows"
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
	check(_studio.contains(_player.global_position), "the player is in the studio")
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
		in_studio.distance_to(Studio.BOOKS_AT), 0.0, 0.01, "at its place in the studio's own space"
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


func _start(level: Level = null) -> void:
	# (The game of the test before is there for a frame more, and its recipe
	# would still give the party its tempo.)
	await get_tree().process_frame
	# The party as the game starts it: silent, and playing.
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	if level != null:
		_main.set(&"level", level)
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_guides = _main.guides
	_player = _main.player
	await get_tree().process_frame
	await get_tree().physics_frame


## Stand in front of a book where it is on the stand and take it (F).
func _take(book: GuideBook) -> void:
	if _main.focused != null:
		_main.leave()
	var stand: BookStand = _guides.books.stand
	var at: Vector3 = stand.global_transform.affine_inverse() * book.global_position
	_player.global_position = stand.global_transform * Vector3(at.x, 0.0, -1.0)
	var facing: float = stand.global_rotation.y + PI
	_main.rig.yaw = facing
	_player.view_yaw = facing
	_player.body.rotation.y = facing
	await _physics(8)
	await _tap(Controls.GRAB)
	check(
		await _wait_for(func() -> bool: return _guides.books.held() == book),
		"F takes %s" % book.called()
	)


func _go(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


func _pad(row: int, pad: int) -> void:
	_click("step:%d:%d" % [row, pad])
	await _frames(2)


## The last line the sidekick said (or began to say).
func _last() -> GuideTalk.Line:
	return _guides.talk.said.back()


## Wait for the sidekick to say a line of a kind, as the last thing it said.
func _said(kind: String) -> bool:
	return await _wait_for(
		func() -> bool: return not _guides.talk.said.is_empty() and _last().kind == kind
	)


## Wait for a step to be the one on the table, shown in the box: reading on
## (F2) past whatever the sidekick is saying.
func _briefed(id: String) -> bool:
	var title: String = _guides.guide.steps[_guides.guide.index_of(id)].title.to_upper()
	return await _wait_for(
		func() -> bool:
			if _guides.voice.box.says().contains(title):
				return true
			_key(KEY_F2)
			return false
	)


## How many rings are drawn, once the voice has looked.
func _rings() -> int:
	await _frames(2)
	return _guides.voice.box.rings().size()


## Whether the whole plate of the box is inside the picture.
func _plate_in_picture(box: SidekickBox) -> bool:
	return Rect2(Vector2.ZERO, box.size).encloses(box.plate())


func _wait_for(condition: Callable) -> bool:
	var deadline: int = Time.get_ticks_msec() + int(PATIENCE * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if condition.call():
			return true
		await get_tree().process_frame
	return condition.call()


func _physics(count: int) -> void:
	for frame: int in count:
		await get_tree().physics_frame
