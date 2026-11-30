extends Node
## Dev-only: the real game (the room, the player, the gear, the crowd) with
## a few things an agent needs to look at the aliens and to measure them.
##
##     tools/shot.sh --realtime --arg alien-seed=3 --arg rave-view=booth res://dev/rave.tscn
##     tools/shot.sh --frames 400 --arg aliens=300 --arg rave-measure res://dev/rave.tscn
##
## The crowd reads `--arg alien-seed=N`, `--arg aliens=N` and
## `--arg alien-plain` itself, here and in the game (see `Crowd`). This scene
## adds:
## - `rave-view=NAME`: a camera of its own instead of the player's, one of
##   the level's (`LevelFacts.views`: its `view` pieces); the playground's: `top`
##   (down the hall from over the studio's door), `corner` (the hall from a
##   corner),
##   `booth` (what the laptop's place sees: the crowd's faces), `floor` (low,
##   among them), `side` (across the floor from beside it), `stand` (the DJ
##   stand from the dance floor), `plan` (straight down from far above, the
##   whole building, the stand at the top and the studio at the bottom, the ceilings
##   taken away), `above` (the hall's floor from high over the studio's
##   door, the ceilings taken away: the front row and the rings of friends),
##   `studio` (out through the studio's glass from behind its sofa),
##   `window` (the studio's front from the hall), `lobby` (the lobby
##   from its far corner, looking at its door), `lobbydoor` (the lobby's door
##   from the hall), `run` (down the hall from the studio's door to the
##   stand), `rack`, `rackfloor`, `sides` (the whole stage from over the
##   crowd), `right`, `left` (each side from the floor in front of it),
##   `stars` (the four star spots from over the dance floor), `star:N` (star
##   spot N close up, from where its audience is).
## - `rave-camera=X,Y,Z,X,Y,Z`: a camera at the first point looking at the
##   second.
## - `rave-fov=DEGREES`: that camera's lens.
## - `rave-stop=FRAME`, `rave-play=FRAME`: stop the music at that frame, and
##   start it again.
## - `rave-set=FRAME:NAME=VALUE`: set a parameter of the song at that frame,
##   as often as you like: `rave-set=200:fx=1` holds the effect,
##   `rave-set=200:cutoff=300` shuts the filter.
## - `rave-mute=FRAME:TRACK`, `rave-unmute=FRAME:TRACK`: mute a track, to
##   see who listens to it.
## - `rave-throw=FRAME:KIND:ALIEN` (and `:SPEED`, metres a second): at that
##   frame a thing of that kind flies at the crowd's alien with that number
##   (0 is the first), from two and a half metres off, as fast as the player
##   throws that kind unless a speed is given. `rave-drop=FRAME:KIND:ALIEN`
##   lets one fall on its head.
## - `rave-watch=ALIEN` (and `:DISTANCE`): the camera looks at that alien's
##   spot from the side.
## - `rave-bring=ALIEN` (and `:AHEAD`, metres): that alien's spot is in front
##   of the player, facing them, to be grabbed (`--input 30:grab`).
## - `rave-place=X,Y,Z,DEGREES` (and `,KIND`): the player starts there,
##   facing that way (0 faces the stand, 180 the studio), with a thing of that
##   kind on the floor in front of them to grab (`--input 30:grab`). On the
##   playground's stand Y is 1.3. Or a place by its name (and `,KIND`), which
##   is the level's own (`LevelFacts.markers`: its `marker` pieces, its doors,
##   and where the player of each `gear` piece stands), so it follows the
##   layout and the level (`--arg level=shady_club`): `door` (where the player comes in,
##   at the studio's door), `studio` (facing that door), `shelf` (in front of
##   the shelf of cartridges), `lobby`, `lobbydoor` (in the hall facing the
##   lobby's door), `floor` (in the thick of the dance floor), `foot` (by the
##   middle ramp's foot), `apron` (at its top), `stand` (on the stand's front,
##   looking out over the crowd), and where the player of each piece of gear
##   stands (`keys`, `drums`, `synth`, `lead`, `bass`, `drums_3` on the
##   stage's right side, `left_keys`, `left_drums` on its left, `booth`,
##   `laptop`, `rack`). `star:N` stands them by star spot N
##   (`PartyRoom.star_spots`: 0 and 1 at the stand's front, left and right,
##   up on the stand behind it; 2 and 3 out in the hall, on the floor beside
##   it on the studio's side), facing it.
## - `rave-star=FRAME:ALIEN:SPOT` (and `:calm` or `:show`): at that frame the
##   crowd's alien with that number is made the star of that spot
##   (`StarSpots.put`), standing on it, showing off (or taking it easy, as
##   the dice say unless told).
## - `rave-god=FRAME:ID`: at that frame the entry of the god mode panel with
##   that id is pressed (`GodMode.press`: a button does its thing, a switch
##   flips), without the panel being up: `rave-god=60:glitch.frames`.
##   `rave-god=FRAME:ID=VALUE` sets it to a number (a slider, a choice's
##   option from 0, a switch with 0 or 1); `rave-god=FRAME:open` (or
##   `open:GLITCH`) and `rave-god=FRAME:close` put the panel up and away. As
##   often as you like. (With the panel up, `--input 80:tap=god/ID` clicks an
##   entry like a pointer: `GodPanel`.)
## - `rave-fire=FRAME:NAME`: at that frame the show's light of that name
##   fires (`ClubShow.fire`: `blinders`), without waiting for its bar.
## - `rave-list`: write every alien's number, seed, height, weight, spot and
##   dance to `.shots/rave_list.txt`.
## - `rave-lift=FRAME` (and `:BARS`): the low-gravity moment starts at that
##   frame (`Liftoff`); again at a later frame ends it.
## - `rave-knock=FRAME`: every alien is knocked off its feet at once.
## - `rave-things=N`: that many more random things lying about;
##   `rave-things=none` takes away every thing there is.
## - `rave-measure`: every second, write what a frame costs to
##   `.shots/rave_measure.txt`. Run it without `--realtime`.
## - `rave-bench=WARM:FRAMES`: let the room run WARM frames, then measure
##   FRAMES frames and write what they cost, split as far as it goes (the
##   frame and its spread, scripts, the crowd, physics, the renderer on the
##   processor and on the graphics card, draw calls, nodes), to
##   `.shots/rave_bench.txt`, one `name value` a line (`RaveBench`). This is
##   what `tools/bench.sh` runs and reads; run it without `--realtime`.
## - `rave-off=NAME,NAME`: parts of the party switched off from frame 3, to
##   measure what each costs (`tools/bench.sh --off`): `far` (the card's
##   crowd neither danced nor drawn), `near` (the built aliens not drawn,
##   still run), `crowd` (the crowd's script stopped, the card's with it),
##   `show` (every light of the hall's show), `movers` (the show's eight
##   moving spots and their cones), `shadows` (every lamp's shadow),
##   `screens` (no instrument's screen drawn again), `gear` (every instrument
##   hidden and stopped; `gear-hidden` only hidden, `gear-stopped` only
##   stopped), `fog` (the volumetric fog), `glow`, `post` (the
##   room's full-screen pass), `hud`, `stars` (the star spots' platforms and
##   lights), `studio` (hidden and stopped), `floor` (the dance floor's
##   tiles), `lights` (every lamp in the hall but the show's), `cartridges`
##   (hidden and stopped), `hung` (every light that is a thing taken down;
##   `hung-mover`, `hung-wash`, `hung-blinder`, `hung-laser`, `hung-dancer`,
##   `hung-ball`: those of one kind). And package F's tricks, each taken back alone, to
##   measure what it saves: `rest` (the hall's instruments always awake, as
##   before `StageRest`), `screen-turns` (the screens of instruments nobody
##   plays drawn every frame), `fewer-near` (as many near in the dark as at
##   the house lights), `far-cull` (the card draws far aliens out of the
##   picture too), `far-rough` (and every far alien in full).
##   Iteration 17's package F, what the instruments cost: `stage` (the
##   stage's twelve hidden, stopped and their screens not drawn),
##   `stage-hidden` (only not drawn), `stage-stopped` (their scripts and
##   screens stopped, still drawn), `studio-gear`, `studio-gear-hidden`,
##   `studio-gear-stopped` (the studio's the same), `gear-lights` (every
##   instrument's own lamps and glows out), `gear-shadows` (their shadows
##   only), `laptop` (the party's laptop hidden, stopped, its screen not
##   drawn). With `rave-sit` they are switched off a few frames after it.
## - `rave-sit=FRAME:GEAR`: at that frame the player sits at the gear the
##   tools call GEAR (`keyboard`, `drums_3`, `studio_drums`, `studio_synth_2`,
##   `laptop`...), wherever they were, as E in front of it would.
## - `rave-near=N`: no more than N aliens dance as themselves, whatever the
##   light; the rest are danced by the graphics card (`NearAndFar`). 0 puts
##   everybody on the card and a thousand nobody: the same crowd both ways,
##   side by side.
## - `rave-mark-far`: whatever the graphics card draws is tinted red, and
##   what it draws rough blue, to see where near ends and far begins, and
##   where full detail ends.
## - `rave-gaze`: a line from every near guest's head to what it looks at,
##   coloured by what that is (`GazeLines`: red the player, yellow the stand,
##   green a friend, blue the lights).
## - `rave-hud=hidden`: no hints or boxes over the picture.
## - `rave-trace=N`: every N frames, write where the player is, whether they
##   stand on something, and what is in reach to `.shots/rave_trace.txt`:
##   for working out a walk for `--input`.
## - `rave-studio-song=PATH`: the studio's song player opens that song file
##   and plays it (`res://songs/house.json`).
## - `rave-song=PATH`: the party opens that song file and plays it: a song
##   of sections (`res://tests/data/song_of_sections.json`) plays through.
## - `rave-jump=FRAME:ENTRY` (and `:now`): the party's song jumps to that
##   entry of its arrangement (from 0) on its next bar line, or at once.
## - `rave-ends`: the party's song of sections ends after its last entry
##   instead of going round (`Music.goes_round`).
## - `rave-hand=NAME`: the cartridge called that (from the shelf; `empty`
##   for one out of the crate) hangs in front of the player's chest, to be
##   grabbed (`--input 30:grab`).
## - `rave-slot=FRAME:GEAR:NAME`: at that frame the cartridge called that
##   (or `empty`) flies into the slot of the instrument the tools call GEAR
##   (`keyboard`, `bass_keyboard`, `drums`, `studio_drums`...), as if it had
##   been dropped by it: in it goes, or it is spat out.
## - `rave-finds=FRAME`: the sandbox's C at that frame: found cartridges drop
##   in front of the player.
## - `rave-light=FRAME:KIND:SOCKET`, `rave-unlight=FRAME:SOCKET`,
##   `rave-lights=all|none|KIND*N`, `rave-hand-light=KIND`: the lights that
##   are things (hang one in a socket at a frame, knock one out, every one
##   hung or only one kind, one to grab): see `dev/rave_lights.gd`; and
##   `rave-light-cost=BLOCK:CYCLES`, what each kind costs a frame, measured
##   inside one run (`dev/light_cost.gd`, `.shots/light_cost.txt`). The
##   places `store` and `socket NAME`, and the views `store` and `lights`,
##   are the level's.
## - `rave-cartridges=none` takes every cartridge away (the shelf stays, bare),
##   `rave-cartridges=unlabelled` lends them no labels, and
##   `rave-cartridges=N` adds N more found ones on the floor in front of the
##   shelf, asleep: for measuring what they cost (`rave-measure` writes how
##   many there are, how many are awake and how many have labels, and saves
##   what a preview plays to `.shots/rave_preview_song.json` for
##   `tools/render.sh`). `rave-cartridges=no-new-keyboards` takes the
##   party's bass and lead keyboards away, `rave-cartridges=no-slots` hides
##   every slot: for measuring what those cost.
## - `rave-stage=demo`: the stage's instruments hold found cartridges, four
##   on the right side and three on the left (`rave-stage=right` the right
##   side's only); `rave-switch=FRAME` switches the side heard then
##   (`Music.switch_side`, landing on the next bar line: `--realtime`).
## - `rave-rack=demo`: the rack holds a small song of found cartridges
##   (`Rack.fill_demo`); `rave-rack=play` holds it and plays it from the top;
##   `rave-rack=play:3` from section 4; `rave-rack=none` takes the rack away
##   (for measuring what it costs).
## - `rave-pot=hidden`: the Bop Pot in the studio is not drawn (it still runs),
##   for measuring what drawing it costs; `rave-measure` writes what its
##   lights cost either way.
## - `rave-rack-song=PATH`: write what the rack holds, as a song of sections,
##   to PATH (for `tools/render.sh --song PATH`).
##
## The player is driven with `--input` as in the game.

