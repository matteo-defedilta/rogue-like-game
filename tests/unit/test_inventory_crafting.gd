extends TestCase


func _item(id: String) -> ItemData:
	var item := ItemData.new()
	item.id = StringName(id)
	return item


func test_inventory_add_remove() -> void:
	var inv := Inventory.new()
	var hide := _item("hide")
	inv.add(hide, 3)
	check_eq(inv.count(hide), 3, "add")
	check(not inv.remove(hide, 5), "non si rimuove più di quanto si ha")
	check_eq(inv.count(hide), 3, "remove fallita non modifica")
	check(inv.remove(hide, 3), "remove esatta")
	check(inv.is_empty(), "inventario vuoto dopo remove")


func test_inventory_roundtrip_dict() -> void:
	var inv := Inventory.new()
	inv.add(_item("hide"), 2)
	inv.add(_item("tusk"), 1)
	var copy := Inventory.new()
	copy.load_dict(JSON.parse_string(JSON.stringify(inv.to_dict())))
	check_eq(copy.count_by_id(&"hide"), 2, "hide dopo roundtrip JSON")
	check_eq(copy.count_by_id(&"tusk"), 1, "tusk dopo roundtrip JSON")


func test_remove_all_is_atomic() -> void:
	var inv := Inventory.new()
	var hide := _item("hide")
	var tusk := _item("tusk")
	inv.add(hide, 5)
	var cost: Array[ItemAmount] = [ItemAmount.create(hide, 2), ItemAmount.create(tusk, 1)]
	check(not inv.remove_all(cost), "manca la zanna")
	check_eq(inv.count(hide), 5, "niente consumato se manca qualcosa")


func test_crafting_checks() -> void:
	var hide := _item("hide")
	var base := WeaponData.new()
	base.id = &"base"
	var upgrade := WeaponData.new()
	upgrade.id = &"upgrade"
	upgrade.upgrades_from = base
	upgrade.recipe = RecipeData.new()
	upgrade.recipe.ingredients = [ItemAmount.create(hide, 2)]
	upgrade.recipe.coin_cost = 100
	var stash := Inventory.new()
	var owned: Array[StringName] = []
	check_eq(Crafting.check(upgrade, stash, owned, 1000), Crafting.Result.MISSING_BASE_WEAPON, "serve l'arma base")
	owned.append(&"base")
	check_eq(Crafting.check(upgrade, stash, owned, 1000), Crafting.Result.MISSING_MATERIALS, "servono materiali")
	stash.add(hide, 2)
	check_eq(Crafting.check(upgrade, stash, owned, 50), Crafting.Result.NOT_ENOUGH_COINS, "servono monete")
	check_eq(Crafting.check(upgrade, stash, owned, 100), Crafting.Result.OK, "craft possibile")
