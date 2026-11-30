class_name Crank
extends Instrument
## The Crank: a music box with a crank, in the studio, that plays a
## synthesizer: since iteration 15's package B an input plugged into one
## (`plug`: SYNTH 3, on the lead track, in the studio). Turn the crank and
## the chord of the moment comes out as an arpeggio, in time with the song;
## stop and it stops on the next step. How fast it is turned does not
## change the time: it only has to keep turning.
##
## What it plays is a `CrankArp` (SHAPE, RATE, RANGE, GATE, the pins set by
## hand), written as a `ChordPart` against the song's chords its CHORD
## PROGRESSION part shows. It is played as the synthesizer's lane
## (`SongPlayer.set_lane`): notes the engine plays instead of the track's
## own pattern while the lane is held, exact to the sample, on the song's
## grid. Turning the crank holds the lane; stopping lets go of it, and the
## track's own pattern (whatever it had) plays again. Nothing is written
## while it only turns.
##
## REC (its synthesizer's own: `SongPlayer.arm`, lit on both) keeps what is
## turned: every step the crank plays while recording is written into the
## synthesizer's track, a beat at a time, as plain notes, over whatever was
## on those steps, the way a tape takes what is played over it. After it,
## the synthesizer plays them by itself, crank or not, and the drum turns
## with them. A change of the chords afterwards leaves them as they are:
## turn it again with REC to write over them on the new chords.
##
## The object is `CrankBody`, its drum `PinDrum`. See "As built by package G"
## in docs/specs/08-easy-instruments.md.
##
## Since iteration 15's package F (page 04 of
## `auditions/2026-11-29-easy-inputs/`) its synthesizer's loop is a paper
## roll standing over the back of the box (`CrankRoll`), holes punched as it
## turns with REC (lit as punched, dark as the synthesizer had them, orange
## where changed there by hand), the PUNCH dropping onto the paper with REC;
## under the paper the lamps and TAKE BACK (Ctrl Z, Backspace: the beats
## punched in the last turning with REC put back as they were). The drum in
## the glass case shows what turning plays. The CHORD PROGRESSION part went:
## the song's chords are along the top of the paper.

const NAME: String = "crank"
## The track it plays when nothing is plugged in.
const TRACK: StringName = &"lead"
## The SOUND buttons, and the game's sounds each offers, in order: pressing
## a button again goes on to the next of its sounds.
const FAMILIES: Array[String] = ["MUSIC BOX", "PLUCK", "GLASS", "SYNTH"]
const SOUNDS: Array[Array] = [
	[
		"Music box",
		"Kalimba",
		"Kalimba, again",
		"Soft bell",
		"Dub bell",
		"Steel pan",
		"Marimba",
		"Marimba, again"
	],
	[
		"Soft pluck",
		"Bright pluck",
		"Short pluck",
		"Wooden pluck",
		"Folded pluck",
		"Vowel pluck",
		"Drops",
		"Crumbling arp"
	],
	["Glass bell", "Glass pluck", "Glass keys", "Late vibes", "Motor vibes"],
	[
		"Soft lead",
		"Hollow lead",
		"Breathy flute",
		"Sync lead",
		"Vowel lead",
		"Supersaw lead",
		"Chip lead",
		"Warped cassette lead",
		"Theremin"
	],
]
## How many dB under (or over) a sound's own level the Crank plays it. A
## sound's level is for a few notes played by hand; the Crank plays a note
## on every step or two, and its music box came in about 5 dB over the mix
## (`docs/specs/15-guided-recipes.md`). Measured with `tools/render.sh` over
## four on the floor with the arpeggio it turns at first (iteration 14,
## package A), each brings the lead to about -33 dBA to the ear, a little
## over the kick and the clap. A sound not listed is played at its own.
const LEVELS_DB: Dictionary[String, float] = {
	"Music box": -4.5,
	"Kalimba": -3.5,
	"Kalimba, again": -4.5,
	"Soft bell": -7.5,
	"Dub bell": -8.0,
	"Steel pan": -6.5,
	"Marimba": -3.5,
	"Marimba, again": -5.5,
	"Soft pluck": 0.0,
	"Bright pluck": -5.5,
	"Short pluck": 2.0,
	"Wooden pluck": -2.0,
	"Folded pluck": 2.5,
	"Vowel pluck": -1.5,
	"Drops": -3.5,
	"Crumbling arp": 0.0,
	"Glass bell": -8.0,
	"Glass pluck": 1.5,
	"Glass keys": -7.5,
	"Late vibes": -6.0,
	"Motor vibes": -6.0,
	"Soft lead": -6.5,
	"Hollow lead": -2.5,
	"Breathy flute": -3.5,
	"Sync lead": -6.5,
	"Vowel lead": -1.5,
	"Supersaw lead": -6.0,
	"Chip lead": -4.0,
	"Warped cassette lead": -4.5,
	"Theremin": -4.5,
}
## The crank, in radians a second: above `TURNING` it plays, and once
## playing it stops below `STOPPED`.
const TURNING: float = 1.6
const STOPPED: float = 0.9
## Let go, it runs on and slows: its speed falls by e every this many
## seconds.
const COAST: float = 0.3
## Held with its key it turns this fast; each click of the wheel over it
## gives it this much more; and it never turns faster than the last.
const KEY_SPEED: float = TAU * 1.2
const WHEEL_KICK: float = 2.8
const MOST_SPEED: float = 20.0
## How quickly its speed follows a hand turning it.
const DRAG_FOLLOW: float = 12.0
## How quickly the drum catches up with the song, and settles on a step
## when it stops.
const DRUM_FOLLOW: float = 10.0
const DETENT: float = 8.0
## What the computer keyboard's C holds the crank as.
const CRANK_KEY: StringName = &"crank_key"
## Recording: steps written together.
const RECORD_EVERY: int = 4
## How long the card shows a knob's value after it is turned, in ms.
const SHOW_MSEC: int = 1400
const PREVIEW_STEPS: int = 3
## How far over the drum's surface a press on it is looked for.
const PIN_SHELL: float = 0.004