const MAIN: PackedScene = preload("res://src/main.tscn")
const OUT: String = "res://.shots/rave_measure.txt"
## What `rave-stage=demo` puts into the stage's instruments: by the tools'
## names, the right side first.
const STAGE_DEMO: Array[Array] = [
	["drums", "Four to the floor"],
	["bass_keyboard", "Offbeat sub"],
	["keyboard", "Night drive Rhodes"],
	["lead_keyboard", "Marimba steps"],
	["drums_2", "Garage skip"],
	["bass_keyboard_2", "Organ donor"],
	["keyboard_2", "Chord memory stabs"],
]

var _game: Node3D
var _crowd: Crowd
var _sandbox: Sandbox
var _camera: Camera3D = null
var _frame: int = 0
var _stop_at: int = -1
var _play_at: int = -1
## What to do at which frame: each a `[frame, kind, name, value]`.
var _cues: Array[Array] = []
var _measure: bool = false
var _frames: int = 0
var _since: int = 0
var _ran: int = 0
var _spent: int = 0
var _spent_physics: int = 0
var _history: PackedStringArray = PackedStringArray()
var _trace_every: int = 0
var _trace: PackedStringArray = PackedStringArray()
## What `rave-off` switched off (`RaveBench`).
var _off: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_game = MAIN.instantiate()
	add_child(_game)
	_adopt()
	var from: Vector3 = Vector3.INF
	var to: Vector3 = Vector3.ZERO
	var up: Vector3 = Vector3.UP
	var fov: float = 60.0
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"rave-view":
				if value.begins_with("star:"):
					var looks: Array[Vector3] = _star_view(value.trim_prefix("star:").to_int())
					from = looks[0]
					to = looks[1]
				elif _facts().views.has(value):
					# The level's own cameras (its `view` pieces).
					var view: Array = _facts().views[value]
					from = view[0]
					to = view[1]
					fov = view[2]
					if view[3]:
						_take_the_roofs_off(value == "above")
				else:
					push_error("rave-view: this level has no view called %s" % value)
			"rave-camera":
				var numbers: PackedFloat64Array = value.split_floats(",")
				if numbers.size() == 6:
					from = Vector3(numbers[0], numbers[1], numbers[2])
					to = Vector3(numbers[3], numbers[4], numbers[5])
				else:
					push_error("rave-camera wants six numbers")
			"rave-fov":
				fov = value.to_float()
			"rave-stop":
				_stop_at = value.to_int()
			"rave-play":
				_play_at = value.to_int()
			"rave-set":
				var cue: PackedStringArray = value.split(":", true, 1)
				var what: PackedStringArray = cue[1].split("=") if cue.size() > 1 else []
				if what.size() == 2:
					_cues.append([cue[0].to_int(), "set", what[0], what[1].to_float()])
				else:
					push_error("rave-set wants FRAME:NAME=VALUE")
			"rave-mute", "rave-unmute":
				var cue: PackedStringArray = value.split(":", true, 1)
				if cue.size() == 2:
					_cues.append([cue[0].to_int(), pieces[0], cue[1], 0.0])
				else:
					push_error("%s wants FRAME:TRACK" % pieces[0])
			"rave-throw", "rave-drop":
				var cue: PackedStringArray = value.split(":")
				if cue.size() >= 3:
					var speed: float = cue[3].to_float() if cue.size() > 3 else 0.0
					_cues.append([cue[0].to_int(), pieces[0], cue[1], cue[2].to_float(), speed])
				else:
					push_error("%s wants FRAME:KIND:ALIEN" % pieces[0])
			"rave-lift":
				var cue: PackedStringArray = value.split(":")
				var bars: float = cue[1].to_float() if cue.size() > 1 else Sandbox.MOMENT_BARS
				_cues.append([cue[0].to_int(), "rave-lift", "", bars])
			"rave-knock":
				_cues.append([value.to_int(), "rave-knock", "", 0.0])
			"rave-list":
				_list()
			"rave-bring":
				var cue: PackedStringArray = value.split(":")
				var index: int = clampi(cue[0].to_int(), 0, _crowd.aliens.size() - 1)
				var ahead: float = cue[1].to_float() if cue.size() > 1 else 1.2
				var spot: Vector3 = _player_spot() + Vector3(0.0, 0.0, -ahead)
				_crowd.move(_crowd.aliens[index], spot, PI)
			"rave-place":
				_place_player(value.split(","))
			"rave-things":
				if value == "none":
					_sandbox.pool.clear()
				else:
					_scatter(value.to_int())
			"rave-watch":
				var cue: PackedStringArray = value.split(":")
				var index: int = clampi(cue[0].to_int(), 0, _crowd.aliens.size() - 1)
				var far: float = cue[1].to_float() if cue.size() > 1 else 4.5
				var spot: Vector3 = _crowd.aliens[index].home
				from = spot + Vector3(far * 0.75, 1.3, far * 0.66)
				to = spot + Vector3(0.0, 0.8, 0.0)
			"rave-measure":
				_measure = true
				_since = Time.get_ticks_usec()
				RaveBench.time_the_renderer(get_viewport())
			"rave-bench":
				var cue: PackedStringArray = value.split(":")
				var frames: int = cue[1].to_int() if cue.size() > 1 else 300
				add_child(RaveBench.new(_game, _crowd, cue[0].to_int(), frames))
			"rave-trace":
				_trace_every = maxi(value.to_int(), 1)
			"rave-off":
				_off = value.split(",", false)
				_cues.append([3, "rave-off", value, 0.0])
				RaveBench.take_back(_game, _crowd, _off)
			"rave-sit":
				var cue: PackedStringArray = value.split(":", true, 1)
				if cue.size() == 2:
					_cues.append([cue[0].to_int(), "rave-sit", cue[1], 0.0])
				else:
					push_error("rave-sit wants FRAME:GEAR")
			"rave-near":
				_crowd.split.near_most = value.to_int()
				_crowd.split.near_dark = value.to_int()
			"rave-mark-far":
				_crowd.far.mark = Color(1.0, 0.25, 0.2)
				_crowd.far.mark_rough = Color(0.15, 0.45, 1.0)
			"rave-gaze":
				var lines: GazeLines = GazeLines.new()
				lines.crowd = _crowd
				lines.player = _game.get("player")
				add_child(lines)
			"rave-hud":
				(_game.get("hud") as Hud).visible = value != "hidden"
			"rave-hand":
				_cues.append([1, "rave-hand", value, 0.0])
			"rave-star":
				var cue: PackedStringArray = value.split(":")
				if cue.size() >= 3:
					var how: String = cue[3] if cue.size() > 3 else ""
					_cues.append(
						[cue[0].to_int(), "rave-star", how, cue[1].to_float(), cue[2].to_int()]
					)
				else:
					push_error("rave-star wants FRAME:ALIEN:SPOT")
			"rave-fire":
				var cue: PackedStringArray = value.split(":")
				if cue.size() == 2:
					_cues.append([cue[0].to_int(), "rave-fire", cue[1], 0.0])
			"rave-slot":
				var cue: PackedStringArray = value.split(":", true, 2)
				if cue.size() == 3:
					_cues.append([cue[0].to_int(), "rave-slot", cue[2], 0.0, cue[1]])
				else:
					push_error("rave-slot wants FRAME:GEAR:NAME")
			"rave-light":
				var cue: PackedStringArray = value.split(":")
				if cue.size() >= 3:
					var now: String = cue[3] if cue.size() > 3 else ""
					_cues.append([cue[0].to_int(), "rave-light", cue[2], 0.0, cue[1], now])
				else:
					push_error("rave-light wants FRAME:KIND:SOCKET")
			"rave-unlight":
				var cue: PackedStringArray = value.split(":")
				_cues.append([cue[0].to_int(), "rave-unlight", cue[cue.size() - 1], 0.0])
			"rave-lights":
				_cues.append([3, "rave-lights", value, 0.0])
			"rave-light-cost":
				var cue: PackedStringArray = value.split(":")
				var cycles: int = cue[1].to_int() if cue.size() > 1 else 3
				add_child(LightCost.new(_game, cue[0].to_int(), cycles))
			"rave-hand-light":
				_cues.append([1, "rave-hand-light", value, 0.0])
			"rave-finds":
				_cues.append([value.to_int(), "rave-finds", "", 0.0])
			"rave-god":
				var cue: PackedStringArray = value.split(":", true, 1)
				if cue.size() == 2:
					_cues.append([cue[0].to_int(), "rave-god", cue[1], 0.0])
				else:
					push_error("rave-god wants FRAME:ID, FRAME:ID=VALUE, FRAME:open or FRAME:close")
			"rave-cartridges":
				_cues.append([2, "rave-cartridges", value, 0.0])
			"rave-rack":
				_cues.append([3, "rave-rack", value, 0.0])
			"rave-stage":
				_cues.append([3, "rave-stage", value, 0.0])
			"rave-switch":
				_cues.append([int(value), "rave-switch", value, 0.0])
			"rave-rack-song":
				_cues.append([5, "rave-rack-song", value, 0.0])
			"rave-pot":
				_cues.append([3, "rave-pot", value, 0.0])
			"rave-studio-song":
				var studio: SongPlayer = (_game.get("studio") as Studio).music
				studio.open_song(value)
				studio.set_playing(true)
			"rave-song":
				Music.open_song(value)
				Music.set_playing(true)
			"rave-ends":
				Music.goes_round = false
			"rave-jump":
				var cue: PackedStringArray = value.split(":")
				var now: String = cue[2] if cue.size() > 2 else ""
				_cues.append(
					[
						cue[0].to_int(),
						"rave-jump",
						now,
						cue[1].to_float() if cue.size() > 1 else 0.0
					]
				)
	_off_after_sitting()
	if from != Vector3.INF:
		_camera = Camera3D.new()
		_camera.fov = fov
		add_child(_camera)
		_camera.look_at_from_position(from, to, up)
		_camera.make_current()


