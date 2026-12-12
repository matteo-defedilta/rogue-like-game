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


func test_attacks_valid() -> void:
	var attacks := DatabaseScript.load_dir("res://data/attacks")
	check(attacks.size() > 0, "nessuna mossa caricata")
	_check_unique(_ids(attacks), "mossa")
	for res in attacks:
		var attack := res as AttackData
		check(attack != null, "file non AttackData in data/attacks: %s" % res.resource_path)
		if attack == null:
			continue
		check(attack.active > 0.0, "%s: finestra attiva nulla" % attack.id)
		check(attack.motion_value > 0.0, "%s: motion value nullo" % attack.id)
		check(attack.reach > 0.0, "%s: portata nulla" % attack.id)


## Ogni parte rompibile nei dati deve avere una Hurtbox nella scena del mostro, e viceversa.
func test_monster_scenes_match_parts() -> void:
	for res in DatabaseScript.load_dir(DatabaseScript.MONSTERS_DIR):
		var monster := res as MonsterData
		if monster == null or monster.scene == null:
			continue
		var node := monster.scene.instantiate()
		check(node is Monster, "%s: la scena non è un Monster" % monster.id)
		var scene_parts: Array[StringName] = []
		for hurtbox: Node in node.find_children("*", "Hurtbox"):
			var part_id := (hurtbox as Hurtbox).part_id
			if not part_id.is_empty():
				scene_parts.append(part_id)
		for part in monster.parts:
			check(scene_parts.has(part.id), "%s: la parte %s non ha una Hurtbox" % [monster.id, part.id])
		for part_id in scene_parts:
			check(monster.parts.any(func(p: MonsterPartData) -> bool: return p.id == part_id),
				"%s: Hurtbox con parte sconosciuta %s" % [monster.id, part_id])
		node.free()


func test_weapon_scenes_are_controllers() -> void:
	for res in DatabaseScript.load_dir(DatabaseScript.WEAPONS_DIR):
		var weapon := res as WeaponData
		if weapon == null or weapon.scene == null:
			continue
		var node := weapon.scene.instantiate()
		check(node is WeaponController, "%s: la scena dell'arma non è un WeaponController" % weapon.id)
		node.free()
