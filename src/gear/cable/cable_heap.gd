@tool
class_name CableHeap
extends RefCounted
## The squares a cable's way is searched over, nearest first (`CableWay`): a
## binary heap of whole numbers by how far each is said to be.

var _items: PackedInt32Array = PackedInt32Array()
var _keys: PackedFloat32Array = PackedFloat32Array()


func is_empty() -> bool:
	return _items.is_empty()


func push(item: int, key: float) -> void:
	_items.append(item)
	_keys.append(key)
	var at: int = _items.size() - 1
	while at > 0:
		var parent: int = (at - 1) / 2
		if _keys[parent] <= _keys[at]:
			break
		_swap(at, parent)
		at = parent


## The nearest, taken off.
func pop() -> int:
	var top: int = _items[0]
	var last: int = _items.size() - 1
	_swap(0, last)
	_items.resize(last)
	_keys.resize(last)
	var at: int = 0
	while true:
		var left: int = at * 2 + 1
		var right: int = left + 1
		var least: int = at
		if left < last and _keys[left] < _keys[least]:
			least = left
		if right < last and _keys[right] < _keys[least]:
			least = right
		if least == at:
			break
		_swap(at, least)
		at = least
	return top


func _swap(a: int, b: int) -> void:
	var item: int = _items[a]
	_items[a] = _items[b]
	_items[b] = item
	var key: float = _keys[a]
	_keys[a] = _keys[b]
	_keys[b] = key
