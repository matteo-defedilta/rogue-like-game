class_name MonsterPartData
extends Resource
## Parte rompibile di un mostro (corno, coda, corazza...).
## Romperla dà loot extra e può indebolire il mostro: è il cuore del "farm mirato".

@export var id: StringName
@export var display_name: String
## Danni da infliggere a questa parte per romperla.
@export_range(1, 100000) var break_damage: int = 100
## Moltiplicatore danni subiti dalla parte (1.0 = normale, 1.5 = punto debole).
@export_range(0.0, 5.0, 0.05) var damage_multiplier: float = 1.0
@export var break_loot: LootTable
