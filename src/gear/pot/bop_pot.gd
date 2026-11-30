class_name BopPot
extends Instrument
## The Bop Pot: a round pot with four jelly blobs and one dial, how busy.
## It plays the drum tracks of its song player from a book of grooves
## written by hand (`GrooveBook`), five a style. The design is "3. BOP POT"
## in auditions/2026-11-27-instruments/designs.md; how it was built is "As
## built by package C" in docs/specs/08-easy-instruments.md.
##
## - The blobs, BOOM (kick), TAK (snare and clap), TSS (hats and cymbal) and
##   SHAKE (percussion and tom), are slapped with a flat hand: a slap takes a
##   blob's sound out, or brings it back in, at once. A blob with nothing to
##   play is given its groove instead. Hold one (the pointer on it, or its
##   key) and turn BUSY, or drag it up and down, or turn the wheel over it,
##   and only that blob's groove changes.
## - BUSY, the knob in the middle, 1 to 5: every blob's groove. OWN lights
##   by it when a blob plays a beat of its own (a hit changed on the drum
##   machine), until BUSY is turned.
## - FEEL (STRAIGHT, BOUNCY, LAZY), STYLE, KIT, PLAY, the FILL mushroom to
##   hold, and the red button that wipes the drums.
##
## Whatever changes a groove, the feel, the style or the kit is heard at
## once (NOW), picked up where the bar is, or on the next bar line (BAR),
## as the switch on the left wing says (`PotWriter`). Since iteration 15's
## package B it is an input plugged into a drum machine (`plug`: the
## studio's): what it writes is that drum machine's eight drums, over what
## is there, every blob's or the held one's alone, and the drum machine's
## from then on: change a hit there and nothing here fights it (the blob
## says OWN), turn BUSY again and the pot writes over it.
##
## Since iteration 15's package F it always shows its aim (page 01 of
## `auditions/2026-11-29-easy-inputs/`): the blobs the next turn of BUSY
## writes are awake, eyes open (`aimed`: every blob hands off, the held one
## alone, ringed in white), the others asleep; a screen on its near lip says
## it in words (NEXT TURN OF BUSY WRITES ALL 8 DRUMS, or TAK: SNARE AND
## CLAP); its rings are the drum machine's own hits, a hit changed there by
## hand orange and its blob tagged BY HAND; two lamps (AS SENT, CHANGED ON
## DRUM MACHINE) and TAKE BACK (Ctrl Z, Backspace) on a ledge at its far rim.

const NAME: String = "pot"
const BLOB: StringName = &"blob"
const FEEL: StringName = &"feel"
const STYLE: StringName = &"style"
## The keys that slap the blobs, and the number keys that set BUSY.
const BLOB_KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F]
const BUSY_KEYS: Array[Key] = [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]
const FEEL_KEY: Key = KEY_Z
const STYLE_KEY: Key = KEY_X
const KIT_KEY: Key = KEY_C
## The switch for when a change is heard (`PotWriter.at_once`): its two
## halves, and the key that flips it.
const LANDS: StringName = &"lands"
const LANDS_NAMES: Array[String] = ["NOW", "BAR"]
const LANDS_KEY: Key = KEY_B
const LANDS_KEY_NAME: String = "B"
## How far the pointer is dragged up or down on a blob for one step of its
## BUSY, in pixels.
const DRAG_STEP: float = 36.0
## What the hint line says while the red button waits.
const WIPE_QUESTION: String = "WIPE EVERY DRUM HIT?"

## What it is plugged into: the drum machine whose drums it writes (the
## seam package E's cable plugs into).
var plug: GearPlug
var writer: PotWriter
var body: PotBody
var lights: PotLights

## The blobs held down right now, by what holds them (the pointer, a key).
var _held: Dictionary[Variant, int] = {}
## How far the pointer has been dragged on a blob since its last step.
var _dragged: float = 0.0


