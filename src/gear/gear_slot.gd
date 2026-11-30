class_name GearSlot
extends Node3D
## A slot that a cartridge goes in: a pod with a lit mouth on top, on a piece
## of gear (each instrument has one; the rack of package F has rows). A
## cartridge let go of near it, dropped, put down or thrown, is caught and
## slammed in: it is pulled into the mouth, the pod jolts with a clunk of
## light, and it stands there, half out, its label to the player.
##
## What goes in is decided here, by looking (`takes`, `takes_blanks`): a
## cartridge for somewhere else is pulled to the mouth, stopped at the lip
## and spat back out the way it came, with a red flash. A slot that is full
## takes a cartridge that fits by knocking the old one out of the way.
##
## In, a written cartridge pours into the song player the slot is given
## (`music`), through B's `CartridgeSlot`, on the next bar line while the
## song plays (`CartridgeSlot.pour_on_bar`, A's handover): it drops in on the
## one. With no `music` the slot only holds it, and says so with its signals
## (a rack decides itself when to pour). An empty cartridge pours nothing;
## `write` then captures what that player holds into it, saved as a file
## of the player's, and `rename` names it. On an instrument
## the name is typed on the computer keyboard right after WRITE
## (`start_naming`, `type_key`, `finish_naming`), shown on the screen
## (`draw`) and on the cartridge as it is typed. A written cartridge in the
## slot, poured in and changed on the instrument, is saved by `write` too
## (iteration 7, package H): back onto itself if it is the player's own, or,
## if it was found, as the player's own copy named after it ("Night bus:
## switch bass, mine"), which the cartridge in the slot holds from then on.
##
## Taking it out is grabbing it, on foot, as anything else is grabbed: the
## song stays as it is (`let_out`). A cartridge in the slot is a frozen
## thing in `Thing.loose`, so the hands find it.
##
## How it is caught is not the slot's to watch for: `Cartridges` follows
## every cartridge that leaves the player's hands and offers it to the slot
## it comes nearest (`best_for`, `catch`). See "As built by package E" in
## docs/specs/05-cartridges.md for the whole API.

## A cartridge went in, or came out; one was spat out.
signal went_in(thing: CartridgeThing)
signal came_out(thing: CartridgeThing)
signal refused(thing: CartridgeThing)
## What went in has taken over the song, as heard: on bar `bar` (counted
## like `SongPlayer.bar_count`), or -1 if the song was stopped.
signal poured(cartridge: Cartridge, bar: int)
## An empty one in the slot was written: it holds `cartridge` now, and the
## file is on disk.
signal written(cartridge: Cartridge)

## Every slot in the tree is in this group.
const GROUP: StringName = &"gear_slots"
## How long the pull into the mouth takes, and the pull to the lip of one
## that does not go in.
const SNAP_TIME: float = 0.11
const REFUSE_TIME: float = 0.08
## How deep a cartridge sits in the mouth.
const SINK: float = 0.075
## Room round a cartridge in the mouth, and the housing round the mouth.
const PLAY: float = 0.016
const WALL: float = 0.035
const DEPTH: float = 0.13
const RIM: float = 0.012
## The flat in front of the mouth (on the player's side) where the WRITE
## button is, beside the lettering of what it takes.
const DECK: float = 0.075
## How far a cartridge may be from the mouth to be caught, unless the slot
## says otherwise (`reach`).
const REACH: float = 1.3
## How fast what is spat out leaves, back the way it came and up.
const SPIT_BACK: float = 2.4
const SPIT_UP: float = 3.4
## How hard the old cartridge is knocked out by a new one.
const KNOCK_UP: float = 3.2
const RED: Color = Color(1.0, 0.12, 0.1)
## The rim of a slot that takes any synth part: warm white.
const ANY: Color = Color(1.0, 0.9, 0.75)
const WRITE_ID: String = "write"
## The longest name a cartridge is given.
const NAME_MOST: int = 40
## The line of hints while a name is typed.
const NAMING_HINT: String = "type its name      Backspace  rub out      Enter  keep it"
## How long the screen talks about what went in.
const BLANK_SAYS_MSEC: int = 3500
const IN_SAYS_MSEC: int = 1600
const SAVED_SAYS_MSEC: int = 2500
## What a found cartridge's copy is called: after it, as the player's.
const MINE: String = "%s, mine"

