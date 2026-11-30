@tool
class_name StudioScene
extends LevelScene
## A studio as a scene in Godot's editor (iteration 18, package B): the root
## of a studio's scene (`levels/studios/`, the user's `my_levels/studios/`,
## made by `tools/level.sh new-studio NAME`), with the studio's pieces as its
## children, dragged in from the studio's shelf (`levels/kit/studio/`): the
## room, the instruments, the furniture, the library's runs, the book stand,
## the crate. Saving the scene writes its data beside it, as any level's.
##
## While it is open it keeps the pieces on a fine grid (5 cm, quarter turns
## in steps of 15 degrees), each instrument drawn as a stand-in with its name
## and where its player stands, and it draws what the pieces cannot say
## alone: the way each easy machine's cable lies along the floor to the
## instrument it is plugged into, in that instrument's colour with its
## length (red, and said so, where no way is found round what stands in it),
## and what is wrong (a yellow warning on the piece, all of them on the
## root).
##
## Run by itself (F6) it is the game in the starter's hall with this studio
## on its wall (as it is drawn, saved or not), the player just inside its
## door, looking in.
##
## Since package C it counts the instruments against the studio's limits
## (`counts`: six synthesizers and two drum machines with a sound each, and
## how many of the rest), read only in the inspector of the top node and
## written over the room's back wall; a seventh synthesizer or a third drum
## machine is drawn grey, NO TRACK LEFT over it, and warned.
##
## Since package E1 it draws the walk from the door to where each player
## stands (`StudioWalk`), each player's patch green where it gets there and
## red with the reason where it does not, and the air each instrument needs
## (`StudioAir`: a synthesizer's piano roll, a drum machine's slot, the close
## view's camera) faint, red with what is in it; both warned. They are worked
## out again only when a piece moved (`StudioWalk.key_of`), drawn again from
## what was worked out on any other change.

## The hall a studio is walked in.
const STARTER: String = "res://levels/starter.json"
## A cable over this long is said to be long (its rope thins out).
const LONG_CABLE: float = 12.0
## The cables' thickness (and how far off things a way keeps: `StudioCables`'
## own).
const CABLE_GROW: float = StudioCables.CLEARS_BY
const NO_WAY: Color = Color(1.0, 0.25, 0.25)
const COUNTS_COLOR: Color = Color(0.85, 0.9, 1.0)
## The walks from the door; the air an instrument needs, and the same with
## something in it.
const WALK_COLOR: Color = Color(0.4, 1.0, 0.5, 0.75)
const AIR_COLOR: Color = Color(0.75, 0.85, 1.0, 0.08)
const AIR_IN_IT: Color = Color(1.0, 0.25, 0.25, 0.35)

## How many of each kind of instrument it has, against the limits (worked
## out as it is drawn; shown, never saved).
@export var counts: String = ""
## Which genres of cartridges have no bay here (package F2: the runs decide
## what the studio holds; shown, never saved).
@export var shelves: String = ""

## The way each cable lies, by its machine's name (the studio's own space).
var cable_ways: Dictionary[String, PackedVector3Array] = {}
## How many cables have no way along the floor.
var lost: int = 0
## The walk from the door to each player and the air each instrument needs,
## as last worked out, and how many times they have been (package E1).
var walks: StudioWalk = null
var airs: Array[StudioAir.Air] = []
var helped: int = 0

## What they were worked out for (`StudioWalk.key_of`).
var _helped_for: int = 0


func _init() -> void:
	level_name = "My studio"
	guests = 0
	snap = 0.05


## A scene for a studio's file, ready to be packed and saved.
static func for_studio(level: Level, called: String, grid: float = 0.05) -> StudioScene:
	return LevelScene.for_level(level, called, grid, StudioScene.new()) as StudioScene


## What a studio has no use for is not in its inspector (the guests, the
## dots, the run to the stage's laptop).
func _validate_property(property: Dictionary) -> void:
	if property["name"] in ["guests", "show_guests", "show_way"]:
		property["usage"] = PROPERTY_USAGE_STORAGE
	elif property["name"] in ["counts", "shelves"]:
		property["usage"] = PROPERTY_USAGE_EDITOR | PROPERTY_USAGE_READ_ONLY


