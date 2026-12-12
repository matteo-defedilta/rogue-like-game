extends Node
## Progressione permanente del giocatore (autoload "Profile"):
## magazzino materiali, lire (la moneta del gioco, `coins` nel codice), armi possedute. Sopravvive tra le run.
## Salva in JSON su user:// (su Windows: %APPDATA%/Godot/app_userdata/<progetto>/).

signal coins_changed(coins: int)

const SAVE_PATH := "user://profile.json"
const SAVE_VERSION := 1
const STARTER_WEAPON_IDS: Array[StringName] = [&"iron_greatsword", &"iron_dual_blades", &"wooden_bow"]

var stash := Inventory.new()
var coins: int = 0:
	set(value):
		coins = maxi(value, 0)
		coins_changed.emit(coins)
var owned_weapon_ids: Array[StringName] = []
var equipped_weapon_id: StringName


func _ready() -> void:
	if not load_game():
		reset()


func reset() -> void:
	stash.clear()
	coins = 500
	owned_weapon_ids = STARTER_WEAPON_IDS.duplicate()
	equipped_weapon_id = STARTER_WEAPON_IDS[0]


func craft_weapon(weapon: WeaponData) -> Crafting.Result:
	var result := Crafting.check(weapon, stash, owned_weapon_ids, coins)
	if result != Crafting.Result.OK:
		return result
	stash.remove_all(weapon.recipe.ingredients)
	coins -= weapon.recipe.coin_cost
	if weapon.upgrades_from != null:
		owned_weapon_ids.erase(weapon.upgrades_from.id)
		if equipped_weapon_id == weapon.upgrades_from.id:
			equipped_weapon_id = weapon.id
	owned_weapon_ids.append(weapon.id)
	Events.weapon_crafted.emit(weapon)
	return result


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"coins": coins,
		"stash": stash.to_dict(),
		"owned_weapons": owned_weapon_ids.map(func(id: StringName) -> String: return String(id)),
		"equipped_weapon": String(equipped_weapon_id),
	}


func load_dict(data: Dictionary) -> void:
	# Quando SAVE_VERSION cambia, migra qui i dati vecchi prima di leggerli.
	coins = int(data.get("coins", 0))
	stash.load_dict(data.get("stash", {}))
	owned_weapon_ids.clear()
	for id: Variant in data.get("owned_weapons", []):
		owned_weapon_ids.append(StringName(str(id)))
	equipped_weapon_id = StringName(str(data.get("equipped_weapon", "")))


func save_game() -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Profile: impossibile salvare (%s)" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	return true


func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if data is not Dictionary:
		push_error("Profile: salvataggio corrotto, ignorato")
		return false
	load_dict(data)
	return true
