class_name Guides
extends Node
## Guided recipes in the game (`main.guides`): the sidekick walks the player
## through making music in the studio, a step at a time, notices by itself
## when each step is done, and goes along when they do it their own way. See
## docs/specs/15-guided-recipes.md.
##
## This is the hook-up. The parts, each on its own:
## - `Guide`, `GuideStep`: a recipe as data, a file in `guides/`;
## - `SongFacts`: the named checks a step asks of the song;
## - `GuideFollower`: which step the player is on, what is done, drifting;
## - `GuideTalk`: what the sidekick says about it (`GuideLines`);
## - `GuideVoice`: who says it. Today `SidekickVoice`: a dialogue box, a
##   marker over the instrument to go to, rings over the parts to press;
## - `GuideBooks`: a recipe is started by taking its book from the stand in
##   the studio and opening it (E with the book in the hands).
##
## It reads the studio's song (`studio.music`) and never writes it. One
## thing it does set, while a recipe is followed: the tempo of a party that
## is still silent, to the studio's (see `_keep_time`), since the studio
## plays on the party's clock and its own tempo would not be heard.
##
## Keys, from anywhere: `Controls.GUIDE_AWAY` (F3) puts the recipe away and
## brings it back; `Controls.GUIDE_OK` (F2) says a taste step is good as it
## is, or reads on. (F1, `Controls.HIDE_UI`, hides everything drawn over the
## picture: the box is the HUD's child, and the marker goes with it.)
## `--guide=NAME` on the command line starts the game in the studio with
## that recipe open.

## The recipe that is followed changed: `guide` is null when it is put away.
signal following_changed(guide: Guide)

const OPTION: String = "--guide="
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
## Whether a track of the studio's song is soloed or muted, as of last frame;
## whether the sidekick has remarked on the first solo and the first mute;
## and the step on which it has said one is still on.
var _was_solo: bool = false
var _was_mute: bool = false
var _said_solo: bool = false
var _said_mute: bool = false
var _warned_step: int = -1


## `into`: where the dialogue box is drawn (the HUD). The rest is set by
## whoever makes it, before it enters the tree.
func _init(into: Node, of: Player, in_studio: Studio) -> void:
	player = of
	studio = in_studio
	library = Guide.library()
	voice = SidekickVoice.new(into)
	voice.find_gear = gear_called
	voice.at_gear = gear_at
	add_child(voice)
	books = GuideBooks.new(player)
	books.verb = func(of_book: Guide) -> String: return "close" if of_book == guide else "open"
	books.opened.connect(_on_book_opened)
	add_child(books)


func _ready() -> void:
	books.set_up(studio, Studio.BOOKS_AT, Studio.BOOKS_TURN, library)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with(OPTION):
			start_in_the_studio(arg.trim_prefix(OPTION))


func _process(delta: float) -> void:
	if follower == null:
		return
	var started: int = Time.get_ticks_usec()
	voice.hidden = screen_taken.is_valid() and screen_taken.call()
	follower.at_gear = gear_at()
	var music: SongPlayer = studio.music
	follower.bar = music.bar_count
	follower.look(delta, music.song, music.playing, music.revision)
	talk.advance(delta)
	_hold_gear()
	_watch_mix()
	_keep_time()
	var took: int = Time.get_ticks_usec() - started
	cost_usec = lerpf(cost_usec, took, 0.05)
	cost_most_usec = maxf(cost_most_usec, took)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed(Controls.GUIDE_AWAY):
		if follower != null:
			put_away()
		elif not _last.is_empty():
			start(_last)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Controls.GUIDE_OK) and follower != null:
		var key: InputEventKey = event as InputEventKey
		if key != null and key.shift_pressed and guide.strict:
			# A way out of a step that cannot be done: on, whatever its beat.
			follower.skip()
		elif not talk.skip():
			if talk.is_done():
				put_away()
			elif _left_on():
				# Once a step: something is still soloed or muted. F2 again goes on.
				_warned_step = follower.current
				talk.remark("still_solo" if _was_solo else "still_mute")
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
	_hold_gear()
	following_changed.emit(null)


func is_following() -> bool:
	return follower != null


## The studio's gear of that name (a variable of `Studio`), or null.
func gear_called(gear: String) -> Node3D:
	return studio.get(gear) as Node3D if gear in GuideStep.GEAR else null


## The name of the studio's gear the player is at, or "".
func gear_at() -> String:
	var at: Variant = focused.call() if focused.is_valid() else null
	if at == null:
		return ""
	for gear: String in GuideStep.GEAR:
		if studio.get(gear) == at:
			return gear
	return ""


## The hint line for the hands, with what a book in them does.
func hint_for(hands: String) -> String:
	return books.hint_for(hands)


# --- inside ---


## A strict recipe holds the studio's instruments to its step: while the
## step is to be done, only the parts it points at work on each (nothing, on
## an instrument it does not point at); while it is heard, nothing; once it
## is the player's, or with no strict recipe followed, everything.
func _hold_gear() -> void:
	var holding: bool = (
		follower != null
		and guide.strict
		and follower.current >= 0
		and follower.beat != GuideFollower.Beat.YOURS
	)
	for gear: String in GuideStep.GEAR:
		var instrument: Instrument = studio.get(gear) as Instrument
		if instrument == null:
			continue
		if not holding:
			instrument.lock = null
			continue
		if instrument.lock == null:
			instrument.lock = GearLock.new()
		var lock: GearLock = instrument.lock
		lock.parts = PackedStringArray()
		lock.keys = PackedInt32Array()
		var pointer: GuideStep.Pointer = guide.steps[follower.current].pointer_for(gear)
		if follower.beat == GuideFollower.Beat.DO and pointer != null:
			lock.parts = pointer.parts.duplicate()
			lock.parts.append_array(voice.pad_ids(instrument as DrumMachine, pointer))
			lock.keys = pointer.keys


## MUTE and SOLO are never locked. In "it is yours" the sidekick notices the
## first solo and the first mute (once each), and `_left_on` holds the next
## step back once while one is still on.
func _watch_mix() -> void:
	var music: SongPlayer = studio.music
	var solo: bool = false
	var mute: bool = false
	for index: int in music.song.set_tracks():
		solo = solo or music.is_solo(index)
		mute = mute or music.is_muted(index)
	if guide.strict and follower.beat == GuideFollower.Beat.YOURS:
		if solo and not _was_solo and not _said_solo:
			_said_solo = true
			talk.remark("soloed", GuideVoice.OWN)
		if mute and not _was_mute and not _said_mute:
			_said_mute = true
			talk.remark("muted", GuideVoice.OWN)
	_was_solo = solo
	_was_mute = mute


## Whether the player asks for the next step with something still soloed or
## muted, and has not been told so on this step.
func _left_on() -> bool:
	return (
		guide.strict
		and follower.beat == GuideFollower.Beat.YOURS
		and (_was_solo or _was_mute)
		and _warned_step != follower.current
	)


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
func _keep_time() -> void:
	var ours: float = studio.music.song.tempo
	if Music.song.tempo == ours or not Music.song.is_plain():
		return
	for index: int in Music.song.tracks.size():
		if not Music.song.tracks[index].is_empty():
			return
	Music.set_param("tempo", ours)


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
