extends Node3D
## Dev-only: a line-up of creatures, for looking at what the ranges in
## `CreatureRanges` produce. A grid of them from consecutive seeds, every
## other row walking on the spot, in plain light, each with its seed written
## under it.
##
##     tools/shot.sh res://dev/lineup.tscn
##     tools/shot.sh --arg lineup-seed=200 --arg lineup-count=40 res://dev/lineup.tscn
##
## What `--arg` can set (or change the constants below):
## - `lineup-seed=N`: the first seed.
## - `lineup-count=N`: how many creatures.
## - `lineup-seeds=3,41,7`: these creatures, instead of consecutive seeds.
## - `lineup-columns=N`: how many in a row.
## - `lineup-walk=none|rows|all`: who walks on the spot (rows: every other
##   row).
## - `lineup-turn=DEGREES`: turn them all: 0 faces the camera, 90 shows their
##   left side, 180 their backs.
## - `lineup-player`: the player instead, from the front, the side and the
##   back; walking with `lineup-walk=all`.
## - `lineup-close`: the camera low and near the front row.
## - `lineup-sit`: they sit, on nothing, half a metre up.
## - `lineup-dance`: they are `Alien`s and dance to the song that is playing,
##   each with what its dance is made of written under it. Nobody walks.
##   Needs `--realtime`, as everything that follows the music does.
## - `lineup-move=arms:FISH,VOGUE,FLAIL` (with `lineup-dance`): every alien
##   dances one figure of these moves, the first alien the first, the second
##   the second and round again (`groove:`, `arms:`, `head:` or `accent:`,
##   names as in `DanceStyle`; several parts with `|`:
##   `groove:JELLY|arms:SWING`), the rest of its dance its own: for looking
##   at one move on many bodies, or many moves side by side.
## - `lineup-stop=FRAME`, `lineup-play=FRAME`: stop the music at that frame,
##   and start it again: how they stand about, and how they pick it up.
## - `lineup-stage=side|front|back`: no line-up, but the real `Player` on a
##   tiled floor with a camera that stays beside, in front of or behind it,
##   to look at how it starts, stops, turns and jumps. Drive it with
##   `--input` (forward is away from the `back` camera, as in the game):
##   `tools/shot.sh --realtime --arg lineup-stage=side res://dev/lineup.tscn`
##   `    --input 30:move_right+,90:move_right-,120:jump --frames 40,50,60`
## - `lineup-gravity=0.2`: on the stage, the world's gravity against normal.
## - `lineup-items=all|PARTY_HAT,SHADES`: what creatures wear (`Item`), every
##   one of these items in every finish, on a few bodies (`lineup-seeds`,
##   or `ITEM_BODIES`): one item is a row of finishes for each body, several
##   are a row of finishes for each item, the bodies taking turns.
## - `lineup-finish=all|GLOWING,NEON`: only these finishes; with one finish
##   and several items, a row of items for each body; one item in one finish
##   is a row of bodies.
## - `lineup-light=dark`: a dark room with bloom, as the party is, to see
##   what glows.
## - `lineup-wear=TOP_HAT:METALLIC`: with `lineup-player`, the player wears
##   that (`PlayerBody.wearing`).
## - `lineup-measure`: every second, write what the line-up costs (frame
##   time, draw calls, nodes) to `.shots/lineup_measure.txt`.
##   Run it without `--realtime` and with a few hundred creatures:
##   `tools/shot.sh --frames 300 --arg lineup-count=300 --arg lineup-columns=20`
##   `    --arg lineup-measure res://dev/lineup.tscn`
##
## Run it with `--realtime` to see them move at the right speed between
## frames; without it frames are still 1/60 s apart.