## The kinds of cartridge that go in (`Cartridge.DRUMS`, `BASS`...); empty is
## every kind.
var takes: Array[StringName] = []
## Whether an empty cartridge goes in.
var takes_blanks: bool = true
## The song player it pours into and writes from, or null: it only holds.
var music: SongPlayer = null:
	set(to):
		_listen(false)
		music = to
		_listen(is_inside_tree())
## The synth track a synth cartridge pours into: a function returning its
## index, or not valid for the track of the cartridge's own kind.
var into: Callable = Callable()
## What an empty cartridge is written as: a function returning a kind
## (`Cartridge.DRUMS`, `BASS`...), or not valid for the one kind it takes.
var writes_as: Callable = Callable()
## The set of tracks a drum cartridge pours into and is written from
## (`Track.set_index`): a drum machine of the stage plays its own.
var into_set: int = 0
## Whether a drum cartridge brings its tempo, swing, fill length and roll
## rate: a function of the cartridge returning a bool, or not valid for
## always (the studio's). The stage's say only while no drums play.
var brings_time: Callable = Callable()
## Taken out by hand, what it poured goes quiet at once (the stage's,
## iteration 7's package J); otherwise the song stays as it is.
var quiets: bool = false
## How far from the mouth a cartridge is caught, in metres.
var reach: float = REACH
## What is printed on its front: what it takes.
var caption: String = ""
## The colour its mouth is lit in, if it is not the one kind it takes: a
## synthesizer's slot takes every synth part and is lit in its track's
## colour (iteration 15, package A). Clear: the kind's, or warm white.
var tint: Color = Color(0.0, 0.0, 0.0, 0.0)
## Putting everything back (the sandbox's H) leaves what is in it where it
## is: the rack's slots, which hold a song the player built.
var keeps: bool = false
## The cartridge in it, or null.
var docked: CartridgeThing = null
## The handover of what went in, while it is on its way, or -1.
var pending: int = -1
## When it last poured, as `Time.get_ticks_msec`, and when something last
## went in or was spat out: for whatever lights itself by them.
var poured_at: int = -1000000
var went_in_at: int = -1000000
var refused_at: int = -1000000
## When what is in it was last saved (`write` of a written one), and what the
## screen says about it then.
var saved_at: int = -1000000
var saved_as: String = ""
## A cartridge in the player's hands near it, which it would take: it
## beckons. Set by `Cartridges`.
var beckoning: bool = false
## What jumps with the clunk of a cartridge slamming in (the instrument's
## body), or null; and the WRITE button beside it, which it lights.
var host: Node3D = null
var write_button: GearButton = null
## A name is being typed for the cartridge just written, and what has been
## typed so far.
var naming: bool = false
var typed: String = ""

var _size: Vector3
var _housing: Node3D
var _rim: StandardMaterial3D
var _light: StandardMaterial3D
var _jolt: float = 0.0
var _shake: float = 0.0
## The pull of a cartridge into the mouth, or to the lip.
var _moving: CartridgeThing = null
var _from: Transform3D
var _clock: float = 0.0
var _refusing: bool = false
var _back: Vector3 = Vector3.ZERO
## A cartridge waiting to pour until the one before it has landed, and the
## one on its way.
var _queued: Cartridge = null
var _pouring: Cartridge = null
var _host_at: Vector3 = Vector3.INF
## Jumping or shaking: its housing and its host are being moved.
var _jumping: bool = false
## The cartridge being named, and the name it was written under.
var _naming: Cartridge = null
var _first_name: String = ""


## A slot for cartridges of these kinds (none: every kind). Its mouth is cut
## for the widest of them.
func _init(kinds: Array[StringName] = [], music_player: SongPlayer = null) -> void:
	takes = kinds
	music = music_player
	var wide: Vector3 = CartridgeKinds.SYNTH_SIZE
	if kinds.is_empty() or Cartridge.DRUMS in kinds:
		wide = CartridgeKinds.DRUM_SIZE
	_size = Vector3(wide.x + PLAY * 2.0, DEPTH, maxf(wide.z, CartridgeKinds.SYNTH_SIZE.z) + PLAY)
	caption = _caption()
	_build()


func _enter_tree() -> void:
	add_to_group(GROUP)
	_listen(true)


func _ready() -> void:
	# A node with a `_physics_process` is switched on when it enters the tree.
	set_physics_process(_moving != null)


