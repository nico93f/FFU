class_name Deck
extends Node
## The laptop's whole-song effects, and who is holding which. One of these
## lives in the game (`main.deck`); the laptop's keys and pointer hold
## effects through it, and so do the keys on foot.
##
## Each effect is held by whoever holds it (`hold(effect, who)`) and let go
## by the same (`let_go`): it is on while anybody holds it. What that does is
## said to `Music` once, when it changes: most are an engine parameter of
## the `perform` group switched to 1 and back to 0 (the engine shapes the
## going in and out, in time). Two are older things done the same way: the
## glitch is the held stutter (`fx`), and the filter closes the master
## filter and opens it again to where it was, as the sandbox's Z always did.
## Letting go of the spin-back starts the song again from the top, as a DJ
## drops a tune again after a rewind.
##
## On foot, the number keys hold them (`Controls.DECK`), and Q and Z the
## glitch and the filter, read as held keys so that letting go anywhere lets
## go. Seated, at the booth or at an instrument, they do nothing here: there
## the keys are the gear's, and the laptop holds its own. Nor in the studio
## (`out_of_reach`), where the party is not heard.
##
## Docs: "As built by package D" in docs/specs/05-cartridges.md.

## The spin-back has been let go of and the song is about to start again
## from the top (a stop and a start in this frame): whatever arranges the
## song (the rack) can set itself for the drop first.
signal restarting
## The same moment, with the song stopped and about to start: whatever
## plays the song from somewhere other than its top (the stage's mixer, its
## rack's section) asks for that place now (`SongPlayer.jump_to` while
## stopped is where it starts).
signal starting_again

## The effects, in the order of the keys: 1 to 9, 0, minus.
const IDS: Array[StringName] = [
	&"lows",
	&"highs",
	&"filter",
	&"crush",
	&"glitch",
	&"gate",
	&"echo",
	&"freeze",
	&"slow",
	&"stop",
	&"rewind",
]
## What each is called on the laptop's keys.
const LABELS: Array[String] = [
	"LOWS", "HIGHS", "FILTER", "CRUSH", "GLITCH", "GATE", "ECHO", "FREEZE", "SLOW", "STOP", "REWIND"
]
## The engine parameter each switches. The filter is special (see above).
const PARAMS: Array[String] = [
	"lows",
	"highs",
	"cutoff",
	"crush",
	"fx",
	"gate",
	"throw",
	"freeze",
	"slow",
	"stop",
	"rewind",
]
## The colour of each, on its key, on the screen, and in the picture.
const COLORS: Array[Color] = [
	Color(0.95, 0.12, 0.2),
	Color(1.0, 0.97, 0.7),
	Color(0.25, 0.45, 1.0),
	Color(0.55, 1.0, 0.2),
	Color(1.0, 0.2, 0.85),
	Color(1.0, 0.85, 0.25),
	Color(0.2, 1.0, 0.75),
	Color(0.55, 0.85, 1.0),
	Color(0.65, 0.35, 1.0),
	Color(1.0, 0.5, 0.1),
	Color(1.0, 0.4, 0.6),
]
const FILTER: StringName = &"filter"
const REWIND: StringName = &"rewind"
const CUTOFF: String = "cutoff"
## The master filter held closed: where it goes (Hz), and how long it takes
## to close and to open again (seconds). (Until the laptop these were the
## sandbox's, for its Z.)
const FILTER_CLOSED: float = 220.0
const FILTER_CLOSE: float = 0.25
const FILTER_OPEN: float = 0.4
## The names the keys on foot hold under.
const FEET: StringName = &"feet"
const Q_KEY: StringName = &"q"
const Z_KEY: StringName = &"z"
## The names the god mode panel holds under: its latch, and its HOLD pad.
const LATCH: StringName = &"god_latch"
const PANEL: StringName = &"god_hold"
## What each is, in a line, for the panel.
const ABOUTS: PackedStringArray = [
	"Bass only: everything above it is cut.",
	"Highs only: thin and bright.",
	"The master filter closes, and opens again as it was.",
	"The crusher: few bits, few samples.",
	"The glitch: the held stutter.",
	"The gate chops the song in time.",
	"An echo is thrown and rings on.",
	"The freeze holds the moment; the crowd stands still.",
	"The slowdown: the whole song at half speed, and everything that follows it.",
	"The tape stops, and the song with it, until it is let go of.",
	"The spin-back: the crowd dances backwards. Let go, the song starts from its top.",
]

