class_name MasterBox
extends Instrument
## The studio's master (iteration 14, package A): a box of its own on a low
## table in front of the sofa, worked sitting on the sofa, in the sweet spot
## between the two monitors. Everything the studio's song is made of goes
## through it before it reaches the ears: the filter, the echo, the reverb,
## the tape and the volume, the engine's master, as the booth's flat panel
## has them for the party's song. It is sound only: nothing in the room
## follows it.
##
## On the box, from the back:
## - the readout (the starting point the master is, or YOUR OWN, and what is
##   being turned) and a VU meter, on a bridge leaning towards the player;
## - thirteen knobs: FILTER (CUTOFF, RESO), ECHO (TIME, REPEATS), REVERB
##   (SIZE, DARK, LEVEL), TAPE (WOW, FLUTTER, DRIVE, HISS, CRACKLE) and
##   VOLUME; each turns that engine parameter of the studio's song
##   (`ParamDial`), saved with the song and loaded with it;
## - PLAY, the eight STARTING POINTS (PLAIN and a genre's master each,
##   `MasterBook`: one press sets every knob but the volume) and BYPASS
##   (held: the song heard through a plain master, to compare; nothing is
##   changed).
##
## Keys: 1 to 8 the starting points, B held is BYPASS, Space plays, Tab looks
## out through the glass, E or Esc leaves.
##
## The object is `MasterBody`. It plays the song player it was made with
## (`music`: the studio's). Docs: "As built by package A" in
## docs/specs/18-from-a-loop-to-a-song.md.

const NAME: String = "master"
## The kinds of part: a starting point (`start:3`), and the buttons.
const START: StringName = &"start"
const PLAY_ID: String = "play"
const BYPASS_ID: String = "bypass"
## Its own REC (iteration 16, package E): the master's knobs turned while the
## song plays are recorded into the section (`SongPlayer.arm` of the song's
## own knobs, -1).
const REC_ID: String = "record"
## The knobs, in the order they stand, by the engine's names (their ids),
## with what each is called on the box and in the readout.
const KNOBS: Array[String] = [
	"cutoff",
	"resonance",
	"echo_time",
	"echo_feedback",
	"reverb_time",
	"reverb_damp",
	"reverb_level",
	"tape_wow",
	"tape_flutter",
	"tape_drive",
	"tape_hiss",
	"tape_crackle",
	MasterBook.VOLUME,
]
const KNOB_LABELS: Dictionary[String, String] = {
	"cutoff": "CUTOFF",
	"resonance": "RESO",
	"echo_time": "TIME",
	"echo_feedback": "REPEATS",
	"reverb_time": "SIZE",
	"reverb_damp": "DARK",
	"reverb_level": "LEVEL",
	"tape_wow": "WOW",
	"tape_flutter": "FLUTTER",
	"tape_drive": "DRIVE",
	"tape_hiss": "HISS",
	"tape_crackle": "CRACKLE",
	MasterBook.VOLUME: "VOLUME",
}
## The groups the knobs stand in, each with its first knob and how many.
const GROUPS: Array[Array] = [
	["FILTER", 0, 2], ["ECHO", 2, 2], ["REVERB", 4, 3], ["TAPE", 7, 5], ["", 12, 1]
]
## The keys of the computer keyboard for the starting points: 1 to 8.
const START_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8]
const BYPASS_KEY: Key = KEY_B
## How long what was turned stays in the readout, in milliseconds.
const SAID_FOR: int = 2500
## The echo's time in steps, as a musician says it.
const STEP_NAMES: Dictionary[int, String] = {
	1: "A SIXTEENTH",
	2: "AN EIGHTH",
	3: "A DOTTED EIGHTH",
	4: "A QUARTER",
	6: "A DOTTED QUARTER",
	8: "A HALF",
	12: "A DOTTED HALF",
	16: "A BAR",
}

var body: MasterBody
## The dial of each knob, by the engine's name.
var dials: Dictionary[String, ParamDial] = {}
## Whether BYPASS is held: the song is heard through a plain master.
var bypassed: bool = false

