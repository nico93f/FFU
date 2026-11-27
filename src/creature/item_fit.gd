class_name ItemFit
extends RefCounted
## Puts what a creature wears (`CreatureRecipe.worn`) on it as it is built,
## fitted to whatever shape it is. `CreatureBuild` makes one of these last,
## when the body, the face and the extras are there to fit things to.
##
## How each item fits an odd body is decided here, and that is where the
## comedy is:
## - Hats sit on whatever is on top of the head, so a second hat sits on the
##   first. Sizes follow the head only so far: a giant's party hat is too
##   small for it and a tiny one's too big.
## - A party hat balances on the tip of an antenna (or an eye stalk) if there
##   is one, and stays upright as it wobbles.
## - Shades put a lens over every eye with one bar across all of them: five
##   eyes in a row get five-eyed shades, one eye a monocle, eyes on stalks a
##   tiny pair each. A second pair goes up on the forehead.
## - A clown nose goes on the end of whatever nose there is (a button, the
##   tip of a cone, the end of a trunk) or in the middle of the face.
## - A chain goes round whatever passes for a neck, and drops at the front;
##   on a body of one blob it is a belt.
## - Hoop earrings hang from the ears, from the tips of horns, or from the
##   sides of the head.
## - Boppers are a big ball on the tip of every antenna, or for whoever has
##   none a headband with two springs on it.
## - A halo floats above whatever is highest: antennae, stalks, hats.
##
## Every part is a blob, a ring or a noodle of the kit, with the item's
## finish as instance parameters on the shared materials (`CreatureParts.worn`),
## so a dressed crowd is drawn in the same batches. Parts hang from the
## segment they sit on (the head, or the chest for a chain), and those on an
## antenna, stalk or trunk ride its tip (`CreatureBuild.Wobbler.riders`).

## The order items are put on in, by slot: the head's last, so that a hat can
## sit on whatever is there, and the halo above it all.
const ORDER: Array[Item.Slot] = [
	Item.Slot.NECK,
	Item.Slot.EARS,
	Item.Slot.NOSE,
	Item.Slot.EYES,
	Item.Slot.ANTENNAE,
	Item.Slot.HEAD,
	Item.Slot.ABOVE,
]

var _build: CreatureBuild
var _recipe: CreatureRecipe
var _face: int
var _head: Node3D
var _head_size: Vector3
## What a hat sits on: the top of the head to start with, then the top of
## the last hat, and how wide that is (0: the head itself).
var _top: Vector3
var _top_radius: float = 0.0
## Pairs of shades put on so far: the second goes on the forehead.
var _pairs: int = 0
## Which way its hats lean, from its seed: the same every time.
var _lean: float = 0.0
## The springs of boppers on a head with no antennae: a halo floats over
## them too.
var _springs: Array[CreatureBuild.Wobbler] = []
## A party hat is balancing on a noodle's tip already.
var _tipped: bool = false


func _init(build: CreatureBuild) -> void:
	_build = build
	_recipe = build.recipe
	_face = _recipe.segments.size() - 1
	_head = build.pivots[_face]
	_head_size = _recipe.segments[_face].size
	_top = build._on(_face, Vector3.UP)
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = _recipe.seed * 7727 + 911
	_lean = dice.randf_range(-1.0, 1.0)


func dress() -> void:
	var items: Array[Item] = Item.worn_of(_recipe.worn)
	var order: Array[int] = []
	for index: int in items.size():
		order.append(index)
	order.sort_custom(
		func(a: int, b: int) -> bool:
			var first: int = ORDER.find(items[a].slot())
			var second: int = ORDER.find(items[b].slot())
			return first < second or (first == second and a < b)
	)
	for index: int in order:
		var item: Item = items[index]
		match item.kind:
			Item.Kind.PARTY_HAT:
				_party_hat(item)
			Item.Kind.TOP_HAT:
				_top_hat(item)
			Item.Kind.PROPELLER_CAP:
				_propeller_cap(item)
			Item.Kind.CROWN:
				_crown(item)
			Item.Kind.HALO:
				_halo(item)
			Item.Kind.SHADES:
				_shades(item)
			Item.Kind.CLOWN_NOSE:
				_clown_nose(item)
			Item.Kind.BLING_CHAIN:
				_chain(item)
			Item.Kind.HOOP_EARRINGS:
				_hoops(item)
			Item.Kind.BOPPERS:
				_boppers(item)


