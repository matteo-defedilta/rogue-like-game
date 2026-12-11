class_name GameEnums
## Enum condivisi da tutto il gioco.
## Aggiungi sempre i nuovi valori IN FONDO: i file .tres salvano gli enum come numeri,
## quindi riordinarli cambierebbe silenziosamente i dati esistenti.

enum Rarity {
	COMMON,
	UNCOMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

enum Element {
	NONE,
	FIRE,
	WATER,
	THUNDER,
	ICE,
	VENOM,
}

enum WeaponType {
	GREATSWORD,
	DUAL_BLADES,
	BOW,
	HAMMER,
	LANCE,
}

enum ItemCategory {
	MONSTER_MATERIAL,
	GATHERED_MATERIAL,
	CONSUMABLE,
	SPECIAL,
}
