class_name DrumLights
extends Node
## Lights the drum machine every frame from its song player and the song
## (the machine's `music`, the party's or the studio's): the grid
## from what is written, from which step is playing and from how loud each
## voice is right now; the buttons from what is switched on; the knobs from
## what they turn; and what the whole object throws into the room.
##
## A pad's light is what is written. Whether a voice is heard
## (`is_audible`) and how loud it is (`level`) come from the
## engine, so a hit that the dice left out does not flash and a muted row
## goes grey.

## The colour of each thing a hit has: of its button, its knob, and of the
## grid's empty pads while the pads show it.
const FIELD_COLORS: Array[Color] = [
	Color(1.0, 0.55, 0.15),
	Color(0.72, 0.45, 1.0),
	Color(0.35, 1.0, 0.5),
	Color(0.3, 0.75, 1.0),
	Color(1.0, 0.78, 0.12),
]
## How far up a pad a hit's tune lights it (iteration 16, package D): the
## lowest tune and the highest; as tuned, half way.
const TUNE_LOWEST: float = 0.1
const TUNE_HIGHEST: float = 1.0
const MUTED: Color = Color(0.3, 0.3, 0.38)
## A voice's colour is made at least this vivid for its pads.
const VIVID: float = 0.8
const SOLO: Color = Color(0.85, 1.0, 0.25)
const FILL: Color = Color(1.0, 0.6, 0.1)
## How brightly an empty pad glows: on a beat, between beats.
const EMPTY_BEAT: float = 0.1
const EMPTY: float = 0.04
## How brightly a hit glows, from the softest to the hardest.
const SOFT: float = 0.22
const HARD: float = 0.95
const ACCENT_GLOW: float = 1.6
## How much of a pad stays dark on one side when its hit is nudged all the
## way, while the pads show hits.
const NUDGE_SHIFT: float = 0.45
## Half the width of the mark in the middle of a pad that shows a nudge.
const MARKER: float = 0.08
## The lights on the back of the case: how fast they fall after a hit, how
## brightly they glow at rest, and how much a hit adds.
const METER_FALL: float = 4.0
const METER_REST: float = 0.45
const METER_JUMP: float = 4.5
## How strongly the pads' colours fall on the hands, and from under the
## table on the floor and the wall.
const THROW: float = 0.07
const THROW_UNDER: float = 1.6

## How long lighting everything took last frame, in millionths of a second,
## smoothed: for whoever wants to know what the lights cost.
var cost_usec: float = 0.0

var _machine: DrumMachine
var _body: DrumBody
var _meters: PackedFloat32Array = PackedFloat32Array()
var _glow: Color = Color.BLACK
## This frame: the first step of the bar on the pads, the column that is
## playing (or -1), the column a held fill starts on, and a slow pulse.
var _first: int = 0
## How many steps the drums' own pattern is.
var _loop: int = Song.STEPS_PER_BAR
var _playing: int = -1
var _fill_from: int = DrumBody.COLUMNS
var _pulse: float = 1.0
## What the grid was last lit for (`_grid_state`), and whether it is lit
## again this frame.
var _grid_lit: int = 0
var _relight: bool = true


func _init(machine: DrumMachine, body: DrumBody) -> void:
	_machine = machine
	_body = body
	_meters.resize(DrumBody.VOICES)


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	var tracks: Array[int] = _machine.tracks()
	_pulse = 0.7 + 0.3 * sin(Time.get_ticks_msec() / 110.0)
	_first = _machine.pager.first_step()
	_loop = _machine.pager.length()
	# Calm (`Instrument.calm`), the pads show what is written, not the step
	# that plays: no playhead.
	var heads: bool = _machine.music.playing and not _machine.calm
	_playing = _machine.pager.step() - _first if heads else -1
	_fill_from = DrumBody.COLUMNS
	if _machine.music.fill_held():
		_fill_from -= int(_machine.music.get_param("fill_length"))
	# The grid is lit again only when what it shows has changed (iteration
	# 17, package F); between, only the pads a playhead is on, which flash with
	# their voice's sound.
	var state: int = _grid_state(tracks)
	_relight = state != _grid_lit
	_grid_lit = state
	for voice: int in DrumBody.VOICES:
		if voice < tracks.size():
			_light_voice(voice, tracks[voice])
	_light_running()
	_light_buttons()
	if _relight:
		_light_knobs()
		_light_switches()
	_light_room(tracks, delta)
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)


