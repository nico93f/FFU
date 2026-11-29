class_name BookPool
extends ThingPool
## Where the recipe books come from: a `ThingPool` whose things are
## `GuideBook`s. It is a pool of its own, apart from the sandbox's junk and
## the cartridges, so that neither's cap ever takes a book away.

const MOST: int = 32


func _init() -> void:
	super()
	cap = MOST


## The book of a recipe, at that place.
func take_book(guide: Guide, place: Transform3D) -> GuideBook:
	var book: GuideBook = take(BookKinds.for_guide(guide), place) as GuideBook
	book.hold(guide)
	return book


func _make(kind: ThingKind) -> Thing:
	return GuideBook.new(kind)