## The player: on foot the keys are read, seated they are not, unless
## `reads_keys` says so (working the stage's mixer).
var player: Player = null
## A function: whether the keys are read even though the player is seated
## (at gear that leaves them to the effects). Not valid: never.
var reads_keys: Callable = Callable()
## Where the keys on foot do not reach the party's effects (the studio): a
## function of a point of the world. Not valid: nowhere.
var out_of_reach: Callable = Callable()

## Who holds each effect.
var _holders: Dictionary[StringName, Array] = {}
## What `Music` was last told about each, so it is told only of changes.
var _told: Dictionary[StringName, bool] = {}
## How far the filter is closed (0 as the song had it, 1 shut), and where it
## was when it began to close.
var _shut: float = 0.0
var _open_at: float = 0.0
## The filter is to be set again even where it is (a new song came).
var _refresh: bool = false


func _ready() -> void:
	add_to_group(GodBook.GROUP)
	Music.song_loaded.connect(_on_song_loaded)


func _exit_tree() -> void:
	# The song's effects outlive the room: let go of everything.
	_holders.clear()
	for index: int in IDS.size():
		if IDS[index] != FILTER and _told.get(IDS[index], false):
			Music.set_param(PARAMS[index], 0.0)
	_told.clear()
	if _shut > 0.0:
		Music.set_param(CUTOFF, _open_at)
		_shut = 0.0


func _process(delta: float) -> void:
	_read_feet()
	for index: int in IDS.size():
		var effect: StringName = IDS[index]
		if effect == FILTER:
			continue
		var on: bool = is_held(effect)
		if on == _told.get(effect, false):
			continue
		_told[effect] = on
		Music.set_param(PARAMS[index], 1.0 if on else 0.0)
		if effect == REWIND and not on and Music.playing:
			# The tune drops again from the top, on the one.
			restarting.emit()
			Music.set_playing(false)
			starting_again.emit()
			Music.set_playing(true)
	_close_filter(delta)


## `who` (anything: the pointer, a key) holds an effect down. It stays on
## until everybody who holds it has let go.
func hold(effect: StringName, who: Variant) -> void:
	if not effect in IDS:
		return
	var holders: Array = _holders.get(effect, [])
	if not holders.has(who):
		holders.append(who)
	_holders[effect] = holders


func let_go(effect: StringName, who: Variant) -> void:
	var holders: Array = _holders.get(effect, [])
	holders.erase(who)
	if holders.is_empty():
		_holders.erase(effect)


## Let go of everything `who` holds.
func let_go_of(who: Variant) -> void:
	for effect: StringName in _holders.keys():
		let_go(effect, who)


func is_held(effect: StringName) -> bool:
	return _holders.has(effect)


## Every effect held right now, in the order of the keys.
func held() -> Array[StringName]:
	var found: Array[StringName] = []
	for effect: StringName in IDS:
		if is_held(effect):
			found.append(effect)
	return found


## How much an effect is doing right now, as heard, 0 to 1: what the engine
## reports for it (see `Music.deck`), or for the glitch and the filter what
## `Music` says of them.
static func amount(effect: StringName) -> float:
	match effect:
		&"glitch":
			return Music.fx
		&"filter":
			return 1.0 - Music.filter_open
		&"echo":
			return maxf(Music.deck(&"throw"), Music.deck(&"echo"))
		&"rewind":
			return maxf(Music.deck(&"rewind"), Music.deck(&"spin"))
	return Music.deck(effect)


static func label_of(effect: StringName) -> String:
	return LABELS[IDS.find(effect)]


static func color_of(effect: StringName) -> Color:
	return COLORS[IDS.find(effect)]


## The key of the computer keyboard that holds an effect, as printed: "1",
## and "-" for the last.
static func key_of(effect: StringName) -> String:
	var key: Key = Controls.TRACK_KEYS[IDS.find(effect)]
	return "-" if key == KEY_MINUS else OS.get_keycode_string(key)


