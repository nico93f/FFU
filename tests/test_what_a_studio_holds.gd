extends GuideCase
## What a studio holds (iteration 18, package F2), through the real game: a
## recipe's book stays shut in a studio without the gear its recipe needs and
## says what is missing (the house recipe in the bedroom), and opens in
## today's studio; a studio's library runs decide which cartridges it has
## (the bedroom's shelf: lo-fi and yours only, the player's own of any genre
## in YOURS), a `rest` bay holds every genre no run names, today's studio
## holds every cartridge as before; and the editor's and the tools' words for
## what has no bay.

const BEDROOM: String = "bedroom"
const GUESTS: int = 24
## The player's own cartridges, in a folder of this process's own.
const SAVES_IN: String = "res://.shots/tests/studio_holds_%d"
const MINE: String = "Mine in the bedroom"
## What the house recipe needs, as its file says.
const HOUSE_NEEDS: PackedStringArray = [
	"drums", "laptop", "chord_bar", "synth:keys", "lug", "synth:bass", "crank", "synth:lead"
]
const BEDROOM_LACKS: String = (
	"needs a drum machine, a Chord Bar, a synthesizer on KEYS, a Crank"
	+ " and a synthesizer on LEAD"
)

var _saves: String = SAVES_IN % OS.get_process_id()
var _saved_dir: String = ""


func test_every_recipe_says_what_it_needs_at_least_what_its_steps_name() -> void:
	for guide: Guide in Guide.library():
		check(not guide.needs.is_empty(), "%s says what it needs" % guide.id)
		eq(guide.problems, PackedStringArray(), "%s reads clean" % guide.id)
		for need: String in GuideNeeds.of_steps(guide):
			check(need in guide.needs, "%s: its steps need %s, and it says so" % [guide.id, need])
	var house: Guide = Guide.find("house-loop")
	eq(house.needs, HOUSE_NEEDS, "the house recipe: what its steps go to and the synth tracks")
	eq(GuideNeeds.of_steps(house), HOUSE_NEEDS, "worked out from its steps, the same")
	eq(Guide.find("boom-bap-beat").needs, PackedStringArray(["drums"]), "boom bap: a drum machine")
	# A file without the list has it worked out from its steps.
	var text: String = FileAccess.get_file_as_string("res://guides/house-loop.json")
	var data: Dictionary = JSON.parse_string(text)
	data.erase("needs")
	eq(Guide.from_json(JSON.stringify(data), "x").needs, HOUSE_NEEDS, "none written: worked out")
	# A word that names nothing a studio has is said.
	data["needs"] = ["drums", "piano"]
	var odd: Guide = Guide.from_json(JSON.stringify(data), "x")
	check(odd.problems.size() == 1 and odd.problems[0].contains("piano"), "an unknown need is said")
	eq(GuideNeeds.word_for("lug_2"), "a second Lug", "the second of a kind in words")
	eq(GuideNeeds.word_for("synth:keys_3"), "a synthesizer on KEYS 3", "a synth track in words")
	eq(GuideNeeds.word_for("synth_5"), "SYNTH 5", "a synthesizer by its number")


func test_what_each_studio_lacks_for_each_recipe() -> void:
	var house: Guide = Guide.find("house-loop")
	var beat: Guide = Guide.find("boom-bap-beat")
	var lacks: Dictionary[String, Array] = {
		Level.STUDIO: [[], []],
		"loft": [[], []],
		"mansion": [[], []],
		BEDROOM: [["drums", "chord_bar", "synth:keys", "crank", "synth:lead"], ["drums"]],
		"back_room": [["lug", "crank", "synth:lead"], []],
	}
	for called: String in lacks:
		var layout: StudioFacts = LevelFacts.of(Level.studio_named(called), false).studio
		var house_lacks: PackedStringArray = PackedStringArray(lacks[called][0])
		eq(
			GuideNeeds.missing(house.needs, layout),
			house_lacks,
			"%s: for the house recipe" % called
		)
		var beat_lacks: PackedStringArray = PackedStringArray(lacks[called][1])
		eq(GuideNeeds.missing(beat.needs, layout), beat_lacks, "%s: for boom bap" % called)
	var back_room: StudioFacts = LevelFacts.of(Level.studio_named("back_room"), false).studio
	eq(
		GuideNeeds.said(GuideNeeds.missing(house.needs, back_room)),
		"needs a Lug, a Crank and a synthesizer on LEAD",
		"in words"
	)


