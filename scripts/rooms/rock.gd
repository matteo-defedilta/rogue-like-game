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
	# Vista 3/4: la roccia è un volume estruso dal suo ingombro sul pavimento.
	var rng := RandomNumberGenerator.new()
	rng.seed = shape_seed
	var pts := PackedVector2Array()
	for i in 11:
		var a := TAU * i / 11.0
		pts.append(Vector2.from_angle(a) * radius * rng.randf_range(0.82, 1.15))
	var height := radius * 0.8
	Oblique.draw_shadow(self, Vector2(8, 6), radius * 1.15, radius * 0.8, 0.3)
	Oblique.draw_prism(self, pts, 0.0, height, Color(0.5, 0.5, 0.53), Color(0.15, 0.15, 0.17), 3.0)
	# Un sasso più piccolo sopra, per non sembrare un cilindro perfetto.
	var cap := PackedVector2Array()
	for p in pts:
		cap.append(p * 0.55 + Vector2(-radius * 0.15, -radius * 0.1))
	Oblique.draw_prism(self, cap, height, height + radius * 0.3, Color(0.6, 0.6, 0.63), Color(0.15, 0.15, 0.17), 2.0)