## `rave-off` with `rave-sit`: switched off a few frames after the player
## sat down (sitting wakes the studio's instruments, and the hall's).
func _off_after_sitting() -> void:
	var sat: int = -1
	for cue: Array in _cues:
		if cue[1] == "rave-sit":
			sat = maxi(sat, cue[0])
	for cue: Array in _cues:
		if cue[1] == "rave-off" and sat >= 0:
			cue[0] = maxi(cue[0], sat + 5)


## `rave-sit`: the player sits at the gear the tools call that.
func _sit(gear: String) -> void:
	for focusable: Focusable in _game.get("gear"):
		var instrument: Instrument = focusable as Instrument
		if instrument != null and instrument.gear_name == gear:
			_game.call("focus", instrument)
			return
	push_error("rave-sit: no gear called %s" % gear)


## The game's room and sandbox: the game made here, or the one that took its
## place (the god mode panel loads another level by building the game again).
func _adopt() -> void:
	if not is_instance_valid(_game) or not _game.is_inside_tree():
		for child: Node in get_children():
			if child.scene_file_path == MAIN.resource_path:
				_game = child
	for child: Node in _game.get_children():
		if child is PartyRoom:
			_crowd = (child as PartyRoom).crowd
		elif child is Sandbox:
			_sandbox = child


