class_name HealthComponent
extends Node
## Punti vita di un'entità. Non sa chi è il padre: emette segnali e basta.

signal health_changed(current: int, maximum: int)
signal damaged(amount: int)
signal healed(amount: int)
signal died

@export_range(1, 100000) var max_health: int = 100:
	set(value):
		max_health = maxi(value, 1)
		current = mini(current, max_health)

var current: int = 0


func _ready() -> void:
	if current <= 0:
		current = max_health


func setup(p_max: int) -> void:
	max_health = p_max
	current = p_max
	health_changed.emit(current, max_health)


func is_dead() -> bool:
	return current <= 0


func ratio() -> float:
	return float(current) / max_health


func take_damage(amount: int) -> void:
	if is_dead() or amount <= 0:
		return
	current = maxi(current - amount, 0)
	damaged.emit(amount)
	health_changed.emit(current, max_health)
	if current == 0:
		died.emit()


func heal(amount: int) -> void:
	if is_dead() or amount <= 0:
		return
	var before := current
	current = mini(current + amount, max_health)
	healed.emit(current - before)
	health_changed.emit(current, max_health)