## Everything the grid is lit from but the voices' levels, as one number:
## something new the pads show goes in here, or they lag.
func _grid_state(tracks: Array[int]) -> int:
	var music: SongPlayer = _machine.music
	var said: Array = [
		music.revision,
		music.song.get_instance_id(),
		music.song.section,
		_first,
		_loop,
		_playing,
		_fill_from,
		_machine.mode,
		_machine.voice,
		_machine.selected,
		_machine.track(),
		_machine.knobs.index(_machine.track()),
		_machine.knobs.first,
		_machine.calm,
		_machine.is_armed(),
		_machine.pager.follow,
		_machine.stamp(),
	]
	for index: int in tracks:
		said.append(music.is_audible(index))
		said.append(music.track_step(index) if _playing >= 0 else -1)
	if _machine.selected != DrumMachine.NO_HIT:
		# The hit the knobs turn breathes.
		said.append(_pulse)
	return hash(said)


## Which part of a pad's face a hit lights, for what the pads are showing.
## With nothing chosen a pad shows all of the hit at once: cut into blocks
## if it repeats, hollow if it only plays sometimes, and to one side if it
## is early or late. With one thing chosen it shows that one alone.
static func look_of(note: Note, mode: int) -> Color:
	var shift: float = note.nudge / float(Note.MAX_NUDGE)
	match mode:
		BeatWriter.Field.VELOCITY:
			var hard: float = note.velocity / float(Note.MAX_VELOCITY)
			return GearPadField.look(0.0, 1.0, lerpf(0.14, 1.0, hard))
		BeatWriter.Field.CHANCE:
			var likely: float = note.chance / float(Note.MAX_CHANCE)
			return GearPadField.look(0.0, 1.0, lerpf(0.14, 1.0, likely))
		BeatWriter.Field.REPEAT:
			return GearPadField.look(0.0, 1.0, 1.0, note.repeat)
		BeatWriter.Field.NUDGE:
			# A mark in the middle that grows to the right the later the hit
			# is, and to the left the earlier.
			var reach: float = 0.5 - MARKER
			return GearPadField.look(
				0.5 - MARKER + minf(shift, 0.0) * reach, 0.5 + MARKER + maxf(shift, 0.0) * reach
			)
		BeatWriter.Field.TUNE:
			# Lit as far up the pad as the hit is tuned up: half way as tuned.
			var height: float = (note.tune() + Note.MAX_TUNE) / (2.0 * Note.MAX_TUNE)
			return GearPadField.look(0.0, 1.0, lerpf(TUNE_LOWEST, TUNE_HIGHEST, height))
	var hollow: float = 0.0
	if note.chance < Note.MAX_CHANCE:
		hollow = lerpf(0.75, 0.3, note.chance / float(Note.MAX_CHANCE))
	return GearPadField.look(
		maxf(shift, 0.0) * NUDGE_SHIFT,
		1.0 + minf(shift, 0.0) * NUDGE_SHIFT,
		1.0,
		note.repeat,
		hollow
	)


## A voice's colour for its pads: the hue the engine gives it, more vivid.
static func vivid(color: Color) -> Color:
	return Color.from_hsv(color.h, maxf(color.s, VIVID), color.v)


## How brightly a hit glows for how hard it is.
static func hit_glow(velocity: int) -> float:
	if velocity >= BeatWriter.ACCENT_FROM:
		return ACCENT_GLOW
	return lerpf(SOFT, HARD, pow(velocity / float(BeatWriter.ACCENT_FROM), 1.6))