## `rave-god`: the god mode panel opened or closed, or one of its entries
## pressed, or set to a number.
func _god(what: String) -> void:
	var god: GodMode = _game.get("god")
	if what == "close":
		god.close()
	elif what == "open" or what.begins_with("open:"):
		god.open(what.trim_prefix("open").trim_prefix(":"))
	elif what.contains("="):
		if not god.set_value(StringName(what.get_slice("=", 0)), what.get_slice("=", 1).to_float()):
			push_error("rave-god: nothing to set called %s" % what.get_slice("=", 0))
	elif not god.press(StringName(what)):
		push_error("rave-god: nothing to press called %s" % what)


func _process(_delta: float) -> void:
	_frame += 1
	if not is_instance_valid(_game) or not _game.is_inside_tree():
		_adopt()
	if _frame == _stop_at:
		Music.set_playing(false)
	elif _frame == _play_at:
		Music.set_playing(true)
	for cue: Array in _cues:
		if cue[0] != _frame:
			continue
		var track: int = Music.song.track_index(StringName(cue[2]))
		match cue[1]:
			"set":
				Music.set_param(cue[2], cue[3])
			"rave-mute":
				Music.set_mute(track, true)
			"rave-unmute":
				Music.set_mute(track, false)
			"rave-throw":
				_throw(cue[2], int(cue[3]), cue[4], false)
			"rave-drop":
				_throw(cue[2], int(cue[3]), 0.0, true)
			"rave-lift":
				Liftoff.toggle(cue[3])
			"rave-jump":
				Music.jump_to(int(cue[3]), cue[2] == "now")
			"rave-hand":
				_hand(cue[2])
			"rave-star":
				var alien: Alien = _crowd.aliens[clampi(int(cue[3]), 0, _crowd.aliens.size() - 1)]
				var calm: Variant = null
				if cue[2] == "calm" or cue[2] == "show":
					calm = cue[2] == "calm"
				_crowd.stars.put(alien, cue[4], calm)
			"rave-fire":
				(_game.get("room") as PartyRoom).club.fire(StringName(cue[2]))
			"rave-god":
				_god(cue[2])
			"rave-slot":
				_slam(cue[2], cue[4])
			"rave-sit":
				_sit(cue[2])
			"rave-light":
				RaveLights.hang(_game, cue[4], cue[2], cue[5] == "now")
			"rave-unlight":
				RaveLights.knock_out(_game, cue[2])
			"rave-lights":
				RaveLights.only(_game, cue[2])
			"rave-hand-light":
				RaveLights.hand(_game, cue[2])
			"rave-finds":
				_sandbox.new_cartridges()
			"rave-cartridges":
				_cartridges_for_measuring(cue[2])
			"rave-rack":
				_rack(cue[2])
			"rave-stage":
				_fill_stage(cue[2])
			"rave-switch":
				Music.switch_side()
			"rave-pot":
				(_game.get("studio") as Studio).pot.visible = cue[2] != "hidden"
			"rave-off":
				RaveBench.switch_off(_game, _crowd, _room(), _off)
			"rave-rack-song":
				var file: FileAccess = FileAccess.open(cue[2], FileAccess.WRITE)
				if file != null:
					file.store_string((_game.get("rack") as Rack).sections_text())
			"rave-knock":
				for alien: Alien in _crowd.aliens:
					var away: Vector3 = Vector3(
						sin(alien.home.x * 7.0), 0.0, cos(alien.home.z * 5.0)
					)
					_crowd.knock(alien, away * 2.5 + Vector3.UP * 2.5, Vector3.UP.cross(away) * 6.0)
	if _off.has("near") and _crowd != null:
		RaveBench.hide_the_near(_crowd)
	if _measure and _crowd != null:
		_measure_frame()
	if _trace_every > 0 and _frame % _trace_every == 0:
		_trace_frame()


