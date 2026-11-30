class_name PotLights
extends Node
## Lights the Bop Pot every frame from its song player and the song: each
## blob glows in its sound's colour while it is in and flares with every
## hit, and jiggles with it; greyed while it is out. Its ring shows where it
## plays in the bar that is going round, a hit flashing as the bar passes it;
## the outer ring is the bar itself, going round like a clock. Five lights
## by each blob are its BUSY, all of them white while its beat is its own
## (OWN). A change on its way to the next bar line breathes.

const ROWS: int = 5
const STEPS: int = Song.STEPS_PER_BAR
## The outer ring's colour: the bar going round.
const CLOCK: Color = Color(1.0, 0.94, 0.86)
## The FEEL buttons' colours, and the mushroom's.
const FEEL_COLORS: Array[Color] = [
	Color(0.55, 0.85, 1.0), Color(1.0, 0.8, 0.3), Color(0.78, 0.55, 1.0)
]
const MUSHROOM: Color = Color(1.0, 0.3, 0.14)
## The NOW and BAR switch's colours.
const LANDS_COLORS: Array[Color] = [Color(0.35, 1.0, 0.8), Color(1.0, 0.72, 0.3)]
## How brightly a blob glows: out, in and quiet, and how much its sound adds.
const OUT: float = 0.05
const IN: float = 0.32
const FLARE: float = 1.1
## How much the candy of the pot glows with the kick.
const KICK_GLOW: float = 0.22
## A hit of its sound jiggles a blob when its level jumps by this much.
const JUMP: float = 0.18
## How brightly a lens of a ring glows for a hit, from the softest to the
## hardest, how much the passing bar adds, and a lens of a blob that is out.
const SOFT: float = 0.25
const HARD: float = 1.1
const PASSING: float = 1.6
const MUTED: float = 0.22
## How hard the blobs a groove lands in jump.
const LANDING: float = 0.9

## How long lighting everything took last frame, in millionths of a second,
## smoothed.
var cost_usec: float = 0.0

var _pot: BopPot
var _body: PotBody
var _hits: PackedFloat32Array = PackedFloat32Array()
var _colours: PackedVector3Array = PackedVector3Array()
var _pips: PackedColorArray = PackedColorArray()
var _loud: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
## The hardest hit written on each step of the bar each ring shows, which
## bar that is, and whether the song changed since they were read.
var _written: PackedInt32Array = PackedInt32Array()
var _written_bar: PackedInt32Array = PackedInt32Array([-1, -1, -1, -1])
var _written_changed: bool = true
var _clock: float = 0.0
## Which of those hits were changed by hand on the drum machine (iteration
## 15, package F: orange), a blob's row after another; and whether each blob
## has any such hit in its loop.
var _hand: PackedFloat32Array = PackedFloat32Array()
var _hand_blob: Array[bool] = [false, false, false, false]
var _aimed: PackedFloat32Array = PackedFloat32Array([1.0, 1.0, 1.0, 1.0])


func _init(pot: BopPot, body: PotBody) -> void:
	_pot = pot
	_body = body
	_hits.resize(ROWS * STEPS)
	_colours.resize(ROWS)
	_pips.resize(GrooveBook.LEVELS * PotWriter.BLOBS)
	pot.writer.landed.connect(_on_landed)
	pot.music.song_changed.connect(_on_song_changed)
	pot.plug.wrote.connect(_on_song_changed)
	_written.resize(PotWriter.BLOBS * STEPS)
	_hand.resize(PotWriter.BLOBS * STEPS)