## `plays` is the song player it plays: the studio's.
func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	var drums: Array[StringName] = []
	for index: int in music.song.drum_tracks():
		drums.append(music.song.tracks[index].id)
	plug = GearPlug.new(music, drums)
	plug.chordless = true
	writer = PotWriter.new(music, plug)
	reach = 1.4
	stand_at = Vector3(0.0, 0.0, 1.0)
	# Leaving, the player steps back out in front of it, into the room: in
	# the studio's back row the floor behind an instrument is a dead end.
	exit_at = Vector3(0.0, 0.0, Studio.BACK_ROW_EXIT)
	close_view = View.new(Vector3(0.0, 2.12, 0.98), Vector3(0.0, PotBody.FLOOR_Y, 0.03), 56.0, 1.0)
	room_view = View.new(Vector3(0.0, 1.75, 1.0), Vector3(0.0, 1.3, -2.5), 70.0, 0.0)
	body = PotBody.new(self)
	add_child(body)
	# Square on to it, from over it, its rim in the picture (iteration 17,
	# package C: `GearFace`).
	face = GearFace.new(self, body, [body])
	var rim: float = PotBody.RIM_RADIUS + PotBody.RIM_TUBE
	face.boxes.append(AABB(Vector3(-rim, PotBody.RIM_Y, -rim), Vector3(rim * 2.0, 0.02, rim * 2.0)))
	# And its lamps and TAKE BACK, standing on a ledge at the far rim.
	face.drawn.append(body.lamps)
	close_view = face.view
	lights = PotLights.new(self, body)
	add_child(lights)
	var rest: float = PotBody.RIM_Y + 0.05
	var near: float = PotBody.RIM_RADIUS + 0.02
	hands = GearHands.new(Vector3(-0.38, rest, near), Vector3(0.38, rest, near))
	hands.visible = false
	add_child(hands)
	body.knob.dial = NumberDial.new("Busy", 1, GrooveBook.LEVELS, _busy_shown, turn_busy)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  play the Bop Pot"


func hint() -> String:
	if is_wiping():
		return "%s  PRESS WIPE DRUMS AGAIN" % WIPE_QUESTION
	if looking_at_room:
		return "A S D F  slap      1-5  busy      Enter  fill      Tab  back to the pot      E  leave"
	return (
		"slap a blob  in, out      drag it  its busy      1-5  busy      hold A S D F + 1-5"
		+ "      Z X C  feel style kit      B  now, bar      Ctrl Z  take back"
		+ "      Space  play      Enter  fill      E  leave"
	)


## The pot empties every drum of the drum machine it is plugged into.
func wipes() -> Array[int]:
	return writer.drums()


func wipe_question() -> String:
	return WIPE_QUESTION


## Turn BUSY: the blobs held down change, or, with none held, all of them.
## A blob that is held is brought in.
func turn_busy(level: int) -> void:
	var held: Array[int] = held_blobs()
	if held.is_empty():
		writer.turn(level)
		return
	writer.turn(level, held)
	for blob: int in held:
		writer.bring_in(blob)


## The blobs the next turn of BUSY writes: the ones held, or every one
## hands off. They are awake.
func aimed() -> Array[int]:
	var held: Array[int] = held_blobs()
	if held.is_empty():
		held.assign(range(PotWriter.BLOBS))
	return held


## What the next turn of BUSY writes, in words, for its lip screen: ALL 8
## DRUMS, or TAK: SNARE AND CLAP.
func aim_words() -> String:
	var held: Array[int] = held_blobs()
	if held.is_empty():
		# The blobs' drums: the drum machine's second cymbal (iteration 16,
		# package D) is none of theirs.
		var count: int = 0
		for blob: int in PotWriter.BLOBS:
			count += writer.tracks_of(blob).size()
		return "ALL %d DRUMS" % count
	var said: PackedStringArray = PackedStringArray()
	for blob: int in held:
		said.append("%s: %s" % [GrooveBook.BLOB_NAMES[blob], PotBody.BLOB_DRUMS[blob]])
	return ", ".join(said)


## TAKE BACK: what the last press wrote over in the drum machine put back
## (or a change still on its way to the bar line called off), and the pot's
## style, feel and BUSYs as they were.
func take_back() -> void:
	writer.take_back()


## The blobs held down right now, each once.
func held_blobs() -> Array[int]:
	var found: Array[int] = []
	for blob: int in _held.values():
		if not found.has(blob):
			found.append(blob)
	found.sort()
	return found


## Start or stop the loop. Started with every drum empty, the pot writes its
## groove first, so that there is something to hear.
func toggle_play() -> void:
	if not music.playing and writer.drums_empty():
		writer.write_all()
	music.set_playing(not music.playing)


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.id == PlugPanel.TAKE_BACK:
		take_back()
		return
	match pressed.kind:
		BLOB:
			_slap(POINTER, pressed.index)
		FEEL:
			writer.choose_feel(pressed.index)
		STYLE:
			writer.choose_style(pressed.index)
		LANDS:
			writer.at_once = pressed.index == 0
	match pressed.id:
		"play":
			toggle_play()
		"kit":
			writer.step_kit(1)
			body.kit.flash(0.8)
		"fill":
			music.set_fill(true)