func _is_studio() -> bool:
	return true


func _said_more() -> String:
	var more: String = ", %d cables drawn, %d with no way; %s" % [cable_ways.size(), lost, counts]
	if walks != null:
		more += (
			"; %d of %d players reached from the door, %d airs drawn, %d with something in them"
			% [walks.reached(), walks.reaches.size(), airs.size(), StudioAir.blocked(airs)]
		)
	return more + "; " + shelves


## The game, in the starter's hall with this studio on its wall as it is
## drawn here (F6), the player just inside its door.
func walk() -> void:
	var studio: Level = to_level()
	_put_away(true)
	var scene: PackedScene = load(MAIN)
	var game: Node = scene.instantiate()
	game.set(&"level", Level.open(STARTER))
	game.set(&"studio_level", studio)
	game.set(&"start_in_studio", true)
	add_child(game)


## The cables' ways along the floor, drawn.
func _draw_helpers() -> void:
	if _helpers != null:
		remove_child(_helpers)
		_helpers.queue_free()
	_helpers = Node3D.new()
	_helpers.name = "Helpers"
	add_child(_helpers, false, Node.INTERNAL_MODE_BACK)
	dots = 0
	run_length = 0.0
	cable_ways.clear()
	lost = 0
	var studio: StudioFacts = facts.studio
	if studio == null:
		return
	_draw_counts(studio.counts(), studio.shelves())
	_draw_walks(studio)
	_draw_airs()
	var floor_way: CableWay = studio.cable_floor(CABLE_GROW)
	floor_way.keep_off = StudioCables.KEEPS_OFF
	for machine: StudioFacts.Placed in studio.of_kind(StudioFacts.EASY):
		var target: StudioFacts.Placed = studio.named(machine.into)
		if target == null:
			continue
		var from: Vector3 = machine.frame * _sign_floor(machine.what)
		var to: Vector3 = target.frame * _jack_floor(target.kind)
		var way: PackedVector3Array = floor_way.between(from, to)
		var tint: Color = _colour_of(target)
		if way.is_empty():
			lost += 1
			way = PackedVector3Array([from, to])
			tint = NO_WAY
			_warn(
				machine.name,
				"no way along the floor to %s: its cable is laid straight" % target.name
			)
		var long: float = CableWay.length(way)
		if long > LONG_CABLE:
			_warn(
				machine.name,
				"its cable is %.1f m long: over %d m it thins out" % [long, LONG_CABLE]
			)
		cable_ways[machine.name] = way
		_draw_cable(way, tint, "%.1f m" % long)


## The counts against the limits, and what has no bay on the shelves: on the
## top node, and in words over the room's back wall.
func _draw_counts(said: String, shelved: String) -> void:
	if said != counts or shelved != shelves:
		counts = said
		shelves = shelved
		notify_property_list_changed()
	# Two counts a line.
	var parts: PackedStringArray = said.split(", ")
	var lines: PackedStringArray = PackedStringArray()
	for index: int in range(0, parts.size(), 2):
		lines.append(", ".join(parts.slice(index, index + 2)))
	lines.append(shelved)
	var words: Label3D = Label3D.new()
	words.text = "\n".join(lines)
	words.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	words.no_depth_test = true
	words.pixel_size = LevelPiece.WORDS * 0.8
	words.modulate = COUNTS_COLOR
	words.outline_size = 6
	var box: StudioBox = facts.studio.box
	words.position = Vector3(box.middle, box.high + 0.7, box.back())
	_helpers.add_child(words)


## Where a machine's cable comes down to the floor, in its own space: under
## its sign (`StudioCables.OUTS`), a little behind it.
static func _sign_floor(what: String) -> Vector3:
	var sign: Vector3 = StudioCables.OUTS.get(what, [Vector3.ZERO])[0]
	return Vector3(sign.x, 0.0, sign.z - 0.3)


## Where a cable comes up off the floor to an instrument's jack, in its own
## space: in front of the jack.
static func _jack_floor(kind: StringName) -> Vector3:
	var jack: Vector3 = (
		StudioCables.DRUMS_JACK if kind == StudioFacts.DRUMS else StudioCables.SYNTH_JACK
	)
	return Vector3(jack.x, 0.0, jack.z + 0.4)


