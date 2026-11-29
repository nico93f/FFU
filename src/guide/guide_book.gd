class_name GuideBook
extends Thing
## A book that holds a guided recipe: a thing like any other, grabbed,
## carried, dropped and thrown (`Grabber`), with its title on its cover.
## Opened while it is in the hands (`GuideBooks`), its recipe begins.
##
## What it looks like is its kind (`BookKinds`): one for each recipe, its
## colour from the recipe's genre and its thickness from how many steps it
## has. Made by a `BookPool`, never with `new`.

## The ink of the title on the cover.
const INK: Color = Color(1.0, 0.96, 0.84)
## How tall the title's capitals are, in metres.
const LETTERS: float = 0.021

## The recipe it holds.
var guide: Guide = null
## Where it belongs on the stand.
var home: Transform3D = Transform3D.IDENTITY

var _title: Label3D = null


func _init(of: ThingKind) -> void:
	super(of)


## Hold a recipe from now on: its look, and its title on the cover.
func hold(recipe: Guide) -> void:
	guide = recipe
	if _title == null:
		_title = GearLook.print_on("", LETTERS, INK)
		_title.rotation = Vector3.ZERO
		_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_title.line_spacing = 2.0
		add_child(_title)
	_title.text = recipe.book.to_upper()
	_title.width = BookKinds.SIZE.x * 0.78 / _title.pixel_size
	_title.position = Vector3(0.012, BookKinds.SIZE.y * 0.12, kind.bounds.end.z + 0.002)


## What the hints call it: its title.
func called() -> String:
	return '"%s"' % guide.book if guide != null else "the book"


## Stand on the stand, where it belongs, and stay there until it is taken.
func go_home() -> void:
	# Out of the world and back in: a body that is simply moved sweeps what
	# is on its way there along with it.
	var parent: Node3D = get_parent() as Node3D
	var place: Transform3D = home
	if parent != null:
		place = parent.global_transform.affine_inverse() * home
		parent.remove_child(self)
	freeze = true
	transform = place
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	if parent != null:
		parent.add_child(self)


## Whether it stands where it belongs.
func is_home() -> bool:
	return freeze and not held and global_position.distance_to(home.origin) < 0.02
