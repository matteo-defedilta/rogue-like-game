class_name ItemAmount
extends Resource
## Coppia "oggetto + quantità". Usata da ricette, ricompense e risultati di loot.

@export var item: ItemData
@export_range(1, 999) var amount: int = 1


static func create(p_item: ItemData, p_amount: int) -> ItemAmount:
	var result := ItemAmount.new()
	result.item = p_item
	result.amount = p_amount
	return result