func test_the_house_book_in_the_bedroom_stays_shut_and_says_what_it_lacks() -> void:
	await _start_with(Level.studio_named(BEDROOM))
	var books: GuideBooks = _guides.books
	eq(books.shut.get("house-loop", ""), BEDROOM_LACKS, "the house book is shut here")
	eq(books.shut.get("boom-bap-beat", ""), "needs a drum machine", "and the boom bap one")
	var book: GuideBook = books.book_of("house-loop")
	check(book != null and book.is_home(), "its book stands on the bedroom's stand all the same")
	await _take(book)
	var says: Callable = func() -> bool:
		return _main.hud.prompt().begins_with("Shut here: it " + BEDROOM_LACKS)
	check(await _wait_for(says), "in the hands it says plainly what it lacks, over the hint")
	check(not _main.hud.prompt().contains("open the book"), "and offers no E to open it")
	check(_main.hud.prompt().contains("F  lower it"), "the hands' keys under it as before")
	eq(
		_main.god.says(&"guide.shut"),
		"Books shut here: HOUSE LOOP %s; BOOM BAP BEAT needs a drum machine" % BEDROOM_LACKS,
		"the god mode panel lists the shut books"
	)
	# E is what the hint line offers without the book: here, in front of the
	# stand, the lo-fi bay beside it is looked through.
	check(_main.hud.prompt().contains("E  look through the cartridges"), "E offers the shelf")
	await _tap(Controls.INTERACT)
	await _frames(10)
	check(not books.is_opening(), "E: the book does not open")
	check(not _guides.is_following(), "no recipe begins")
	check(_main.focused == _main.cartridges.browser, "E is the shelf's, as the hint said")
	_main.leave()
	check(
		await _wait_for(func() -> bool: return not _main.hud.prompt().contains("Shut here")),
		"out of the hands, the hint is as it was"
	)
	# (Tossed over the shoulder as the player looked through the shelf: back on
	# the stand, as H puts it.) Dropped, the line goes with it too.
	books.put_back()
	await _physics(4)
	await _take(book)
	check(await _wait_for(says), "taken again, it says so again")
	await _tap(Controls.LET_GO)
	check(
		await _wait_for(func() -> bool: return not _main.hud.prompt().contains("Shut here")),
		"dropped: the hint is as it was"
	)


func test_in_todays_studio_every_book_opens() -> void:
	await _start()
	check(_guides.books.shut.is_empty(), "no book is shut")
	eq(_main.god.says(&"guide.shut"), "Books shut here: none", "the panel says so")
	await _open_the_book("house-loop")


