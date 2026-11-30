class_name DrumMachine
extends Instrument
## The drum machine: an instrument on a table in the room that writes and
## plays the song's drum tracks, whichever tracks the song says are drums.
##
## Its heart is a grid: a row for each voice, sixteen pads a row, a pad a
## step. A press puts a hit or takes it away; a drag up or down, or the
## wheel, makes it louder or softer. Four buttons turn the pads into a view
## of one thing every hit has (velocity, chance, repeat, nudge), which is
## then set on the pads themselves: a press steps it, a drag or the wheel
## turns it. Beside each row are a pad that plays the voice (and rolls it
## while ROLL is on), its mute and its solo. Knobs shape the chosen voice
## and its feel, flip the kit, and set tempo, swing, the roll's rate and the
## fill's length. LENGTH and a bar button set how many bars the pattern has
## (`BarPager`), and a red button takes every hit of every voice away
## (`WipeButton`).
##
## This class is what the parts and the keys do. What the pointer does to
## the step pads is `StepHand`, the object is `DrumBody`, its lights
## `DrumLights`, the screen `DrumScreen`, changing a hit `BeatWriter`, the
## voice knobs `DrumKnobs`. Everything that plays or edits goes through its
## song player (`music`: `Music` in the party, the studio's in the studio);
## the machine keeps only what it is showing.
##
## Docs: "How the drum machine works" in docs/specs/03-gear-in-the-world.md.

const NAME: String = "drums"
## `mode` while the pads show hits, not one thing about them.
const HITS: int = -1
## `selected` while no hit is chosen.
const NO_HIT: Vector2i = Vector2i(-1, -1)
## The kinds of part: see `DrumBody` for where they are.
const STEP: StringName = &"step"
const VOICE: StringName = &"voice"
const MUTE: StringName = &"mute"
const SOLO: StringName = &"solo"
const BAR: StringName = &"bar"
const MODE: StringName = &"mode"
const PAGE: StringName = &"page"
## How long CLEAR waits for the second press.
const CONFIRM_MSEC: int = 2500
## What the screen asks while the red button is armed.
const WIPE_QUESTION: String = "WIPE EVERY DRUM HIT?"
## The button or knob each key of the computer keyboard stands for, by its
## action: a finger goes to it when the key is pressed.
const KEY_PARTS: Dictionary[StringName, String] = {
	Controls.PLAY_TOGGLE: "play",
	Controls.RECORD: "record",
	Controls.ROLL_LATCH: "roll",
	Controls.ROLL_SLOWER: "rate",
	Controls.ROLL_FASTER: "rate",
	Controls.FOLLOW_TOGGLE: "follow",
	Controls.LENGTH_TOGGLE: "length",
	Controls.ERASE: "clear",
	Controls.PAGE_PREV: "page:-1",
	Controls.PAGE_NEXT: "page:1",
}
## How hard new hits are, from softest to hardest: what C and V step through.
const STAMPS: Array[int] = [BeatWriter.GHOST, BeatWriter.PLAIN, BeatWriter.ACCENT]
## How tall its name is printed on its table (`title`), in metres.
const TITLE_HIGH: float = 0.03

## The chosen voice, counted from the kick: the one the voice knobs turn.
var voice: int = 0
## What the pads show: `HITS`, or one `BeatWriter.Field`.
var mode: int = HITS
## The hit that was last put or changed, as (track, step): the one the screen
## shows while the hand is on nothing else.
var selected: Vector2i = NO_HIT
## Whether a held voice rolls.
var roll: bool = false
var pager: BarPager
var writer: BeatWriter
var knobs: DrumKnobs
## What is held down right now, by the pointer or the computer keyboard.
var live: LiveKeys
## What the pointer does to the step pads.
var step_hand: StepHand
var body: DrumBody
var screen: DrumScreen

## The set of drum tracks it plays (`Track.set_index`).
var drum_set: int = 0
## What it is called when there are more than one where it stands (the
## studio's DRUM MACHINE 2, iteration 18's package C): printed on its table
## in front of the deck, and said wherever it is named (`GearPlug.title`,
## its prompt, its jack). Empty: the drum machine.
var title: String = "":
	set(to):
		title = to
		_print_title()