func _trace_frame() -> void:
	var player: Player = _game.get("player")
	var near: Focusable = _game.call("nearest_in_reach")
	var focused: Variant = _game.get("focused")
	(
		_trace
		. append(
			(
				"frame %d: at %.2f, %.2f, %.2f  eye %.2v  on floor %s  reach %s  focused %s"
				% [
					_frame,
					player.global_position.x,
					player.global_position.y,
					player.global_position.z,
					get_viewport().get_camera_3d().global_position,
					player.is_on_floor(),
					near.name if near != null else "-",
					(focused as Node).name if focused != null else "-",
				]
			)
		)
	)
	var file: FileAccess = FileAccess.open(OUT.replace("measure", "trace"), FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(_trace) + "\n")


## The player somewhere else, facing a way, maybe with a thing in front.
func _place_player(cue: PackedStringArray) -> void:
	if cue[0].begins_with("star:"):
		var by: Vector4 = _by_the_star(cue[0].trim_prefix("star:").to_int())
		var named: PackedStringArray = [str(by.x), str(by.y), str(by.z), str(by.w)]
		named.append_array(cue.slice(1))
		cue = named
	elif _facts().markers.has(cue[0]):
		# The level's own places: its markers, its doors, where each piece of
		# gear's player stands.
		var place: Vector4 = _facts().markers[cue[0]]
		var named: PackedStringArray = [str(place.x), str(place.y), str(place.z), str(place.w)]
		named.append_array(cue.slice(1))
		cue = named
	if cue.size() < 4:
		push_error("rave-place wants X,Y,Z,DEGREES or a place's name")
		return
	var player: Player = _game.get("player")
	var rig: CameraRig = _game.get("rig")
	player.global_position = Vector3(cue[0].to_float(), cue[1].to_float(), cue[2].to_float())
	rig.yaw = deg_to_rad(cue[3].to_float())
	player.body.rotation.y = rig.yaw
	if cue.size() > 4:
		var kind: ThingKind = ThingKinds.named(StringName(cue[4]))
		var ahead: Vector3 = Basis(Vector3.UP, rig.yaw) * Vector3(0.0, 0.0, -1.1)
		var at: Vector3 = player.global_position + ahead
		at.y += -kind.bounds.position.y + 0.01
		_sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at))