## What it is plugged into: the synthesizer it writes into, and what it last
## sent there (the seam package E's cable plugs into).
var plug: GearPlug
## The track it plays, as an index into the song's tracks: its
## synthesizer's.
var track: int:
	get:
		return plug.track()
var arp: CrankArp = CrankArp.new()
var body: CrankBody
## The paper roll: its synthesizer's loop, and the lamps.
var roll: CrankRoll
## The steps punched in the last turning with REC: lit on the roll.
var punched: Dictionary[int, bool] = {}
## The crank: how far it has turned (radians, from where it started), how
## fast, and whether that is fast enough to play.
var angle: float = 0.0
var speed: float = 0.0
var turning: bool = false
## Where the drum stands, in steps of the song, as it turns.
var drum_place: float = 0.0
## Held turning at the speed its key turns it, with nobody's hand on it:
## for measuring what it costs while it plays (`dev/chords.gd`).
var cranked: bool = false
## What its own work took last frame, in millionths of a second, smoothed
## (the drum's pins and teeth, the crank, the lights): for measuring.
var cost_usec: float = 0.0

var _dragging: bool = false
var _drag_from: float = 0.0
var _dragged: float = 0.0
var _pointer: Vector2 = Vector2.ZERO
var _key_held: bool = false
## What turning plays: the part, its notes, how long it is, and what was
## last handed to the song player.
var _part: ChordPart = null
var _lane: Array[Note] = []
var _lane_steps: int = Song.STEPS_PER_BAR
var _lane_sent: String = ""
## The song as heard, in steps, not wrapped at the loop; and where it was
## last frame.
var _heard: float = 0.0
var _last_place: float = -1.0
## Recording: the song's steps heard while turning, to write; the last one
## seen; how many have been heard since the crank started.
var _pending: Array[int] = []
var _last_step: int = -1
var _heard_turning: int = 0
var _library: Dictionary[String, Patch] = {}
## The lead's sound when the song came in, and whether the crank has put a
## sound of its own on since.
var _loaded_patch: String = ""
var _dressed: bool = false
var _shown_dirty: bool = true
## Whether the drum shows the lead's own notes (a recording playing by
## itself) rather than what turning plays.
var _showing_own: bool = false
var _note_text: String = ""
var _note_until: int = 0
## Which turning with REC is going on: its beats are one press for TAKE
## BACK.
var _take_run: int = 0


