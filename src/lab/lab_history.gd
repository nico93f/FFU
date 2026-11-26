class_name LabHistory
extends RefCounted
## Undo and redo in the lab: copies of the alien and the recipe as they were
## before each change. A drag of a slider is one change, however far it
## goes.

## How many changes are kept.
const LONGEST: int = 300


## The alien and the recipe at one moment, and what was done next.
class Moment:
	var alien: AlienDesign
	var recipe: AlienBreed
	var what: String

	func _init(design: AlienDesign, breed: AlienBreed, done: String) -> void:
		alien = design.copy()
		recipe = breed.copy()
		what = done


var _back: Array[Moment] = []
var _forward: Array[Moment] = []


## Keep how things are, before a change called `what`.
func keep(design: AlienDesign, breed: AlienBreed, what: String) -> void:
	_back.append(Moment.new(design, breed, what))
	if _back.size() > LONGEST:
		_back.pop_front()
	_forward.clear()


## The moment before the last change, or null. `now` is how things are, kept
## for redo.
func undo(design: AlienDesign, breed: AlienBreed) -> Moment:
	if _back.is_empty():
		return null
	var moment: Moment = _back.pop_back()
	_forward.append(Moment.new(design, breed, moment.what))
	return moment


func redo(design: AlienDesign, breed: AlienBreed) -> Moment:
	if _forward.is_empty():
		return null
	var moment: Moment = _forward.pop_back()
	_back.append(Moment.new(design, breed, moment.what))
	return moment


func can_undo() -> bool:
	return not _back.is_empty()


func can_redo() -> bool:
	return not _forward.is_empty()


## What the next undo would take back, in words.
func last() -> String:
	return _back[-1].what if not _back.is_empty() else ""
