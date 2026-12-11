class_name Inventory
extends RefCounted
## Contenitore di oggetti per id. Usato sia per il magazzino permanente
## (Profile.stash) sia, in futuro, per lo zaino della run.
## Salva solo id + quantità, così i salvataggi restano piccoli e robusti.

signal changed

var _counts: Dictionary[StringName, int] = {}


func add(item: ItemData, amount: int = 1) -> void:
	assert(item != null and amount > 0)
	_counts[item.id] = _counts.get(item.id, 0) + amount
	changed.emit()


func add_all(items: Array[ItemAmount]) -> void:
	for entry in items:
		_counts[entry.item.id] = _counts.get(entry.item.id, 0) + entry.amount
	changed.emit()


## Rimuove `amount` copie. Restituisce false (senza modificare nulla) se non bastano.
func remove(item: ItemData, amount: int = 1) -> bool:
	var current := count(item)
	if current < amount:
		return false
	if current == amount:
		_counts.erase(item.id)
	else:
		_counts[item.id] = current - amount
	changed.emit()
	return true


func count(item: ItemData) -> int:
	return _counts.get(item.id, 0)


func has_all(items: Array[ItemAmount]) -> bool:
	for entry in items:
		if count(entry.item) < entry.amount:
			return false
	return true


## Rimuove tutti gli oggetti in modo atomico: o tutti o nessuno.
func remove_all(items: Array[ItemAmount]) -> bool:
	if not has_all(items):
		return false
	for entry in items:
		var left := count(entry.item) - entry.amount
		if left == 0:
			_counts.erase(entry.item.id)
		else:
			_counts[entry.item.id] = left
	changed.emit()
	return true


func ids() -> Array[StringName]:
	return _counts.keys()


func count_by_id(id: StringName) -> int:
	return _counts.get(id, 0)


func is_empty() -> bool:
	return _counts.is_empty()


func clear() -> void:
	_counts.clear()
	changed.emit()


func to_dict() -> Dictionary:
	var out := {}
	for id in _counts:
		out[String(id)] = _counts[id]
	return out


func load_dict(data: Dictionary) -> void:
	_counts.clear()
	for key: Variant in data:
		var amount := int(data[key])
		if amount > 0:
			_counts[StringName(str(key))] = amount
	changed.emit()