func _exit_tree() -> void:
	_listen(false)


## Hear, or stop hearing, when what it poured takes over.
func _listen(on: bool) -> void:
	if music == null:
		return
	var connected: bool = music.handed_over.is_connected(_on_handed_over)
	if on and not connected:
		music.handed_over.connect(_on_handed_over)
		music.song_loaded.connect(_on_song_loaded)
	elif not on and connected:
		music.handed_over.disconnect(_on_handed_over)
		music.song_loaded.disconnect(_on_song_loaded)


## Another song: whatever was on its way into the old one is forgotten
## (`SongPlayer.load_song` calls every handover off).
func _on_song_loaded() -> void:
	pending = -1
	_queued = null
	_pouring = null


func _process(delta: float) -> void:
	_light_up()
	# Moving a node tells everything under it, moved or not: only while it
	# jumps or shakes, and once more to put it back.
	if _jolt <= 0.0 and _shake <= 0.0 and not _jumping:
		return
	_jolt = move_toward(_jolt, 0.0, delta * 5.0)
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	_jumping = _jolt > 0.0 or _shake > 0.0
	var wobble: float = sin(Time.get_ticks_msec() / 22.0) * 0.012 * _shake
	var bump: float = sin(_jolt * PI)
	_housing.position = Vector3(wobble, -0.018 * bump, 0.0)
	if host != null:
		if not _host_at.is_finite():
			_host_at = host.position
		# The whole instrument jumps with the clunk, and shakes its head at
		# what it spits out.
		host.position = _host_at + Vector3(wobble * 0.4, -0.022 * bump, 0.0)


func _physics_process(delta: float) -> void:
	if _moving == null:
		set_physics_process(false)
		return
	if not _valid(_moving) or _moving.held:
		_moving = null
		return
	_clock += delta
	var time: float = REFUSE_TIME if _refusing else SNAP_TIME
	var done: float = clampf(_clock / time, 0.0, 1.0)
	# Faster and faster: slammed in, not lowered.
	var eased: float = done * done
	var to: Transform3D = global_transform * (_lip(_moving) if _refusing else _seat(_moving))
	_moving.global_transform = _from.interpolate_with(to, eased)
	if done < 1.0:
		return
	var thing: CartridgeThing = _moving
	_moving = null
	if _refusing:
		_spit(thing)
	else:
		_seated(thing)


# --- what others ask ---


## Whether a cartridge goes in this slot: one of the kinds it takes, or an
## empty one if it takes those.
func accepts(thing: CartridgeThing) -> bool:
	if thing == null:
		return false
	if thing.is_blank():
		return takes_blanks
	return takes.is_empty() or thing.cartridge.kind in takes


## Whether it would take this cartridge if it were let go of near it now:
## whether it beckons (`Cartridges` asks). A slot takes what it accepts; the
## rack's slots only what the rack has chosen for them.
func would_take(thing: CartridgeThing) -> bool:
	return accepts(thing)


## The middle of its mouth, in the world.
func mouth() -> Vector3:
	return global_position


## Whether it would catch this cartridge now: near enough, not the slot
## that just spat it out, and not busy with another.
func can_catch(thing: CartridgeThing) -> bool:
	if _moving != null or thing.refused_by == self or thing == docked:
		return false
	return thing.center().distance_to(mouth()) <= reach


## Of `slots`, the one a cartridge in flight should go to: the nearest that
## would catch it. Null if none would.
static func best_for(thing: CartridgeThing, slots: Array[Node]) -> GearSlot:
	var best: GearSlot = null
	var nearest: float = INF
	for node: Node in slots:
		var slot: GearSlot = node as GearSlot
		if slot == null or not slot.is_visible_in_tree() or not slot.can_catch(thing):
			continue
		var away: float = thing.center().distance_to(slot.mouth())
		if away < nearest:
			nearest = away
			best = slot
	return best


## A cartridge comes near enough: it is pulled in and slammed home, or, if
## it does not go here, pulled to the lip and spat out.
func catch(thing: CartridgeThing) -> void:
	thing.flying = -1.0
	thing.freeze = true
	thing.sleeping = false
	_moving = thing
	_from = thing.global_transform
	_clock = 0.0
	_refusing = not accepts(thing)
	var came: Vector3 = thing.linear_velocity
	_back = -Vector3(came.x, 0.0, came.z).normalized() if came.length() > 0.2 else Vector3.ZERO
	if _back == Vector3.ZERO:
		var away: Vector3 = thing.center() - mouth()
		_back = Vector3(away.x, 0.0, away.z).normalized()
	if not _refusing and docked != null and docked != thing:
		_knock_out(docked)
	set_physics_process(true)