func _init(plays: SongPlayer = null) -> void:
	super(plays)
	gear_name = NAME
	reach = 1.7
	plug = GearPlug.new(music, [TRACK])
	var top: float = CrankBody.TOP
	var near: float = CrankBody.BOX.z / 2.0
	stand_at = Vector3(0.0, 0.0, near + 0.42)
	# Put down on the room's side: behind the back row the player would be
	# shut in between the instruments and the wall.
	exit_at = Vector3(0.0, 0.0, Studio.BACK_ROW_EXIT)
	close_view = View.new(
		Vector3(0.14, top + 1.08, near + 0.62), Vector3(0.14, top + 0.12, -0.15), 54.0, 1.0
	)
	room_view = View.new(
		Vector3(0.0, top + 0.9, near + 0.6), Vector3(0.0, top + 0.4, -2.8), 70.0, 0.0
	)
	body = CrankBody.new(self)
	add_child(body)
	roll = CrankRoll.new(self)
	roll.position = CrankBody.ROLL_AT
	add_child(roll)
	# Square on to its top, from over it, the roll standing at its back in the
	# picture too (iteration 17, package C: `GearFace`).
	face = GearFace.new(self, body, [body, roll])
	face.drawn.append(roll)
	close_view = face.view
	var gate_dial: NumberDial = NumberDial.new(
		"GATE", 0, 100, func() -> int: return roundi(arp.gate * 100.0), _set_gate
	)
	gate_dial.suffix = "%"
	gate_dial.notch = 5
	body.gate.dial = gate_dial
	var swing_dial: NumberDial = NumberDial.new("SWING", 0, 100, _swing_read, _swing_write)
	swing_dial.suffix = "%"
	swing_dial.notch = 5
	body.swing.dial = swing_dial
	body.gate.tint = CrankLook.BRASS
	body.swing.tint = CrankLook.BRASS
	hands = GearHands.new(Vector3(-0.32, top, near + 0.01), Vector3(0.36, top, near + 0.01))
	hands.visible = false
	add_child(hands)


func _ready() -> void:
	music.chords_changed.connect(_rebuild)
	plug.replugged.connect(_on_replugged)
	music.song_loaded.connect(_on_song_loaded)
	music.song_changed.connect(_on_song_changed)
	music.step_started.connect(_on_step)
	_read_library()
	_on_song_loaded()


func _unhandled_input(event: InputEvent) -> void:
	var mouse: InputEventMouse = event as InputEventMouse
	if mouse != null and focused:
		_pointer = mouse.position
	super(event)


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	_turn(delta)
	_follow_song(delta)
	_show()
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.1)


# --- for the rest of the game, tests and the screenshot tool ---


func prompt() -> String:
	return "E  turn the crank"


func hint() -> String:
	if looking_at_room:
		return "hold C  turn      Tab  back to the crank      right mouse  look      E  leave"
	var pins: String = "click the drum  pins      " if arp.shape == CrankArp.Shape.PINS else ""
	return (
		"%sdrag the crank or hold C  turn      Q W  shape      Z X  rate      1 2 3  range" % pins
		+ "      [ ]  sound      Space  play      R  rec      Ctrl Z  take back      E  leave"
	)


func wipes() -> Array[int]:
	var mine: Array[int] = [track]
	return mine


## Where a part is on the screen, by its id. Besides the parts there are
## the places for pins on the drum, `pin:ROW:STEP` (STEP 0 to 15 of a bar),
## found where that step stands on the drum now.
func point_of(id: String) -> Vector2:
	if not id.begins_with("pin:"):
		return super(id)
	var pieces: PackedStringArray = id.split(":")
	var camera: Camera3D = get_viewport().get_camera_3d()
	if pieces.size() != 3 or camera == null:
		return Vector2.INF
	var ahead: float = fposmod(pieces[2].to_int() - _pin_at(), CrankArp.PIN_STEPS)
	# On the shell a press is tested against (`_pin_under`): aimed at a pin's
	# tip, the ray met the shell beyond it, a step early near the comb.
	var point: Vector3 = body.drum.to_global(PinDrum.surface(pieces[1].to_int(), ahead, PIN_SHELL))
	return Vector2.INF if camera.is_position_behind(point) else camera.unproject_position(point)