const SEED: int = 1
const COUNT: int = 24
const COLUMNS: int = 8
const SPACING: Vector2 = Vector2(1.9, 3.4)
## Closer side by side for what they wear: it is their heads that matter.
const ITEM_SPACING: float = 1.35
const WALK_SPEED: float = 2.4
const BACKDROP: Color = Color(0.1, 0.105, 0.14)
const FLOOR: Color = Color(0.2, 0.2, 0.25)
const VIEW_ANGLE: float = 26.0
## The bodies items are shown on: two eyes, eyes on stalks, a row of five, a
## box with eyes one above the other, one big eye, antennae.
const ITEM_BODIES: PackedInt32Array = [20, 17, 12, 16, 5]
## `lineup-finish` takes patterns too (`DOTS`, or `patterns` for all of
## them): those are the pattern finish in that pattern.
const PATTERN_FROM: int = 100
## Where the stage's camera is from the player.
const STAGE_VIEWS: Dictionary[String, Vector3] = {
	"side": Vector3(0.0, 1.1, 5.2),
	"front": Vector3(0.6, 1.2, -5.2),
	"back": Vector3(0.0, 1.9, 4.6),
}

var _seed: int = SEED
var _count: int = COUNT
var _seeds: PackedInt32Array = PackedInt32Array()
var _columns: int = COLUMNS
var _walk: String = "rows"
var _turn: float = 0.0
var _player: bool = false
var _close: bool = false
var _sit: bool = false
var _dance: bool = false
var _dancers: Array[Alien] = []
## `lineup-move`: by part, the names of the moves the aliens take turns at.
var _moves: Dictionary[String, PackedStringArray] = {}
var _stop_at: int = -1
var _play_at: int = -1
var _frame: int = 0
var _stage: String = ""
var _gravity: float = 1.0
var _actor: Player = null
var _stage_camera: Camera3D = null
var _measure: bool = false
var _measured_frames: int = 0
var _measured_since: int = 0
var _items: Array = []
var _finishes: Array = []
var _dressed: Array[Item] = []
var _dark: bool = false


func _ready() -> void:
	for arg: String in OS.get_cmdline_user_args():
		var pieces: PackedStringArray = arg.trim_prefix("--").split("=")
		var value: String = pieces[1] if pieces.size() > 1 else ""
		match pieces[0]:
			"lineup-seed":
				_seed = value.to_int()
			"lineup-count":
				_count = maxi(value.to_int(), 1)
			"lineup-seeds":
				for one: String in value.split(",", false):
					_seeds.append(one.to_int())
			"lineup-columns":
				_columns = maxi(value.to_int(), 1)
			"lineup-walk":
				_walk = value
			"lineup-turn":
				_turn = deg_to_rad(value.to_float())
			"lineup-player":
				_player = true
			"lineup-close":
				_close = true
			"lineup-sit":
				_sit = true
			"lineup-dance":
				_dance = true
				_walk = "none"
			"lineup-move":
				for part: String in value.split("|"):
					var named: PackedStringArray = part.split(":")
					if named.size() == 2:
						_moves[named[0]] = named[1].to_upper().split(",")
			"lineup-stop":
				_stop_at = value.to_int()
			"lineup-play":
				_play_at = value.to_int()
			"lineup-stage":
				_stage = value
			"lineup-gravity":
				_gravity = value.to_float()
			"lineup-measure":
				_measure = true
				_measured_since = Time.get_ticks_usec()
			"lineup-items":
				_items = _names(Item.Kind, value)
				_items.erase(Item.Kind.NONE)
			"lineup-finish":
				_finishes = _names(Item.Finish, value) + _patterns(value)
			"lineup-light":
				_dark = value == "dark"
			"lineup-wear":
				PlayerBody.wearing = PlayerBody.wearing_from(value)
	if not _items.is_empty():
		_lay_out_items()
	elif not _seeds.is_empty():
		_count = _seeds.size()
	if _player:
		_count = 3
		_columns = 3
	_columns = mini(_columns, _count)
	_build_studio()
	if not _stage.is_empty():
		_build_stage()
		return
	for index: int in _count:
		_add(index)
	_place_camera()