func _process(delta: float) -> void:
	var started: int = Time.get_ticks_usec()
	_clock += delta
	var music: SongPlayer = _pot.music
	var breathe: float = 0.5 + 0.5 * sin(_clock * 7.0)
	var mixed: Color = Color.BLACK
	var loud_all: float = 0.0
	if _written_changed:
		_read_hands()
	var aimed: Array[int] = _pot.aimed()
	var held: Array[int] = _pot.held_blobs()
	for blob: int in PotWriter.BLOBS:
		var awake: bool = blob in aimed
		_aimed[blob] = 1.0 if awake else 0.0
		_body.blobs[blob].awake = awake
		_body.blobs[blob].by_hand = _hand_blob[blob]
		_body.aim_rings[blob].visible = blob in held
	for blob: int in PotWriter.BLOBS:
		var tracks: Array[int] = _pot.writer.tracks_of(blob)
		if tracks.is_empty():
			continue
		var color: Color = DrumLights.vivid(music.song.tracks[tracks[0]].color)
		var loud: float = 0.0
		for track: int in tracks:
			loud = maxf(loud, music.level(music.song.tracks[track].id))
		var heard: bool = _pot.writer.is_in(blob)
		_light_blob(blob, color, loud, breathe, heard)
		_light_ring(blob, tracks, color, heard)
		_light_pips(blob, color, breathe)
		mixed += color * loud
		loud_all += loud
	_written_changed = false
	_light_clock()
	_body.rings.set_shader_parameter(&"hits", _hits)
	_body.rings.set_shader_parameter(&"colours", _colours)
	_body.rings.set_shader_parameter(&"by_hand", _hand)
	_body.rings.set_shader_parameter(&"aimed", _aimed)
	var hand: float = -1.0
	if music.playing:
		hand = fposmod(music.bar_phase * STEPS, STEPS)
	_body.rings.set_shader_parameter(&"hand", hand)
	_body.floor_lights.set_shader_parameter(&"lights", _pips)
	_light_controls(breathe)
	var kick: float = music.level(Track.KICK)
	_body.candy.emission_energy_multiplier = 0.03 + kick * KICK_GLOW
	if loud_all > 0.0:
		_body.glow.light_color = mixed / loud_all
	_body.glow.light_energy = minf(loud_all, 1.5) * 0.35
	cost_usec = lerpf(cost_usec, Time.get_ticks_usec() - started, 0.05)


func _light_blob(blob: int, color: Color, loud: float, breathe: float, heard: bool) -> void:
	var writer: PotWriter = _pot.writer
	var dome: PotBlob = _body.blobs[blob]
	var glow: float = IN + loud * FLARE
	var grey: float = 0.0
	if not heard:
		glow = OUT
		grey = 0.55 if writer.is_empty(blob) else 1.0
	if writer.is_due(blob):
		glow += 0.45 * breathe
		grey *= 0.5
	dome.light(color, glow, grey)
	if loud > _loud[blob] + JUMP:
		dome.bump(loud)
	_loud[blob] = loud


## A blob's ring: the bar of its loop that is going round, a lens a step,
## lit as hard as its loudest hit there. What is written there is read
## again only when the song changes or the bar does.
func _light_ring(blob: int, tracks: Array[int], color: Color, heard: bool) -> void:
	var music: SongPlayer = _pot.music
	var bar: int = music.track_step(tracks[0]) / STEPS if music.playing else 0
	var playing: int = music.track_step(tracks[0]) % STEPS if music.playing else -1
	var loud: float = _loud[blob]
	_colours[blob] = Vector3(color.r, color.g, color.b)
	if _written_changed or _written_bar[blob] != bar:
		_read_bar(blob, tracks, bar)
	for column: int in STEPS:
		var hardest: int = _written[blob * STEPS + column]
		var lit: float = 0.0
		if hardest > 0:
			lit = lerpf(SOFT, HARD, pow(hardest / float(Note.MAX_VELOCITY), 1.5))
			if column == playing and heard:
				lit += PASSING * (0.4 + loud)
			if not heard:
				lit *= MUTED
		_hits[blob * STEPS + column] = lit


## The outer ring: the bar going round, the step that plays bright, the
## beats always faintly lit.
func _light_clock() -> void:
	var music: SongPlayer = _pot.music
	var playing: int = music.step % STEPS if music.playing else -1
	_colours[ROWS - 1] = Vector3(CLOCK.r, CLOCK.g, CLOCK.b)
	for column: int in STEPS:
		var lit: float = 0.2 if column % Song.STEPS_PER_BEAT == 0 else 0.04
		if column == playing:
			lit = 2.6
		_hits[(ROWS - 1) * STEPS + column] = lit


