class_name Crafting
extends RefCounted
## Regole della fucina: verificare e creare/potenziare armi.
## Funzioni statiche e senza stato: facili da testare.

enum Result {
	OK,
	ALREADY_OWNED,
	MISSING_BASE_WEAPON,
	MISSING_MATERIALS,
	NOT_ENOUGH_COINS,
	NO_RECIPE,
}


static func check(weapon: WeaponData, stash: Inventory, owned_weapon_ids: Array[StringName], coins: int) -> Result:
	if weapon.recipe == null:
		return Result.NO_RECIPE
	if owned_weapon_ids.has(weapon.id):
		return Result.ALREADY_OWNED
	if weapon.upgrades_from != null and not owned_weapon_ids.has(weapon.upgrades_from.id):
		return Result.MISSING_BASE_WEAPON
	if not stash.has_all(weapon.recipe.ingredients):
		return Result.MISSING_MATERIALS
	if coins < weapon.recipe.coin_cost:
		return Result.NOT_ENOUGH_COINS
	return Result.OK