## Played live only, on the stage: REC does nothing.
var live_only: bool = false
## How hard a new hit is unless Shift or Ctrl says otherwise.
var _stamp: int = BeatWriter.PLAIN
## A key that shows one thing on the pads while it is held: which thing,
## what the pads showed before, when it went down, and whether anything was
## changed meanwhile. A short tap of the key switches the view for good.
var _mode_key: int = HITS
var _mode_before: int = HITS
var _mode_key_at: int = 0
var _mode_edits: int = 0
## The voices being rolled, by what holds them.
var _rolls: Dictionary[Variant, int] = {}
var _armed_until: int = 0
var _own_kit: String = ""
var _kits: Array[Kit] = []
## What each input action does when its key goes down.
var _actions: Dictionary[StringName, Callable] = {}


## `plays` is the song player it plays: `Music` if none is given. `of_set`
## is the set of drum tracks it plays (`Track.set_index`: 0 the song's own,
## the others the stage's other drum machines'), and its slot pours into
## them; `slotted` false is no slot at all.
func _init(plays: SongPlayer = null, of_set: int = 0, slotted: bool = true) -> void:
	super(plays)
	drum_set = of_set
	pager = BarPager.new(music)
	pager.tracks = tracks
	writer = BeatWriter.new(music)
	knobs = DrumKnobs.new(music)
	live = LiveKeys.new(music)
	gear_name = NAME
	reach = 2.5
	var edge: float = DrumBody.TABLE.z / 2.0
	stand_at = Vector3(0.0, 0.0, edge + 0.36)
	exit_at = Vector3(0.0, 0.0, edge + 0.85)
	close_view = View.new(
		Vector3(0.0, DrumBody.DECK_Y + 1.12, 0.66),
		DrumBody.on_deck(Vector2(0.0, -DrumBody.DEPTH * 0.53)),
		46.0,
		1.0
	)
	room_view = View.new(
		Vector3(0.0, DrumBody.DECK_Y + 0.98, edge + 0.52),
		Vector3(0.0, DrumBody.DECK_Y - 0.42, -2.6),
		72.0,
		0.0
	)
	_kits = Kit.library()
	step_hand = StepHand.new(self)
	screen = DrumScreen.new(self)
	body = DrumBody.new(self, screen)
	add_child(body)
	face = _face()
	close_view = face.view
	_build_dials()
	var rest: float = DrumBody.TABLE_TOP + 0.015
	var front: float = DrumBody.NEAR + 0.035
	hands = GearHands.new(Vector3(-0.5, rest, front), Vector3(0.5, rest, front))
	hands.visible = false
	add_child(hands)
	_build_actions()
	if slotted:
		var made: GearSlot = GearSlot.new([Cartridge.DRUMS])
		made.into_set = drum_set
		add_slot(made, self, DrumBody.SLOT_AT, body, DrumBody.SLOT_LEAN)


func _ready() -> void:
	music.song_loaded.connect(_on_song_loaded)


func _process(_delta: float) -> void:
	# The page holds still under the pointer, though it follows the song.
	pager.frozen = _is_step(hovered) or _is_step(active)
	if selected != NO_HIT and writer.hit(selected.x, selected.y) == null:
		selected = NO_HIT


# --- for the rest of the game, the screen, tests and the screenshot tool ---


func prompt() -> String:
	if not title.is_empty():
		return "E  play %s" % title
	if drum_set > 0:
		return "E  play drum machine %d" % (drum_set + 1)
	return "E  play the drum machine"


func hint() -> String:
	if slot != null and slot.naming:
		return GearSlot.NAMING_HINT
	if looking_at_room:
		return (
			"A-L  play      Enter  fill      Tab  back to the pads      right mouse  look"
			+ "      E  leave"
		)
	if pager.sets_length:
		return "a BAR  every drum that long      a pad  that drum loops to there      E  leave"
	if mode != HITS:
		return (
			"click a hit  step its %s      drag, wheel  set it      %d  back to hits      E  leave"
			% [BeatWriter.NAMES[mode].to_lower(), mode + 1]
		)
	return (
		"click  hit on, off      drag, wheel  louder, softer      Shift  accent      Ctrl  ghost"
		+ "      A-L  play      Enter  fill      Tab  look up      E  leave"
	)


## The indices of the song's drum tracks, in the song's order: voice 0 is the
## first of them.
func tracks() -> Array[int]:
	return music.song.drum_tracks(drum_set)