## The effects in the god mode panel (`GodBook`, iteration 12): a switch
## each that latches it (on until switched off; `LATCH` holds it), with a
## HOLD pad that holds it while pressed, and the keys that hold it on foot
## beside it. Not from the studio, where the party's effects are out of
## reach.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section("The laptop's effects")
	for index: int in IDS.size():
		var effect: StringName = IDS[index]
		(
			book
			. switch(
				StringName("fx.%s" % effect),
				LABELS[index].capitalize(),
				is_latched.bind(effect),
				latch.bind(effect)
			)
			. keyed(keys_of(effect))
			. held(_hold_from_panel.bind(effect))
			. back_to(false)
			. when(_why_not_latch.bind(effect))
			. said(ABOUTS[index])
		)


## Latched: held by the god mode panel until it lets go.
func is_latched(effect: StringName) -> bool:
	return _holders.get(effect, []).has(LATCH)


## Latch an effect or let it go (`on` first, so that it can be bound to an
## effect).
func latch(on: bool, effect: StringName) -> void:
	if on:
		hold(effect, LATCH)
	else:
		let_go(effect, LATCH)


## The keys that hold an effect on foot, as printed: its number, and Q for
## the glitch, Z for the filter.
static func keys_of(effect: StringName) -> String:
	var keys: String = key_of(effect)
	if effect == &"glitch":
		keys += "  " + GodEntry.key_of(Controls.FX_ON_FOOT)
	elif effect == FILTER:
		keys += "  " + GodEntry.key_of(Controls.FILTER_ON_FOOT)
	return keys


## Why the effects cannot be held from where the player is, or "" if they
## can.
func why_not() -> String:
	if player != null and _out_of_reach():
		return "the laptop's effects are the party's: not in here"
	return ""


## Why an effect's switch cannot be flipped from here. One that is latched
## can always be switched off, wherever the player has walked to since.
func _why_not_latch(effect: StringName) -> String:
	return "" if is_latched(effect) else why_not()


func _hold_from_panel(down: bool, effect: StringName) -> void:
	if down:
		hold(effect, PANEL)
	else:
		let_go(effect, PANEL)


## On foot, the number keys, Q and Z hold what they hold for as long as they
## are down.
func _read_feet() -> void:
	var seated: bool = player != null and player.seated
	if seated and reads_keys.is_valid() and reads_keys.call():
		seated = false
	var on_foot: bool = player != null and not seated and not _out_of_reach()
	for index: int in IDS.size():
		var down: bool = on_foot and Input.is_action_pressed(Controls.DECK[index])
		if down:
			hold(IDS[index], FEET)
		else:
			let_go(IDS[index], FEET)
	for pair: Array in [
		[&"glitch", Controls.FX_ON_FOOT, Q_KEY], [FILTER, Controls.FILTER_ON_FOOT, Z_KEY]
	]:
		if on_foot and Input.is_action_pressed(pair[1]):
			hold(pair[0], pair[2])
		else:
			let_go(pair[0], pair[2])


func _out_of_reach() -> bool:
	return out_of_reach.is_valid() and out_of_reach.call(player.global_position)


## The filter closes while it is held, and opens to where it was when it is
## let go, both smoothly.
func _close_filter(delta: float) -> void:
	var shut: bool = is_held(FILTER)
	if shut and _shut == 0.0:
		_open_at = Music.get_param(CUTOFF)
	var goal: float = 1.0 if shut else 0.0
	if _shut == goal and not _refresh:
		return
	_refresh = false
	_shut = move_toward(_shut, goal, delta / (FILTER_CLOSE if shut else FILTER_OPEN))
	var info: Dictionary = Music.param_info(CUTOFF)
	var open: float = Param.position(info, _open_at)
	var closed: float = Param.position(info, FILTER_CLOSED)
	var value: float = Param.value(info, lerpf(open, closed, _shut))
	Music.set_param(CUTOFF, _open_at if _shut == 0.0 else value)


## A new song resets the engine: whatever is held is said again, and a
## filter held through it opens to the new song's cutoff.
func _on_song_loaded() -> void:
	_told.clear()
	if _shut > 0.0:
		_open_at = Music.get_param(CUTOFF)
		_refresh = true