# --- on the head ---


func _party_hat(item: Item) -> void:
	var tall: float = clampf(_head_size.x * 0.75, 0.15, 0.32) * item.size
	var tip: CreatureBuild.Wobbler = null
	# On a noodle's tip, unless a hat is on the head already (then on that)
	# or another party hat took the tip.
	var free: bool = _top_radius <= 0.0 and not _tipped
	if free and not _build.antennae.is_empty() and not _wears(Item.Kind.BOPPERS):
		tip = _build.antennae[_build.antennae.size() / 2]
	elif free and not _build.stalks.is_empty():
		tip = _build.stalks[_build.stalks.size() / 2]
	if tip != null:
		_tipped = true
		# Balanced on the end of a noodle, upright whatever the noodle does.
		tall *= 0.85
		var wide: float = tall * 0.36
		# On top of what is on the end: a bobble, or an eye (which sits a
		# little way out from the stalk's tip).
		var seat: Vector3 = Vector3(0.0, tip.end.scale.y * 0.4, 0.0) + tip.end_offset
		var cone: MeshInstance3D = _part(
			CreatureRecipe.Shape.DRUM, Vector3(wide, tall, wide), item, Vector3.ZERO, 1.0
		)
		var pompom: MeshInstance3D = _part(
			CreatureRecipe.Shape.BALL, Vector3.ONE * wide * 0.8, item, Vector3.ZERO, 0.0, true
		)
		_ride(tip, cone, seat + Vector3(0.0, tall * 0.5, 0.0))
		_ride(tip, pompom, seat + Vector3(0.0, tall + wide * 0.2, 0.0))
		return
	# On top of the head (or the last hat), at a jaunty angle.
	var radius: float = tall * 0.36
	var tilt: Basis = Basis(Vector3.BACK, _lean * 0.35)
	var base: Vector3 = _seat(radius)
	_tilted(
		CreatureRecipe.Shape.DRUM, Vector3(radius, tall, radius), item, base, tilt, tall * 0.5, 1.0
	)
	_tilted(
		CreatureRecipe.Shape.BALL,
		Vector3.ONE * radius * 0.8,
		item,
		base,
		tilt,
		tall + radius * 0.2,
		0.0,
		true
	)
	_raise(base + tilt * Vector3(0.0, tall + radius * 0.5, 0.0), radius * 0.4)


func _top_hat(item: Item) -> void:
	var tall: float = clampf(_head_size.x * 0.68, 0.2, 0.42) * item.size
	var radius: float = clampf(_head_size.x * 0.26, 0.07, 0.16) * item.size
	var brim: float = tall * 0.07
	var base: Vector3 = _seat(radius * 1.8)
	var tilt: Basis = Basis(Vector3.BACK, _lean * 0.12)
	_tilted(
		CreatureRecipe.Shape.DRUM,
		Vector3(radius * 3.6, brim, radius * 3.6),
		item,
		base,
		tilt,
		brim * 0.5
	)
	_tilted(
		CreatureRecipe.Shape.DRUM,
		Vector3(radius * 2.0, tall, radius * 2.0),
		item,
		base,
		tilt,
		brim + tall * 0.5,
		-0.06
	)
	_tilted(
		CreatureRecipe.Shape.DRUM,
		Vector3(radius * 2.08, tall * 0.2, radius * 2.08),
		item,
		base,
		tilt,
		brim + tall * 0.13,
		0.0,
		true
	)
	_raise(base + tilt * Vector3(0.0, brim + tall, 0.0), radius)


