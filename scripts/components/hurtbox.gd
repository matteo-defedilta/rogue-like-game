class_name Hurtbox
extends Area2D
## Zona che può essere colpita. Riceve i colpi dalle Hitbox e li segnala al padre.
## Un mostro può avere più Hurtbox: una per il corpo e una per ogni parte rompibile.

signal hit_received(hit: HitData, hurtbox: Hurtbox)
## Un colpo è arrivato mentre eravamo invulnerabili (utile per la schivata perfetta).
signal hit_evaded(hit: HitData, hurtbox: Hurtbox)

## Id della parte rompibile (vuoto = corpo).
@export var part_id: StringName
## Se un colpo tocca più Hurtbox dello stesso bersaglio, vince quella con priorità più alta.
@export var hit_priority: int = 0

var invulnerable: bool = false


func _ready() -> void:
	monitoring = false
	monitorable = true


## L'entità a cui appartiene: le Hitbox colpiscono ogni bersaglio una volta sola per attacco.
func get_target() -> Node:
	return owner if owner != null else get_parent()


## Centro della forma di collisione (la Hurtbox di una parte è spostata rispetto al nodo).
func get_center() -> Vector2:
	for child in get_children():
		var shape := child as CollisionShape2D
		if shape != null:
			return shape.global_position
	return global_position


func receive_hit(hit: HitData) -> void:
	if invulnerable:
		hit_evaded.emit(hit, self)
	else:
		hit_received.emit(hit, self)