## The starting point pressed last (or found when a song came in), which a
## master turned since is "from": `&""` for none.
var _from: StringName = &""
## The starting point the song's master is, as last worked out, and for
## which `revision` of the song.
var _current: StringName = &""
var _current_of: int = -1
## The knob turned last and when (msec), for the readout.
var _turned: String = ""
var _turned_at: int = -100000
## What holds BYPASS down.
var _bypass_holders: Array[Variant] = []


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	add_to_group(GodBook.GROUP)
	gear_name = NAME
	reach = 2.0
	var top: float = MasterBody.TOP
	# Over the seated player's head, looking down at the box.
	close_view = View.new(Vector3(0.0, 1.17, 0.5), Vector3(0.0, top, -0.02), 50.0, 1.0)
	# Tab: up over the box, out through the glass at the party.
	room_view = View.new(Vector3(0.0, 1.32, 1.05), Vector3(0.0, 1.25, -6.0), 64.0, 0.0)
	# Where the studio does not say (`Studio` sits the player on its sofa).
	stand_at = Vector3(0.0, 0.0, 1.15)
	exit_at = Vector3(0.0, 0.0, -0.8)
	body = MasterBody.new(self)
	add_child(body)
	# Square on to the box's top, leaning a little towards the readout that
	# stands up behind the knobs (iteration 17, package C: `GearFace`); its
	# knobs and its starting points are sections moved in on.
	face = GearFace.new(self, body.deck, [body])
	face.lean = 0.3
	face.section("THE KNOBS", PackedStringArray(KNOBS))
	face.section("STARTING POINTS", ["start:", PLAY_ID, REC_ID, BYPASS_ID])
	close_view = face.view
	var edge: float = MasterBody.BOX.z / 2.0 + 0.03
	hands = GearHands.new(Vector3(-0.44, top, edge), Vector3(0.44, top, edge))
	hands.visible = false
	add_child(hands)


func _ready() -> void:
	for knob: String in KNOBS:
		var info: Dictionary = music.param_info(knob)
		if info.is_empty():
			continue
		var dial: ParamDial = ParamDial.new(info, SongPlayer.GLOBAL, music)
		dials[knob] = dial
		(part(knob) as GearKnob).dial = dial
	music.song_loaded.connect(_on_song_loaded)
	_on_song_loaded()


func _exit_tree() -> void:
	if bypassed:
		_bypass(false)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  sit at the master"


func hint() -> String:
	if looking_at_room:
		return "Space  play, stop      Tab  back to the master      right mouse  look      E  get up"
	return (
		"1-8  a starting point      turn a knob  drag or wheel      B  hold to compare"
		+ "      Space  play      R  record the knobs      Tab  look out      E  get up"
	)


## Whether its REC is on: the master's knobs turned while the song plays are
## recorded (iteration 16, package E).
func is_recording() -> bool:
	return music.records(SongPlayer.GLOBAL)


## Press a starting point (`MasterBook.IDS`): every knob of the master but
## the volume takes its value.
func start(id: StringName) -> void:
	if not id in MasterBook.IDS:
		return
	var values: Dictionary[String, float] = MasterBook.values_of(id, music)
	for knob: String in values:
		if not is_equal_approx(music.get_param(knob), values[knob]):
			music.set_param(knob, values[knob])
	_from = id
	_turned = ""
	if bypassed:
		_bypass(true)


## A knob pressed (to be dragged, or put back with a double click) is said
## in the readout from the moment it is touched.
func press(pressed: GearPart, double_click: bool = false) -> void:
	super(pressed, double_click)
	if pressed is GearKnob:
		_said(pressed.id)


## The starting point the master is now exactly, or `&""`.
func current() -> StringName:
	if _current_of != music.revision:
		_current_of = music.revision
		_current = MasterBook.find(music)
		if not _current.is_empty():
			_from = _current
	return _current


## The starting point the master was last set from, turned since or not.
func from() -> StringName:
	current()
	return _from


## BYPASS, held or let go by `what` (the pointer, a key): while anything
## holds it the song is heard through a plain master.
func hold_bypass(what: Variant, down: bool) -> void:
	if down and not _bypass_holders.has(what):
		_bypass_holders.append(what)
	elif not down:
		_bypass_holders.erase(what)
	var on: bool = not _bypass_holders.is_empty()
	if on != bypassed:
		_bypass(on)