func _propeller_cap(item: Item) -> void:
	var wide: float = clampf(_head_size.x * 0.9, 0.12, 0.5) * item.size
	if _top_radius > 0.0:
		wide = clampf(_top_radius * 2.2, 0.1, 0.5) * item.size
	var dome: Vector3 = Vector3(wide, wide * 0.72, wide * 0.95)
	var base: Vector3 = _top - Vector3(0.0, dome.y * 0.18, 0.0)
	var tilt: Basis = Basis(Vector3.BACK, _lean * 0.15)
	# Half of a ball over the top of the head, the rest of it inside.
	_tilted(CreatureRecipe.Shape.BALL, dome, item, base, tilt, 0.0)
	var crown: float = dome.y * 0.5
	var stalk: float = wide * 0.3
	_tilted(
		CreatureRecipe.Shape.DRUM,
		Vector3(wide * 0.08, stalk, wide * 0.08),
		item,
		base,
		tilt,
		crown + stalk * 0.4,
		0.0,
		true
	)
	# The propeller: one long flat blade that turns, faster with the music.
	var blade: float = crown + stalk * 0.88
	var paddle: Vector3 = Vector3(wide * 1.5, wide * 0.06, wide * 0.3)
	var made: MeshInstance3D = _part(
		CreatureRecipe.Shape.BALL,
		paddle,
		item,
		base + tilt * Vector3(0.0, blade, 0.0),
		0.0,
		true,
		1.0
	)
	made.basis = tilt.scaled_local(paddle)
	_tilted(CreatureRecipe.Shape.BALL, Vector3.ONE * wide * 0.13, item, base, tilt, blade)
	_raise(base + tilt * Vector3(0.0, blade, 0.0), wide * 0.1)


func _crown(item: Item) -> void:
	var radius: float
	var base: Vector3
	if _top_radius > 0.0:
		# On top of another hat.
		radius = _top_radius * 1.05
		base = _top
	else:
		# Round the head where it starts to round off, and lower down it the
		# bigger the crown is: a big one slips down over the eyes.
		var rest: Vector3 = _build._on(_face, Vector3(1.0, 1.6, 0.0))
		radius = rest.x * 1.04
		base = Vector3(0.0, rest.y - maxf(item.size - 1.0, 0.0) * _head_size.y * 0.3, 0.0)
	radius = clampf(radius * item.size, 0.05, 0.6)
	var band: float = clampf(radius * 0.42, 0.025, 0.14)
	_part(
		CreatureRecipe.Shape.DRUM,
		Vector3(radius * 2.0, band, radius * 2.0),
		item,
		base + Vector3(0.0, band * 0.5, 0.0)
	)
	for index: int in 5:
		var around: float = -PI / 2.0 + TAU * index / 5.0
		var out: Vector3 = Vector3(cos(around), 0.0, sin(around)) * radius * 0.9
		var point: float = radius * 0.62
		_part(
			CreatureRecipe.Shape.DRUM,
			Vector3(radius * 0.3, point, radius * 0.3),
			item,
			base + out + Vector3(0.0, band + point * 0.5 - band * 0.1, 0.0),
			1.0
		)
		_part(
			CreatureRecipe.Shape.BALL,
			Vector3.ONE * radius * 0.17,
			item,
			base + out + Vector3(0.0, band + point * 0.95, 0.0),
			0.0,
			true
		)
	_part(
		CreatureRecipe.Shape.BALL,
		Vector3(radius * 0.34, radius * 0.34, radius * 0.18),
		item,
		base + Vector3(0.0, band * 0.5, -radius * 1.0),
		0.0,
		true
	)
	_raise(base + Vector3(0.0, band + radius * 0.4, 0.0), radius * 0.8)


func _halo(item: Item) -> void:
	var radius: float = clampf(_head_size.x * 0.38, 0.09, 0.22) * item.size
	var above: float = _highest() + radius * 0.6 + 0.1
	var made: MeshInstance3D = _part(
		CreatureRecipe.Shape.BALL,
		Vector3.ONE * radius * 2.0,
		item,
		Vector3(0.0, above, 0.04),
		0.0,
		false,
		0.0,
		true
	)
	made.basis = Basis(Vector3.RIGHT, -0.22).scaled_local(
		Vector3(radius * 2.0, radius * 3.4, radius * 2.0)
	)


# --- the face ---