## Choose a shape (`CrankArp.Shape`). PINS with none set starts from the
## pins of what was playing; DICE chosen again throws the dice again.
func set_shape(shape: int) -> void:
	var chosen: CrankArp.Shape = clampi(shape, 0, CrankArp.SHAPES.size() - 1) as CrankArp.Shape
	if chosen == CrankArp.Shape.DICE and arp.shape == CrankArp.Shape.DICE:
		arp.throw()
	if chosen == CrankArp.Shape.PINS and arp.shape != CrankArp.Shape.PINS and arp.pin_count() == 0:
		arp.pins_from_shape()
	arp.shape = chosen
	_rebuild()


func set_rate(rate: int) -> void:
	arp.rate = clampi(rate, 0, CrankArp.RATES.size() - 1)
	_rebuild()


func set_octaves(count: int) -> void:
	arp.octaves = count
	_rebuild()


## Put a pin in, or take it out: row, and the step of the bar.
func toggle_pin(row: int, step: int) -> void:
	if row < 0 or row >= arp.rows():
		return
	if arp.shape != CrankArp.Shape.PINS:
		set_shape(CrankArp.Shape.PINS)
	arp.set_pin(row, step, not arp.has_pin(row, step))
	_rebuild()
	if not music.playing:
		var chord: Chord = Chord.new(music.song.key, music.song.progression.at(0))
		var pitch: int = chord.root_pitch(CrankArp.LOW) + chord.step(CrankArp.role_of(row))
		music.preview_note(track, pitch, CrankArp.ACCENT, PREVIEW_STEPS)


## The notes turning the crank plays, as the lane has them.
func lane() -> Array[Note]:
	return _lane


func lane_steps() -> int:
	return _lane_steps


## Which of `FAMILIES` the lead's sound is in, or -1.
func family() -> int:
	var name: String = music.song.tracks[track].patch
	for index: int in SOUNDS.size():
		if SOUNDS[index].has(name):
			return index
	return -1


## What the card says: its title (the sound), and its line.
func card() -> String:
	return "%s\n%s" % [body.card_title.text, body.card.text]


# --- the parts ---


func _press(pressed: GearPart) -> void:
	if pressed.id == PlugPanel.TAKE_BACK:
		take_back()
		return
	match pressed.kind:
		&"crank":
			_dragging = true
			_drag_from = _angle_under(_pointer)
		&"drum":
			_pin_under(_pointer)
		&"shape":
			set_shape(pressed.index)
		&"rate":
			set_rate(pressed.index)
		&"range":
			set_octaves(pressed.index)
		&"sound":
			_choose_sound(pressed.index, -1 if shift else 1)
		&"play":
			music.set_playing(not music.playing)
		&"record":
			_toggle_record()


func _release(released: GearPart) -> void:
	if released.kind == &"crank":
		_dragging = false


func _names(on: GearPart) -> String:
	if on.id == PlugPanel.TAKE_BACK:
		return roll.lamps.take_back_says()
	return super(on)


## The handle is dragged round: the crank turns as far as the pointer went
## round its post.
func _drag(held: GearPart, _by: Vector2, _fine: bool) -> bool:
	if held.kind != &"crank":
		return false
	var under: float = _angle_under(_pointer)
	if not is_nan(under) and not is_nan(_drag_from):
		var moved: float = wrapf(under - _drag_from, -PI, PI)
		angle += moved
		_dragged += moved
	_drag_from = under
	return true


func _wheel(over: GearPart, notches: int, fine: bool) -> void:
	match over.kind:
		&"crank":
			speed = clampf(speed + notches * WHEEL_KICK, -MOST_SPEED, MOST_SPEED)
		&"shape":
			set_shape(arp.shape - notches)
		&"rate":
			set_rate(arp.rate + notches)
		&"range":
			set_octaves(arp.octaves + notches)
		&"sound":
			_choose_sound(over.index, notches)
		_:
			super(over, notches, fine)


func _key(event: InputEvent) -> bool:
	var key: InputEventKey = event as InputEventKey
	if PlugPanel.is_take_back(event):
		take_back()
		poke(part(PlugPanel.TAKE_BACK))
		return true
	if key != null and not (key.ctrl_pressed or key.alt_pressed or key.meta_pressed):
		var used: bool = _letter(key)
		if used:
			return true
	if event.is_action_pressed(Controls.PLAY_TOGGLE):
		music.set_playing(not music.playing)
		poke(body.play)
		return true
	if event.is_action_pressed(Controls.RECORD):
		_toggle_record()
		poke(body.record)
		return true
	for action: StringName in [Controls.SOUND_PREV, Controls.SOUND_NEXT]:
		if event.is_action_pressed(action, true):
			_next_sound(-1 if action == Controls.SOUND_PREV else 1)
			return true
	return false


