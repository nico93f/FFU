class_name Guides
extends Node
## Guided recipes in the game (`main.guides`): the sidekick walks the player
## through making music in the studio, a step at a time, notices by itself
## when each step is done, and once the loop is built offers things to try.
## See docs/specs/15-guided-recipes.md.
##
## This is the hook-up. The parts, each on its own:
## - `Guide`, `GuideStep`: a recipe as data, a file in `guides/`;
## - `SongFacts`: the named checks a step asks of the song;
## - `GuideFollower`: which step the player is on, what is done; a strict
##   recipe's turn and its things to try;
## - `GuideTalk`: what the sidekick says about it (`GuideLines`);
## - `GuideVoice`: who says it. Today `SidekickVoice`: a dialogue box, a
##   marker over the instrument to go to, rings over the parts to press;
## - `GuideBooks`: a recipe is started by taking its book from the stand in
##   the studio and opening it (E with the book in the hands).
##
## It reads the studio's song (`studio.music`). It writes it in one case:
## the loop put back as built (F4, `GuideFollower.put_back`), through the
## song player. (Until iteration 14 it also gave a party that is still silent
## the studio's tempo while a recipe was followed; that is the game's rule
## now, recipe or not: `Studio._keep_time`.) It also tells the follower what
## the studio's gear says of the
## things to try that are not in the song (`_watch_gear`: SOLO, MUTE, the
## Crank's shape), and when a handover has landed.
##
## Keys, from anywhere: `Controls.GUIDE_AWAY` (F3) puts the recipe away and
## brings it back; `Controls.GUIDE_OK` (F2) reads on past what the sidekick is
## saying (in a loose recipe it also says a taste step is good as it is; with
## Shift, in a strict one, it skips the step on the table); and
## `Controls.GUIDE_BACK` (F4) puts a strict recipe's loop back as built. (F1,
## `Controls.HIDE_UI`, hides everything drawn over the picture: the box is
## the HUD's child, and the marker goes with it.) The same are in the god
## mode panel (`god_entries`). `--guide=NAME` on the command line starts the
## game in the studio with that recipe open.

## The recipe that is followed changed: `guide` is null when it is put away.
signal following_changed(guide: Guide)

const OPTION: String = "--guide="
## With `--guide=NAME`: start a strict recipe at its turn, its steps skipped
## (the song as it is: empty), to look at "make it yours".
const PART_TWO: String = "--guide-part=2"
## Where the player stands when the game starts straight into a recipe: in
## the studio, this far in from its door.
const START_IN: float = 2.6

var studio: Studio
var player: Player
## The camera's rig, turned with the player when the game starts straight
## into a recipe.
var rig: CameraRig = null
## A function that returns the gear the player is focused on, or null.
var focused: Callable = Callable()
## A function that returns whether something else has the whole screen (the
## list of songs, the booth's flat panel).
var screen_taken: Callable = Callable()
var voice: SidekickVoice
var books: GuideBooks
## Every recipe there is.
var library: Array[Guide] = []
## The recipe being followed, how far it is, and what is said about it; all
## null while none is.
var guide: Guide = null
var follower: GuideFollower = null
var talk: GuideTalk = null
## What following a recipe took last frame, in millionths of a second,
## smoothed, and the most a frame ever took (one in which the song had
## changed and was read): for measuring (`dev/guide_cost.gd`).
var cost_usec: float = 0.0
var cost_most_usec: float = 0.0

## What has been done of each recipe since the game started, by its id, so
## that one put away is picked up where it was.
var _runs: Dictionary[String, Array] = {}
## The recipe last put away: what the key brings back.
var _last: String = ""
## Whether an instrument of the studio is soloed or muted, the Crank's shape
## and rate and the Chord Bar's colour, as of the last frame they were
## looked at; and whether that was the frame before (they are looked at only
## while a strict recipe's loop is built, and the first look ticks nothing).
var _was_solo: bool = false
var _was_mute: bool = false
var _was_arp: Vector2i = Vector2i.ZERO
var _was_colour: StringName = &""
var _watching: bool = false


## `into`: where the dialogue box is drawn (the HUD). The rest is set by
## whoever makes it, before it enters the tree.
func _init(into: Node, of: Player, in_studio: Studio) -> void:
	player = of
	studio = in_studio
	library = Guide.library()
	voice = SidekickVoice.new(into)
	voice.find_gear = gear_called
	voice.at_gear = gear_at
	voice.right_taken = _panel_edge
	add_child(voice)
	books = GuideBooks.new(player)
	books.verb = func(of_book: Guide) -> String: return "close" if of_book == guide else "open"
	books.opened.connect(_on_book_opened)
	add_child(books)
	add_to_group(GodBook.GROUP)


