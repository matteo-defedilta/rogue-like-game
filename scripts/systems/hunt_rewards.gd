class_name HuntRewards
extends RefCounted
## Regole del bottino della caccia al bersaglio (GDD 5.5 e 9.3).


## Bottino estratto quando si rompe una parte.
static func roll_part(part: MonsterPartData, rng: RandomNumberGenerator, luck: float = 0.0) -> Array[ItemAmount]:
	if part.break_loot == null:
		return []
	return part.break_loot.roll(rng, luck)


## Bottino estratto dal corpo del mostro abbattuto.
static func roll_body(monster: MonsterData, rng: RandomNumberGenerator, luck: float = 0.0) -> Array[ItemAmount]:
	if monster.body_loot == null:
		return []
	return monster.body_loot.roll(rng, luck)


## Somma liste di ItemAmount con lo stesso oggetto (per il riepilogo finale).
static func merge(lists: Array[Array]) -> Array[ItemAmount]:
	var totals: Dictionary[ItemData, int] = {}
	var order: Array[ItemData] = []
	for list in lists:
		for entry: ItemAmount in list:
			if not totals.has(entry.item):
				order.append(entry.item)
				totals[entry.item] = 0
			totals[entry.item] += entry.amount
	var result: Array[ItemAmount] = []
	for item in order:
		result.append(ItemAmount.create(item, totals[item]))
	return result
