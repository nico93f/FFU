extends GearCase
## The proof that the house recipe can be finished: the book taken from the
## stand and opened, and then every step done as the sidekick asks, with
## real presses on the studio's real instruments, from the empty song to a
## house loop. Every step has to tick in the recipe's order, as asked or as
## the player's taste, and the recipe has to end. The loop it leaves is
## written to `res://.shots/tests/guide/house-loop.json` for
## `tools/render.sh`.

const CROWD_SEED: int = 3
const OUT: String = "res://.shots/tests/guide/house-loop.json"
## Longer than a taste step takes to settle, and than the crank takes to
## write a bar.
const PATIENCE: float = 12.0

var _studio: Studio
var _music: SongPlayer
var _guides: Guides
## Every step that landed, in order, and how.
var _landed: Array[String] = []
var _how: Array[int] = []
var _finished: Array[bool] = []


func test_the_house_recipe_from_the_book_to_the_last_step() -> void:
	await _start()
	check(not _guides.is_following(), "no recipe to begin with")
	await _open_the_book("house-loop")
	var follower: GuideFollower = _guides.follower
	var talk: GuideTalk = _guides.talk
	var steps: Array[GuideStep] = _guides.guide.steps
	follower.landed.connect(
		func(landed: PackedInt32Array, how: PackedInt32Array) -> void:
			for index: int in landed.size():
				_landed.append(steps[landed[index]].id)
				_how.append(how[index])
	)
	follower.finished.connect(func(own: bool) -> void: _finished.append(own))
	eq(follower.current, 0, "the first step is on the table")
	eq(_music.song.tempo, 100.0, "the studio's song is the empty one")

	# The drums, by hand, on the drum machine.
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _done("play"), "SPACE: the loop goes round")
	for pad: int in [0, 4, 8, 12]:
		await _pad(0, pad)
	check(await _done("kick"), "a kick on every beat: four on the floor")
	_wheel("tempo", 24)
	check(await _done("tempo"), "the tempo up to 124")
	eq(_music.song.tempo, 124.0, "124 beats a minute")
	check(
		await _wait_for(func() -> bool: return Music.song.tempo == 124.0), "and it is heard at that"
	)
	for pad: int in [4, 12]:
		await _pad(2, pad)
	check(await _done("clap"), "claps on two and four")
	for pad: int in [2, 6, 10, 14]:
		await _pad(4, pad)
	check(await _done("hats"), "open hats between the kicks")
	_wheel("swing", 3)
	check(_music.song.swing > 0.0, "some swing")
	check(await _done("swing"), "left alone a moment, the swing is how they like it")
	_click("length")
	await _frames(2)
	_click("bar:1")
	check(await _done("two_bars"), "LENGTH, BAR 2: two bars")
	eq(_music.song.track(&"kick").length, 32, "the drums are two bars long")
	_click("bar:1")
	await _frames(2)
	eq(_studio.drums.pager.bar(), 1, "the pads show the second bar")
	await _pad(2, 15)
	check(await _done("variation"), "one more clap at the end of bar two")

	# The keys, the chords, the bass, the tune: each at its instrument. The
	# keys come first, on the one chord an empty song has, so that the
	# progression is heard the moment it is chosen (the user's playtest).
	await _go(_studio.chord_bar)
	_click("sound:4")
	await _frames(2)
	eq(_music.song.track(&"keys").patch, "Deep stab", "STAB: the keys' sound")
	_key(KEY_V)
	check(await _done("keys"), "V: a chord, LAZY TWO")
	_key(KEY_W)
	check(await _done("keys_colour"), "the colour changed, and left: their chord")
	await _go(_studio.laptop)
	_key(KEY_Y)
	check(await _done("chords"), "Y: Top four")
	eq(_music.song.progression.chords, PackedInt32Array([0, 5, 3, 6]), "four chords")
	check(_music.follows(_music.song.track_index(&"keys")), "which the keys follow")
	_key(KEY_U)
	check(await _done("chords_taste"), "another progression tried, and left: theirs")
	await _go(_studio.lug)
	_key(KEY_4)
	check(await _done("bass"), "4: the bass plays OFFBEAT")
	_wheel("knob", 6)
	check(await _done("bass_sound"), "the knob turned, and left: their bass")
	await _go(_studio.crank)
	_key(KEY_R)
	_key(KEY_C, true)
	check(await _done("lead"), "REC and the crank turned: a tune")
	# Held for a whole lap of the chords, as the sidekick asked.
	var lap: Dictionary = {"fact": "plays_every_bar", "tracks": ["lead"]}
	var all_round: Callable = func() -> bool: return SongFacts.holds(_music.song, lap)
	check(await _wait_for(all_round), "the tune goes all the way round the four chords")
	_key(KEY_C, false)
	_key(KEY_R)
	check(await _wait_for(func() -> bool: return not _studio.crank.turning), "the crank let go")
	# The last one is theirs to call: F2, once the sidekick has had its say.
	var said_so: Callable = func() -> bool:
		_key(KEY_F2)
		return follower.is_over()
	check(await _wait_for(said_so), "F2: it sounds good")

	var order: Array[String] = []
	for step: GuideStep in steps:
		order.append(step.id)
	eq(_landed, order, "every step ticked, in the recipe's order")
	var fine: Array[int] = [
		GuideFollower.How.NAILED, GuideFollower.How.TASTE, GuideFollower.How.SAID_SO
	]
	for index: int in _how.size():
		check(_how[index] in fine, "%s was done as asked" % _landed[index])
	eq(_finished, [false], "and the recipe ended, with nothing left behind")
	eq(follower.count(GuideFollower.Mark.DONE), steps.size(), "all of it done")
	var last: Callable = func() -> bool:
		return not talk.said.is_empty() and talk.said.back().kind == "done"
	check(await _wait_for(last), "the sidekick says so")
	for line: GuideTalk.Line in talk.said:
		check(not line.kind in ["drifted", "drifted_again"], "nobody drifted: %s" % line.text)

	# What it left: a house loop.
	var song: Song = _music.song
	check(
		SongFacts.holds(song, {"fact": "hits_on", "tracks": ["kick"], "steps": [0, 4, 8, 12]}),
		"kicks"
	)
	for id: StringName in [&"bass", &"keys", &"lead"]:
		check(not song.track(id).is_empty(), "the %s plays" % id)
		eq(song.track(id).length, 64, "over four bars")
	check(song.tempo >= 118.0 and song.tempo <= 130.0, "at house's tempo")
	eq(song.key.scale, "minor", "in a minor key")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT.get_base_dir()))
	eq(_music.save_song(OUT), OUT, "kept, to be rendered")