func _shades(item: Item) -> void:
	# The lenses are dark, with a glint, unless the finish is rare enough to
	# light them up too; the frame has the item's finish.
	var lens: Item = item.copy()
	if item.finish < Item.Finish.SHINY:
		lens.finish = Item.Finish.SOLID
		lens.colour = item.second
		lens.second = item.second
	var up: float = 0.0
	if _pairs > 0:
		up = _recipe.eye_radius * 2.6 * _pairs
	_pairs += 1
	# Small eyes get lenses bigger than they are: they still read as shades.
	var least: float = _head_size.x * 0.07
	if not _build.stalks.is_empty():
		# A tiny pair on every eye stalk, riding it.
		for stalk: CreatureBuild.Wobbler in _build.stalks:
			var eye: float = stalk.end.scale.x * 0.5
			var size: float = maxf(eye * 1.1, least) * item.size
			var at: Vector3 = stalk.end_offset + Vector3(0.0, up, -eye * 1.02)
			for made: MeshInstance3D in _lens(size, lens, item, Vector3.ZERO):
				_ride(stalk, made, at + made.position)
		return
	var centres: Array[Vector3] = []
	var radii: Array[float] = []
	for eye: MeshInstance3D in _build.eyes:
		var size: float = maxf(eye.scale.x * 0.5 * 1.1, least) * item.size
		var at: Vector3 = eye.position + Vector3(0.0, up, -eye.scale.x * 0.5 * 1.02)
		centres.append(at)
		radii.append(size)
		for made: MeshInstance3D in _lens(size, lens, item, at):
			_head.add_child(made)
	var thick: float = clampf(radii.max() * 0.22, 0.008, 0.03)
	# One bar across all of them: between neighbours, side by side or one
	# above the other, or from the middle one out for a ring of eyes.
	var pairs: Array[Vector2i] = []
	var layout: CreatureRecipe.EyeLayout = _recipe.eye_layout
	if layout == CreatureRecipe.EyeLayout.RING and centres.size() >= 3:
		for index: int in range(1, centres.size()):
			pairs.append(Vector2i(0, index))
	else:
		var by: Array[int] = []
		for index: int in centres.size():
			by.append(index)
		var across: bool = layout != CreatureRecipe.EyeLayout.STACK
		by.sort_custom(
			func(a: int, b: int) -> bool:
				return centres[a].x < centres[b].x if across else centres[a].y < centres[b].y
		)
		for index: int in by.size() - 1:
			pairs.append(Vector2i(by[index], by[index + 1]))
	for pair: Vector2i in pairs:
		var from: Vector3 = centres[pair.x]
		var to: Vector3 = centres[pair.y]
		# Lenses that overlap need no bar between them.
		if from.distance_to(to) <= (radii[pair.x] + radii[pair.y]) * 1.15:
			continue
		var along: Vector3 = (to - from).normalized()
		_bar(from + along * radii[pair.x] * 1.15, to - along * radii[pair.y] * 1.15, thick, item)
	# The arms back to the sides of the head, from the outermost lenses.
	var left: int = 0
	var right: int = 0
	for index: int in centres.size():
		if centres[index].x < centres[left].x:
			left = index
		if centres[index].x > centres[right].x:
			right = index
	for end: Array in [[left, -1.0], [right, 1.0]]:
		var index: int = end[0]
		var side: float = end[1]
		var from: Vector3 = centres[index] + Vector3(side * radii[index] * 1.15, 0.0, 0.0)
		var middle: float = _head_size.y * 0.5
		var height: float = clampf((from.y - middle) / maxf(middle, 0.01), -0.9, 0.9)
		var to: Vector3 = _build._on(_face, Vector3(side, height, 0.25))
		to.y = from.y
		_bar(from, to, thick, item)


## A lens and its rim, facing forwards, with their middle at `at`, and on a
## dark lens a glint, as cartoon shades have.
func _lens(radius: float, lens: Item, frame: Item, at: Vector3) -> Array[MeshInstance3D]:
	var facing: Basis = Basis(Vector3.RIGHT, PI / 2.0)
	var glass: MeshInstance3D = CreatureParts.worn(
		CreatureRecipe.Shape.DRUM, Vector3.ZERO, lens, _recipe.glow
	)
	glass.transform = Transform3D(
		facing.scaled_local(Vector3(radius * 2.0, radius * 0.16, radius * 2.0)), at
	)
	var rim: MeshInstance3D = CreatureParts.worn(
		CreatureRecipe.Shape.BALL, Vector3.ZERO, frame, _recipe.glow, false, 0.0, 0.0, true
	)
	rim.transform = Transform3D(
		facing.scaled_local(Vector3(radius * 2.3, radius * 2.4, radius * 2.3)),
		at + Vector3(0.0, 0.0, -radius * 0.02)
	)
	var made: Array[MeshInstance3D] = [glass, rim]
	_build.glowing.append_array(made)
	if lens.finish == Item.Finish.SOLID:
		# Its own glow, kept: not the body's.
		var white: Item = Item.of(Item.Kind.SHADES, Item.Finish.SOLID, Color.WHITE, Color.WHITE)
		var glint: MeshInstance3D = CreatureParts.worn(
			CreatureRecipe.Shape.BALL, Vector3.ZERO, white, 1.4
		)
		glint.transform = Transform3D(
			Basis(Vector3.BACK, 0.7).scaled_local(
				Vector3(radius * 0.55, radius * 0.22, radius * 0.1)
			),
			at + Vector3(-radius * 0.38, radius * 0.4, -radius * 0.1)
		)
		made.append(glint)
	return made