## The letters and numbers it uses: C holds the crank, Q W shape, Z X rate,
## 1 2 3 range.
func _letter(key: InputEventKey) -> bool:
	var code: Key = key.physical_keycode
	if code == KEY_C:
		if not key.echo:
			_key_held = key.pressed
			if key.pressed:
				var parts: Array[GearPart] = [body.handle]
				hold(CRANK_KEY, parts)
			else:
				let_go(CRANK_KEY)
		return true
	if not key.pressed:
		return code in [KEY_Q, KEY_W, KEY_Z, KEY_X, KEY_1, KEY_2, KEY_3]
	match code:
		KEY_Q:
			set_shape(arp.shape - 1)
			poke(body.shape_notches[arp.shape])
		KEY_W:
			set_shape(arp.shape + 1)
			poke(body.shape_notches[arp.shape])
		KEY_Z:
			set_rate(arp.rate - 1)
			poke(body.rate_notches[arp.rate])
		KEY_X:
			set_rate(arp.rate + 1)
			poke(body.rate_notches[arp.rate])
		KEY_1, KEY_2, KEY_3:
			set_octaves(code - KEY_0)
			poke(body.range_buttons[arp.octaves - 1])
		_:
			return false
	return true


func _focus_changed() -> void:
	if not focused:
		_dragging = false
		_key_held = false
		let_go(CRANK_KEY)


# --- turning ---


## The crank's speed and angle this frame: following the hand that drags
## it, held at speed by its key, or running on and slowing by itself. Fast
## enough, it plays.
func _turn(delta: float) -> void:
	if _dragging:
		var measured: float = _dragged / maxf(delta, 0.001)
		speed = lerpf(speed, measured, 1.0 - exp(-DRAG_FOLLOW * delta))
	elif _key_held or cranked:
		speed = move_toward(speed, KEY_SPEED, KEY_SPEED * 5.0 * delta)
		angle += speed * delta
	else:
		speed *= exp(-delta / COAST)
		if absf(speed) < 0.05:
			speed = 0.0
		angle += speed * delta
	_dragged = 0.0
	speed = clampf(speed, -MOST_SPEED, MOST_SPEED)
	body.arm.rotation.y = angle
	var fast: bool = absf(speed) > (STOPPED if turning else TURNING)
	if fast != turning:
		_set_turning(fast)


## The crank starts or stops playing. Started, it starts the song if it is
## stopped, and holds the lead's lane: the arpeggio comes in on the next
## step the engine reads. Stopped, it lets go, and the lead plays its own
## again from the next.
func _set_turning(on: bool) -> void:
	turning = on
	if on:
		_dress()
		_heard_turning = 0
		_last_step = -1
		if music.records(track):
			# A new turning with REC: what it punches is one press, lit anew.
			_take_run += 1
			punched.clear()
		if not music.playing:
			music.set_playing(true)
	music.hold_lane(track, on)
	if not on:
		_write_take()


## The angle round the crank's post of the point of its arm's plane under a
## point of the screen, as the arm's `rotation.y` would be pointing at it;
## NAN if there is none.
func _angle_under(screen: Vector2) -> float:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return NAN
	var plane: Plane = Plane(global_basis.y.normalized(), body.arm.global_position)
	var hit: Variant = plane.intersects_ray(
		camera.project_ray_origin(screen), camera.project_ray_normal(screen)
	)
	if hit == null:
		return NAN
	var local: Vector3 = body.to_local(hit) - body.arm.position
	if Vector2(local.x, local.z).length() < 0.01:
		return NAN
	return atan2(-local.z, local.x)


# --- the drum ---


