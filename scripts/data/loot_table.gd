class_name LootTable
extends Resource
## Tabella di drop pesata. `rolls` estrazioni indipendenti tra `entries`.
## La fortuna (luck) aumenta il peso degli oggetti rari senza toccare i dati.

@export var entries: Array[DropEntry] = []
@export_range(0, 20) var rolls: int = 1
## Oggetti che escono sempre, oltre alle estrazioni casuali.
@export var guaranteed: Array[ItemAmount] = []

## Quanto ogni punto di fortuna moltiplica il peso, per livello di rarità.
const LUCK_WEIGHT_PER_RARITY := 0.25


## Estrae il loot. Restituisce una lista con un ItemAmount per oggetto (quantità sommate).
func roll(rng: RandomNumberGenerator, luck: float = 0.0) -> Array[ItemAmount]:
	var totals: Dictionary[ItemData, int] = {}
	for reward in guaranteed:
		_accumulate(totals, reward.item, reward.amount)

	for i in rolls:
		var entry := _pick_entry(rng, luck)
		if entry == null:
			break
		var amount := rng.randi_range(entry.min_amount, maxi(entry.min_amount, entry.max_amount))
		_accumulate(totals, entry.item, amount)

	var result: Array[ItemAmount] = []
	for item in totals:
		result.append(ItemAmount.create(item, totals[item]))
	return result


## Probabilità (0..1) di ogni oggetto in una singola estrazione. Utile per UI e bilanciamento.
func get_chances(luck: float = 0.0) -> Dictionary[ItemData, float]:
	var chances: Dictionary[ItemData, float] = {}
	var total := _total_weight(luck)
	if total <= 0.0:
		return chances
	for entry in entries:
		chances[entry.item] = chances.get(entry.item, 0.0) + _effective_weight(entry, luck) / total
	return chances


func _pick_entry(rng: RandomNumberGenerator, luck: float) -> DropEntry:
	var total := _total_weight(luck)
	if total <= 0.0:
		return null
	var pick := rng.randf() * total
	for entry in entries:
		pick -= _effective_weight(entry, luck)
		if pick < 0.0:
			return entry
	return entries.back()


func _total_weight(luck: float) -> float:
	var total := 0.0
	for entry in entries:
		total += _effective_weight(entry, luck)
	return total


func _effective_weight(entry: DropEntry, luck: float) -> float:
	if entry.item == null:
		return 0.0
	return entry.weight * (1.0 + luck * LUCK_WEIGHT_PER_RARITY * entry.item.rarity)


static func _accumulate(totals: Dictionary[ItemData, int], item: ItemData, amount: int) -> void:
	if item == null or amount <= 0:
		return
	totals[item] = totals.get(item, 0) + amount
