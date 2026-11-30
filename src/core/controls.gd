extends Node
## Autoload. Defines every input action in code, so the bindings live in one
## reviewable place instead of in project.godot.

const MOVE_FORWARD: StringName = &"move_forward"
const MOVE_BACK: StringName = &"move_back"
const MOVE_LEFT: StringName = &"move_left"
const MOVE_RIGHT: StringName = &"move_right"
const JUMP: StringName = &"jump"
const INTERACT: StringName = &"interact"
const CANCEL: StringName = &"cancel"
const PLAY_TOGGLE: StringName = &"play_toggle"
const FX_HOLD: StringName = &"fx_hold"
const TRACK_PREV: StringName = &"track_prev"
const TRACK_NEXT: StringName = &"track_next"
const FILTER_DOWN: StringName = &"filter_down"
const FILTER_UP: StringName = &"filter_up"
const RECORD: StringName = &"record"
## The computer keyboard as a piano, on or off.
const KEYS_TOGGLE: StringName = &"keys_toggle"
## The groovebox's pad matrix, out or folded away.
const PADS_TOGGLE: StringName = &"pads_toggle"
const OCTAVE_DOWN: StringName = &"octave_down"
const OCTAVE_UP: StringName = &"octave_up"
const ROW_DOWN: StringName = &"row_down"
const ROW_UP: StringName = &"row_up"
const BAR_PREV: StringName = &"bar_prev"
const BAR_NEXT: StringName = &"bar_next"
const VELOCITY_DOWN: StringName = &"velocity_down"
const VELOCITY_UP: StringName = &"velocity_up"
## At an instrument in the room (`Instrument`): look up at the room and back.
const GEAR_VIEW: StringName = &"gear_view"
## At the synth keyboard: the chord helper, writing by steps, the sound, the
## page of knobs.
const CHORD_NEXT: StringName = &"chord_next"
const STEP_WRITE: StringName = &"step_write"
const STEP_PREV: StringName = &"step_prev"
const STEP_NEXT: StringName = &"step_next"
const ERASE: StringName = &"erase"
const SOUND_PREV: StringName = &"sound_prev"
const SOUND_NEXT: StringName = &"sound_next"
const PAGE_PREV: StringName = &"page_prev"
const PAGE_NEXT: StringName = &"page_next"
## At a synthesizer: its piano roll up, and down again (iteration 15,
## package C).
const PIANO_ROLL: StringName = &"piano_roll"
## At a synthesizer: the same big screen on its SOUNDS page (browsing and
## taking sounds) and on its SHAPE page (every knob of the sound, as a
## synthesizer lays them out), and down again (iteration 15, package D).
const SOUNDS_PAGE: StringName = &"sounds_page"
const SHAPE_PAGE: StringName = &"shape_page"
## At the drum machine: hold a voice as a roll and how fast it rolls, hold the
## fill, mute and solo the chosen voice, let the pads follow the song.
const ROLL_LATCH: StringName = &"roll_latch"
const ROLL_SLOWER: StringName = &"roll_slower"
const ROLL_FASTER: StringName = &"roll_faster"
const FILL_HOLD: StringName = &"fill_hold"
const VOICE_MUTE: StringName = &"voice_mute"
const VOICE_SOLO: StringName = &"voice_solo"
const FOLLOW_TOGGLE: StringName = &"follow_toggle"
## What its pads show of every hit: velocity, chance, repeat, nudge, and
## (iteration 16, package D) its tune.
const HIT_MODES: Array[StringName] = [
	&"hit_velocity", &"hit_chance", &"hit_repeat", &"hit_nudge", &"hit_tune"
]
## At any instrument: the red button that wipes the notes of that
## instrument, LENGTH, and (while LENGTH is lit) how many bars the pattern
## gets.
const WIPE: StringName = &"wipe"
const LENGTH_TOGGLE: StringName = &"length_toggle"
## One to eight bars, on the number keys 1 to 8 (iteration 15, package A).
const BAR_COUNTS: Array[StringName] = [
	&"bars_1", &"bars_2", &"bars_3", &"bars_4", &"bars_5", &"bars_6", &"bars_7", &"bars_8"
]
## On foot: grab what is in reach (and, holding it, lower and lift it), and
## let go of it (a tap drops or puts down, held it winds up a throw or a
## kick). See `Grabber`.
const GRAB: StringName = &"grab"
const LET_GO: StringName = &"let_go"
## On foot, the sandbox: another random thing, the next gravity, everything
## back where it started. See `Sandbox`.
const NEW_THING: StringName = &"new_thing"
const GRAVITY_NEXT: StringName = &"gravity_next"
const PUT_BACK: StringName = &"put_back"
## On foot, the sandbox too: the low-gravity moment, on and off (`Liftoff`),
## and the next song in the folder of songs.
const LIFT_OFF: StringName = &"lift_off"
const NEXT_SONG: StringName = &"next_song"
## On foot: switch the stage's side heard, on the next bar line (iteration
## 7, package J; for now, until the party's laptop has it as package K's
## DAW).
const SWITCH_SIDES: StringName = &"switch_sides"
## Anywhere (on foot, seated, at any instrument): the list of songs over the
## game, to load one into the party (`SongPicker`).
const SONG_LIST: StringName = &"song_list"
## Anywhere: a guided recipe put away and brought back (F3), reading on past
## what its sidekick is saying (F2: it never moves a recipe on), and its loop
## put back as built once the last step is done (F4). See `Guides`.
const GUIDE_AWAY: StringName = &"guide_away"
const GUIDE_OK: StringName = &"guide_ok"
const GUIDE_BACK: StringName = &"guide_back"
## On foot, the sandbox too: another random guest, and the held effect and
## the master filter closing, each for as long as its key is held, from
## anywhere in the room.
const NEW_ALIEN: StringName = &"new_alien"
## On foot, the sandbox too: a few random found cartridges drop in front of
## the player (see `Cartridges`).
const NEW_CARTRIDGES: StringName = &"new_cartridges"
## On foot, the sandbox too: the hall's dimmer a step down and a step up
## (`ClubLook`).
const LIGHTS_DOWN: StringName = &"lights_down"
const LIGHTS_UP: StringName = &"lights_up"
## Anywhere: everything drawn over the picture (the hints, the boxes, the
## frame rate) hidden, and shown again (`Hud`).
const HIDE_UI: StringName = &"hide_ui"
## On foot: the god mode panel, opened and closed (`GodMode`).
const GOD_MODE: StringName = &"god_mode"
const FX_ON_FOOT: StringName = &"fx_on_foot"
const FILTER_ON_FOOT: StringName = &"filter_on_foot"
## The laptop's whole-song effects, held: the number keys, then 0 and minus,
## at the laptop and on foot alike (see `Deck`). In the order of `Deck.IDS`.
const DECK: Array[StringName] = [
	&"deck_lows",
	&"deck_highs",
	&"deck_filter",
	&"deck_crush",
	&"deck_glitch",
	&"deck_gate",
	&"deck_echo",
	&"deck_freeze",
	&"deck_slow",
	&"deck_stop",
	&"deck_rewind"
]
## One action per track, in track order: the number keys, then 0, minus and
## equals (twelve since iteration 16's package D gave the drums a second
## cymbal).
const TRACKS: Array[StringName] = [
	&"track_1",
	&"track_2",
	&"track_3",
	&"track_4",
	&"track_5",
	&"track_6",
	&"track_7",
	&"track_8",
	&"track_9",
	&"track_10",
	&"track_11",
	&"track_12"
]
const TRACK_KEYS: Array[Key] = [
	KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_MINUS, KEY_EQUAL
]
## Actions that go on happening while their key is held down.
const REPEATING: Array[StringName] = [
	ROW_DOWN, ROW_UP, OCTAVE_DOWN, OCTAVE_UP, STEP_PREV, STEP_NEXT
]


