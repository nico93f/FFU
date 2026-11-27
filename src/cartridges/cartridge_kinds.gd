class_name CartridgeKinds
extends RefCounted
## What a cartridge looks like as a thing in the room: read by looking, as
## agreed in the brainstorm.
##
## - **Shape for its kind.** A drum machine's cartridge is wide and squat,
##   stepped at the top like an old console's (landscape); a synth part's is
##   tall and narrow, with grip ridges (portrait).
## - **Colour for where it goes.** The shell is the colour of its lane, the
##   colours the song already gives its tracks: the kick's red for the drum
##   machine, the bass's blue, the keys' teal, the lead's violet.
## - **Found, your own, or empty.** A found one has a printed white label
##   with a band of its colour across the top; one of your own a yellow
##   sticker put on a little crooked; an empty one is grey all over with a
##   blank label, and fits every slot.
##
## Every cartridge of one lane and one look is a `ThingKind` of its own
## (`for_cartridge`), so they are drawn together like any other things. Its
## name is not in the mesh: a label is lent to the cartridges near the
## player (`CartridgeLabels`). `label_place` and `label_width` say where it
## goes on each kind.

enum Look { FOUND, OWN, BLANK }

## Width, height and thickness, in metres.
const DRUM_SIZE: Vector3 = Vector3(0.32, 0.24, 0.065)
const SYNTH_SIZE: Vector3 = Vector3(0.24, 0.29, 0.06)
## Chunky plastic: half a kilo, so it flies far and bounces off things.
const MASS: float = 0.5
const BLANK_SHELL: Color = Color(0.62, 0.63, 0.66)
const BLANK_LABEL: Color = Color(0.86, 0.86, 0.84)
const FOUND_LABEL: Color = Color(0.95, 0.94, 0.9)
const OWN_LABEL: Color = Color(1.0, 0.88, 0.42)
const CONTACTS: Color = Color(0.85, 0.66, 0.25)
## The ink of the lettering on a found label, and on one of the player's.
const PRINT: Color = Color(0.07, 0.07, 0.1)
const PEN: Color = Color(0.08, 0.2, 0.75)
## How far up the shell the middle of the label is, as a share of its
## height, and how much of the shell's width and height the label takes.
const LABEL_UP: float = 0.42
const LABEL_SIZE: Vector2 = Vector2(0.86, 0.5)
## A sticker of the player's own is put on this crooked, in radians.
const CROOKED: float = 0.05

static var _kinds: Dictionary[StringName, ThingKind] = {}


## The kind a cartridge is as a thing: its lane and whether it was found or
## made. Null is an empty one.
static func for_cartridge(cartridge: Cartridge) -> ThingKind:
	if cartridge == null:
		return named(&"", Look.BLANK)
	var look: Look = Look.FOUND if cartridge.author == Cartridge.FOUND else Look.OWN
	return named(cartridge.kind, look)


## The kind of a lane (`Cartridge.DRUMS`, `BASS`, `KEYS`, `LEAD`) and a look.
## Every empty one is the same kind, whatever lane is asked for.
static func named(lane: StringName, look: Look) -> ThingKind:
	var id: StringName = id_of(lane, look)
	if not _kinds.has(id):
		_kinds[id] = _build(id, lane, look).finish()
	return _kinds[id]


static func id_of(lane: StringName, look: Look) -> StringName:
	if look == Look.BLANK:
		return &"cartridge_blank"
	return StringName("cartridge_%s_%s" % [lane, "found" if look == Look.FOUND else "own"])


## Whether a kind of thing is a cartridge's.
static func is_cartridge(kind: ThingKind) -> bool:
	return kind != null and String(kind.id).begins_with("cartridge_")


## The colour of a lane: its track's colour in the song (the kick's for the
## drum machine).
static func color_of(lane: StringName) -> Color:
	var track: StringName = &"kick" if lane == Cartridge.DRUMS else lane
	for entry: Dictionary in Song.layout():
		if StringName(entry["id"]) == track:
			return entry["color"]
	return Color.WHITE


## The size of the shell of a lane's cartridges.
static func size_of(lane: StringName) -> Vector3:
	return DRUM_SIZE if lane == Cartridge.DRUMS else SYNTH_SIZE


## Where the middle of the label is on a kind, in the thing's own space, on
## the face the label is on (+Z): lettering put there faces out of it.
static func label_place(kind: ThingKind) -> Transform3D:
	var size: Vector3 = _size_of_kind(kind)
	var bottom: float = kind.bounds.position.y
	var turn: float = CROOKED if String(kind.id).ends_with("_own") else 0.0
	var at: Vector3 = Vector3(0.0, bottom + size.y * LABEL_UP, kind.bounds.end.z + 0.0015)
	return Transform3D(Basis(Vector3.BACK, turn), at)