## The two lines of the readout: what the master is, and what is being
## turned (or what the pointer is on).
func readout() -> PackedStringArray:
	var top: String = _name_line()
	var bottom: String = ""
	if bypassed:
		bottom = "BYPASS: HEARD THROUGH A PLAIN MASTER"
	elif not _turned.is_empty() and Time.get_ticks_msec() - _turned_at < SAID_FOR:
		bottom = knob_words(_turned)
	elif hovered != null:
		bottom = says(hovered.id)
	if bottom.is_empty():
		bottom = "1-8  A STARTING POINT, THEN THE KNOBS"
	return PackedStringArray([top, bottom])


## For the line under the hint: what the readout says of the part (`says`),
## or what every instrument says of it.
func _names(on: GearPart) -> String:
	var said: String = says(on.id)
	return said if not said.is_empty() else super(on)


## What a part is, in a few words: "REVERB SIZE  2.80 s", "LO-FI".
func says(part_id: String) -> String:
	var found: GearPart = part(part_id)
	if found == null:
		return ""
	if found is GearKnob:
		# Moving by itself, or recorded (iteration 16, package E).
		return knob_words(part_id) + GearKnob.moving_words(dials.get(part_id))
	if found.kind == START and found.index < MasterBook.IDS.size():
		return "%s  %s" % [MasterBook.label(MasterBook.IDS[found.index]), _about(found.index)]
	var buttons: Dictionary[String, String] = {
		PLAY_ID: "PLAY THE STUDIO'S SONG, OR STOP IT",
		BYPASS_ID: "HOLD TO HEAR IT THROUGH A PLAIN MASTER",
		REC_ID:
		"REC %s: A KNOB TURNED WHILE IT PLAYS IS RECORDED" % ("ON" if is_recording() else "OFF"),
	}
	return buttons.get(part_id, "")


## A knob and where it stands: "ECHO TIME  3 STEPS, A DOTTED EIGHTH".
func knob_words(knob: String) -> String:
	var dial: ParamDial = dials.get(knob)
	if dial == null:
		return ""
	var group: String = ""
	var at: int = KNOBS.find(knob)
	for each: Array in GROUPS:
		if at >= each[1] and at < each[1] + each[2]:
			group = each[0]
	var name: String = ("%s %s" % [group, KNOB_LABELS[knob]]).strip_edges()
	var value: String = dial.text().to_upper().replace("KHZ", "kHz").replace("HZ", "Hz")
	if knob == "echo_time":
		var steps: int = roundi(dial.value())
		value = "%d STEP%s" % [steps, "" if steps == 1 else "S"]
		if STEP_NAMES.has(steps):
			value += ", " + STEP_NAMES[steps]
	elif value.ends_with(" S"):
		value = value.trim_suffix(" S") + " s"
	elif value.ends_with(" MS"):
		value = value.trim_suffix(" MS") + " ms"
	return "%s  %s" % [name, value]


## In the god mode panel (`GodBook`), on its MUSIC page: the studio's master
## from anywhere, a starting point and every knob, and BYPASS. They are the
## studio song's, so "all as it was" leaves them (`apart`); "back to
## default" on a knob's row turns it to the engine's own.
func god_entries(book: GodBook) -> void:
	book.page("MUSIC")
	book.section(
		"The studio's master",
		true,
		"The studio song's master, as the box on the sofa's table has it."
	)
	var names: PackedStringArray = PackedStringArray()
	for id: StringName in MasterBook.IDS:
		names.append(MasterBook.label(id))
	(
		book
		. choice(&"master.start", "Starting point", names, _start_index, _start_at)
		. shown(_start_words)
		. keyed("1-8")
		. apart()
		. said("A genre's master in one press: every knob but the volume.")
	)
	(
		book
		. switch(&"master.bypass", "Bypass", _is_bypassed, _god_bypass)
		. keyed("B")
		. back_to(false)
		. said("Heard through a plain master, to compare. Nothing is changed.")
	)
	book.switch(&"master.rec", "REC", is_recording, _god_record).keyed("R").back_to(false).said(
		"Its knobs turned while the song plays are recorded into the section."
	)
	for knob: String in KNOBS:
		if music.param_info(knob).is_empty():
			continue
		var words: String = knob_words(knob)
		(
			book
			. slider(
				StringName("master.%s" % knob),
				words.substr(0, words.find("  ")).capitalize(),
				0.0,
				1.0,
				_knob_along.bind(knob),
				_set_knob_along.bind(knob)
			)
			. shown(_knob_shown.bind(knob))
			. back_to(Param.position(music.param_info(knob), music.param_info(knob)["default"]))
			. apart()
		)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.kind == START:
		start(MasterBook.IDS[pressed.index])
		return
	match pressed.id:
		PLAY_ID:
			music.set_playing(not music.playing)
		BYPASS_ID:
			hold_bypass(POINTER, true)
		REC_ID:
			_toggle_record()