## Put a cartridge in at once, as though it had been slammed in: for laying
## things out, and for tests that do not care how it got there.
func insert(thing: CartridgeThing) -> bool:
	if not accepts(thing):
		return false
	if docked != null:
		_knock_out(docked)
	thing.freeze = true
	thing.global_transform = global_transform * _seat(thing)
	_seated(thing)
	return true


## The cartridge in it has been taken out (grabbed): it is free, and the
## song stays as it is.
func let_out(thing: CartridgeThing) -> void:
	if thing != docked:
		return
	finish_naming()
	docked = null
	thing.slot = null
	if quiets and music != null and thing.cartridge != null:
		if pending >= 0:
			music.cancel_hand_over(pending)
		pending = -1
		_queued = null
		_pouring = null
		var tracks: Array[int] = _pourer().tracks_for(thing.cartridge, _into_track())
		if not tracks.any(music.is_handing_over):
			music.clear_tracks(tracks)
	came_out.emit(thing)


## Push what is in it out, up and away.
func eject() -> void:
	if docked != null:
		_knock_out(docked)


## Write what the song player holds into the empty cartridge in the slot:
## the kind it is written as is `writes_as`'s, or the one kind the slot
## takes. It is saved at once as a file of the player's
## (`Cartridge.save_dir`) under a name to begin with ("My bass 3"), and
## looks the part from now on. Returns it, or null if there is no cartridge
## in the slot or nothing to write from.
##
## With a written cartridge in the slot, what the song player holds of its
## kind now is saved instead (`_save`): onto it, if it is the player's own,
## or as the player's own copy of a found one. Not while it is still pouring.
func write() -> Cartridge:
	if docked == null or music == null:
		return null
	if not docked.is_blank():
		return _save(docked.cartridge)
	var kind: StringName = _writes_kind()
	if kind == &"":
		return null
	var title: String = first_name(kind)
	var made: Cartridge = _pourer().capture(kind, title, Cartridge.PLAYER, "", _into_track(kind))
	if made == null:
		return null
	if made.save_file(Cartridge.free_path(title, Cartridge.save_dir)) != OK:
		push_warning("could not write a cartridge to %s" % Cartridge.save_dir)
	docked.hold_cartridge(made)
	docked.global_transform = global_transform * _seat(docked)
	_jolt = 1.0
	poured_at = Time.get_ticks_msec()
	written.emit(made)
	return made


## Save what the song player holds of a cartridge's kind: onto the
## cartridge itself (its file written again) if it is the player's own; if
## it was found, as a new cartridge of the player's named after it
## (`MINE`), which the cartridge in the slot holds from now on, off the
## found one's place on the shelf. Null if it is still pouring.
func _save(old: Cartridge) -> Cartridge:
	if old == null or is_pouring():
		return null
	var mine: bool = old.author != Cartridge.FOUND
	var title: String = old.name if mine else mine_name(old.name)
	var author: String = old.author if mine else Cartridge.PLAYER
	var made: Cartridge = _pourer().capture(
		old.kind, title, author, old.genre, _into_track(old.kind)
	)
	if made == null:
		return null
	made.changes = old.changes
	var target: String = old.path if mine and not old.path.is_empty() else ""
	if target.is_empty():
		target = Cartridge.free_path(title, Cartridge.save_dir)
	if made.save_file(target) != OK:
		push_warning("could not write a cartridge to %s" % target)
	docked.hold_cartridge(made)
	if not mine:
		docked.home = Transform3D(Basis.IDENTITY, Vector3.INF)
	docked.global_transform = global_transform * _seat(docked)
	_jolt = 1.0
	saved_at = Time.get_ticks_msec()
	saved_as = "SAVED" if mine else "SAVED AS YOURS"
	written.emit(made)
	return made


