class_name MonsterData
extends Resource
## Definizione statica di un mostro: statistiche, debolezze e loot.
## Il comportamento (IA, attacchi) vive nella scena `scene`; qui ci sono solo i numeri.

@export var id: StringName
@export var display_name: String
@export_multiline var description: String
@export var is_boss: bool = false
## Livello di minaccia 1..N: usato per scegliere in quali zone/run può comparire.
@export_range(1, 10) var tier: int = 1

@export_group("Statistiche")
@export_range(1, 100000) var max_health: int = 100
@export_range(0.0, 1000.0) var move_speed: float = 80.0
@export_range(0, 1000) var contact_damage: int = 10
## Moltiplicatore danni per elemento. Gli elementi assenti valgono 1.0.
@export var element_multipliers: Dictionary[GameEnums.Element, float] = {}

@export_group("Loot")
## Loot ottenuto uccidendo/catturando il mostro.
@export var body_loot: LootTable
@export var parts: Array[MonsterPartData] = []

@export_group("Scena")
## Scena con sprite, hitbox e IA. Vuota finché il prototipo non esiste.
@export var scene: PackedScene


func get_element_multiplier(element: GameEnums.Element) -> float:
	return element_multipliers.get(element, 1.0)