## The red button empties every voice.
func wipes() -> Array[int]:
	return tracks()


func wipe_question() -> String:
	return WIPE_QUESTION


## The track of the chosen voice, as an index into the song's tracks.
func track() -> int:
	var found: Array[int] = tracks()
	return found[clampi(voice, 0, found.size() - 1)]


func choose_voice(index: int) -> void:
	voice = clampi(index, 0, mini(tracks().size(), DrumBody.VOICES) - 1)


## Show one thing about every hit on the pads, or (asked for again, or with
## `HITS`) the hits themselves.
func show_mode(wanted: int) -> void:
	mode = HITS if wanted == mode else wanted


## How hard a hit put or played right now is: an accent with Shift held or
## ACCENT lit, a ghost with Ctrl or GHOST.
func stamp() -> int:
	if shift:
		return BeatWriter.ACCENT
	return BeatWriter.GHOST if ctrl else _stamp


## The hit the screen is about, as (track, step): the one under the pointer
## or a held pad, or, while the hand is on nothing at all, the one that was
## last put or changed. `NO_HIT` if there is none, or the hand is on
## something else.
func shown_hit() -> Vector2i:
	var on: GearPart = active if active != null else hovered
	if on == null:
		return selected
	if _is_step(on) and writer.hit(_track_of(on), _step_of(on)) != null:
		return place_of(on)
	return NO_HIT


## The track and the step of the pattern a step pad stands for right now.
func place_of(pad: GearPart) -> Vector2i:
	return Vector2i(_track_of(pad), _step_of(pad))


## Whether a voice is being played by hand right now.
func is_playing_voice(index: int) -> bool:
	var found: Array[int] = tracks()
	if index >= found.size():
		return false
	return live.is_holding(found[index], Note.DRUM_PITCH) or found[index] in _rolls.values()


func is_rolling() -> bool:
	return not _rolls.is_empty()


## Whether CLEAR is waiting for its second press.
func is_armed() -> bool:
	return Time.get_ticks_msec() < _armed_until


## Whether what is played on its voices is written: its own REC is on (or
## the song player's REC for every track).
func is_recording() -> bool:
	return tracks().any(music.records)


## The kit it last had put on: the song's (`Song.kit`) for the song's own
## drums, its own for the stage's second drum machine.
func kit_name() -> String:
	return music.song.kit if drum_set == 0 else _own_kit


## The names of the kits there are.
func kit_names() -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	for kit: Kit in _kits:
		names.append(kit.name)
	return names


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.id != "clear":
		_armed_until = 0
	match pressed.kind:
		STEP:
			if _is_step(pressed) and pager.sets_length:
				_loop_to(pressed)
			elif _is_step(pressed):
				step_hand.press(pressed)
		VOICE:
			_play(POINTER, pressed.index)
		MUTE:
			_toggle_mute(pressed.index)
		SOLO:
			_toggle_solo(pressed.index)
		BAR:
			pager.press(pressed.index)
		MODE:
			show_mode(pressed.index)
		PAGE:
			knobs.turn(track(), pressed.index)
	match pressed.id:
		"play":
			music.set_playing(not music.playing)
		"record":
			_toggle_record()
		"clear":
			_clear()
		"follow":
			pager.follow = not pager.follow
		BarPager.LENGTH_ID:
			pager.toggle_length()
		"ghost":
			_stamp = BeatWriter.PLAIN if _stamp == BeatWriter.GHOST else BeatWriter.GHOST
		"accent":
			_stamp = BeatWriter.PLAIN if _stamp == BeatWriter.ACCENT else BeatWriter.ACCENT
		"roll":
			_toggle_roll()
		"fill":
			music.set_fill(true)
	var button: GearButton = pressed as GearButton
	if button != null and pressed.kind == PAGE:
		button.flash(0.6)


func _release(released: GearPart) -> void:
	match released.kind:
		STEP:
			step_hand.release()
		VOICE:
			_stop(POINTER)
	if released.id == "fill":
		music.set_fill(false)