## The name of the player's copy of a found cartridge: "Night bus: switch
## bass, mine", or "..., mine 2" if the player has one of that name already.
static func mine_name(found_name: String) -> String:
	var taken: Dictionary[String, bool] = {}
	for own: Cartridge in Cartridge.library(PackedStringArray([Cartridge.save_dir])):
		taken[own.name] = true
	var title: String = MINE % found_name
	var number: int = 2
	while taken.has(title):
		title = "%s %d" % [MINE % found_name, number]
		number += 1
	return title


## Give the cartridge in the slot, written a moment ago, its name: its file
## is written again under the new name (its notes and knobs stay as they
## were written). False if the name is empty or it is not one of the
## player's.
func rename(title: String) -> bool:
	var named: String = title.strip_edges()
	if docked == null or docked.cartridge == null or named.is_empty():
		return false
	return rename_cartridge(docked.cartridge, named)


## Name a cartridge of the player's: its file is written again under the
## new name, in the player's folder (`Cartridge.save_dir`), and the old file
## goes. What it holds stays as it was written.
static func rename_cartridge(cartridge: Cartridge, title: String) -> bool:
	var named: String = title.strip_edges()
	if cartridge == null or named.is_empty() or cartridge.author == Cartridge.FOUND:
		return false
	var old: String = cartridge.path
	cartridge.name = named
	if not old.is_empty() and Song.file_name(named) == old.get_file().get_basename():
		return cartridge.save_file(old) == OK
	if cartridge.save_file(Cartridge.free_path(named, Cartridge.save_dir)) != OK:
		return false
	if not old.is_empty() and old != cartridge.path and FileAccess.file_exists(old):
		DirAccess.remove_absolute(old)
	return true


## Where the WRITE button goes, in the slot's space: on the flat in front
## of the mouth, a little to the left, lying on it like the instrument's
## other buttons.
func write_place() -> Vector3:
	return Vector3(-_size.x * 0.22, 0.0, _size.z / 2.0 + WALL + DECK / 2.0 - 0.004)


## What an instrument's screen shows while a cartridge's name is typed.
static func draw_naming(
	on: CanvasItem, rect: Rect2, typed: String, first: String, big: int, small: int
) -> void:
	Gear.fill(on, rect, Color(0.02, 0.03, 0.06, 0.97), 8)
	Gear.outline(on, rect, Gear.RECORD, 8, 3)
	var inner: Rect2 = rect.grow(-10.0)
	var line: float = inner.size.y / 3.0
	var top: Rect2 = Rect2(inner.position, Vector2(inner.size.x, line))
	Gear.text(on, top, "WRITTEN. NAME IT:", small, Gear.RECORD)
	var cursor: String = "_" if (Time.get_ticks_msec() / 400) % 2 == 0 else " "
	var shown: String = typed + cursor
	var middle: Rect2 = Rect2(inner.position + Vector2(0.0, line), Vector2(inner.size.x, line))
	if typed.is_empty():
		Gear.text(on, middle, "%s%s" % [first, cursor], big, Color(1.0, 1.0, 1.0, 0.4))
	else:
		Gear.text(on, middle, shown, big, Color.WHITE)
	var bottom: Rect2 = Rect2(
		inner.position + Vector2(0.0, line * 2.0), Vector2(inner.size.x, line)
	)
	Gear.text(on, bottom, "type a name   ENTER  keep it", small, Gear.ACCENT)


## What the screen shows for a moment when something goes in: what it is,
## and that it drops in on the one, then that it is in. Nothing when there
## is nothing to say.
func draw_banner(on: CanvasItem, rect: Rect2, big: int, small: int) -> void:
	var now: int = Time.get_ticks_msec()
	if docked == null:
		return
	var tint: Color = color()
	var title: String = docked.title()
	var line: String = ""
	if docked.is_blank():
		if now - went_in_at > BLANK_SAYS_MSEC:
			return
		title = "EMPTY CARTRIDGE"
		line = "play something, then press WRITE"
		tint = Color.WHITE
	elif is_pouring():
		line = "drops in on the one"
	elif now - saved_at < SAVED_SAYS_MSEC:
		line = saved_as
		tint = Gear.RECORD
	elif now - poured_at < IN_SAYS_MSEC:
		line = "IN"
		tint = CartridgeKinds.color_of(docked.cartridge.kind)
	else:
		return
	var band: Rect2 = Rect2(
		rect.position.x, rect.position.y + rect.size.y * 0.18, rect.size.x, rect.size.y * 0.64
	)
	Gear.fill(on, band, Color(0.02, 0.02, 0.04, 0.95), 8)
	Gear.outline(on, band, tint, 8, 3)
	var half: float = band.size.y / 2.0
	Gear.text(on, Rect2(band.position, Vector2(band.size.x, half)), title, big, Color.WHITE)
	var under: Rect2 = Rect2(band.position + Vector2(0.0, half), Vector2(band.size.x, half))
	Gear.text(on, under, line, small, tint)


