class_name CartridgeLabels
extends Node
## The names on the cartridges. Every cartridge of a kind shares one mesh
## and one material, so its name cannot be in either: instead a few labels
## (lettering, `Label3D`) are lent to the cartridges nearest the player, the
## way the crowd lends bodies to the guests nearest the player. A label is
## put on the cartridge (a child of it, so it moves with it for nothing) and
## taken back when the player is further off, for the next one that needs
## it. The one in the player's hands always has one.
##
## So a shelf of a hundred cartridges costs as much lettering as `LENT`, and
## the cartridges far away, which could not be read anyway, cost none.

## How many labels there are to lend, and how near the player a cartridge
## has to be to be lent one. Enough for a whole bay of the library seen at
## once from in front of it (`ShelfFocus`): the biggest holds about fifty.
const LENT: int = 56
const NEAR: float = 4.2
## How often who has a label is looked at again, in seconds.
const EVERY: float = 0.15
## How tall the capital letters of a name are, and of the line under it.
const NAME_HEIGHT: float = 0.024
const INFO_HEIGHT: float = 0.011


## One label: the name, and under it what the cartridge is.
class Tag:
	extends Node3D
	var title: Label3D
	var info: Label3D
	## Whom it is lent to, or null; and what it showed last.
	var thing: CartridgeThing = null
	var shown: String = "\n"

	func _init() -> void:
		title = _lettering(NAME_HEIGHT)
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(title)
		info = _lettering(INFO_HEIGHT)
		add_child(info)

	static func _lettering(height: float) -> Label3D:
		var label: Label3D = GearLook.print_on("", height)
		label.rotation = Vector3.ZERO
		label.position = Vector3.ZERO
		label.double_sided = false
		label.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		return label

	## Fit it to a cartridge: where the label is on its kind, its ink, its
	## words.
	func fit(to: CartridgeThing) -> void:
		var kind: ThingKind = to.kind
		var size: Vector2 = CartridgeKinds.label_size(kind)
		transform = CartridgeKinds.label_place(kind)
		var ink: Color = CartridgeKinds.PRINT
		if to.cartridge != null and to.cartridge.author != Cartridge.FOUND:
			ink = CartridgeKinds.PEN
		title.modulate = ink
		info.modulate = ink
		title.width = size.x * 0.92 / title.pixel_size
		title.position = Vector3(0.0, -size.y * 0.04, 0.0)
		info.position = Vector3(0.0, -size.y * 0.4, 0.0)
		shown = "\n"
		show_words(to)

	## The words, if they changed (a cartridge being named changes them
	## letter by letter).
	func show_words(of: CartridgeThing) -> void:
		var words: String = "%s\n%s" % [of.title(), CartridgeLabels.info_of(of.cartridge)]
		if words == shown:
			return
		shown = words
		title.text = of.title()
		info.text = CartridgeLabels.info_of(of.cartridge)


## How many of its labels it lends at most (`LENT` unless turned down).
var most: int = LENT
## Where the player is: labels go to the cartridges nearest this.
var eye: Node3D = null
## The pool whose cartridges get labels.
var pool: CartridgePool
## The thing in the player's hands, if any: a function that returns it.
var holding: Callable = Callable()
## Whether a cartridge is one to name before those merely near (the bay
## being looked through): a function of a `CartridgeThing`, or not valid.
var favour: Callable = Callable()

var _tags: Array[Tag] = []
var _clock: float = 0.0


func _init(of: CartridgePool) -> void:
	pool = of
	for index: int in LENT:
		var tag: Tag = Tag.new()
		tag.visible = false
		_tags.append(tag)


func _notification(what: int) -> void:
	# A tag lent to a cartridge is in the cartridge's tree, or in none.
	if what == NOTIFICATION_PREDELETE:
		for tag: Tag in _tags:
			if is_instance_valid(tag) and tag.get_parent() == null:
				tag.free()


func _process(delta: float) -> void:
	_clock -= delta
	var held: CartridgeThing = _held()
	if _clock > 0.0 and (held == null or _lent_to(held) != null):
		_refresh_words()
		return
	_clock = EVERY
	_lend(held)
	_refresh_words()