func _add(index: int) -> void:
	var column: int = index % _columns
	var row: int = index / _columns
	var rows: int = ceili(_count / float(_columns))
	var creature: Creature
	var label: String
	var turn: float = _turn
	var walking: bool = _walk == "all" or (_walk == "rows" and row % 2 == 1)
	if _player:
		creature = PlayerBody.new()
		creature.self_driven = true
		turn = [0.0, PI / 2.0, PI][column % 3]
		label = ["front", "side", "back"][column % 3]
		walking = _walk == "all"
	elif _dance:
		var alien: Alien = Alien.new(_seed_of(index))
		_dancers.append(alien)
		_give_moves(alien.style, index)
		creature = alien
		label = "%d\n%s" % [_seed_of(index), alien.style.describe().replace(", ", "\n")]
	elif not _dressed.is_empty():
		var recipe: CreatureRecipe = CreatureMaker.random(_seed_of(index))
		recipe.worn = [_dressed[index]]
		creature = Creature.new(recipe)
		label = "%s\n%d" % [_dressed[index].describe(), _seed_of(index)]
	else:
		creature = Creature.new(CreatureMaker.random(_seed_of(index)))
		label = str(_seed_of(index))
	# The back row is the first one, so that the seeds read like a page.
	creature.position = Vector3(
		(column - (_columns - 1) * 0.5) * _across(), 0.0, (row - (rows - 1) * 0.5) * SPACING.y
	)
	creature.rotation.y = PI + turn
	if _dance:
		(creature as Alien).place(creature.position, PI + turn)
	if walking:
		creature.treadmill = Vector3(0.0, 0.0, -WALK_SPEED)
	if _sit:
		creature.seated = true
	add_child(creature)

	var text: Label3D = Label3D.new()
	text.text = label
	text.font_size = 34 if _dance or not _dressed.is_empty() else 72
	text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text.pixel_size = 0.004
	text.modulate = Color(1.0, 1.0, 1.0, 0.85)
	text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	text.no_depth_test = true
	text.position = creature.position + Vector3(0.0, 0.12, 0.95)
	add_child(text)


## `lineup-move`: the moves this alien is to dance, as its one figure.
func _give_moves(style: DanceStyle, index: int) -> void:
	if _moves.is_empty():
		return
	var moves: Vector3i = style.figure(0)
	var enums: Dictionary = {
		"groove": DanceStyle.Groove, "arms": DanceStyle.Arms, "head": DanceStyle.Head
	}
	for part: String in _moves:
		var names: PackedStringArray = _moves[part]
		var name: String = names[index % names.size()]
		if part == "accent":
			style.accent = DanceStyle.Accent.get(name, style.accent)
			style.accent_bars = 1
		elif enums.has(part):
			moves[["groove", "arms", "head"].find(part)] = (enums[part] as Dictionary).get(name, 0)
	style.moves = 1
	style.set_figure(0, moves)


## How far apart side by side.
func _across() -> float:
	return ITEM_SPACING if not _dressed.is_empty() else SPACING.x


func _seed_of(index: int) -> int:
	return _seeds[index] if index < _seeds.size() else _seed + index