## Where the song is, as heard, and the drum after it: turning with it while
## the crank turns (catching up first, as fast as it can, if it stood still
## a while) or while the lead plays a recording by itself; otherwise it
## settles on the nearest step and stays there.
func _follow_song(delta: float) -> void:
	var length: float = float(maxi(music.song.length, 1))
	if music.playing:
		var place: float = _song_place()
		if _last_place < 0.0:
			_heard = place
		else:
			_heard += fposmod(place - _last_place + length / 2.0, length) - length / 2.0
		_last_place = place
	else:
		_last_place = -1.0
	if music.playing and (turning or _plays_itself()):
		var behind: float = _heard - drum_place
		if behind > Song.STEPS_PER_BAR or behind < -2.0:
			# Too far: it spins round to within a bar and catches up from there.
			drum_place = _heard - fposmod(behind, Song.STEPS_PER_BAR)
		drum_place += _steps_per_second() * delta
		drum_place += (_heard - drum_place) * (1.0 - exp(-DRUM_FOLLOW * delta))
	else:
		drum_place += (roundf(drum_place) - drum_place) * (1.0 - exp(-DETENT * delta))
	body.drum.place = drum_place
	body.drum.at = fposmod(fposmod(drum_place, length), float(_loop_shown()))


## Where the song is as heard, in steps from its top: the step being heard
## and how far into it, read off the beat, which runs evenly.
func _song_place() -> float:
	var into: float = music.beat_phase * Song.STEPS_PER_BEAT - music.step % Song.STEPS_PER_BEAT
	into = fposmod(into + 2.0, Song.STEPS_PER_BEAT) - 2.0
	return music.step + into


func _steps_per_second() -> float:
	return music.song.tempo / 60.0 * Song.STEPS_PER_BEAT * music.deck(&"speed")


## Whether the drum shows the synthesizer playing its own notes (a
## recording of the crank, or anything written there) by itself, turning
## with them: while nobody is at the crank. At it, the drum shows what
## turning plays.
func _plays_itself() -> bool:
	return not turning and not focused and not music.song.tracks[track].is_empty()


## Where the bar's first step is on the drum, for pins set by hand.
func _pin_at() -> float:
	return fposmod(roundf(drum_place), CrankArp.PIN_STEPS)


## A press on the drum: the pin under the pointer goes in or out.
func _pin_under(screen: Vector2) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var from: Vector3 = body.drum.to_local(camera.project_ray_origin(screen))
	var toward: Vector3 = (
		body.drum.to_local(camera.project_ray_origin(screen) + camera.project_ray_normal(screen))
		- from
	)
	# Where the ray first meets the drum's surface (a cylinder along x).
	var a: float = toward.y * toward.y + toward.z * toward.z
	var b: float = 2.0 * (from.y * toward.y + from.z * toward.z)
	var c: float = from.y * from.y + from.z * from.z - pow(PinDrum.RADIUS + PIN_SHELL, 2.0)
	var under: float = b * b - 4.0 * a * c
	if a < 0.000001 or under < 0.0:
		return
	var point: Vector3 = from + toward * ((-b - sqrt(under)) / (2.0 * a))
	var cell: Vector2 = PinDrum.cell_at(point)
	if cell.x < 0.0:
		return
	toggle_pin(int(cell.x), posmod(roundi(drum_place + cell.y), CrankArp.PIN_STEPS))
	body.drum_face.touch = body.drum_face.to_local(body.drum.to_global(point))


# --- what it plays ---


## Write the arpeggio again, for the song's chords as they are now, and hand
## it to the song player as the synthesizer's lane if it changed.
func _rebuild() -> void:
	if not is_inside_tree():
		return
	_part = arp.part(music.song.progression.size())
	_lane = _part.render(music.song)
	_lane_steps = _part.steps_in(music.song)
	var sent: String = "%d %s" % [_lane_steps, ",".join(PackedStringArray(_lane.map(_note_key)))]
	if sent != _lane_sent:
		_lane_sent = sent
		music.set_lane(track, _lane, _lane_steps)
	_shown_dirty = true


static func _note_key(note: Note) -> String:
	return str(note.to_array())


## Plugged into another synthesizer: the lane moves to its track.
func _on_replugged() -> void:
	punched.clear()
	_lane_sent = ""
	_on_song_loaded()


func _on_song_changed() -> void:
	_shown_dirty = true


func _on_song_loaded() -> void:
	_loaded_patch = music.song.tracks[track].patch
	_dressed = false
	_pending.clear()
	if turning:
		music.hold_lane(track, true)
	_rebuild()


## The first turn after a song came in, on an empty lead with the sound it
## came with: the music box's own sound goes on. A sound chosen since, or a
## lead with notes, is left as it is.
func _dress() -> void:
	if _dressed:
		return
	_dressed = true
	var lead: Track = music.song.tracks[track]
	if lead.is_empty() and lead.patch == _loaded_patch and _library.has(SOUNDS[0][0]):
		_sound_on(SOUNDS[0][0])