## Where the player stands by star spot `index`, facing it (degrees, as the
## level's places): behind one whose audience is in front of it (on the
## stand, at the playground's front spots), on the floor on the +Z side of
## one out in the hall.
func _by_the_star(index: int) -> Vector4:
	var spots: Array[StarSpot] = PartyRoom.star_spots()
	var spot: StarSpot = spots[clampi(index, 0, spots.size() - 1)]
	if not spot.round:
		var ahead: Vector3 = Vector3(-sin(spot.facing), 0.0, -cos(spot.facing))
		var behind: Vector3 = spot.at - ahead * (spot.radius + 0.55)
		var floor_there: float = PartyRoom.ground(behind.x, behind.z)
		return Vector4(behind.x, floor_there, behind.z, rad_to_deg(spot.facing))
	var out: float = spot.radius + Player.RADIUS + 0.35
	var at: Vector3 = spot.at + Vector3(0.0, 0.0, out)
	return Vector4(at.x, 0.0, at.z, 0.0)


## A camera on star spot `index` from where its audience stands: from the
## floor in front of one at the stand, from the studio's side of one out in
## the hall; looking at where its star's middle would be.
func _star_view(index: int) -> Array[Vector3]:
	var spots: Array[StarSpot] = PartyRoom.star_spots()
	var spot: StarSpot = spots[clampi(index, 0, spots.size() - 1)]
	var aim: Vector3 = spot.at + Vector3(0.0, 0.8, 0.0)
	var ahead: Vector3 = Vector3(-sin(spot.facing), 0.0, -cos(spot.facing))
	var eye: Vector3 = spot.at + ahead * 6.5
	eye.y = spot.at.y + 2.4
	return [eye, aim]


## The rack filled with the demo song, maybe playing; or taken away.
func _rack(how: String) -> void:
	var rack: Rack = _game.get("rack")
	if how == "none":
		_game.get("gear").erase(rack)
		rack.queue_free()
		return
	rack.fill_demo()
	if how.begins_with("play"):
		var pieces: PackedStringArray = how.split(":")
		rack.transport.launch(pieces[1].to_int() if pieces.size() > 1 else 0)