## Five lights by a blob: its BUSY, lit in its colour; all white while its
## beat is its own; dim where it would start while it plays nothing; and
## breathing while a change is on its way.
func _light_pips(blob: int, color: Color, breathe: float) -> void:
	var writer: PotWriter = _pot.writer
	var heard: int = writer.heard(blob)
	var asked: int = writer.levels[blob]
	for index: int in GrooveBook.LEVELS:
		var lit: Color = Color(color.r, color.g, color.b, 0.0)
		if writer.is_due(blob):
			lit.a = (0.4 + 1.0 * breathe) if index < asked else 0.0
		elif heard == PotWriter.OWN:
			lit = Color(1.0, 1.0, 1.0, 0.25 + 0.5 * breathe)
		elif heard == PotWriter.EMPTY:
			lit.a = 0.12 if index < asked else 0.0
		else:
			lit.a = 1.1 if index < heard else 0.0
		_pips[blob * GrooveBook.LEVELS + index] = lit


func _light_controls(breathe: float) -> void:
	var music: SongPlayer = _pot.music
	var writer: PotWriter = _pot.writer
	var beat: float = 1.0 - music.beat_phase
	for index: int in _body.feels.size():
		var chosen: bool = writer.feel == index
		_body.feels[index].light(FEEL_COLORS[index], 1.1 if chosen else 0.1)
	for index: int in _body.styles.size():
		var chosen: bool = writer.style == index
		_body.styles[index].light(PotBody.CANDY, 1.2 if chosen else 0.1)
	_body.kit.light(Color.WHITE, 0.14)
	for index: int in _body.lands.size():
		var chosen: bool = writer.at_once == (index == 0)
		_body.lands[index].light(LANDS_COLORS[index], 1.1 if chosen else 0.1)
	var kit: String = music.song.kit.to_upper()
	if _body.kit_name.text != kit:
		_body.kit_name.text = kit
	_body.play.light(Gear.GO, 0.9 + beat * 1.2 if music.playing else 0.18)
	var filling: float = 0.3
	if music.fill_held():
		filling = 1.3 + beat * 0.8 + (1.2 if music.filling else 0.0)
	_body.fill.light(MUSHROOM, filling)
	var own: bool = writer.is_own()
	var says: String = "OWN" if own else "BUSY"
	if _body.own.text != says:
		_body.own.text = says
	_body.own.modulate = Gear.WARN.lerp(Color.WHITE, breathe * 0.4) if own else GearLook.INK
	_body.knob.tint = Color(1.0, 0.85, 0.6) if not own else Gear.WARN


## A groove has landed, on the bar line: the blobs it came into jump, as if
## they had swallowed it.
func _on_landed(blobs: int) -> void:
	for blob: int in PotWriter.BLOBS:
		if blobs & (1 << blob) != 0:
			_body.blobs[blob].bump(LANDING)


func _read_bar(blob: int, tracks: Array[int], bar: int) -> void:
	var song: Song = _pot.music.song
	_written_bar[blob] = bar
	for column: int in STEPS:
		var hardest: int = 0
		var hand: bool = false
		for track: int in tracks:
			var drum: Track = song.tracks[track]
			var note: Note = drum.note_at((bar * STEPS + column) % maxi(drum.length, 1))
			if note != null:
				hardest = maxi(hardest, note.velocity)
				hand = hand or _pot.plug.by_hand(track, note)
		_written[blob * STEPS + column] = hardest
		_hand[blob * STEPS + column] = 1.0 if hand else 0.0


## Whether each blob has a hit changed by hand on the drum machine anywhere
## in its loop: its BY HAND tag.
func _read_hands() -> void:
	var song: Song = _pot.music.song
	for blob: int in PotWriter.BLOBS:
		var found: bool = false
		for track: int in _pot.writer.tracks_of(blob):
			for note: Note in song.tracks[track].notes:
				if note.step < song.tracks[track].length and _pot.plug.by_hand(track, note):
					found = true
					break
		_hand_blob[blob] = found


## Whether a blob is tagged BY HAND (for tests).
func by_hand(blob: int) -> bool:
	return _hand_blob[blob]


## Whether a lens of a blob's ring shows a hit changed by hand (for tests):
## the bar that ring shows now.
func hand_at(blob: int, column: int) -> bool:
	return _hand[blob * STEPS + column] > 0.5


func _on_song_changed() -> void:
	_written_changed = true
