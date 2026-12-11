extends TestCase
## Valida i contenuti in res://data: id unici, riferimenti validi, valori sensati.
## Se aggiungi un mostro/oggetto/arma con un errore, questo test lo segnala.

const DatabaseScript := preload("res://scripts/autoload/database.gd")


func _ids(resources: Array[Resource]) -> Array[StringName]:
	var ids: Array[StringName] = []
	for res in resources:
		ids.append(res.get(&"id"))
	return ids


func _check_unique(ids: Array[StringName], kind: String) -> void:
	var seen := {}
	for id in ids:
		check(not id.is_empty(), "%s senza id" % kind)
		check(not seen.has(id), "%s con id duplicato: %s" % [kind, id])
		seen[id] = true


func _check_table(table: LootTable, where: String) -> void:
	if table == null:
		return
	for entry in table.entries:
		check(entry.item != null, "%s: drop senza oggetto" % where)
		check(entry.weight > 0.0, "%s: drop con peso 0" % where)
		check(entry.min_amount <= entry.max_amount, "%s: min_amount > max_amount" % where)


func test_items_valid() -> void:
	var items := DatabaseScript.load_dir(DatabaseScript.ITEMS_DIR)
	check(items.size() > 0, "nessun oggetto caricato")
	_check_unique(_ids(items), "oggetto")
	for res in items:
		check(res is ItemData, "file non ItemData in data/items: %s" % res.resource_path)


func test_monsters_valid() -> void:
	var monsters := DatabaseScript.load_dir(DatabaseScript.MONSTERS_DIR)
	_check_unique(_ids(monsters), "mostro")
	for res in monsters:
		var monster := res as MonsterData
		check(monster != null, "file non MonsterData: %s" % res.resource_path)
		if monster == null:
			continue
		check(monster.body_loot != null, "%s senza loot" % monster.id)
		_check_table(monster.body_loot, String(monster.id))
		for part in monster.parts:
			_check_table(part.break_loot, "%s/%s" % [monster.id, part.id])


func test_weapons_valid() -> void:
	var weapons := DatabaseScript.load_dir(DatabaseScript.WEAPONS_DIR)
	_check_unique(_ids(weapons), "arma")
	for res in weapons:
		var weapon := res as WeaponData
		check(weapon != null, "file non WeaponData: %s" % res.resource_path)
		if weapon == null or weapon.recipe == null:
			continue
		for ingredient in weapon.recipe.ingredients:
			check(ingredient.item != null, "%s: ingrediente vuoto" % weapon.id)
		if weapon.upgrades_from != null:
			check(weapon.upgrades_from.weapon_type == weapon.weapon_type,
				"%s: potenziamento di un tipo d'arma diverso" % weapon.id)