func _ready() -> void:
	# The books stand where the studio's file has its book stand (none: no
	# books; a recipe still starts from `--guide=`).
	var stands: Array[StudioFacts.Placed] = studio.layout.of_kind(StudioFacts.BOOK_STAND)
	if not stands.is_empty():
		var frame: Transform3D = stands[0].frame
		books.set_up(studio, frame.origin, frame.basis.get_euler().y, library)
	# A recipe whose gear is not all here: its book stays shut, and says what
	# it needs (iteration 18, package F2).
	for each: Guide in library:
		var lacking: PackedStringArray = GuideNeeds.missing(each.needs, studio.layout)
		if not lacking.is_empty():
			books.shut[each.id] = GuideNeeds.said(lacking)
	# The follower is told when a handover lands: its putting back is one.
	studio.music.handed_over.connect(_on_handed_over)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for arg: String in args:
		if arg.begins_with(OPTION):
			start_in_the_studio(arg.trim_prefix(OPTION))
	# For looking at part 2 without building the loop: every step skipped.
	if follower != null and PART_TWO in args:
		while follower.current >= 0:
			follower.skip()


func _process(delta: float) -> void:
	if follower == null:
		return
	var started: int = Time.get_ticks_usec()
	voice.hidden = screen_taken.is_valid() and screen_taken.call()
	follower.at_gear = gear_at()
	var music: SongPlayer = studio.music
	follower.look(delta, music.song, music.playing, music.revision)
	talk.advance(delta)
	_watch_gear()
	var took: int = Time.get_ticks_usec() - started
	cost_usec = lerpf(cost_usec, took, 0.05)
	cost_most_usec = maxf(cost_most_usec, took)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.GUIDE_AWAY):
		_away_or_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Controls.GUIDE_OK) and follower != null:
		var key: InputEventKey = event as InputEventKey
		if key != null and key.shift_pressed and guide.strict:
			# A way out of a step whose check cannot come true (not shown).
			follower.skip()
		elif not talk.skip():
			if talk.is_done():
				put_away()
			else:
				follower.agree()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Controls.GUIDE_BACK) and follower != null:
		follower.put_back(studio.music)
		get_viewport().set_input_as_handled()


# --- what others ask ---


## Follow a recipe by its id: from where it was left, if it was followed
## before (`fresh`: from the top). Returns whether there is such a recipe.
func start(id: String, fresh: bool = false) -> bool:
	var wanted: Guide = null
	for each: Guide in library:
		if each.id == id:
			wanted = each
	if wanted == null:
		return false
	if follower != null:
		put_away()
	# One that was followed to its end starts from the top the next time.
	var again: bool = _runs.has(id) and not fresh and not (_runs[id][0] as GuideFollower).is_over()
	if not again:
		var made: GuideFollower = GuideFollower.new(wanted)
		_runs[id] = [made, GuideTalk.new(wanted, made, voice)]
	guide = wanted
	follower = _runs[id][0]
	talk = _runs[id][1]
	_last = id
	talk.open(again)
	following_changed.emit(guide)
	return true


## Put the recipe away. What was done of it is kept.
func put_away() -> void:
	if follower == null:
		return
	talk.close()
	guide = null
	follower = null
	talk = null
	_watching = false
	following_changed.emit(null)


func is_following() -> bool:
	return follower != null


## The studio's gear of that name (a variable of `Studio`, or a synthesizer
## past `synth_4`: `Studio._get`), or null.
func gear_called(gear: String) -> Node3D:
	return studio.get(gear) as Node3D if gear in GuideStep.gear_names() else null


## The name of the studio's gear the player is at, or "".
func gear_at() -> String:
	var at: Variant = focused.call() if focused.is_valid() else null
	if at == null:
		return ""
	for gear: String in GuideStep.gear_names():
		if studio.get(gear) == at:
			return gear
	return ""


## In the god mode panel (`GodBook`): which recipe is followed (any of them
## by name, or none), the sidekick put away and brought back (F3), the step
## on the table skipped, and the loop back as built (F4).
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section("Guided recipe")
	var names: PackedStringArray = PackedStringArray(["NONE"])
	for each: Guide in library:
		names.append(each.title.to_upper())
	(
		book
		. choice(&"guide.recipe", "Recipe followed", names, _recipe_index, _follow_index)
		. stays()
		. said("Follow a guided recipe from where you are: the same as opening its book.")
	)
	(
		book
		. button(&"guide.away", "Put the sidekick away, or bring it back", _away_or_back)
		. on_action(Controls.GUIDE_AWAY)
		. called("AWAY")
		. when(_why_no_recipe)
	)
	(
		book
		. button(&"guide.skip", "Skip the step on the table", _skip_step)
		. called("SKIP")
		. when(_why_no_step)
		. said("For a step whose check cannot come true. The song is left as it is.")
	)
	(
		book
		. button(&"guide.back", "The loop back as built", _put_back)
		. on_action(Controls.GUIDE_BACK)
		. called("BACK")
		. when(_why_not_built)
		. said("Once a recipe's loop is built: the song as it was then, on the next bar line.")
	)
	book.info(&"guide.shut", "Books shut here", _shut_says).said(
		"A recipe's book stays shut in a studio without the gear it needs."
	)


