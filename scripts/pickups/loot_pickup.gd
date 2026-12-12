class_name LootPickup
extends Area2D
## Materiale a terra. Schizza fuori dal mostro, poi viene attirato dal giocatore vicino.

signal collected(entry: ItemAmount)

@export var magnet_radius: float = 260.0
@export var magnet_speed: float = 900.0

var entry: ItemAmount
var target: Node2D

var _time: float = 0.0
var _velocity: Vector2 = Vector2.ZERO
var _collected: bool = false


func setup(p_entry: ItemAmount, p_target: Node2D, burst: Vector2) -> void:
	entry = p_entry
	target = p_target
	_velocity = burst


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Raccolta forzata (es. a fine caccia).
func collect() -> void:
	if _collected:
		return
	_collected = true
	collected.emit(entry)
	queue_free()


func _physics_process(delta: float) -> void:
	_time += delta
	_velocity = _velocity.move_toward(Vector2.ZERO, 1400.0 * delta)
	position += _velocity * delta
	if _time > 0.6 and target != null and is_instance_valid(target):
		var to_target := target.global_position - global_position
		if to_target.length() < magnet_radius:
			position += to_target.normalized() * magnet_speed * delta * (1.0 - to_target.length() / magnet_radius * 0.6)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if _time > 0.45 and body == target:
		collect()


func _draw() -> void:
	var color := Palette.rarity_color(entry.item.rarity) if entry != null else Color.WHITE
	# Vista 3/4: la gemma fluttua sopra la sua ombra a terra.
	var bob := sin(_time * 5.0) * 4.0 - 26.0
	Oblique.draw_shadow(self, Vector2.ZERO, 13.0, 6.0, 0.3)
	draw_circle(Vector2(0, bob), 22.0 + 3.0 * sin(_time * 8.0), Color(color, 0.18))
	var gem := PackedVector2Array([Vector2(0, -16 + bob), Vector2(12, bob), Vector2(0, 16 + bob), Vector2(-12, bob)])
	draw_colored_polygon(gem, color)
	draw_polyline(gem + PackedVector2Array([gem[0]]), Color(0.1, 0.1, 0.12), 2.0)