static func _colour_of(target: StudioFacts.Placed) -> Color:
	if target.kind == StudioFacts.SYNTH:
		return SynthPiece.COLOURS.get(target.track, Color.WHITE)
	return DrumMachinePiece.COLOURS[0]


## A warning on a piece, and on the root.
func _warn(called: String, what: String) -> void:
	problems.append("%s: %s" % [called, what])
	var piece: LevelPiece = piece_named(called)
	if piece != null:
		var said: PackedStringArray = piece.problems.duplicate()
		said.append(what)
		piece.problems = said


## A way drawn on the floor, a bar a stretch, its length in words over its
## middle.
func _draw_cable(way: PackedVector3Array, tint: Color, words: String) -> void:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = tint
	_draw_bars(way, paint, 0.05, 0.03)
	_draw_words(words, way[way.size() / 2] + Vector3(0.0, 0.4, 0.0), tint)


## A way along the floor, a bar `wide` a stretch, `lift` over the floor.
func _draw_bars(way: PackedVector3Array, paint: Material, wide: float, lift: float) -> void:
	for index: int in range(1, way.size()):
		var from: Vector3 = way[index - 1]
		var to: Vector3 = way[index]
		var long: float = from.distance_to(to)
		if long < 0.01:
			continue
		var bar: MeshInstance3D = Shapes.box(Vector3(wide, 0.02, long), paint)
		bar.basis = Basis.looking_at((to - from).normalized(), Vector3.UP)
		bar.position = (from + to) / 2.0 + Vector3(0.0, lift, 0.0)
		_helpers.add_child(bar)


func _draw_words(words: String, at: Vector3, tint: Color) -> void:
	var label: Label3D = Label3D.new()
	label.text = words
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.pixel_size = LevelPiece.WORDS
	label.modulate = tint
	label.outline_size = 6
	label.position = at
	_helpers.add_child(label)


## The walk from the door to each player (package E1), worked out again only
## when a piece moved: drawn on the floor where it gets there, and where it
## does not, the player's patch red with the reason (the piece draws it) and
## a warning.
func _draw_walks(studio: StudioFacts) -> void:
	var key: int = StudioWalk.key_of(studio)
	if walks == null or key != _helped_for:
		walks = StudioWalk.of(studio)
		airs = StudioAir.of(studio)
		_helped_for = key
		helped += 1
	for piece: LevelPiece in pieces():
		var gear: StudioGearPiece = piece as StudioGearPiece
		if gear == null:
			continue
		var reach: StudioWalk.Reach = walks.reach_of(String(gear.name))
		var why: String = "" if reach == null or reach.reached else reach.why
		if gear.no_way != why:
			gear.no_way = why
			gear.sketch()
	var paint: StandardMaterial3D = _see_through(WALK_COLOR)
	for reach: StudioWalk.Reach in walks.reaches:
		if reach.reached:
			_draw_bars(reach.way, paint, 0.035, 0.015)
		else:
			_warn(reach.name, reach.said())


## The air each instrument needs, faint, and red with what is in it, said
## over it and warned. A red one is drawn through whatever stands in front of
## it: an air in a wall is inside the wall.
func _draw_airs() -> void:
	var faint: StandardMaterial3D = _see_through(AIR_COLOR)
	var red: StandardMaterial3D = _see_through(AIR_IN_IT)
	red.no_depth_test = true
	for air: StudioAir.Air in airs:
		var in_it: bool = not air.in_it.is_empty()
		var box: MeshInstance3D = Shapes.box(air.box.size, red if in_it else faint)
		box.transform = air.frame * Transform3D(Basis.IDENTITY, air.box.get_center())
		_helpers.add_child(box)
		if in_it:
			_warn(air.name, air.said())
			var over: Vector3 = (
				air.box.get_center() + Vector3(0.0, air.box.size.y / 2.0 + 0.15, 0.0)
			)
			_draw_words(
				"%s IN ITS %s" % [air.in_it.to_upper(), air.what.to_upper()],
				air.frame * over,
				Color(AIR_IN_IT, 1.0)
			)


static func _see_through(tint: Color) -> StandardMaterial3D:
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = tint
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	return paint
