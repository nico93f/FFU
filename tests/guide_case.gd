class_name GuideCase
extends GearCase
## What the tests of the guided recipes share: the game with a quiet party,
## the book taken and opened, a seat at a piece of the studio's gear, waiting
## for a step's mark or a thing to try's tick, and the two shipped recipes
## done step by step with real presses on the real instruments.

const CROWD_SEED: int = 3
## Longer than the crank takes to go round four chords, on a busy machine.
const PATIENCE: float = 16.0

var _studio: Studio
var _music: SongPlayer
var _guides: Guides


## The game, in the playground or in another level.
func _start(level: Level = null) -> void:
	# (The game of the test before is there for a frame more: whatever it
	# still does is over before the party's song is loaded.)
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
	await get_tree().process_frame
	await get_tree().physics_frame


## Stand in front of a book where it is on the stand and take it (F).
func _take(book: GuideBook) -> void:
	if _main.focused != null:
		_main.leave()
	var stand: BookStand = _guides.books.stand
	var player: Player = _main.player
	var at: Vector3 = stand.global_transform.affine_inverse() * book.global_position
	player.global_position = stand.global_transform * Vector3(at.x, 0.0, -1.0)
	var facing: float = stand.global_rotation.y + PI
	_main.rig.yaw = facing
	player.view_yaw = facing
	player.body.rotation.y = facing
	await _physics(8)
	await _tap(Controls.GRAB)
	check(
		await _wait_for(func() -> bool: return _guides.books.held() == book),
		"F takes %s" % book.called()
	)


## Stand in front of a recipe's book on the stand, take it (F) and open it
## (E): the real way a recipe starts.
func _open_the_book(id: String) -> void:
	var book: GuideBook = _guides.books.book_of(id)
	check(book != null and book.is_home(), "its book stands on the stand")
	await _take(book)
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


## Wait for one of the things to try to be ticked, by its id.
func _tried(id: String) -> bool:
	var index: int = _try(id)
	return await _wait_for(func() -> bool: return _guides.follower.tried_marks[index] != 0)


## How many of the things to try are ticked.
func _ticks() -> int:
	var count: int = 0
	for mark: int in _guides.follower.tried_marks:
		count += 1 if mark != 0 else 0
	return count


func _try(id: String) -> int:
	for index: int in _guides.guide.tries.size():
		if _guides.guide.tries[index].id == id:
			return index
	return -1


## Wait for the sidekick to have said a line of that kind.
func _said(kind: String) -> bool:
	return await _wait_for(func() -> bool: return _count_said(kind) > 0)


func _count_said(kind: String) -> int:
	var count: int = 0
	for line: GuideTalk.Line in _guides.talk.said:
		count += 1 if line.kind == kind else 0
	return count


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


## Wait for the box to show the list of things to try, reading on (F2) past
## whatever the sidekick is saying.
func _listed() -> bool:
	return await _wait_for(
		func() -> bool:
			if _guides.voice.box.says().contains(SidekickVoice.YOURS_TITLE):
				return true
			_key(KEY_F2)
			return false
	)


## How many rings are drawn, once the voice has looked.
func _rings() -> int:
	await _frames(2)
	return _guides.voice.box.rings().size()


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


## The house recipe's eleven steps, each done as the book asks, with real
## presses, each waited for before the next.
func _build_the_house_loop() -> void:
	# The drums, by hand, on the drum machine.
	await _go(_studio.drums)
	_key(KEY_SPACE)
	check(await _done("play"), "SPACE: the loop goes round")
	for pad: int in [0, 4, 8, 12]:
		await _pad(0, pad)
	check(await _done("kick"), "a kick on every beat: four on the floor")
	_wheel("tempo", 24)
	check(await _done("tempo"), "the tempo up to 124")
	for pad: int in [4, 12]:
		await _pad(2, pad)
	check(await _done("clap"), "claps on two and four")
	for pad: int in [2, 6, 10, 14]:
		await _pad(4, pad)
	check(await _done("hats"), "open hats between the kicks")
	_click("length")
	await _frames(2)
	_click("bar:1")
	check(await _done("two_bars"), "LENGTH, BAR 2: two bars")
	_click("bar:1")
	await _frames(2)
	eq(_studio.drums.pager.bar(), 1, "the pads show the second bar")
	await _pad(2, 15)
	check(await _done("variation"), "one more clap at the end of bar two")
	# The chords, then the keys over them, the bass, the tune: each at its
	# instrument (the chords first since iteration 15's package B: the easy
	# machines write over the chords as they are, and nothing follows them).
	await _go(_studio.laptop)
	_key(KEY_Y)
	check(await _done("chords"), "Y: Top four")
	await _go(_studio.chord_bar)
	_click("sound:4")
	await _frames(2)
	_key(KEY_V)
	check(await _done("keys"), "STAB, and V: the chords, LAZY TWO")
	await _go(_studio.lug)
	_key(KEY_4)
	check(await _done("bass"), "4: the bass plays OFFBEAT")
	await _go(_studio.crank)
	_key(KEY_R)
	_key(KEY_C, true)
	# Held for a whole lap of the chords, as the book asks.
	var lap: Dictionary = {"fact": "plays_every_bar", "tracks": ["lead"]}
	var all_round: Callable = func() -> bool: return SongFacts.holds(_music.song, lap)
	check(await _wait_for(all_round), "the tune goes all the way round the four chords")
	check(not _guides.follower.yours, "the step does not land while the crank still turns")
	_key(KEY_C, false)
	_key(KEY_R)
	check(await _done("lead"), "REC and the crank turned, and let go: a tune")


## The boom bap recipe's four steps, the same way.
func _build_the_boom_bap_beat() -> void:
	await _go(_studio.drums)
	_wheel("tempo", -10)
	check(await _done("slow"), "the tempo down to 90")
	for pad: int in [0, 10]:
		await _pad(0, pad)
	check(await _done("boom"), "the kicks")
	for pad: int in [4, 12]:
		await _pad(1, pad)
	check(await _done("bap"), "the snares")
	for pad: int in [0, 2, 4, 6, 8, 10, 12, 14]:
		await _pad(3, pad)
	check(await _done("hats"), "the hats")
