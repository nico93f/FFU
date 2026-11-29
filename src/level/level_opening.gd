@tool
class_name LevelOpening
extends RefCounted
## A hole in a wall of the hall, where a room opens onto it, as a level's
## facts have it (`LevelFacts.openings`): from one end to the other along
## the hall's inner face (on the floor), and how high.

var from: Vector3 = Vector3.ZERO
var to: Vector3 = Vector3.ZERO
var top: float = 0.0