## Every item asked for in every finish asked for, on the bodies: which
## creature wears what (`_dressed`), and the seeds of their bodies.
func _lay_out_items() -> void:
	var bodies: PackedInt32Array = _seeds if not _seeds.is_empty() else ITEM_BODIES
	if _finishes.is_empty():
		_finishes = Item.Finish.values()
	_seeds = PackedInt32Array()
	if _items.size() == 1 and _finishes.size() == 1:
		# One row: the item on every body.
		_columns = bodies.size()
		for column: int in _columns:
			_seeds.append(bodies[column])
			_dressed.append(_item(_items[0], _finishes[0], column))
	elif _items.size() == 1 or _finishes.size() == 1:
		# A row for each body: of finishes, or of items.
		_columns = maxi(_finishes.size(), _items.size())
		for row: int in bodies.size():
			for column: int in _columns:
				var kind: int = _items[mini(column, _items.size() - 1)]
				var finish: int = _finishes[mini(column, _finishes.size() - 1)]
				_seeds.append(bodies[row])
				_dressed.append(_item(kind, finish, row * 31 + column))
	else:
		# A row for each item, the bodies taking turns.
		_columns = _finishes.size()
		for row: int in _items.size():
			for column: int in _columns:
				_seeds.append(bodies[(row + column) % bodies.size()])
				_dressed.append(_item(_items[row], _finishes[column], row * 31 + column))
	_count = _seeds.size()
	_walk = "none"


## An item of a kind in a finish, or (`PATTERN_FROM` and up) in a pattern.
static func _item(kind: int, finish: int, seed: int) -> Item:
	if finish < PATTERN_FROM:
		return ItemMaker.make(kind, finish, seed)
	var made: Item = ItemMaker.make(kind, Item.Finish.PATTERN, seed)
	made.pattern = (finish - PATTERN_FROM) as Item.Pattern
	return made


## Patterns named among the finishes ("DOTS", "patterns" for all of them),
## as finishes from `PATTERN_FROM` up.
static func _patterns(value: String) -> Array:
	var found: Array = []
	for name: String in value.to_upper().split(",", false):
		for pattern: String in Item.Pattern:
			if name == pattern or name == "PATTERNS":
				found.append(PATTERN_FROM + Item.Pattern[pattern])
	return found


## Values of an enum from "all" or "NAME,NAME".
static func _names(of: Dictionary, value: String) -> Array:
	var found: Array = []
	for name: String in value.to_upper().split(",", false):
		if name == "ALL":
			return of.values()
		if of.has(name):
			found.append(of[name])
	return found


func _build_studio() -> void:
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = BACKDROP
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.9)
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	if _dark:
		# Near enough the party's: dark, a little purple, and bloom.
		env.background_color = Color(0.02, 0.015, 0.04)
		env.ambient_light_color = Color(0.4, 0.34, 0.62)
		env.ambient_light_energy = 0.25
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
		env.glow_enabled = true
		env.glow_bloom = 0.12
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.glow_intensity = 0.8
	var world: WorldEnvironment = WorldEnvironment.new()
	world.environment = env
	add_child(world)

	var key: DirectionalLight3D = DirectionalLight3D.new()
	key.rotation = Vector3(deg_to_rad(-48.0), deg_to_rad(28.0), 0.0)
	key.light_energy = 0.12 if _dark else 1.0
	key.shadow_enabled = true
	add_child(key)
	var fill: DirectionalLight3D = DirectionalLight3D.new()
	fill.rotation = Vector3(deg_to_rad(-20.0), deg_to_rad(-70.0), 0.0)
	fill.light_energy = 0.05 if _dark else 0.35
	fill.light_color = Color(0.7, 0.8, 1.0)
	add_child(fill)

	var floor_colour: Color = FLOOR.darkened(0.8) if _dark else FLOOR
	var ground: MeshInstance3D = Shapes.box(Vector3(200.0, 0.2, 200.0), Shapes.paint(floor_colour))
	ground.position.y = -0.1
	add_child(ground)