func _names(on: GearPart) -> String:
	if on.id == PlugPanel.TAKE_BACK:
		return body.lamps.take_back_says()
	return super(on)


func _release(released: GearPart) -> void:
	if released.kind == BLOB:
		_held.erase(POINTER)
	elif released.id == "fill":
		music.set_fill(false)


## Dragged up or down on a blob: its BUSY, a step every so far.
func _drag(held: GearPart, by: Vector2, _fine: bool) -> bool:
	if held.kind != BLOB:
		return false
	_dragged -= by.y
	while absf(_dragged) >= DRAG_STEP:
		var up: int = 1 if _dragged > 0.0 else -1
		_dragged -= up * DRAG_STEP
		writer.turn(writer.levels[held.index] + up, [held.index])
		writer.bring_in(held.index)
	return true


## The wheel over a blob is its BUSY; over the kit, the next kit.
func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	if over.kind == BLOB:
		writer.turn(writer.levels[over.index] + notches, [over.index])
		writer.bring_in(over.index)
	elif over.id == "kit":
		writer.step_kit(notches)
	else:
		super(over, notches, fine)


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if PlugPanel.is_take_back(event):
		take_back()
		poke(part(PlugPanel.TAKE_BACK))
		return true
	if key != null and _typed(key):
		return true
	if event.is_action(Controls.FILL_HOLD) and not event.is_echo():
		music.set_fill(event.is_pressed())
		if event.is_pressed():
			hold(Controls.FILL_HOLD, [body.fill])
		else:
			let_go(Controls.FILL_HOLD)
		return true
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		toggle_play()
		poke(body.play)
		return true
	return false


## The letters and numbers the pot uses. Returns whether the key is one.
func _typed(key: InputEventKey) -> bool:
	var code: Key = key.physical_keycode
	if key.alt_pressed or key.meta_pressed or key.ctrl_pressed:
		return false
	var blob: int = BLOB_KEYS.find(code)
	if blob >= 0:
		if key.pressed and not key.echo:
			_slap(code, blob)
		elif not key.pressed:
			_held.erase(code)
			let_go(code)
		return true
	var busy: int = BUSY_KEYS.find(code)
	if busy >= 0:
		if key.pressed and not key.echo:
			turn_busy(busy + 1)
			poke(body.knob)
		return true
	if code == LANDS_KEY:
		if key.pressed and not key.echo:
			writer.at_once = not writer.at_once
			poke(body.lands[0 if writer.at_once else 1])
		return true
	if code in [FEEL_KEY, STYLE_KEY, KIT_KEY]:
		if key.pressed and not key.echo:
			_step_switch(code)
		return true
	return false


## Z, X and C: the next feel, style or kit.
func _step_switch(code: Key) -> void:
	match code:
		FEEL_KEY:
			writer.choose_feel((writer.feel + 1) % GrooveBook.FEEL_NAMES.size())
			poke(body.feels[writer.feel])
		STYLE_KEY:
			if not body.styles.is_empty():
				writer.choose_style((writer.style + 1) % body.styles.size())
				poke(body.styles[writer.style])
		KIT_KEY:
			writer.step_kit(1)
			body.kit.flash(0.8)
			poke(body.kit)


## A blob goes down under the pointer or a key: the hand comes down on it, it
## squashes, and its sound goes out or comes in. Stopped, a blob that comes
## in is heard once, as a drum is when it is hit.
func _slap(what: Variant, blob: int) -> void:
	_held[what] = blob
	_dragged = 0.0
	if not is_same(what, POINTER):
		hold(what, [body.blobs[blob]])
	var now_in: bool = writer.slap(blob)
	if now_in and not music.playing:
		var tracks: Array[int] = writer.tracks_of(blob)
		for track: int in tracks:
			if not music.song.tracks[track].notes.is_empty():
				music.preview_note(track, Note.DRUM_PITCH, Note.DEFAULT_VELOCITY)
				break


func _busy_shown() -> int:
	var held: Array[int] = held_blobs()
	return writer.levels[held[0]] if not held.is_empty() else writer.level


func _focus_changed() -> void:
	if not focused:
		_held.clear()
		music.set_fill(false)