func _clown_nose(item: Item) -> void:
	var radius: float = minf(
		maxf(_recipe.nose_size * 0.62, _head_size.x * 0.085) * item.size, _head_size.x * 0.32
	)
	var size: Vector3 = Vector3.ONE * radius * 2.0
	if _build.trunk != null:
		var made: MeshInstance3D = _part(CreatureRecipe.Shape.BALL, size, item, Vector3.ZERO)
		_ride(_build.trunk, made, _build.trunk.out * radius * 0.5)
		return
	var middle: Vector3 = Vector3(0.0, _head_size.y * 0.5, 0.0)
	var out: Vector3 = (_build.nose_at - middle).normalized()
	var at: Vector3 = _build.nose_at + out * radius * 0.5
	if _build.nose != null and _recipe.nose == CreatureRecipe.Nose.CONE:
		at = _build.nose.transform * Vector3(0.0, 0.5, 0.0)
	elif _build.nose != null:
		at = _build.nose.position + out * radius * 0.3
	_part(CreatureRecipe.Shape.BALL, size, item, at)


# --- round the neck, on the ears, on the antennae ---


func _chain(item: Item) -> void:
	# Round where the head meets what is under it, in the space of what is
	# under it; on a body of one blob, round its middle like a belt.
	var segment: int = maxi(_face - 1, 0)
	var parent: Node3D = _build.pivots[segment]
	var height: float = _recipe.segments[0].size.y * 0.36
	var joint: float = 0.0
	if _face > 0:
		joint = _build.joints[_face]
		height = joint + _head_size.y * 0.08
	var side: float = _girth(segment, joint, height, 0.0)
	var bead: float = clampf(side * 0.2, 0.026, 0.07) * item.size
	# It hangs lower at the front, and every bead sits on the surface where
	# it hangs: round a pear, a box or a cone alike.
	var drop: float = clampf(side * 0.4, 0.025, 0.14)
	var front: float = _girth(segment, joint, height - drop, -PI / 2.0)
	var back: float = _girth(segment, joint, height, PI / 2.0)
	var out: float = bead * 0.45
	var count: int = clampi(roundi(PI * (side * 2.0 + front + back) / (bead * 2.1)), 10, 26)
	for index: int in count:
		var around: float = TAU * index / count
		var forward: float = maxf(-sin(around), 0.0)
		var deep: float = front if sin(around) < 0.0 else back
		var at: Vector3 = Vector3(
			cos(around) * (side + out),
			height - drop * pow(forward, 1.5),
			sin(around) * (deep + out)
		)
		var big: float = bead * (2.3 if index % 2 == 0 else 1.6)
		_part(
			CreatureRecipe.Shape.BALL,
			Vector3(big, big * 0.8, big),
			item,
			at,
			0.0,
			false,
			0.0,
			false,
			parent
		)
	var disc: float = clampf(side * 0.55, 0.05, 0.18) * item.size
	var hang: Vector3 = Vector3(0.0, height - drop - disc * 0.5, -front - out - disc * 0.12)
	var tilt: Basis = Basis(Vector3.RIGHT, PI / 2.0 - 0.18)
	var medallion: MeshInstance3D = _part(
		CreatureRecipe.Shape.DRUM, Vector3.ONE, item, hang, 0.0, false, 0.0, false, parent
	)
	medallion.basis = tilt.scaled_local(Vector3(disc, disc * 0.18, disc))
	_part(
		CreatureRecipe.Shape.BALL,
		Vector3(disc * 0.42, disc * 0.42, disc * 0.2),
		item,
		hang + Vector3(0.0, 0.0, -disc * 0.1),
		0.0,
		true,
		0.0,
		false,
		parent
	)


