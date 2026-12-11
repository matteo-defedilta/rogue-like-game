class_name ItemData
extends Resource
## Definizione statica di un oggetto (materiale, consumabile...).
## Un file .tres in res://data/items/ = un oggetto del gioco.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D
@export var category: GameEnums.ItemCategory = GameEnums.ItemCategory.MONSTER_MATERIAL
@export var rarity: GameEnums.Rarity = GameEnums.Rarity.COMMON
@export_range(1, 999) var max_stack: int = 99
## Valore in monete quando venduto al mercante dell'accampamento.
@export_range(0, 100000) var sell_value: int = 0