## The line under a cartridge's name: what it is for, its genre or that it
## is the player's, and how many bars.
static func info_of(cartridge: Cartridge) -> String:
	if cartridge == null:
		return ""
	var kind: String = "DRUMS" if cartridge.is_drums() else String(cartridge.kind).to_upper()
	var where: String = CartridgeShelf.GENRE_NAMES.get(cartridge.genre, cartridge.genre.to_upper())
	# Short enough for the line under a name.
	where = "DNB" if cartridge.genre == "drum-and-bass" else where
	if cartridge.author != Cartridge.FOUND:
		where = "YOURS"
	var bars: String = "%d BAR%s" % [cartridge.bars, "" if cartridge.bars == 1 else "S"]
	var words: PackedStringArray = PackedStringArray()
	for word: String in [kind, where, bars]:
		if not word.is_empty():
			words.append(word)
	return "   ".join(words)


## The label a cartridge has right now, or null.
func label_of(thing: CartridgeThing) -> Label3D:
	var tag: Tag = _lent_to(thing)
	return tag.title if tag != null and tag.visible else null


## How many labels are lent out right now.
func lent() -> int:
	var count: int = 0
	for tag: Tag in _tags:
		if tag.thing != null:
			count += 1
	return count


## Look again at once at who should have a label.
func refresh() -> void:
	_clock = 0.0


func _lend(held: CartridgeThing) -> void:
	var wanted: Array[CartridgeThing] = _wanted(held)
	# Labels on cartridges that no longer want one come back.
	for tag: Tag in _tags:
		if tag.thing != null and (not _valid(tag.thing) or not wanted.has(tag.thing)):
			_take_back(tag)
		elif tag.thing != null and tag.get_parent() != tag.thing:
			_take_back(tag)
	for thing: CartridgeThing in wanted:
		var tag: Tag = _lent_to(thing)
		if tag == null:
			tag = _free_tag()
			if tag == null:
				break
			tag.thing = thing
			thing.add_child(tag)
			tag.visible = true
			tag.fit(thing)
		elif tag.transform != CartridgeKinds.label_place(thing.kind):
			# Its kind changed under it: it was written.
			tag.fit(thing)


## The written cartridges near enough to read, nearest first, and the one
## in the hands before all of them; no more than there are labels.
func _wanted(held: CartridgeThing) -> Array[CartridgeThing]:
	var near: Array[Array] = []
	var from: Vector3 = eye.global_position if eye != null else Vector3.ZERO
	for thing: Thing in pool.things:
		var cart: CartridgeThing = thing as CartridgeThing
		if cart == null or cart.cartridge == null or not cart.is_inside_tree():
			continue
		var away: float = cart.global_position.distance_to(from)
		if cart == held:
			away = -1.0
		elif favour.is_valid() and favour.call(cart):
			away = 0.0
		elif away > NEAR:
			continue
		near.append([away, cart])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var found: Array[CartridgeThing] = []
	for entry: Array in near.slice(0, clampi(most, 0, LENT)):
		found.append(entry[1])
	return found


func _refresh_words() -> void:
	for tag: Tag in _tags:
		if tag.thing != null and _valid(tag.thing) and tag.thing.cartridge != null:
			tag.show_words(tag.thing)


func _take_back(tag: Tag) -> void:
	if tag.get_parent() != null:
		tag.get_parent().remove_child(tag)
	tag.thing = null
	tag.visible = false


func _free_tag() -> Tag:
	for tag: Tag in _tags:
		if tag.thing == null:
			return tag
	return null


func _lent_to(thing: CartridgeThing) -> Tag:
	for tag: Tag in _tags:
		if tag.thing == thing:
			return tag
	return null


func _held() -> CartridgeThing:
	if not holding.is_valid():
		return null
	var held: Variant = holding.call()
	if not is_instance_valid(held):
		return null
	return held as CartridgeThing


## Whether a cartridge this remembers is still in the room. (A `Variant`: a
## freed one may not be passed as a `CartridgeThing`.)
func _valid(thing: Variant) -> bool:
	return is_instance_valid(thing) and (thing as CartridgeThing).is_inside_tree()