## How far out from the middle a chain at `height` (in the space of
## `segment`) must go in the direction `around` (0 to the right, -PI/2 to
## the front): round that segment and, above `joint`, round the head too.
func _girth(segment: int, joint: float, height: float, around: float) -> float:
	var reach: float = _reach(segment, height, around)
	if _face > 0 and height > joint:
		reach = maxf(reach, _reach(_face, height - joint, around))
	return reach


func _hoops(item: Item) -> void:
	var radius: float = clampf(_head_size.x * 0.22, 0.05, 0.13) * item.size
	for index: int in 2:
		var side: float = -1.0 if index == 0 else 1.0
		var anchor: Vector3
		if _build.ears.size() == 2 and _recipe.ears == CreatureRecipe.Ears.HORNS:
			# Hooked over the tip of a horn.
			anchor = _build.ears[index].transform * Vector3(0.0, 0.42, 0.0)
		elif _build.ears.size() == 2:
			anchor = _build.ears[index].transform * Vector3(0.0, -0.45, 0.0)
		else:
			# Off the side of the head, clear of it.
			anchor = (
				_build._on(_face, Vector3(side, -0.1, 0.1)) + Vector3(side * radius * 0.5, 0.0, 0.0)
			)
		var axis: Vector3 = Vector3(side * 0.6, 0.0, -0.8).normalized()
		var flat: Vector3 = Vector3.UP.cross(axis).normalized()
		var hang: Basis = Basis(flat, axis, flat.cross(axis))
		var made: MeshInstance3D = _part(
			CreatureRecipe.Shape.BALL,
			Vector3.ONE,
			item,
			anchor + Vector3(0.0, -radius * 0.9, 0.0),
			0.0,
			false,
			0.0,
			true
		)
		made.basis = hang.scaled_local(Vector3(radius * 2.0, radius * 3.2, radius * 2.0))


func _boppers(item: Item) -> void:
	var ball: float = clampf(_head_size.x * 0.11, 0.035, 0.1) * item.size
	if not _build.antennae.is_empty():
		for antenna: CreatureBuild.Wobbler in _build.antennae:
			var big: float = maxf(ball, antenna.end.scale.x * 0.9)
			var made: MeshInstance3D = _part(
				CreatureRecipe.Shape.BALL, Vector3.ONE * big * 2.0, item, Vector3.ZERO
			)
			_ride(antenna, made, Vector3(0.0, big * 0.45, 0.0))
		return
	# A headband over the top, and a spring on each side of it.
	var ends: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		ends.append(_build._on(_face, Vector3(side, 0.45, 0.05)))
	var band: MeshInstance3D = CreatureParts.worn_noodle(item, _recipe.glow)
	_head.add_child(band)
	_build.glowing.append(band)
	var across: float = ends[0].distance_to(ends[1])
	var over: float = _top.y + 0.02 - ends[0].y
	var length: float = sqrt(across * across + pow(over / 0.45, 2.0))
	var thick: float = clampf(_head_size.x * 0.035, 0.008, 0.025)
	CreatureParts.bend(band, ends[0], ends[1], Vector3.UP, length, thick)
	for side: float in [-1.0, 1.0]:
		var spring: CreatureBuild.Wobbler = CreatureBuild.Wobbler.new()
		spring.noodle = CreatureParts.worn_noodle(item, _recipe.glow)
		_head.add_child(spring.noodle)
		_build.glowing.append(spring.noodle)
		spring.base = _build._on(_face, Vector3(side * 0.42, 1.0, 0.05))
		spring.out = Vector3(side * 0.5, 1.0, 0.1).normalized()
		spring.length = clampf(_head_size.x * 0.75, 0.14, 0.4) * item.size
		spring.radius = thick * 0.5
		spring.sway = 1.8
		spring.wag = 0.1
		spring.phase = side * 1.3
		var end: MeshInstance3D = _part(
			CreatureRecipe.Shape.BALL, Vector3.ONE * ball * 2.0, item, Vector3.ZERO
		)
		spring.end = end
		spring.end_offset = spring.out * ball * 0.6
		end.position = spring.base + spring.out * spring.length + spring.end_offset
		_build.wobblers.append(spring)
		_springs.append(spring)


# --- helpers ---


