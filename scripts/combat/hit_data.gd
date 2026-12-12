class_name HitData
extends RefCounted
## Un colpo che una Hitbox consegna a una Hurtbox. Contiene il danno "grezzo":
## chi lo riceve applica i propri moltiplicatori (parti, elementi).

## Danno grezzo, già moltiplicato per motion value e critico.
var damage: float = 0.0
var element: GameEnums.Element = GameEnums.Element.NONE
var element_damage: float = 0.0
var part_break_multiplier: float = 1.0
var knockback: float = 0.0
var is_crit: bool = false
## Posizione globale di chi colpisce: serve per calcolare la direzione della spinta.
var source_position: Vector2 = Vector2.ZERO
## La mossa che ha generato il colpo (può essere null per danni ambientali).
var attack: AttackData


func knockback_direction(target_position: Vector2) -> Vector2:
	var dir := target_position - source_position
	return dir.normalized() if dir.length_squared() > 0.001 else Vector2.RIGHT