## The name a cartridge written here gets until it is given one: "My bass
## 3", counting the player's cartridges of that kind.
static func first_name(kind: StringName) -> String:
	var word: String = "drums" if kind == Cartridge.DRUMS else String(kind)
	var count: int = 1
	for mine: Cartridge in Cartridge.library(PackedStringArray([Cartridge.save_dir])):
		if mine.kind == kind:
			count += 1
	return "My %s %d" % [word, count]


## Start typing a name for what was just written (`write`). Until
## `finish_naming`, `type_key` takes every key.
func start_naming() -> void:
	if docked == null or docked.cartridge == null:
		return
	naming = true
	typed = ""
	_naming = docked.cartridge
	_first_name = _naming.name


## A key while a name is typed: letters, digits, spaces and punctuation are
## typed, Backspace takes one off, Enter or Esc is done. Every key that goes
## down is taken (true), so nothing plays meanwhile; a key coming up is let
## through, so a note held from before stops. False when no name is typed.
func type_key(event: InputEvent) -> bool:
	if not naming:
		return false
	var key: InputEventKey = event as InputEventKey
	if key == null:
		return event is InputEventAction and event.is_pressed()
	if not key.pressed:
		return false
	var code: Key = key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	if code in [KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		if not key.echo:
			finish_naming()
		return true
	if code == KEY_BACKSPACE:
		typed = typed.left(-1)
	else:
		var letter: String = _letter_of(key, code)
		if not letter.is_empty() and typed.length() < NAME_MOST:
			typed += letter
	if _naming != null:
		_naming.name = typed if not typed.is_empty() else _first_name
	return true


## Done typing: it is saved under what was typed, or, if nothing was, under
## the name it was written with.
func finish_naming() -> void:
	if not naming:
		return
	naming = false
	var title: String = typed.strip_edges()
	if title.is_empty():
		title = _first_name
	if _naming != null:
		rename_cartridge(_naming, title)
	_naming = null
	typed = ""


## The character a key types: what the system says it is, or for a key
## event that does not say (a test's, a screenshot run's) the letter, digit
## or space of the key itself.
static func _letter_of(key: InputEventKey, code: Key) -> String:
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return ""
	if key.unicode >= 32:
		return char(key.unicode)
	if code == KEY_SPACE:
		return " "
	if code >= KEY_A and code <= KEY_Z:
		var letter: String = char(code)
		return letter if key.shift_pressed else letter.to_lower()
	if code >= KEY_0 and code <= KEY_9:
		return char(code)
	return ""


## What an instrument's screen shows about the slot over everything else,
## inside `rect`: the name being typed, or for a moment a banner about what
## went in.
func draw(on: CanvasItem, rect: Rect2, big: int, small: int) -> void:
	if naming:
		draw_naming(on, rect, typed, _first_name, big, small)
	else:
		draw_banner(on, rect, big, small)


## Whether it says something on its instrument's screen now (`draw`: a name
## being typed, or for a moment what went in, is pouring or was saved): the
## screen, drawn only when what it shows changes, is drawn every frame
## meanwhile (iteration 17, package F).
func says_something() -> bool:
	if naming:
		return true
	if docked == null:
		return false
	var now: int = Time.get_ticks_msec()
	return (
		is_pouring()
		or now - went_in_at <= BLANK_SAYS_MSEC
		or now - saved_at < SAVED_SAYS_MSEC
		or now - poured_at < IN_SAYS_MSEC
	)


## Whether what went in is on its way into the song, waiting for its bar
## line.
func is_pouring() -> bool:
	return pending >= 0 or _queued != null


# --- going in ---


## Where a cartridge stands in the mouth, in the slot's space: upright, its
## label to +Z, sunk `SINK` into it.
func _seat(thing: CartridgeThing) -> Transform3D:
	var bottom: float = thing.kind.bounds.position.y
	return Transform3D(Basis.IDENTITY, Vector3(0.0, -SINK - bottom, 0.0))


## Where one that does not go in is stopped: on the lip, not in.
func _lip(thing: CartridgeThing) -> Transform3D:
	var bottom: float = thing.kind.bounds.position.y
	var tilt: Basis = Basis(Vector3.RIGHT, 0.35)
	return Transform3D(tilt, Vector3(0.0, 0.06 - bottom, 0.0))


func _seated(thing: CartridgeThing) -> void:
	docked = thing
	thing.slot = self
	thing.flying = -1.0
	thing.refused_by = null
	thing.linear_velocity = Vector3.ZERO
	thing.angular_velocity = Vector3.ZERO
	_jolt = 1.0
	went_in_at = Time.get_ticks_msec()
	went_in.emit(thing)
	if thing.cartridge != null and music != null:
		_pour(thing.cartridge)


## Into the song on the next bar line. A cartridge slammed in while the one
## before is still on its way calls that one off, or, if it is landing
## already, waits for it.
func _pour(cartridge: Cartridge) -> void:
	_queued = null
	if pending >= 0 and not music.cancel_hand_over(pending):
		_queued = cartridge
		return
	pending = -1
	var pourer: CartridgeSlot = _pourer()
	if brings_time.is_valid():
		pourer.brings_song_params = brings_time.call(cartridge)
	var into_track: int = _into_track()
	# Its tracks are on their way in another handover (the rack's next
	# section): it goes in once that has landed.
	if pourer.tracks_for(cartridge, into_track).any(music.is_handing_over):
		_queued = cartridge
		return
	pending = pourer.pour_on_bar(cartridge, into_track)
	# The song's values it would bring are on their way in another handover
	# (two drum cartridges at once into a silent stage): its notes go in.
	if pending < 0 and pourer.brings_song_params:
		pourer.brings_song_params = false
		pending = pourer.pour_on_bar(cartridge, into_track)
	_pouring = cartridge if pending >= 0 else null


func _on_handed_over(id: int, bar: int) -> void:
	if pending < 0 and _queued != null:
		_pour(_queued)
		return
	if id != pending:
		return
	pending = -1
	poured_at = Time.get_ticks_msec()
	var cartridge: Cartridge = _pouring
	_pouring = null
	if _queued != null:
		_pour(_queued)
		return
	if cartridge != null:
		poured.emit(cartridge, bar)


## What pours into and captures from the slot's song player, for its set.
func _pourer() -> CartridgeSlot:
	return CartridgeSlot.new(music, into_set)


## The synth track a synth cartridge goes into or is written from (-1 for
## the track of its own kind); a drum cartridge goes into the drums.
func _into_track(kind: StringName = &"") -> int:
	if kind == Cartridge.DRUMS or not into.is_valid():
		return -1
	return into.call()


## Spat out: back the way it came, up, turning.
func _spit(thing: CartridgeThing) -> void:
	thing.refused_by = self
	refused_at = Time.get_ticks_msec()
	_shake = 1.0
	var out: Vector3 = _back * SPIT_BACK + Vector3.UP * SPIT_UP
	thing.let_go(out, Vector3(randf_range(-6.0, 6.0), randf_range(-3.0, 3.0), 0.0))
	refused.emit(thing)


## Knocked out by another, or ejected: up and out over the player's side.
func _knock_out(thing: CartridgeThing) -> void:
	if thing == docked:
		docked = null
	thing.slot = null
	var out: Vector3 = global_transform.basis.z.normalized() * 1.2 + Vector3.UP * KNOCK_UP
	thing.let_go(out, Vector3(-5.0, 0.0, 1.5))
	came_out.emit(thing)


func _writes_kind() -> StringName:
	if writes_as.is_valid():
		return writes_as.call()
	if takes.size() == 1:
		return takes[0]
	return &""


# --- how it looks ---


func _caption() -> String:
	if takes.is_empty():
		return "CARTRIDGE"
	if takes.size() > 1:
		return "ANY PART" if not Cartridge.DRUMS in takes else "CARTRIDGE"
	return "DRUMS" if takes[0] == Cartridge.DRUMS else String(takes[0]).to_upper()


## The colour its mouth is lit in: its own (`tint`), the colour of the one
## lane it takes, or warm white for several.
func color() -> Color:
	if tint.a > 0.0:
		return tint
	if takes.size() == 1:
		return CartridgeKinds.color_of(takes[0])
	return ANY


func _build() -> void:
	_housing = Node3D.new()
	add_child(_housing)
	var outer: Vector3 = Vector3(_size.x + WALL * 2.0, DEPTH, _size.z + WALL * 2.0 + DECK)
	var body: MeshInstance3D = Shapes.box(outer, Shapes.paint(GearLook.CHASSIS, 0.0, 0.45))
	body.position = Vector3(0.0, -DEPTH / 2.0, DECK / 2.0)
	_housing.add_child(body)
	var hole: MeshInstance3D = Shapes.box(
		Vector3(_size.x, 0.004, _size.z), Shapes.paint(Color(0.0, 0.0, 0.0), 0.0, 1.0)
	)
	hole.position.y = 0.0015
	_housing.add_child(hole)
	_rim = GearLook.plastic(color(), 0.35)
	for side: int in 4:
		var along_x: bool = side < 2
		var length: float = (_size.x + RIM * 2.0) if along_x else _size.z
		var bar: Vector3 = Vector3(length, 0.008, RIM) if along_x else Vector3(RIM, 0.008, length)
		var piece: MeshInstance3D = Shapes.box(bar, _rim)
		var sign: float = -1.0 if side % 2 == 0 else 1.0
		if along_x:
			piece.position = Vector3(0.0, 0.004, sign * (_size.z / 2.0 + RIM / 2.0))
		else:
			piece.position = Vector3(sign * (_size.x / 2.0 + RIM / 2.0), 0.004, 0.0)
		_housing.add_child(piece)
	_light = GearLook.plastic(color(), 0.3)
	var lamp: MeshInstance3D = Shapes.sphere(0.011, _light)
	var deck: Vector3 = write_place()
	lamp.position = Vector3(_size.x / 2.0 - 0.005, 0.006, deck.z)
	_housing.add_child(lamp)
	# What it takes, printed on the flat beside the WRITE button, and on the
	# back for whoever stands on the other side.
	var words: Label3D = GearLook.print_on(caption, 0.015, GearLook.INK, HORIZONTAL_ALIGNMENT_LEFT)
	words.position = Vector3(
		deck.x + Instrument.WRITE_SIZE.x / 2.0 + 0.012, GearLook.PRINT_LIFT, deck.z
	)
	_housing.add_child(words)
	var back: Label3D = GearLook.print_on(caption, 0.024, GearLook.INK)
	back.rotation = Vector3(0.0, PI, 0.0)
	back.double_sided = false
	back.position = Vector3(0.0, -DEPTH * 0.45, -_size.z / 2.0 - WALL - 0.002)
	_housing.add_child(back)


func _light_up() -> void:
	var now: int = Time.get_ticks_msec()
	var tint: Color = color()
	var glow: float = 0.7
	var breath: float = 0.5 + 0.5 * sin(now / 140.0)
	if now - refused_at < 600:
		var on: bool = ((now - refused_at) / 100) % 2 == 0
		tint = RED
		glow = 3.0 if on else 0.2
	elif docked != null and docked.is_blank():
		tint = Color.WHITE
		glow = 0.9 + 0.8 * breath
	elif is_pouring():
		glow = 1.0 + 2.2 * (0.5 + 0.5 * sin(now / 45.0))
	elif docked != null:
		glow = 1.6
	elif beckoning:
		glow = 0.8 + 2.4 * breath
	var since: float = (now - maxi(poured_at, went_in_at)) / 1000.0
	if since < 0.5:
		tint = tint.lerp(Color.WHITE, 1.0 - since * 2.0)
		glow += 4.0 * (1.0 - since * 2.0)
	GearLook.light(_rim, tint, glow)
	GearLook.light(_light, tint, glow * 0.8)
	if write_button != null:
		var blank: bool = docked != null and docked.is_blank()
		# A written one in it can be saved: lit, but not calling.
		var glow_write: float = 0.45 if docked != null and music != null else 0.12
		write_button.light(Gear.RECORD, 0.9 + 1.6 * breath if blank else glow_write)


## Whether a cartridge this remembers is still in the room. (A `Variant`: a
## freed one may not be passed as a `CartridgeThing`.)
func _valid(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as CartridgeThing).is_inside_tree()
