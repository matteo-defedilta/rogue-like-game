class_name DropEntry
extends Resource
## Una riga di una LootTable: quale oggetto, con che peso, in che quantità.

@export var item: ItemData
## Peso relativo nell'estrazione: con pesi 70/25/5 il terzo esce il 5% delle volte.
@export_range(0.0, 1000.0, 0.1) var weight: float = 1.0
@export_range(1, 99) var min_amount: int = 1
@export_range(1, 99) var max_amount: int = 1
