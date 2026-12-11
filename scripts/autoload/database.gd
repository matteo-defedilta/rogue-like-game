extends Node
## Catalogo di tutti i contenuti statici (autoload "Database").
## All'avvio carica ogni Resource in res://data/<cartella>/ e la indicizza per id.
## Aggiungere un contenuto = aggiungere un file .tres: nessun codice da toccare.

const ITEMS_DIR := "res://data/items"
const MONSTERS_DIR := "res://data/monsters"
const WEAPONS_DIR := "res://data/weapons"

var items: Dictionary[StringName, ItemData] = {}
var monsters: Dictionary[StringName, MonsterData] = {}
var weapons: Dictionary[StringName, WeaponData] = {}


func _ready() -> void:
	reload()


func reload() -> void:
	items.clear()
	monsters.clear()
	weapons.clear()
	for res in load_dir(ITEMS_DIR):
		_register(items, res as ItemData, ITEMS_DIR)
	for res in load_dir(MONSTERS_DIR):
		_register(monsters, res as MonsterData, MONSTERS_DIR)
	for res in load_dir(WEAPONS_DIR):
		_register(weapons, res as WeaponData, WEAPONS_DIR)


func get_item(id: StringName) -> ItemData:
	return items.get(id)


func get_monster(id: StringName) -> MonsterData:
	return monsters.get(id)


func get_weapon(id: StringName) -> WeaponData:
	return weapons.get(id)


## Carica ricorsivamente tutte le Resource di una cartella.
## Gestisce i suffissi ".remap" che Godot aggiunge nelle build esportate.
static func load_dir(path: String) -> Array[Resource]:
	var result: Array[Resource] = []
	var dir := DirAccess.open(path)
	if dir == null:
		push_warning("Database: cartella non trovata %s" % path)
		return result
	for sub in dir.get_directories():
		result.append_array(load_dir(path.path_join(sub)))
	for file in dir.get_files():
		var file_name := file.trim_suffix(".remap")
		if file_name.get_extension() in ["tres", "res"]:
			var res := load(path.path_join(file_name))
			if res != null:
				result.append(res)
	return result


func _register(target: Dictionary, res: Resource, dir: String) -> void:
	if res == null:
		push_error("Database: risorsa di tipo sbagliato in %s" % dir)
		return
	var id: StringName = res.get(&"id")
	if id.is_empty():
		push_error("Database: risorsa senza id: %s" % res.resource_path)
		return
	if target.has(id):
		push_error("Database: id duplicato '%s' (%s)" % [id, res.resource_path])
		return
	target[id] = res