## The hint line for the hands, with what a book in them does.
func hint_for(hands: String) -> String:
	return books.hint_for(hands)


# --- inside ---


## A strict recipe's things to try have some that are not in the song's notes
## or knobs (`Guide.DEEDS`): an instrument's SOLO or its MUTE going on (the
## pair beside its red button, `GearMix`; a drum machine's M and S for one
## voice are not it), the Crank's SHAPE or RATE moved, and the Chord Bar's
## COLOUR (since iteration 15's package B: the keys' notes are plain, and
## no part says what colour they were written in). The follower is told
## when one happens (it ticks them only once the loop is built).
func _watch_gear() -> void:
	# Only once the loop is built; what was on or set before that is how the
	# list finds things, not something tried.
	if not follower.yours:
		_watching = false
		return
	var solo: bool = false
	var mute: bool = false
	for gear: String in GuideStep.gear_names():
		var instrument: Instrument = studio.get(gear) as Instrument
		if instrument != null and instrument.mix != null:
			solo = solo or instrument.mix.is_soloed()
			mute = mute or instrument.mix.is_muted()
	var crank: Crank = studio.crank
	var arp: Vector2i = (
		Vector2i(crank.arp.shape, crank.arp.rate) if crank != null else Vector2i.ZERO
	)
	var bar: ChordBar = studio.chord_bar
	var colour: StringName = bar.style.colour if bar != null else &""
	if _watching:
		if solo and not _was_solo:
			follower.did("solo")
		if mute and not _was_mute:
			follower.did("mute")
		if arp != _was_arp:
			follower.did("crank")
		if colour != _was_colour:
			follower.did("colour")
	_watching = true
	_was_solo = solo
	_was_mute = mute
	_was_arp = arp
	_was_colour = colour


## Where the god mode panel begins, at the right of the screen, while it is
## up (it is the game's, `main.god`): the sidekick's box keeps clear of it.
func _panel_edge() -> float:
	var god: GodMode = get_parent().get(&"god") as GodMode
	if god == null or not god.is_open() or god.panel == null:
		return INF
	return god.panel.position.x


## Which recipe is followed, for the god mode panel: 0 for none, then the
## library's in order.
func _recipe_index() -> int:
	return library.find(guide) + 1


func _follow_index(index: int) -> void:
	if index <= 0 or index > library.size():
		put_away()
	else:
		start(library[index - 1].id)


## What F3 does.
func _away_or_back() -> void:
	if follower != null:
		put_away()
	elif not _last.is_empty():
		start(_last)


func _skip_step() -> void:
	if follower != null:
		follower.skip()


func _put_back() -> void:
	if follower != null:
		follower.put_back(studio.music)


func _why_no_recipe() -> String:
	return "" if follower != null or not _last.is_empty() else "no recipe yet"


func _why_no_step() -> String:
	if follower == null or not guide.strict or follower.current < 0:
		return "no step on the table"
	return ""


func _why_not_built() -> String:
	return "" if follower != null and follower.yours else "the loop is not built yet"


## The books that stay shut in this studio and what each needs, for the god
## mode panel.
func _shut_says() -> String:
	var lines: PackedStringArray = PackedStringArray()
	for each: Guide in library:
		if books.shut.has(each.id):
			lines.append("%s %s" % [each.title.to_upper(), books.shut[each.id]])
	return "none" if lines.is_empty() else "; ".join(lines)


func _on_handed_over(id: int, _bar: int) -> void:
	if follower != null:
		follower.handed(id)


## A book was opened: its recipe is followed, or, if it was the one being
## followed, put away.
func _on_book_opened(of_book: Guide) -> void:
	if of_book == guide:
		put_away()
	else:
		start(of_book.id)


## The studio's song plays on the party's clock (`SongPlayer.locked_to`), at
## the party's tempo, so its own tempo is not heard while the party plays,
## and the party plays from the start: silently. A recipe that says "house
## is about 124" has to be heard. So while one is followed, a party with
## nothing in it yet takes the studio's tempo. A party with music in it
## keeps its own, as before.
## Follow a recipe with the player put in the studio, just inside its door,
## looking in: how the game starts with `--guide=NAME`. Returns whether
## there is such a recipe.
func start_in_the_studio(id: String) -> bool:
	if not start(id):
		push_warning("there is no guided recipe called %s" % id)
		return false
	var inside: Vector3 = Vector3(0.0, 0.0, Studio.FRONT + START_IN)
	player.global_position = studio.to_global(inside)
	var facing: float = PI + studio.global_rotation.y
	player.body.rotation.y = facing
	player.view_yaw = facing
	if rig != null:
		rig.yaw = facing
	return true