## A part of `item`, hung from the head (or `parent`) at `at`, unturned.
func _part(
	shape: CreatureRecipe.Shape,
	size: Vector3,
	item: Item,
	at: Vector3,
	taper: float = 0.0,
	second: bool = false,
	spin: float = 0.0,
	ring: bool = false,
	parent: Node3D = null
) -> MeshInstance3D:
	var made: MeshInstance3D = CreatureParts.worn(
		shape, size, item, _recipe.glow, second, taper, spin, ring
	)
	made.position = at
	(parent if parent != null else _head).add_child(made)
	_build.glowing.append(made)
	return made


## A part of a hat, turned with the hat (`tilt` about the hat's `base`),
## `up` above its base.
func _tilted(
	shape: CreatureRecipe.Shape,
	size: Vector3,
	item: Item,
	base: Vector3,
	tilt: Basis,
	up: float,
	taper: float = 0.0,
	second: bool = false
) -> MeshInstance3D:
	var made: MeshInstance3D = _part(
		shape, size, item, base + tilt * Vector3(0.0, up, 0.0), taper, second
	)
	made.basis = tilt.scaled_local(size)
	return made


## A thin bar from one point to another, on the head.
func _bar(from: Vector3, to: Vector3, thick: float, item: Item) -> void:
	var along: Vector3 = to - from
	var length: float = along.length()
	if length < 0.002:
		return
	var x: Vector3 = along / length
	var y: Vector3 = Vector3.UP - x * x.y
	if y.length_squared() < 0.0001:
		y = Vector3.BACK
	y = y.normalized()
	var made: MeshInstance3D = _part(CreatureRecipe.Shape.BOX, Vector3.ONE, item, (from + to) * 0.5)
	made.basis = Basis(x, y, x.cross(y)).scaled_local(Vector3(length, thick, thick))


## Something that rides the tip of an antenna, a stalk or a trunk: where it
## is follows the tip, `offset` from it.
func _ride(wobbler: CreatureBuild.Wobbler, made: MeshInstance3D, offset: Vector3) -> void:
	if made.get_parent() == null:
		_head.add_child(made)
	wobbler.riders.append(made)
	wobbler.rider_offsets.append(offset)
	made.position = wobbler.base + wobbler.out * wobbler.length * 0.95 + offset


## Where a hat `wide` across sits: on the head, a little way into it if the
## top is round, or on the last hat.
func _seat(wide: float) -> Vector3:
	if _top_radius > 0.0:
		return _top
	var shape: CreatureRecipe.Shape = _recipe.segments[_face].shape
	var round_top: bool = shape == CreatureRecipe.Shape.BALL or shape == CreatureRecipe.Shape.PILL
	return _top - Vector3(0.0, wide * 0.28 if round_top else 0.0, 0.0)


## Something is now on top of the head: the next hat sits there.
func _raise(top: Vector3, radius: float) -> void:
	_top = top
	_top_radius = maxf(radius, 0.01)


## The highest point of the head and what sticks up out of it: antennae,
## stalks, horns, hats.
func _highest() -> float:
	var top: float = _top.y
	for antenna: CreatureBuild.Wobbler in _build.antennae + _springs:
		var tip: Vector3 = antenna.base + antenna.out * antenna.length * 0.95
		top = maxf(top, tip.y + antenna.end.scale.y * 0.5)
	for stalk: CreatureBuild.Wobbler in _build.stalks:
		var tip: Vector3 = stalk.base + stalk.out * stalk.length * 0.95 + stalk.end_offset
		top = maxf(top, tip.y + stalk.end.scale.y * 0.5)
	if _recipe.ears == CreatureRecipe.Ears.HORNS:
		for horn: MeshInstance3D in _build.ears:
			top = maxf(top, (horn.transform * Vector3(0.0, 0.5, 0.0)).y)
	return top


## How far out from its middle a segment's surface is at a height in its own
## space, in the direction `around` (0 to the right, -PI/2 to the front).
func _reach(segment: int, height: float, around: float) -> float:
	var low: float = -PI / 2.0
	var high: float = PI / 2.0
	var point: Vector3 = Vector3.ZERO
	for step: int in 12:
		var up: float = (low + high) * 0.5
		var direction: Vector3 = Vector3(cos(around) * cos(up), sin(up), sin(around) * cos(up))
		point = _build._on(segment, direction)
		if point.y < height:
			low = up
		else:
			high = up
	return Vector2(point.x, point.z).length()


func _wears(kind: Item.Kind) -> bool:
	for item: Item in Item.worn_of(_recipe.worn):
		if item.kind == kind:
			return true
	return false