## How wide and tall the label is on a kind, in metres.
static func label_size(kind: ThingKind) -> Vector2:
	var size: Vector3 = _size_of_kind(kind)
	return Vector2(size.x, size.y) * LABEL_SIZE


static func _size_of_kind(kind: ThingKind) -> Vector3:
	return DRUM_SIZE if String(kind.id).begins_with("cartridge_drums") else SYNTH_SIZE


static func _build(id: StringName, lane: StringName, look: Look) -> ThingKind:
	var title: String = "empty cartridge"
	if look != Look.BLANK:
		var word: String = "drum" if lane == Cartridge.DRUMS else String(lane)
		title = "%s cartridge" % word
	var kind: ThingKind = ThingKind.new(id, title)
	kind.mass = MASS
	kind.friction = 0.55
	kind.bounce = 0.3
	kind.drag = 0.08
	kind.spin_drag = 0.4
	kind.tumble = Vector3(-6.0, 0.0, 2.5)
	var shell: Color = BLANK_SHELL
	var label: Color = BLANK_LABEL
	if look != Look.BLANK:
		shell = color_of(lane).darkened(0.12)
		label = FOUND_LABEL if look == Look.FOUND else OWN_LABEL
	if lane == Cartridge.DRUMS and look != Look.BLANK:
		_drum_shell(kind, shell)
	else:
		_synth_shell(kind, shell)
	_label(kind, size_of(lane) if look != Look.BLANK else SYNTH_SIZE, label, look, shell)
	return kind


## Tall and narrow, with three grip ridges across the top of its face and a
## pull at the top.
static func _synth_shell(kind: ThingKind, shell: Color) -> void:
	var size: Vector3 = SYNTH_SIZE
	kind.box(size, ThingKind.at(Vector3(0.0, size.y / 2.0, 0.0)), shell)
	var ridge: Color = shell.darkened(0.25)
	for row: int in 3:
		var y: float = size.y - 0.018 - row * 0.012
		kind.box(
			Vector3(size.x * 0.62, 0.005, 0.004),
			ThingKind.at(Vector3(0.0, y, size.z / 2.0 + 0.002)),
			ridge,
			false
		)
	_contacts(kind, size)


## Wide and squat, its top part narrower, as an old console's: with five
## grip ridges up the top part's face.
static func _drum_shell(kind: ThingKind, shell: Color) -> void:
	var size: Vector3 = DRUM_SIZE
	var low: float = size.y * 0.76
	kind.box(Vector3(size.x, low, size.z), ThingKind.at(Vector3(0.0, low / 2.0, 0.0)), shell, false)
	var top: Vector3 = Vector3(size.x * 0.8, size.y - low, size.z)
	kind.box(top, ThingKind.at(Vector3(0.0, low + top.y / 2.0, 0.0)), shell, false)
	# Solid as one box: it stands and stacks like one.
	var whole: BoxShape3D = BoxShape3D.new()
	whole.size = size
	kind.solid(whole, ThingKind.at(Vector3(0.0, size.y / 2.0, 0.0)))
	var ridge: Color = shell.darkened(0.25)
	for column: int in 5:
		var x: float = (column - 2) * 0.035
		kind.box(
			Vector3(0.006, top.y * 0.6, 0.004),
			ThingKind.at(Vector3(x, low + top.y * 0.5, size.z / 2.0 + 0.002)),
			ridge,
			false
		)
	_contacts(kind, size)


## The gold contacts along the bottom of the back.
static func _contacts(kind: ThingKind, size: Vector3) -> void:
	kind.box(
		Vector3(size.x * 0.7, 0.03, 0.004),
		ThingKind.at(Vector3(0.0, 0.025, -size.z / 2.0 - 0.002)),
		CONTACTS,
		false,
		0.6
	)


## The label on the face: printed and white with a band of the shell's
## colour across its top, or a crooked yellow sticker, or blank.
static func _label(kind: ThingKind, size: Vector3, paper: Color, look: Look, shell: Color) -> void:
	var wide: Vector2 = Vector2(size.x, size.y) * LABEL_SIZE
	var turn: float = CROOKED if look == Look.OWN else 0.0
	var at: Vector3 = Vector3(0.0, size.y * LABEL_UP, size.z / 2.0 + 0.001)
	kind.box(
		Vector3(wide.x, wide.y, 0.003), ThingKind.at(at, Vector3(0.0, 0.0, turn)), paper, false
	)
	if look == Look.FOUND:
		var band: float = wide.y * 0.16
		kind.box(
			Vector3(wide.x, band, 0.004),
			ThingKind.at(at + Vector3(0.0, wide.y / 2.0 - band / 2.0, 0.0005)),
			shell.lightened(0.15),
			false
		)