func _enter_tree() -> void:
	_bind(MOVE_FORWARD, [KEY_W, KEY_UP])
	_bind(MOVE_BACK, [KEY_S, KEY_DOWN])
	_bind(MOVE_LEFT, [KEY_A, KEY_LEFT])
	_bind(MOVE_RIGHT, [KEY_D, KEY_RIGHT])
	_bind(JUMP, [KEY_SPACE])
	_bind(INTERACT, [KEY_E])
	_bind(CANCEL, [KEY_ESCAPE])
	_bind(PLAY_TOGGLE, [KEY_SPACE])
	# While the keyboard is a piano (`LiveKeys`) the letters A to K and the row
	# above them are notes, so what must work then has a key elsewhere: the
	# effect is on B as well as F, and Esc gets up as well as E.
	_bind(FX_HOLD, [KEY_F, KEY_B])
	_bind(TRACK_PREV, [KEY_Q])
	_bind(TRACK_NEXT, [KEY_TAB])
	_bind(FILTER_DOWN, [KEY_COMMA])
	_bind(FILTER_UP, [KEY_PERIOD])
	_bind(RECORD, [KEY_R])
	_bind(KEYS_TOGGLE, [KEY_M])
	_bind(PADS_TOGGLE, [KEY_ENTER, KEY_KP_ENTER])
	# Z and X are the octave keys of Ableton's computer keyboard, C and V its
	# velocity keys.
	_bind(OCTAVE_DOWN, [KEY_Z])
	_bind(OCTAVE_UP, [KEY_X])
	_bind(ROW_DOWN, [KEY_DOWN])
	_bind(ROW_UP, [KEY_UP])
	_bind(BAR_PREV, [KEY_LEFT])
	_bind(BAR_NEXT, [KEY_RIGHT])
	_bind(VELOCITY_DOWN, [KEY_C])
	_bind(VELOCITY_UP, [KEY_V])
	# At an instrument the letters are notes too (see `SynthKeyboard`), so
	# everything else it needs is on keys around them.
	_bind(GEAR_VIEW, [KEY_TAB])
	_bind(CHORD_NEXT, [KEY_Q])
	_bind(STEP_WRITE, [KEY_ENTER, KEY_KP_ENTER])
	_bind(STEP_PREV, [KEY_LEFT])
	_bind(STEP_NEXT, [KEY_RIGHT])
	_bind(ERASE, [KEY_BACKSPACE, KEY_DELETE])
	_bind(SOUND_PREV, [KEY_BRACKETLEFT])
	_bind(SOUND_NEXT, [KEY_BRACKETRIGHT])
	_bind(PAGE_PREV, [KEY_COMMA])
	_bind(PAGE_NEXT, [KEY_PERIOD])
	# N: no note of the computer keyboard's piano (Ableton's has none on it).
	_bind(PIANO_ROLL, [KEY_N])
	# M beside it, and I: no notes of the piano either.
	_bind(SOUNDS_PAGE, [KEY_M])
	_bind(SHAPE_PAGE, [KEY_I])
	# The drum machine plays its voices from A to K, so its other keys are
	# around those too.
	_bind(ROLL_LATCH, [KEY_Q])
	_bind(ROLL_SLOWER, [KEY_Z])
	_bind(ROLL_FASTER, [KEY_X])
	_bind(FILL_HOLD, [KEY_ENTER, KEY_KP_ENTER])
	_bind(VOICE_MUTE, [KEY_M])
	_bind(VOICE_SOLO, [KEY_N])
	_bind(FOLLOW_TOGGLE, [KEY_P])
	# On foot the mouse looks around, so its buttons are the hands, as in Big
	# Walk; F and R do the same beside WASD. T, G and H are bound nowhere else.
	_bind(GRAB, [KEY_F], [MOUSE_BUTTON_LEFT])
	_bind(LET_GO, [KEY_R], [MOUSE_BUTTON_RIGHT])
	_bind(NEW_THING, [KEY_T])
	_bind(GRAVITY_NEXT, [KEY_G])
	_bind(PUT_BACK, [KEY_H])
	# L and N are an instrument's keys only at that instrument.
	_bind(LIFT_OFF, [KEY_L])
	_bind(NEXT_SONG, [KEY_N])
	# X: on foot nothing else has it (at an instrument it is an octave up,
	# and the instrument sees keys first).
	_bind(SWITCH_SIDES, [KEY_X])
	# The key left of 1 (backquote on most keyboards): no instrument, the
	# booth, the sandbox nor the laptop's number row uses it.
	_bind(SONG_LIST, [KEY_QUOTELEFT])
	# Function keys: at an instrument every letter, digit and bracket is taken
	# by something, and the sidekick has to be answered there too. (F1 hides
	# everything drawn over the picture, the sidekick's box with it.)
	_bind(GUIDE_OK, [KEY_F2])
	_bind(GUIDE_AWAY, [KEY_F3])
	_bind(GUIDE_BACK, [KEY_F4])
	# Y beside T: a guest beside a thing. Q and Z are under the left hand on
	# WASD; at the gear they are other things (the panel's track, the
	# keyboard's chords and octave, the drum machine's roll), and on foot
	# nothing.
	_bind(NEW_ALIEN, [KEY_Y])
	# The square brackets: at an instrument they are the sound before and
	# the next (and the instrument sees keys first), on foot nothing else.
	_bind(LIGHTS_DOWN, [KEY_BRACKETLEFT])
	_bind(LIGHTS_UP, [KEY_BRACKETRIGHT])
	# C for cartridges: on foot nothing else has it (at an instrument it is
	# velocity, and the instrument sees keys first).
	_bind(NEW_CARTRIDGES, [KEY_C])
	_bind(FX_ON_FOOT, [KEY_Q])
	_bind(FILTER_ON_FOOT, [KEY_Z])
	# A function key: no instrument, name being typed or note uses one, so it
	# works on foot and at any gear.
	_bind(HIDE_UI, [KEY_F1])
	# Tab, beside WASD: on foot nothing else has it. At an instrument it is
	# the instrument's (its view, the next track), and the panel stays shut.
	_bind(GOD_MODE, [KEY_TAB])
	for index: int in TRACKS.size():
		_bind(TRACKS[index], [TRACK_KEYS[index]])
	# The number row holds the laptop's effects: at the laptop, and on foot,
	# where nothing else uses it. Seated anywhere else they are tracks.
	for index: int in DECK.size():
		_bind(DECK[index], [TRACK_KEYS[index]])
	for index: int in HIT_MODES.size():
		_bind(HIT_MODES[index], [TRACK_KEYS[index]])
	# Keys that neither instrument plays or uses: a note or a voice must
	# never be next to wiping an instrument.
	_bind(WIPE, [KEY_0])
	_bind(LENGTH_TOGGLE, [KEY_B])
	for index: int in BAR_COUNTS.size():
		_bind(BAR_COUNTS[index], [TRACK_KEYS[index]])


func _bind(action: StringName, keys: Array[Key], buttons: Array[MouseButton] = []) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	for key: Key in keys:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button: MouseButton in buttons:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = button
		InputMap.action_add_event(action, click)
