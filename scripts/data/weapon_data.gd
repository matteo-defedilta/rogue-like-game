class_name WeaponData
extends Resource
## Definizione statica di un'arma. Le armi formano un albero: ogni arma può
## potenziarsi da un'altra (`upgrades_from`), come nelle fucine di Monster Hunter.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var icon: Texture2D
@export var weapon_type: GameEnums.WeaponType = GameEnums.WeaponType.GREATSWORD
@export var rarity: GameEnums.Rarity = GameEnums.Rarity.COMMON

@export_group("Statistiche")
@export_range(1, 10000) var attack: int = 10
## Probabilità di critico, 0..1.
@export_range(-1.0, 1.0, 0.01) var crit_chance: float = 0.0
@export var element: GameEnums.Element = GameEnums.Element.NONE
@export_range(0, 10000) var element_power: int = 0

@export_group("Crafting")
## Ricetta per crearla da zero (se upgrades_from è vuoto) o per potenziarla.
@export var recipe: RecipeData
## Arma di partenza dell'albero; se valorizzata, il crafting la consuma.
@export var upgrades_from: WeaponData

@export_group("Scena")
## Scena con animazioni e hitbox del moveset. Vuota finché il prototipo non esiste.
@export var scene: PackedScene
