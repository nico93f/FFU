class_name GuideBooks
extends Node3D
## The recipe books as things in the studio: a stand (`BookStand`) with one
## book on it for every guided recipe there is (`Guide.library`), its title
## on its cover. A new recipe file is a new book, with no other change.
##
## A book is taken like any thing (F, the `Grabber`) and then used: the
## interact key while it is in the hands opens it (`use`). It leaves the
## hands, swings open over the player's head with light coming off its
## pages (`OpenBook`), and as it opens says which recipe it is (`opened`:
## `Guides` starts that recipe, or puts it away if it was the one being
## followed); then it shuts and flies back to its place on the stand, since
## the hands are needed at the instruments.
##
## A book dropped or thrown lies where it lands, like anything else. H puts
## every book back on the stand (the sandbox's key: this hears it too);
## what the player has done of a recipe is kept.
##
## A book whose recipe needs gear the studio has not (iteration 18, package
## F2: `Guide.needs`, `GuideNeeds`) stays shut: E does with it in the hands
## what it does with empty hands (the gear in reach), and the hint line says
## what is missing over the hands' keys (`shut_line`).

## A book was opened: the recipe it holds.
signal opened(guide: Guide)

var pool: BookPool
var stand: BookStand
var player: Player
## Every book, in the stand's order.
var books: Array[GuideBook] = []
## What the hint line says the interact key does with a book in the hands:
## whoever knows which recipe is being followed says ("open", "close").
var verb: Callable = Callable()
## The books that stay shut in this studio, by their recipe's id: what each
## needs that is not here, in words ("needs a drum machine").
var shut: Dictionary[String, String] = {}

## The book being opened, the stand-in that shows it, and whether its
## recipe has been said yet.
var _using: GuideBook = null
var _moment: OpenBook = null
var _said: bool = false


func _init(of: Player) -> void:
	player = of
	pool = BookPool.new()
	add_child(pool)


## Put the stand into a room, at a place and turned (radians about y), and a
## book on it for every recipe.
func set_up(room: Node3D, at: Vector3, turn: float, guides: Array[Guide]) -> void:
	stand = BookStand.new()
	stand.position = at
	stand.rotation.y = turn
	room.add_child(stand)
	for guide: Guide in guides:
		if books.size() >= BookStand.room():
			push_warning("the book stand is full: no book for %s" % guide.id)
			break
		var home: Transform3D = stand.home_of(books.size(), BookKinds.thickness(guide))
		var book: GuideBook = pool.take_book(guide, home)
		book.home = home
		book.go_home()
		books.append(book)


func _unhandled_input(event: InputEvent) -> void:
	if player.seated:
		return
	var book: GuideBook = held()
	# A shut one leaves E to whatever it does without a book (what the hint
	# line offers: the gear in reach).
	if event.is_action_pressed(Controls.INTERACT) and book != null and not shut.has(book.guide.id):
		use()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(Controls.PUT_BACK):
		put_back()


func _process(delta: float) -> void:
	if _moment == null:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = player.global_position + Vector3(0.0, 2.0, 3.0)
	if camera != null:
		eye = camera.global_position
	var over: bool = _moment.advance(delta, player.global_position, eye)
	if not _said and _moment.clock >= OpenBook.opens_at():
		_said = true
		opened.emit(_using.guide)
	if over:
		_end_moment()


# --- what others ask ---


## The book in the player's hands, or null.
func held() -> GuideBook:
	var thing: Variant = player.grabber.held
	return thing as GuideBook if is_instance_valid(thing) else null


## The book of a recipe, by the recipe's id, or null.
func book_of(id: String) -> GuideBook:
	for book: GuideBook in books:
		if book.guide.id == id:
			return book
	return null


## Whether a book is being opened right now.
func is_opening() -> bool:
	return _moment != null


## Open the book in the hands. Returns whether there was one that opens (a
## shut one stays in the hands, shut).
func use() -> bool:
	var book: GuideBook = held()
	if book == null or _moment != null or shut.has(book.guide.id):
		return false
	var from: Transform3D = book.global_transform
	# Out of the hands without being let go: it is the moment's now. The book
	# itself waits at its place, unseen, until the moment brings it there.
	player.grabber.forget()
	book.visible = false
	book.go_home()
	_using = book
	_said = false
	_moment = OpenBook.new(book.guide, from, book.home)
	add_child(_moment)
	return true


## Every book back on the stand, whatever was being done with it.
func put_back() -> void:
	if _moment != null:
		_end_moment()
	for book: GuideBook in books:
		if held() == book:
			player.grabber.forget()
		_send_home(book)


## The hint line for the hands, with what the interact key does while a
## book is in them.
func hint_for(hands: String) -> String:
	var book: GuideBook = held()
	if book == null or shut.has(book.guide.id):
		return hands
	var does: String = verb.call(book.guide) if verb.is_valid() else "open"
	return "E  %s the book      %s" % [does, hands]


## With a book in the hands that stays shut here, the line over the hint
## saying so and what it needs ("Shut here: it needs a drum machine"); else
## "".
func shut_line() -> String:
	var book: GuideBook = held()
	if book == null or not shut.has(book.guide.id):
		return ""
	return "Shut here: it %s" % shut[book.guide.id]


# --- inside ---


func _end_moment() -> void:
	if not _said:
		opened.emit(_using.guide)
	_moment.queue_free()
	_moment = null
	_using.visible = true
	_send_home(_using)
	_using = null


func _send_home(book: GuideBook) -> void:
	if book.held:
		book.let_go()
	book.go_home()