# --- recording ---


## A step was heard. While recording and turning, the steps the crank has
## played are kept, to be written a beat at a time. The step heard first
## after it started turning was read before it did, from the lead's own.
func _on_step(step: int) -> void:
	if not turning or not music.records(track) or not music.playing:
		_last_step = step
		return
	_heard_turning += 1
	var length: int = maxi(music.song.length, 1)
	var from: int = step if _last_step < 0 else _last_step + 1
	_last_step = step
	if _heard_turning < 2:
		return
	# Steps skipped between two frames are kept too.
	var count: int = posmod(step - from, length) + 1
	for index: int in mini(count, RECORD_EVERY * 2):
		_pending.append(posmod(from + index, length))
	if _pending.size() >= RECORD_EVERY:
		_write_take()


## Write what was turned while recording into the synthesizer's track, as
## plain notes: each step taken is what the crank played there (its lane's
## notes), over whatever was on it. A track shorter than the lane is made as
## long first, repeating what it had; a longer one keeps its length, and
## the step goes where the song is in it.
func _write_take() -> void:
	if _pending.is_empty() or _part == null:
		return
	var mine: Track = music.song.tracks[track]
	var steps: int = _lane_steps if mine.is_empty() else maxi(mine.length, _lane_steps)
	# The track's steps taken, each with the lane's step that goes there.
	var taken: Dictionary[int, int] = {}
	for song_step: int in _pending:
		taken[song_step % steps] = song_step % _lane_steps
	_pending.clear()
	var written: Array[Note] = []
	for note: Note in mine.notes:
		var at: int = note.step
		while at < steps and note.step < mine.length:
			if not taken.has(at):
				written.append(note.moved_to(at))
			at += mine.length
	for at: int in taken:
		punched[at] = true
		for note: Note in _lane:
			if note.step == taken[at]:
				written.append(note.moved_to(at))
	plug.send(written, steps, PackedInt32Array(), &"take:%d" % _take_run)


## TAKE BACK: the beats punched in the last turning with REC (or what the
## last press wrote over) put back in the synthesizer as they were.
func take_back() -> void:
	plug.take_back()
	punched.clear()
	_take_run += 1


## REC: the synthesizer's own (`SongPlayer.arm`), on or off. Lit on both.
func _toggle_record() -> void:
	music.arm([track], not music.armed.has(track))
	_take_run += 1


# --- sounds ---


func _read_library() -> void:
	_library.clear()
	for patch: Patch in Patch.library(music.song.tracks[track].kind):
		_library[patch.name] = patch


## A SOUND button: its first sound, or with the lead on one of its sounds
## already the next (`by` -1: the one before).
func _choose_sound(which: int, by: int) -> void:
	var names: Array = SOUNDS[which].filter(func(name: String) -> bool: return _library.has(name))
	if names.is_empty():
		return
	var at: int = names.find(music.song.tracks[track].patch)
	var next: int = 0 if at < 0 else posmod(at + by, names.size())
	_put_sound(names[next])
	body.sound_buttons[which].flash(0.6)


## The next or last of all its sounds, from one button's to the next's.
func _next_sound(by: int) -> void:
	var names: Array[String] = []
	for sounds: Array in SOUNDS:
		for name: String in sounds:
			if _library.has(name):
				names.append(name)
	if names.is_empty():
		return
	var at: int = names.find(music.song.tracks[track].patch)
	_put_sound(names[posmod(at + by, names.size()) if at >= 0 else 0])
	if family() >= 0:
		poke(body.sound_buttons[family()])


func _put_sound(name: String) -> void:
	_sound_on(name)
	_dressed = true
	if not music.playing:
		var chord: Chord = Chord.new(music.song.key, music.song.progression.at(0))
		music.preview_note(track, chord.root_pitch(CrankArp.LOW), CrankArp.ACCENT, PREVIEW_STEPS)


## A sound on the lead, at the Crank's level for it (`LEVELS_DB`).
func _sound_on(name: String) -> void:
	var patch: Patch = _library[name]
	music.apply_patch(track, patch)
	if LEVELS_DB.has(name):
		var own: float = patch.params.get("level", music.param_info("level", track)["default"])
		music.set_param("level", own * db_to_linear(LEVELS_DB[name]), track)