## For the line under the hint: what its screen says of the part under the
## pointer, its two lines as one (`DrumScreen.focus_lines`: a hit's place and
## values, a knob's name and value); the red button, MUTE, SOLO and WRITE as
## every instrument says them.
func _names(on: GearPart) -> String:
	if on in [wipe, write_button] or (mix != null and on in [mix.mute, mix.solo]):
		return super(on)
	var said: String = "  ".join(screen.focus_lines()).strip_edges()
	# A knob moving by itself, or recorded (iteration 16, package E).
	if on is GearKnob and not said.is_empty():
		said += GearKnob.moving_words((on as GearKnob).dial)
	return said if not said.is_empty() else super(on)


## Along a row, the pointer slides from step pad to step pad.
func _slides(from: GearPart, onto: GearPart) -> bool:
	return _is_step(from) and _is_step(onto) and step_hand.slides(from, onto)


func _drag(held: GearPart, by: Vector2, fine: bool) -> bool:
	return _is_step(held) and step_hand.drag(by, fine)


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if _is_step(over):
		step_hand.wheel(over, notches, fine)
	else:
		super(over, notches, fine)


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if key != null and _play_from_typing(key):
		return true
	# Shift and Ctrl are ACCENT and GHOST held down.
	if key != null and not key.echo and key.physical_keycode == KEY_SHIFT:
		_hold_while(KEY_SHIFT, key.pressed, "accent")
	elif key != null and not key.echo and key.physical_keycode == KEY_CTRL:
		_hold_while(KEY_CTRL, key.pressed, "ghost")
	# With LENGTH lit the number keys are bars, not what the pads show.
	if pager.length_key(event) or _held_keys(event):
		return true
	for action: StringName in _actions:
		if event.is_action_pressed(action, action in Controls.REPEATING):
			if action != Controls.ERASE:
				_armed_until = 0
			_actions[action].call()
			poke(part(_part_for(action)))
			return true
	return false


## The id of the part a key stands for right now, by its action, or "".
func _part_for(action: StringName) -> String:
	match action:
		Controls.VOICE_MUTE:
			return "mute:%d" % voice
		Controls.VOICE_SOLO:
			return "solo:%d" % voice
		Controls.BAR_PREV, Controls.BAR_NEXT:
			return "bar:%d" % pager.bar()
		Controls.VELOCITY_DOWN, Controls.VELOCITY_UP:
			if _stamp == BeatWriter.PLAIN:
				return ""
			return "accent" if _stamp == BeatWriter.ACCENT else "ghost"
	return KEY_PARTS.get(action, "")


## The keys that do something for as long as they are down: the fill, and
## the number keys that show one thing on the pads.
func _held_keys(event: InputEvent) -> bool:
	if event.is_action(Controls.FILL_HOLD) and not event.is_echo():
		music.set_fill(event.is_pressed())
		_hold_while(Controls.FILL_HOLD, event.is_pressed(), "fill")
		return true
	for index: int in Controls.HIT_MODES.size():
		if not event.is_action(Controls.HIT_MODES[index]) or event.is_echo():
			continue
		if event.is_pressed():
			_mode_key_down(index)
		else:
			_mode_key_up(index)
		_hold_while(Controls.HIT_MODES[index], event.is_pressed(), "mode:%d" % index)
		return true
	return false


## A key that is a button for as long as it is down: the button is down
## with it, with a finger on it.
func _hold_while(what: Variant, down: bool, id: String) -> void:
	if down:
		hold(what, [part(id)])
	else:
		let_go(what)


func _focus_changed() -> void:
	if focused:
		# The player may have saved a kit or a sound since.
		_kits = Kit.library()
		knobs.refresh()
	else:
		_let_go()


# --- the grid ---


## A number key goes down: the pads show its thing at once.
func _mode_key_down(index: int) -> void:
	_mode_key = index
	_mode_before = mode
	_mode_key_at = Time.get_ticks_msec()
	_mode_edits = step_hand.edits
	mode = index


## And comes up. After a tap the view stays (or, if it was showing already,
## goes back to the hits). After a hold, or if a hit was changed meanwhile,
## the pads show what they did before: the key was held like a function
## button.
func _mode_key_up(index: int) -> void:
	if _mode_key != index:
		return
	_mode_key = HITS
	var long: bool = Time.get_ticks_msec() - _mode_key_at >= StepHand.HOLD_MSEC
	var held: bool = long or step_hand.edits != _mode_edits
	if held:
		mode = _mode_before
	elif _mode_before == index:
		mode = HITS


## Whether a part is a step pad of a row that has a voice.
func _is_step(pad: GearPart) -> bool:
	return pad != null and pad.kind == STEP and pad.index < tracks().size()