func test_the_recipe_can_be_left_and_picked_up_where_it_was() -> void:
	await _start()
	check(_guides.start("house-loop"), "started")
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _done("play"), "one step done")
	for pad: int in [0, 4]:
		await _pad(0, pad)
	_key(KEY_F3)
	await _frames(2)
	check(not _guides.is_following(), "F3: put away")
	check(not _guides.voice.box.is_open(), "and the box goes")
	# Things done meanwhile count when it is picked up.
	for pad: int in [8, 12]:
		await _pad(0, pad)
	_key(KEY_F3)
	await _frames(3)
	check(_guides.is_following(), "F3 again: picked up")
	eq(_guides.guide.id, "house-loop", "the same recipe")
	eq(_guides.talk.said.back().kind, "back", "welcomed back")
	check(await _done("kick"), "what was done while it was away is seen")
	eq(_guides.follower.marks[0], GuideFollower.Mark.DONE, "and what was done before is kept")
	# The red button on the laptop, twice: a new song, and the recipe from the top.
	await _go(_studio.laptop)
	_click("wipe")
	_click("wipe")
	var kick: int = _guides.guide.index_of("kick")
	var over: Callable = func() -> bool:
		return _guides.follower.marks[kick] == GuideFollower.Mark.OPEN
	check(await _wait_for(over), "a new, empty song starts the recipe over")
	eq(_guides.follower.current, kick, "from the kicks: the loop is still going round")
	check(_music.song.track(&"kick").is_empty(), "on an empty song")


# --- helpers ---


func _start() -> void:
	# (The game of the test before is there for a frame more, and its recipe
	# would still give the party its tempo.)
	await get_tree().process_frame
	# The party as the game starts it: silent, and playing.
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	_landed = []
	_how = []
	_finished = []
	_main = MAIN.instantiate()
	_main.alien_seed = CROWD_SEED
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_guides = _main.guides
	await get_tree().process_frame
	await get_tree().physics_frame


## Stand in front of a recipe's book on the stand, take it (F) and open it
## (E): the real way a recipe starts.
func _open_the_book(id: String) -> void:
	var book: GuideBook = _guides.books.book_of(id)
	check(book != null and book.is_home(), "its book stands on the stand")
	var stand: BookStand = _guides.books.stand
	var player: Player = _main.player
	var before: Vector3 = stand.global_transform.affine_inverse() * book.global_position
	player.global_position = stand.global_transform * Vector3(before.x, 0.0, -1.0)
	var facing: float = stand.global_rotation.y + PI
	_main.rig.yaw = facing
	player.view_yaw = facing
	player.body.rotation.y = facing
	await _physics(6)
	await _tap(Controls.GRAB)
	var held: Callable = func() -> bool: return _guides.books.held() == book
	check(await _wait_for(held), "F: the book is in the hands")
	var hinted: Callable = func() -> bool: return _main.hud.prompt().contains("E  open the book")
	check(await _wait_for(hinted), "and the hint says what E does now")
	await _tap(Controls.INTERACT)
	check(_guides.books.is_opening(), "E: it opens")
	check(_guides.books.held() == null, "out of the hands")
	check(await _wait_for(_guides.is_following), "and its recipe begins")
	eq(_guides.guide.id, id, "the recipe of that book")
	var home: Callable = func() -> bool: return book.is_home() and book.visible
	check(await _wait_for(home), "the book goes back to its place by itself")
	check(_guides.voice.box.is_open(), "the sidekick's box is there")


## Walk up to a piece of the studio's gear and focus on it (the walk itself
## skipped, as `E` in front of it would).
func _go(gear: Instrument) -> void:
	_main.focus(gear)
	_main.rig.snap()
	_gear = gear
	await _frames(3)


## Press a step pad of the drum machine: a row, and a pad of the bar on show.
func _pad(row: int, pad: int) -> void:
	_click("step:%d:%d" % [row, pad])
	await _frames(2)


## Wait for a step of the recipe to be done.
func _done(id: String) -> bool:
	var index: int = _guides.guide.index_of(id)
	return await _wait_for(
		func() -> bool: return _guides.follower.marks[index] == GuideFollower.Mark.DONE
	)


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