# --- knobs ---


func _set_gate(value: int) -> void:
	arp.gate = value / 100.0
	_rebuild()
	_say("GATE %d%%" % value)


func _swing_read() -> int:
	return roundi(clampf(music.get_param("swing", track), 0.0, 1.0) * 100.0)


func _swing_write(value: int) -> void:
	music.set_param("swing", value / 100.0, track)
	_say("SWING %d%%" % value)


## Show something on the card for a moment.
func _say(text: String) -> void:
	_note_text = text
	_note_until = Time.get_ticks_msec() + SHOW_MSEC


# --- showing it ---


func _show() -> void:
	body.set_levers(arp.shape, arp.rate)
	for index: int in body.range_buttons.size():
		var lit: bool = index + 1 == arp.octaves
		body.range_buttons[index].light(CrankLook.INK, 1.0 if lit else 0.0)
	var chosen: int = family()
	for index: int in body.sound_buttons.size():
		body.sound_buttons[index].light(CrankLook.INK, 1.0 if index == chosen else 0.0)
	body.play.light(Color(0.35, 1.0, 0.5), 1.2 if music.playing else 0.0)
	var blink: bool = Time.get_ticks_msec() % 600 < 300
	var rec_glow: float = 0.0
	if music.records(track):
		rec_glow = 2.4 if turning else (1.4 if blink else 0.5)
	body.record.light(Color(1.0, 0.16, 0.1), rec_glow)
	body.drum.rows_lit = arp.rows()
	body.drum.holes = arp.shape == CrankArp.Shape.PINS
	if _plays_itself() != _showing_own:
		_showing_own = _plays_itself()
		_shown_dirty = true
	if _shown_dirty:
		_shown_dirty = false
		_lay_out_pins()
	_write_card()


## Hand the drum the notes it shows: what turning plays, or while the
## synthesizer plays its own by itself, those, each on the row of the song's
## chord nearest it.
func _lay_out_pins() -> void:
	var notes: Array[Note] = _lane
	if _plays_itself():
		notes = music.song.tracks[track].notes
	var chords: Progression = music.song.progression
	var low: int = CrankArp.LOW
	var shown: Array[Vector3] = []
	for note: Note in notes:
		var bar: int = note.step / Song.STEPS_PER_BAR
		var degree: int = chords.at(bar)
		var row: int = _row_of(note.pitch, Chord.new(music.song.key, degree), low)
		shown.append(Vector3(note.step + note.nudge / 100.0, row, degree))
	var colors: PackedColorArray = PackedColorArray()
	for degree: int in Progression.DEGREES:
		colors.append(Chord.color_of(degree))
	body.drum.show_notes(shown, colors, _loop_shown())


## How long what the drum shows is, in steps.
func _loop_shown() -> int:
	if _plays_itself():
		return maxi(music.song.tracks[track].length, 1)
	return _lane_steps


## The row of the drum a pitch is on over a chord: the nearest of the
## chord's notes from the root up.
static func _row_of(pitch: int, chord: Chord, low: int) -> int:
	var root: int = chord.root_pitch(low)
	var best: int = 0
	var nearest: int = 1000
	for row: int in CrankArp.ROWS:
		var off: int = absi(root + chord.step(CrankArp.role_of(row)) - pitch)
		if off < nearest:
			nearest = off
			best = row
	return best


func _write_card() -> void:
	var sound: String = music.song.tracks[track].patch
	body.card_title.text = sound.to_upper() if not sound.is_empty() else "NO SOUND"
	var line: String = (
		"%s  %s  %d OCT" % [CrankArp.SHAPES[arp.shape], CrankArp.RATES[arp.rate], arp.octaves]
	)
	match plug.state():
		GearPlug.LOOSE:
			line = "NOT PLUGGED IN"
		GearPlug.OLD_CHORDS:
			line = "OLD CHORDS: REC AND TURN"
		GearPlug.CHANGED:
			line = "CHANGED ON %s" % plug.title()
	if Time.get_ticks_msec() < _note_until:
		line = _note_text
	if music.records(track):
		line = "RECORDING" if turning else "REC: TURN TO RECORD"
	if is_wiping():
		line = "WIPE %s? AGAIN" % plug.title()
	body.card.text = line