func _track_of(pad: GearPart) -> int:
	var found: Array[int] = tracks()
	return found[mini(pad.index, found.size() - 1)]


func _step_of(pad: GearPart) -> int:
	return pager.first_step() + pad.second


# --- playing ---


## The computer keyboard plays the voices: A the first, K the eighth, harder
## with Shift held and softer with Ctrl. Returns true if the key is one of
## those, whether or not it played.
func _play_from_typing(key: InputEventKey) -> bool:
	var index: int = LiveKeys.DRUM_KEYS.find(key.physical_keycode)
	if index < 0 or key.alt_pressed or key.meta_pressed:
		return false
	if key.pressed and not key.echo and index < body.lives.size():
		_play(key.physical_keycode, index)
		hold(key.physical_keycode, [body.lives[index]])
	elif not key.pressed:
		_stop(key.physical_keycode)
		let_go(key.physical_keycode)
	return true


## A voice's pad goes down, under the pointer or a finger of the computer
## keyboard (`what` says which, so it can be let go again). With ROLL on it
## rolls until it comes up.
func _play(what: Variant, index: int) -> void:
	var found: Array[int] = tracks()
	if index >= found.size():
		return
	choose_voice(index)
	if not roll:
		live.start(what, found[index], Note.DRUM_PITCH, stamp())
	elif music.roll_on(found[index], stamp()):
		_rolls[what] = found[index]


func _stop(what: Variant) -> void:
	if _rolls.has(what):
		music.roll_off(_rolls[what])
		_rolls.erase(what)
	live.stop(what)


## ROLL: whether a held voice rolls. Whatever is being held changes over at
## once.
func _toggle_roll() -> void:
	roll = not roll
	for what: Variant in _rolls.keys():
		_stop(what)


func _let_go() -> void:
	for what: Variant in _rolls.keys():
		_stop(what)
	live.release_all()
	let_go_of_everything()
	music.set_fill(false)
	step_hand.let_go()
	_armed_until = 0
	pager.sets_length = false
	if _mode_key != HITS:
		mode = _mode_before
		_mode_key = HITS


# --- the buttons and the knobs ---


## LENGTH lit and a step pad pressed (iteration 16, package D): that drum
## alone loops from its first step up to and with this one, the others as
## they are. A loop that is not a whole number of bars runs free against the
## bar (`SongPlayer.track_step`): a clave every three sixteenths.
func _loop_to(pad: GearPart) -> void:
	var at: Vector2i = place_of(pad)
	pager.sets_length = false
	choose_voice(pad.index)
	music.set_track_length(at.x, at.y + 1)


## REC, its own nine drums' (`SongPlayer.arm`), but not on the stage:
## played live only there.
func _toggle_record() -> void:
	if not live_only:
		music.arm(
			tracks(), not tracks().all(func(track: int) -> bool: return music.armed.has(track))
		)


func _put_kit(kit: Kit) -> void:
	if music.apply_kit(kit, drum_set) and drum_set > 0:
		_own_kit = kit.name


func _build_actions() -> void:
	_actions = {
		Controls.PLAY_TOGGLE: func() -> void: music.set_playing(not music.playing),
		Controls.RECORD: _toggle_record,
		Controls.ROLL_LATCH: _toggle_roll,
		Controls.ROLL_SLOWER: _step_rate.bind(-1),
		Controls.ROLL_FASTER: _step_rate.bind(1),
		Controls.VELOCITY_DOWN: _step_stamp.bind(-1),
		Controls.VELOCITY_UP: _step_stamp.bind(1),
		Controls.ROW_UP: func() -> void: choose_voice(voice + 1),
		Controls.ROW_DOWN: func() -> void: choose_voice(voice - 1),
		Controls.BAR_PREV: pager.turn.bind(-1),
		Controls.BAR_NEXT: pager.turn.bind(1),
		Controls.FOLLOW_TOGGLE: func() -> void: pager.follow = not pager.follow,
		Controls.LENGTH_TOGGLE: pager.toggle_length,
		Controls.VOICE_MUTE: func() -> void: _toggle_mute(voice),
		Controls.VOICE_SOLO: func() -> void: _toggle_solo(voice),
		Controls.ERASE: _clear,
		Controls.SOUND_PREV: func() -> void: knobs.step_sound(track(), -1),
		Controls.SOUND_NEXT: func() -> void: knobs.step_sound(track(), 1),
		Controls.PAGE_PREV: func() -> void: knobs.turn(track(), -1),
		Controls.PAGE_NEXT: func() -> void: knobs.turn(track(), 1),
	}