func _release(released: GearPart) -> void:
	if released.id == BYPASS_ID:
		hold_bypass(POINTER, false)


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	super(over, notches, fine)
	if over is GearKnob:
		_said(over.id)


func _key(event: InputEvent) -> bool:
	if event.is_action(Controls.PLAY_TOGGLE):
		if event.is_action_pressed(Controls.PLAY_TOGGLE):
			music.set_playing(not music.playing)
			poke(part(PLAY_ID))
		return true
	if event.is_action(Controls.RECORD):
		if event.is_action_pressed(Controls.RECORD):
			_toggle_record()
			poke(part(REC_ID))
		return true
	var key: InputEventKey = event as InputEventKey
	if key == null or key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	var code: Key = key.physical_keycode
	if code == BYPASS_KEY:
		if not key.echo:
			hold_bypass(BYPASS_KEY, key.pressed)
			if key.pressed:
				hold(BYPASS_KEY, [part(BYPASS_ID)])
			else:
				let_go(BYPASS_KEY)
		return true
	var index: int = START_KEYS.find(code)
	if index < 0 or index >= MasterBook.IDS.size():
		return false
	if key.pressed and not key.echo:
		start(MasterBook.IDS[index])
		hold(code, [part("%s:%d" % [START, index])])
	elif not key.pressed:
		let_go(code)
	return true


func _focus_changed() -> void:
	if not focused:
		_bypass_holders.clear()
		_bypass(false)


func _process(_delta: float) -> void:
	# A knob being dragged says what it is turned to.
	if active is GearKnob:
		_said(active.id)


# --- inside ---


## REC on or off: the song's own knobs (the master's) armed.
func _toggle_record() -> void:
	_god_record(not music.armed.has(SongPlayer.GLOBAL))


func _god_record(on: bool) -> void:
	music.arm([SongPlayer.GLOBAL], on)


func _start_index() -> int:
	return MasterBook.IDS.find(current())


func _start_at(index: int) -> void:
	start(MasterBook.IDS[index])


func _start_words(index: int) -> String:
	return MasterBook.label(MasterBook.IDS[index]) if index >= 0 else _name_line()


func _is_bypassed() -> bool:
	return bypassed


func _god_bypass(on: bool) -> void:
	hold_bypass(GodBook.GROUP, on)


func _knob_along(knob: String) -> float:
	return dials[knob].position() if dials.has(knob) else 0.0


func _set_knob_along(along: float, knob: String) -> void:
	if dials.has(knob):
		music.set_param(knob, Param.value(music.param_info(knob), along))
		_said(knob)


## A knob's value for the panel's row: the box's words, without the name or
## the echo time's musical name, which do not fit there.
func _knob_shown(_along: float, knob: String) -> String:
	var words: String = knob_words(knob)
	return words.substr(words.find("  ") + 2).get_slice(",", 0)


func _said(knob: String) -> void:
	_turned = knob
	_turned_at = Time.get_ticks_msec()


func _bypass(on: bool) -> void:
	bypassed = on
	if not is_inside_tree() and on:
		return
	var plain: Dictionary[String, float] = MasterBook.values_of(MasterBook.PLAIN, music)
	for knob: String in plain:
		music.hear_param(knob, plain[knob] if on else music.get_param(knob))


func _name_line() -> String:
	var now: StringName = current()
	if not now.is_empty():
		return MasterBook.label(now)
	if _from.is_empty():
		return "YOUR OWN"
	return "%s, MADE YOURS" % MasterBook.label(_from)


func _about(index: int) -> String:
	var about: String = MasterBook.ABOUTS[MasterBook.IDS[index]].to_upper().trim_suffix(".")
	return about.replace("KHZ", "kHz")


func _on_song_loaded() -> void:
	_from = MasterBook.nearest(music)
	_current_of = -1
	_turned = ""
	if bypassed:
		_bypass(true)