## One voice: its row of steps, the pad that plays it, its mute and solo.
## The row is the drum's own loop (iteration 16, package D): dark past its
## length, its own step lit as it plays, which for a loop of steps runs free
## against the bar.
func _light_voice(voice: int, track_index: int) -> void:
	var song: Song = _machine.music.song
	var track: Track = song.tracks[track_index]
	var audible: bool = _machine.music.is_audible(track_index)
	var level: float = _machine.music.track_level(track_index)
	var tint: Color = vivid(track.color) if audible else MUTED
	var chosen: bool = voice == _machine.voice
	var mode: int = _machine.mode
	var empty: Color = tint if mode == DrumMachine.HITS else FIELD_COLORS[mode].lerp(tint, 0.25)
	var loop: int = mini(track.length, _loop)
	var head: int = -1
	if _playing >= 0:
		head = _machine.music.track_step(track_index) - _first
	for column: int in DrumBody.COLUMNS:
		# Between changes only the pad under the playhead, whose hit flashes
		# with the voice's sound.
		if not _relight and column != head:
			continue
		var pad: GearCell = _body.step_pad(voice, column)
		var step: int = _first + column
		var note: Note = track.note_at(step) if step < loop else null
		var here: bool = column == head
		if step >= loop:
			pad.light(Color.BLACK, 0.0)
		elif note == null:
			var glow: float = EMPTY_BEAT if column % Song.STEPS_PER_BEAT == 0 else EMPTY
			glow *= (1.7 if chosen else 1.0) * (1.0 if audible else 0.6)
			var color: Color = empty
			if column >= _fill_from:
				color = color.lerp(FILL, 0.7)
				glow += 0.05
			if here:
				color = color.lerp(Color.WHITE, 0.45)
				glow += 0.26
			pad.light(color, glow)
		else:
			var picked: bool = _machine.selected == Vector2i(track_index, step)
			_light_hit(pad, note, tint, level if here and audible else -1.0, picked)

	var live: GearCell = _body.lives[voice]
	var held: bool = live.held or _machine.is_playing_voice(voice)
	var live_glow: float = (0.55 if chosen else 0.3) + level * 2.2 + (0.9 if held else 0.0)
	if not audible:
		live_glow = 0.12
	live.light(tint.lerp(Color.WHITE, clampf(level * 0.55, 0.0, 0.7)), live_glow)
	_ink(_body.names[voice], live_glow > 0.2)
	var muted: bool = _machine.music.is_muted(track_index)
	_body.mutes[voice].light(Gear.WARN if muted else Color.WHITE, 1.5 if muted else 0.07)
	_ink(_body.mute_marks[voice], muted)
	var solo: bool = _machine.music.is_solo(track_index)
	_body.solos[voice].light(SOLO if solo else Color.WHITE, 1.6 if solo else 0.07)
	_ink(_body.solo_marks[voice], solo)


## A pad with a hit on it. `level` is how loud the voice is if the playhead
## is on this pad, or below zero if it is elsewhere. `picked` is the hit the
## knobs are turning.
func _light_hit(pad: GearCell, note: Note, tint: Color, level: float, picked: bool) -> void:
	var mode: int = _machine.mode
	var color: Color = tint
	var glow: float = hit_glow(note.velocity)
	if note.velocity >= BeatWriter.ACCENT_FROM:
		color = tint.lerp(Color.WHITE, 0.32)
	match mode:
		BeatWriter.Field.VELOCITY, BeatWriter.Field.CHANCE:
			glow = 1.0
		BeatWriter.Field.REPEAT:
			glow = 1.25 if note.repeat > 1 else 0.4
		BeatWriter.Field.NUDGE:
			glow = 1.3 if note.nudge != 0 else 0.55
		BeatWriter.Field.TUNE:
			glow = 1.3 if note.tune() != 0 else 0.55
	if tint == MUTED:
		glow *= 0.4
	if level >= 0.0:
		# It fires: the pad flashes with the sound of its voice.
		color = color.lerp(Color.WHITE, 0.2 + level * 0.4)
		glow += 0.3 + level * 1.7
	if picked:
		# The hit the screen is about breathes white. It keeps its own
		# brightness, so that a ghost note still looks like one.
		color = color.lerp(Color.WHITE, 0.6 * _pulse)
		glow *= 0.8 + 0.3 * _pulse
	pad.light(color, glow, look_of(note, mode))


func _light_running() -> void:
	for column: int in DrumBody.COLUMNS:
		var wanted: float = 3.0 if column == _playing else 0.0
		if _body.running[column].glow != wanted:
			_body.running[column].light(Color.WHITE, wanted)