## Far enough back to see the whole grid, looking a little down on it.
func _place_camera() -> void:
	var rows: int = ceili(_count / float(_columns))
	var width: float = _columns * _across() + 0.6
	var depth: float = rows * SPACING.y
	var camera: Camera3D = Camera3D.new()
	camera.fov = VIEW_ANGLE
	var aspect: float = 16.0 / 9.0
	var half: float = tan(deg_to_rad(VIEW_ANGLE) * 0.5)
	var for_width: float = width * 0.5 / (half * aspect)
	var for_height: float = (depth * 0.5 + 1.2) * 0.5 / half
	var away: float = maxf(for_width, for_height) + depth * 0.35
	var target: Vector3 = Vector3(0.0, 0.7, 0.0)
	var from: Vector3 = target + Vector3(0.0, away * 0.4, away * 0.92)
	if _close:
		from = Vector3(0.0, 1.1, depth * 0.5 + 4.2)
		target = Vector3(0.0, 0.8, depth * 0.5 - SPACING.y * 0.5)
		camera.fov = 50.0
	elif not _dressed.is_empty() and rows == 1:
		# One row of things worn: close, looking at their heads.
		camera.fov = 30.0
		away = (width - 0.6) * 0.5 / (tan(deg_to_rad(15.0)) * aspect) + 0.4
		target = Vector3(0.0, 0.95, 0.0)
		from = target + Vector3(0.0, away * 0.16, away)
	add_child(camera)
	camera.look_at_from_position(from, target)
	camera.current = true


# --- the stage ---


func _build_stage() -> void:
	var ground: StaticBody3D = Shapes.solid_box(Vector3(200.0, 1.0, 200.0), Shapes.paint(FLOOR))
	ground.position.y = -0.495
	add_child(ground)
	# Tiles, so that it shows how far the player has come.
	var tile: StandardMaterial3D = Shapes.paint(FLOOR.lightened(0.12))
	for x: int in range(-12, 13):
		for z: int in range(-12, 13):
			if (x + z) % 2 == 0:
				continue
			var square: MeshInstance3D = Shapes.box(Vector3(1.0, 0.02, 1.0), tile)
			square.position = Vector3(x, 0.0, z)
			add_child(square)
	_actor = Player.new()
	add_child(_actor)
	_stage_camera = Camera3D.new()
	_stage_camera.fov = 40.0
	add_child(_stage_camera)
	_stage_camera.current = true
	if _gravity != 1.0:
		var space: RID = get_world_3d().space
		var normal: float = ProjectSettings.get_setting("physics/3d/default_gravity")
		PhysicsServer3D.area_set_param(space, PhysicsServer3D.AREA_PARAM_GRAVITY, normal * _gravity)
	_follow_actor()


func _process(delta: float) -> void:
	_frame += 1
	if _frame == _stop_at:
		Music.set_playing(false)
	elif _frame == _play_at:
		Music.set_playing(true)
	# What they wear moves with this clock, dancing or not.
	DanceClock.now().tick(delta)
	if _dance:
		for alien: Alien in _dancers:
			alien.update(delta)
	if _actor != null:
		_follow_actor()
	if _measure:
		_measure_frame()


## Average over a second what a frame costs, and write it down.
func _measure_frame() -> void:
	_measured_frames += 1
	if _measured_frames < 60:
		return
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = (now - _measured_since) / 1000.0 / _measured_frames
	var lines: PackedStringArray = [
		"creatures: %d" % _count,
		"frame: %.2f ms (%.0f a second)" % [frame_ms, 1000.0 / frame_ms],
		"draw calls: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"objects drawn: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME),
		"triangles: %d" % Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		"nodes: %d" % Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
	]
	var file: FileAccess = FileAccess.open("res://.shots/lineup_measure.txt", FileAccess.WRITE)
	if file != null:
		file.store_string("\n".join(lines) + "\n")
	_measured_frames = 0
	_measured_since = now


## The camera keeps its place beside the player across the floor, and does
## not rise with them, so that a jump is seen against the floor.
func _follow_actor() -> void:
	var offset: Vector3 = STAGE_VIEWS.get(_stage, STAGE_VIEWS["side"])
	var at: Vector3 = _actor.global_position
	# In low gravity a jump leaves the picture, so there it goes along.
	if _gravity >= 1.0:
		at.y = 0.0
	_stage_camera.look_at_from_position(at + offset, at + Vector3(0.0, 0.85, 0.0))