## Fewer cartridges, no labels, or more cartridges, for measuring.
func _cartridges_for_measuring(how: String) -> void:
	var cartridges: Cartridges = _game.get("cartridges")
	match how:
		"none":
			cartridges.pool.clear()
			cartridges.box.set_physics_process(false)
		"no-new-keyboards":
			for called: String in ["bass_keyboard", "lead_keyboard"]:
				var keyboard: Node = _game.get(called)
				_game.get("gear").erase(keyboard)
				keyboard.queue_free()
		"no-slots":
			for slot: Node in get_tree().get_nodes_in_group(GearSlot.GROUP):
				slot.visible = false
				slot.process_mode = Node.PROCESS_MODE_DISABLED
		"unlabelled":
			cartridges.labels.most = 0
			cartridges.labels.refresh()
		_:
			var extra: int = how.to_int()
			var found: Array[Cartridge] = cartridges.found
			for index: int in extra:
				var cartridge: Cartridge = found[index % found.size()]
				var kind: ThingKind = CartridgeKinds.for_cartridge(cartridge)
				var row: int = index / 14
				# (In the studio's own space, wherever the level has it.)
				var at: Vector3 = Vector3(
					-5.2 + row * 0.3, -kind.bounds.position.y + 0.002, 15.9 + (index % 14) * 0.28
				)
				var studio: Transform3D = (_game.get("studio") as Studio).transform
				var thing: CartridgeThing = cartridges.pool.take_cartridge(
					cartridge, studio * Transform3D(Basis(Vector3.UP, PI / 2.0), at)
				)
				thing.home = thing.global_transform
			cartridges.settle()


## A cartridge by its name, off the shelf, or an empty one out of the crate.
func _cartridge(called: String) -> CartridgeThing:
	var cartridges: Cartridges = _game.get("cartridges")
	if called == "empty":
		var empties: Array[CartridgeThing] = cartridges.box.empties()
		return empties[0] if not empties.is_empty() else null
	var found: Array[CartridgeThing] = cartridges.named(called)
	if found.is_empty():
		push_error("there is no cartridge called %s" % called)
		return null
	return found[0]


## A cartridge hanging in front of the player's chest, to be grabbed.
func _hand(called: String) -> void:
	var thing: CartridgeThing = _cartridge(called)
	if thing == null:
		return
	var player: Player = _game.get("player")
	var facing: Basis = player.body.global_transform.basis
	var at: Vector3 = player.global_position - facing.z * 0.75 + Vector3(0.0, 0.9, 0.0)
	thing.freeze = true
	thing.global_transform = Transform3D(facing, at)


## A cartridge flying into an instrument's slot, from just above it.
func _slam(called: String, gear: String) -> void:
	var thing: CartridgeThing = _cartridge(called)
	var slot: GearSlot = null
	for focusable: Focusable in _game.get("gear"):
		var instrument: Instrument = focusable as Instrument
		if instrument != null and instrument.gear_name == gear:
			slot = instrument.slot
	if thing == null or slot == null:
		push_error("rave-slot: no %s, or no slot on %s" % [called, gear])
		return
	var over: Vector3 = slot.mouth() + slot.global_transform.basis.z * 0.5 + Vector3.UP * 0.6
	thing.global_transform = Transform3D(slot.global_transform.basis, over)
	thing.linear_velocity = (slot.mouth() - over).normalized() * 3.0
	slot.catch(thing)


## Where the player stands now: where they came in, or where `rave-place`
## put them, if it came first.
func _player_spot() -> Vector3:
	var player: Player = _game.get("player")
	return Vector3(player.global_position.x, 0.0, player.global_position.z)


func _room() -> PartyRoom:
	for child: Node in _game.get_children():
		if child is PartyRoom:
			return child
	return null


## What the game knows of the level it is in.
func _facts() -> LevelFacts:
	return _room().facts


## For a view from above: no ceilings, and (`bars_too`) none of the bars of
## light under the hall's, in front of the lens.
func _take_the_roofs_off(bars_too: bool) -> void:
	for roof: Node3D in [_room().ceiling, _room().lobby_ceiling]:
		if roof != null:
			roof.visible = false
	(_game.get("studio") as Studio).roof.visible = false
	if bars_too:
		for piece: LevelPiece in _room().pieces:
			if piece is LightBarsPiece:
				piece.visible = false


func _list() -> void:
	var lines: PackedStringArray = PackedStringArray()
	for index: int in _crowd.aliens.size():
		var alien: Alien = _crowd.aliens[index]
		lines.append(
			(
				"alien %d: seed %d, %.2f m tall, %.1f kg, at %.1f, %.1f (%s)"
				% [
					index,
					alien.recipe.seed,
					alien.tall,
					alien.weight,
					alien.home.x,
					alien.home.z,
					alien.style.describe()
				]
			)
		)
	var file: FileAccess = FileAccess.open(OUT.replace("measure", "list"), FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")


## A thing flying at an alien, or falling on its head.
func _throw(id: String, index: int, speed: float, from_above: bool) -> void:
	var kind: ThingKind = ThingKinds.named(StringName(id))
	var alien: Alien = _crowd.aliens[clampi(index, 0, _crowd.aliens.size() - 1)]
	if from_above:
		var over: Vector3 = alien.position + Vector3(0.0, alien.tall + 1.6, 0.0)
		_sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, over))
		return
	if speed <= 0.0:
		speed = Grabber.THROW_SPEED / (1.0 + kind.mass / Grabber.ARMS)
	var at: Vector3 = alien.position + Vector3(0.0, alien.tall * 0.6 + 0.35, 2.5)
	var flight: Vector3 = Vector3(0.0, 1.6, -speed)
	_sandbox.pool.take(kind, Transform3D(Basis.IDENTITY, at), flight, Vector3(-4.0, 0.0, 1.0))