## Its face, as the camera frames it (iteration 17, package C): square to the
## deck, its screen standing up 49 degrees from it (moved in on, the screen
## is square too); and its sections.
func _face() -> GearFace:
	var made: GearFace = GearFace.new(self, body.deck, [body])
	var glass: Array[Node] = body.find_children("*", "GearScreen", true, false)
	made.section("THE CARTRIDGE", ["write", GearFace.SLOT])
	made.section(
		"THE SCREEN", [GearFace.SCREEN], glass[0] as Node3D if not glass.is_empty() else null
	)
	made.section("THE DRUM'S KNOBS", ["knob:", "page:"])
	var whole: PackedStringArray = ["kit", "tempo", "swing", "rate", "fill_length", "wipe"]
	made.section("THE WHOLE KIT", whole + PackedStringArray(["all_mute", "all_solo"]))
	made.section("THE BEAT", ["step:", "voice:", "mute:", "solo:"])
	made.section("PADS SHOW", ["mode:"])
	var loop: PackedStringArray = ["play", "record", "clear", "bar:", BarPager.LENGTH_ID, "follow"]
	# The near row: the loop, how hard, the roll and the fill.
	return made.section("PLAYING", loop + PackedStringArray(["ghost", "accent", "roll", "fill"]))


## Its name printed on the table's near strip, in front of the deck (beside
## the body, not of it: the face is framed as it always was).
func _print_title() -> void:
	var old: Node = get_node_or_null(^"Title")
	if old != null:
		remove_child(old)
		old.queue_free()
	if title.is_empty():
		return
	var ink: Color = music.song.tracks[tracks()[0]].color.lerp(Color.WHITE, 0.25)
	var words: Label3D = GearLook.print_on(title, TITLE_HIGH, ink)
	words.name = "Title"
	words.position += Vector3(
		0.0, DrumBody.TABLE_TOP, (DrumBody.NEAR + DrumBody.TABLE.z / 2.0) / 2.0
	)
	add_child(words)


## The knobs of the whole machine: the kit, tempo and swing, how fast a roll
## is and how long a fill.
func _build_dials() -> void:
	var kit: PickDial = PickDial.new(
		"Kit",
		kit_names,
		func() -> int: return kit_names().find(kit_name()),
		func(picked: int) -> void: _put_kit(_kits[picked])
	)
	(part("kit") as GearKnob).dial = kit
	var whole: Dictionary[String, String] = {
		"tempo": "tempo", "swing": "swing", "rate": "roll_rate", "fill_length": "fill_length"
	}
	for id: String in whole:
		var knob: GearKnob = part(id) as GearKnob
		knob.dial = ParamDial.new(music.param_info(whole[id]), SongPlayer.GLOBAL, music)
		knob.tint = Gear.ACCENT
	(part("kit") as GearKnob).tint = Gear.WARN


func _toggle_mute(index: int) -> void:
	var found: Array[int] = tracks()
	if index < found.size():
		music.set_mute(found[index], not music.is_muted(found[index]))


func _toggle_solo(index: int) -> void:
	var found: Array[int] = tracks()
	if index < found.size():
		music.set_solo(found[index], not music.is_solo(found[index]))


func _step_rate(by: int) -> void:
	music.set_param("roll_rate", music.get_param("roll_rate") + by)


## Softer or harder: ghost, plain, accent.
func _step_stamp(by: int) -> void:
	_stamp = STAMPS[clampi(STAMPS.find(_stamp) + by, 0, STAMPS.size() - 1)]


## CLEAR: take every hit of the chosen voice away, on a second press.
func _clear() -> void:
	if is_armed():
		_armed_until = 0
		writer.clear(track())
		selected = NO_HIT
	else:
		_armed_until = Time.get_ticks_msec() + CONFIRM_MSEC


func _wiped() -> void:
	selected = NO_HIT
	step_hand.let_go()


func _on_song_loaded() -> void:
	_let_go()
	selected = NO_HIT
	choose_voice(voice)
	pager.follow = true