func _light_buttons() -> void:
	var beat: float = 1.0 - _machine.music.beat_phase
	var pager: BarPager = _machine.pager
	_button("play").light(Gear.GO, 0.9 + beat * 1.2 if _machine.music.playing else 0.18)
	var recording: float = 1.4 + beat * 1.4 if _machine.music.playing else 1.2
	_button("record").light(Gear.RECORD, recording if _machine.is_recording() else 0.18)
	pager.light(_body.bars, _button(BarPager.LENGTH_ID), pager.bar())
	var rolling: bool = _machine.is_rolling()
	_button("roll").light(Gear.ACCENT, (1.1 if _machine.roll else 0.12) + (1.2 if rolling else 0.0))
	var filling: float = 0.25
	if _machine.music.fill_held():
		filling = 1.4 + beat * 0.8 + (1.2 if _machine.music.filling else 0.0)
	_button("fill").light(FILL, filling)


## The buttons that change only when something is pressed (with the grid,
## when `_grid_state` changes): CLEAR, FOLLOW, GHOST, ACCENT, PADS SHOW, the
## knobs' pages.
func _light_switches() -> void:
	_button("clear").light(Gear.WARN, 1.3 if _machine.is_armed() else 0.12)
	_button("follow").light(Gear.GO, 0.95 if _machine.pager.follow else 0.1)
	var stamp: int = _machine.stamp()
	_button("ghost").light(Color(0.55, 0.7, 1.0), 1.0 if stamp == BeatWriter.GHOST else 0.1)
	_button("accent").light(Color.WHITE, 1.5 if stamp == BeatWriter.ACCENT else 0.1)
	for index: int in _body.modes.size():
		_body.modes[index].light(FIELD_COLORS[index], 1.2 if _machine.mode == index else 0.16)
	for id: String in ["page:-1", "page:1"]:
		_button(id).light(Color.WHITE, 0.1)


func _light_knobs() -> void:
	var track: int = _machine.track()
	var color: Color = _machine.music.song.tracks[track].color
	for slot: int in _body.knobs.size():
		var dial: Dial = _machine.knobs.dial(track, slot)
		_body.knobs[slot].dial = dial
		if dial != null:
			_body.knobs[slot].tint = color if _machine.knobs.first else Gear.group_tint(dial.group)


## What the object throws into the room: the pads' colours on whatever is
## near, a strip round its foot that jumps with the kick, and on its back a
## light for each voice that flashes with that voice.
func _light_room(tracks: Array[int], delta: float) -> void:
	var mixed: Color = Color.BLACK
	var loud: float = 0.0
	for voice: int in mini(tracks.size(), DrumBody.VOICES):
		var track: Track = _machine.music.song.tracks[tracks[voice]]
		var level: float = _machine.music.track_level(tracks[voice])
		mixed += track.color * level
		loud += level
		_meters[voice] = maxf(level, _meters[voice] - METER_FALL * delta)
		var shown: Color = vivid(track.color).lerp(Color.WHITE, _meters[voice] * 0.35)
		GearLook.light(_body.meter_paint[voice], shown, METER_REST + _meters[voice] * METER_JUMP)
	if loud > 0.0:
		_glow = mixed / loud
	_glow.a = 1.0
	_shine(_body.glow, _glow, minf(loud, 1.5) * THROW)
	_shine(_body.under, _glow, 0.25 + minf(loud, 1.5) * THROW_UNDER)
	var kick: float = _machine.music.track_level(tracks[0]) if not tracks.is_empty() else 0.0
	GearLook.light(_body.strip, Gear.ACCENT.lerp(Color.WHITE, kick * 0.6), 0.9 + kick * 5.0)


## A light of the object given its colour and energy, told only when they
## change.
static func _shine(light: OmniLight3D, color: Color, energy: float) -> void:
	if light.light_color != color:
		light.light_color = color
	if not is_equal_approx(light.light_energy, energy):
		light.light_energy = energy


## Lettering on a pad: dark on a lit one.
func _ink(label: Label3D, lit: bool) -> void:
	var ink: Color = GearLook.DARK_INK if lit else GearLook.INK
	if label.modulate != ink:
		label.modulate = ink
		label.outline_modulate = ink


func _button(id: String) -> GearButton:
	return _machine.part(id) as GearButton