func test_the_bedrooms_shelf_holds_lo_fi_and_yours_only() -> void:
	_own_cartridge("house")
	await _start_with(Level.studio_named(BEDROOM), true)
	var library: CartridgeLibrary = _main.cartridges.library
	var held: PackedStringArray = PackedStringArray()
	for bay: CartridgeShelf in library.bays:
		held.append("yours" if bay.own else bay.genre)
	held.sort()
	eq(held, PackedStringArray(["lofi", "yours"]), "a lo-fi bay and YOURS, no other")
	var others: PackedStringArray = LibraryPiece.genres_found()
	others.remove_at(others.find("lofi"))
	var unshelved: PackedStringArray = library.unshelved.duplicate()
	unshelved.sort()
	eq(unshelved, others, "every other genre is on no shelf here")
	eq(library.problems, PackedStringArray(), "and nothing is said not to fit")
	# The cartridges in the room, once the player is in it: lo-fi and the
	# player's own, the own one (a house part) in YOURS.
	var homes: int = _homes(library).size()
	var all_here: Callable = func() -> bool: return _found_things().size() >= homes
	check(await _wait_for(all_here), "the shelves stocked")
	var lofi: int = 0
	for thing: CartridgeThing in _found_things():
		check(thing.cartridge.genre == "lofi", "%s is lo-fi" % thing.cartridge.name)
		lofi += 1 if thing.cartridge.genre == "lofi" else 0
	check(lofi > 10 and lofi == homes, "the lo-fi ones are all here (%d)" % lofi)
	var mine: CartridgeThing = null
	for thing: CartridgeThing in _main.cartridges.pool.cartridges():
		if thing.cartridge != null and thing.cartridge.author != Cartridge.FOUND:
			mine = thing
	check(mine != null and mine.cartridge.name == MINE, "the player's own is here")
	check(mine != null and library.own_bay.holds(mine.home.origin), "in YOURS, though it is house")
	_finish_saves()


func test_a_studio_with_a_rest_bay_holds_every_genre() -> void:
	var studio: Level = Level.studio_named(Level.STUDIO)
	for piece: Dictionary in studio.pieces:
		if piece.get("name", "") == "shelves right":
			piece["genres"] = "yours, rest"
	await _start_with(studio)
	var library: CartridgeLibrary = _main.cartridges.library
	for genre: String in LibraryPiece.genres_found():
		check(library.bay_for(genre) != null, "a bay for %s" % genre)
	eq(library.unshelved, PackedStringArray(), "none on no shelf")
	eq(library.bays.size(), 8, "seven genres and yours")
	eq(_homes(library).size(), Cartridge.found().size(), "every found cartridge has its place")
	eq(studio.pieces.size(), Level.studio_named(Level.STUDIO).pieces.size(), "(a copy was changed)")
	# The mansion says `rest` on its right run: every genre, as before.
	var mansion: StudioFacts = LevelFacts.of(Level.studio_named("mansion"), false).studio
	eq(mansion.unshelved(), PackedStringArray(), "the mansion has a bay for every genre")


func test_todays_studio_holds_every_cartridge_as_before() -> void:
	await _start()
	var library: CartridgeLibrary = _main.cartridges.library
	var held: PackedStringArray = PackedStringArray()
	for bay: CartridgeShelf in library.bays:
		held.append("yours" if bay.own else bay.genre)
	eq(
		held,
		PackedStringArray(
			["lofi", "boom-bap", "dub", "synthwave", "drum-and-bass", "techno", "house", "yours"]
		),
		"its eight bays, laid as before (each run from its right end)"
	)
	eq(library.unshelved, PackedStringArray(), "none on no shelf")
	eq(_homes(library).size(), Cartridge.found().size(), "every found cartridge has its place")
	eq(_studio.layout.shelves(), "every genre on a shelf, and yours", "in words")