## More things lying about, wherever there is room.
func _scatter(count: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	_sandbox.pool.cap = maxi(_sandbox.pool.cap, _sandbox.pool.things.size() + count)
	for index: int in count:
		var kind: ThingKind = ThingKinds.named(ThingKinds.IDS[index % ThingKinds.IDS.size()])
		var at: Vector3 = Vector3.ZERO
		# Not inside a guest, if there is room: anywhere from the packed floor's
		# front to the hall's far end.
		var hall: AABB = _facts().hall
		for attempt: int in 30:
			at = Vector3(
				rng.randf_range(hall.position.x + 1.5, hall.end.x - 1.5),
				0.0,
				rng.randf_range(_facts().packed.position.y, hall.end.z - 1.5)
			)
			var free: bool = PartyRoom.ground(at.x, at.z) == 0.0
			for alien: Alien in _crowd.aliens:
				if alien.home.distance_to(at) < alien.radius + kind.radius:
					free = false
					break
			if free:
				break
		at.y = -kind.bounds.position.y + 0.05
		_sandbox.pool.take(kind, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), at))


## Average over a second what a frame costs, and write it down.
func _measure_frame() -> void:
	_frames += 1
	_ran += _crowd.ran
	_spent += _crowd.spent
	_spent_physics += _crowd.spent_on_physics
	if _frames < 60:
		return
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _since) / 1000.0 / _frames
	var lines: PackedStringArray = [
		"aliens: %d%s" % [_crowd.aliens.size(), " (plain: no tricks)" if _crowd.plain else ""],
		(
			"crowd made in: %.0f ms"
			% (_crowd.get("made_in") / 1000.0 if _crowd.get("made_in") != null else -1.0)
		),
		"frame: %.2f ms (%.0f a second)" % [frame_ms, 1000.0 / frame_ms],
		"of it the crowd's script: %.2f ms" % (_spent / 1000.0 / _frames),
		"aliens run a frame: %.1f" % (_ran / float(_frames)),
		"the crowd's physics script: %.2f ms" % (_spent_physics / 1000.0 / _frames),
		(
			"physics frame: %.2f ms"
			% (Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
		),
		(
			"renderer, last frame: %.2f ms on the processor, %.2f ms on the card"
			% [RaveBench.render_times(get_viewport()).x, RaveBench.render_times(get_viewport()).y]
		),
		"bodies lent: %d, of them loose: %d" % [_crowd.bodies_lent(), _crowd.bodies_loose()],
		"things: %d, awake: %d" % [_sandbox.pool.things.size(), _awake()],
		_cartridge_line(),
		"the rack's lights: %.3f ms" % (RackBody.spent_usec / 1000.0 / _frames),
		(
			"the pot's lights: %.3f ms"
			% ((_game.get("studio") as Studio).pot.lights.cost_usec / 1000.0)
		),
		"gravity: %.2f%s" % [Gravity.level, " (lift-off)" if Liftoff.up else ""],
		_god_line(),
		"draw calls: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects drawn: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"triangles: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"nodes: %d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	]
	var file: FileAccess = FileAccess.open(OUT, FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	# And one line a second, to see how it goes over a run.
	_history.append(
		(
			"frame %d: %.2f ms, crowd %.2f + %.2f ms, loose %d, awake %d, gravity %.2f"
			% [
				_frame,
				frame_ms,
				_spent / 1000.0 / _frames,
				_spent_physics / 1000.0 / _frames,
				_crowd.bodies_loose(),
				_awake(),
				Gravity.level
			]
		)
	)
	var story: FileAccess = FileAccess.open(OUT.replace(".txt", "_log.txt"), FileAccess.WRITE)
	if story != null:
		story.store_string("\n".join(_history) + "\n")
	_frames = 0
	RackBody.spent_usec = 0
	_ran = 0
	_spent = 0
	_spent_physics = 0
	_since = now


## What the god mode panel's script took a frame since the last line (its
## frames and its drawing), and how often it was drawn.
func _god_line() -> String:
	var god: GodMode = _game.get("god")
	var panel: GodPanel = god.panel
	var said: String = (
		"the god mode panel: %s, %.3f ms a frame, drawn in %d frames of %d"
		% [
			"up" if god.is_open() else "shut",
			panel.spent_usec / 1000.0 / _frames,
			panel.draws,
			_frames
		]
	)
	panel.spent_usec = 0
	panel.draws = 0
	return said


func _cartridge_line() -> String:
	var cartridges: Cartridges = _game.get("cartridges")
	# What the preview plays, as a song file, to time its engine offline
	# (`tools/render.sh --song .shots/rave_preview_song.json`).
	if cartridges.preview.player != null:
		cartridges.preview.player.song.save_file(OUT.replace("measure.txt", "preview_song.json"))
	var awake: int = 0
	for thing: Thing in cartridges.pool.things:
		awake += 0 if thing.sleeping or thing.freeze else 1
	return (
		"cartridges: %d, awake: %d, labels lent: %d, preview playing: %s (made in %.1f ms)"
		% [
			cartridges.pool.things.size(),
			awake,
			cartridges.labels.lent(),
			cartridges.preview.player != null,
			cartridges.preview.made_in_usec / 1000.0
		]
	)


func _awake() -> int:
	var count: int = 0
	for thing: Thing in _sandbox.pool.things:
		if not thing.sleeping:
			count += 1
	return count


## Found cartridges into the stage's instruments (`STAGE_DEMO`): `demo` both
## sides, `right` the right side's only.
func _fill_stage(which: String) -> void:
	var things: Cartridges = _game.get("cartridges") as Cartridges
	for entry: Array in STAGE_DEMO:
		var instrument: Instrument = _game.get(entry[0]) as Instrument
		if instrument == null or instrument.slot == null:
			continue
		if which == "right" and int(instrument.get_meta(&"stage_side", 1)) != 1:
			continue
		for thing: CartridgeThing in things.named(entry[1]):
			if thing.slot == null and not thing.held:
				instrument.slot.insert(thing)
				break
