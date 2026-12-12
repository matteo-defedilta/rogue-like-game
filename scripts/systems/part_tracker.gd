class_name PartTracker
extends RefCounted
## Tiene il conto dei danni a ogni parte rompibile di un mostro durante una caccia.

var _parts: Dictionary[StringName, MonsterPartData] = {}
var _damage: Dictionary[StringName, float] = {}
var _broken: Array[StringName] = []


func _init(parts: Array[MonsterPartData] = []) -> void:
	for part in parts:
		_parts[part.id] = part
		_damage[part.id] = 0.0


func has_part(part_id: StringName) -> bool:
	return _parts.has(part_id)


func get_part(part_id: StringName) -> MonsterPartData:
	return _parts.get(part_id)


func is_broken(part_id: StringName) -> bool:
	return _broken.has(part_id)


## Aggiunge danno a una parte. Restituisce la parte se si è rotta proprio ora, altrimenti null.
func apply(part_id: StringName, amount: float) -> MonsterPartData:
	if not _parts.has(part_id) or is_broken(part_id) or amount <= 0.0:
		return null
	_damage[part_id] += amount
	var part := _parts[part_id]
	if _damage[part_id] >= part.break_damage:
		_broken.append(part_id)
		return part
	return null


## Avanzamento verso la rottura, 0..1.
func progress(part_id: StringName) -> float:
	if not _parts.has(part_id):
		return 0.0
	if is_broken(part_id):
		return 1.0
	return clampf(_damage[part_id] / _parts[part_id].break_damage, 0.0, 1.0)


func broken_parts() -> Array[MonsterPartData]:
	var result: Array[MonsterPartData] = []
	for id in _broken:
		result.append(_parts[id])
	return result