func test_the_editor_and_the_tools_say_what_has_no_bay() -> void:
	var genres: PackedStringArray = LibraryPiece.genres_found()
	var by_files: PackedStringArray = PackedStringArray()
	for cartridge: Cartridge in Cartridge.found():
		if not cartridge.genre in by_files:
			by_files.append(cartridge.genre)
	by_files.sort()
	eq(genres, by_files, "the genres by their folders are the cartridges' own")
	var bedroom: StudioFacts = LevelFacts.of(Level.studio_named(BEDROOM), false).studio
	eq(
		bedroom.shelves(),
		"no bay for boom bap, drum and bass, dub, house, synthwave, techno: on no shelf here",
		"the bedroom: every genre but lo-fi has no bay"
	)
	eq(bedroom.check(), PackedStringArray(), "and that is not something wrong")
	var back_room: StudioFacts = LevelFacts.of(Level.studio_named("back_room"), false).studio
	eq(
		back_room.shelves(),
		"no bay for boom bap, drum and bass, dub, lo-fi, synthwave: on no shelf here",
		"the back room: house, techno and yours only"
	)
	# No YOURS, and a genre mistyped.
	var odd: Level = Level.studio_named(BEDROOM)
	for piece: Dictionary in odd.pieces:
		if piece.get("name", "") == "your shelf":
			piece["genres"] = "rest"
		if piece.get("name", "") == "shelf of lo-fi":
			piece["genres"] = "lo-fi"
	var facts: StudioFacts = LevelFacts.of(odd, false).studio
	eq(facts.shelves(), "no bay for your own (yours): on no shelf here", "rest, and no YOURS")
	var said: PackedStringArray = facts.said_of("shelf of lo-fi")
	check(
		said.size() == 1 and said[0].begins_with("no cartridge is of the genre lo-fi"),
		"a mistyped genre is said on its run"
	)
	# Godot's editor draws it over the room's back wall and on the top node.
	var root: StudioScene = StudioScene.new()
	root.sketching = true
	root.snap = 0.0
	root.snap_turn = 0.0
	add_child(root)
	root.from_level(Level.studio_named(BEDROOM))
	root.refresh()
	eq(root.shelves, bedroom.shelves(), "the studio's scene says it on its top node")
	check(str(root.call(&"_said_more")).ends_with(bedroom.shelves()), "and in what it says it drew")
	var over_the_wall: String = ""
	for found: Node in root.find_children("*", "Label3D", true, false):
		if (found as Label3D).text.begins_with("synthesizers"):
			over_the_wall = (found as Label3D).text
	check(over_the_wall.ends_with("\n" + bedroom.shelves()), "and over the room's back wall")
	root.queue_free()
	await _frames(2)


# --- helpers ---


## The game in the playground with another studio behind its wall (`inside`:
## the player starts just inside its door).
func _start_with(studio: Level, inside: bool = false) -> void:
	await get_tree().process_frame
	Music.load_song(Song.load_file(SongPlayer.SILENT_SONG))
	Music.set_playing(true)
	_main = MAIN.instantiate()
	_main.studio_level = studio
	_main.start_in_studio = inside
	_main.alien_seed = CROWD_SEED
	_main.alien_count = GUESTS
	add_child(_main)
	_studio = _main.studio
	_music = _studio.music
	_guides = _main.guides
	await get_tree().process_frame
	await get_tree().physics_frame


## Every found cartridge the library has a place for.
func _homes(library: CartridgeLibrary) -> Dictionary[Cartridge, Transform3D]:
	var own: Array[Cartridge] = []
	return library.homes(Cartridge.found(), own)


## The found cartridges lying in the room.
func _found_things() -> Array[CartridgeThing]:
	var things: Array[CartridgeThing] = []
	for thing: CartridgeThing in _main.cartridges.pool.cartridges():
		if thing.cartridge != null and thing.cartridge.author == Cartridge.FOUND:
			things.append(thing)
	return things


## One of the player's own, of a genre, in a folder of this process's own,
## before the game starts.
func _own_cartridge(genre: String) -> void:
	_saved_dir = Cartridge.save_dir
	Cartridge.save_dir = _saves
	_clear_saves()
	var own: Cartridge = null
	for found: Cartridge in Cartridge.found():
		if found.genre == genre:
			own = found.copy()
			break
	own.name = MINE
	own.author = Cartridge.PLAYER
	DirAccess.make_dir_recursive_absolute(_saves)
	own.save_file(Cartridge.free_path(MINE, _saves))


func _finish_saves() -> void:
	Cartridge.save_dir = _saved_dir
	_clear_saves()


func _clear_saves() -> void:
	if not DirAccess.dir_exists_absolute(_saves):
		return
	for file: String in DirAccess.get_files_at(_saves):
		DirAccess.remove_absolute(_saves.path_join(file))
