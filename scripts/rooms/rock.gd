@tool
class_name Rock
extends StaticBody2D
## Roccia: ostacolo dell'arena. Se il Gruvak ci sbatte contro durante la carica, resta stordito.

@export var radius: float = 70.0:
	set(value):
		radius = value
		_apply_radius()
		queue_redraw()
@export var shape_seed: int = 1:
	set(value):
		shape_seed = value
		queue_redraw()


func _ready() -> void:
	_apply_radius()


func _apply_radius() -> void:
	var shape_node := get_node_or_null(^"CollisionShape2D") as CollisionShape2D
	if shape_node != null and shape_node.shape is CircleShape2D:
		var circle := (shape_node.shape as CircleShape2D).duplicate() as CircleShape2D
		circle.radius = radius
		shape_node.shape = circle


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = shape_seed
	var pts := PackedVector2Array()
	for i in 11:
		var a := TAU * i / 11.0
		pts.append(Vector2.from_angle(a) * radius * rng.randf_range(0.9, 1.12))
	draw_set_transform(Vector2(0, 16), 0.0, Vector2(1.0, 0.5))
	draw_circle(Vector2.ZERO, radius * 1.05, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	draw_colored_polygon(pts, Color(0.45, 0.45, 0.48))
	pts.append(pts[0])
	draw_polyline(pts, Color(0.15, 0.15, 0.17), 4.0)
	draw_circle(Vector2(-radius * 0.25, -radius * 0.3), radius * 0.3, Color(0.58, 0.58, 0.6))
