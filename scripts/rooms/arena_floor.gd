@tool
class_name ArenaFloor
extends Node2D
## Pavimento placeholder dell'arena del sottobosco: erba, chiazze di terra, ciuffi.
## @tool: si vede anche nell'editor di Godot.

@export var size: Vector2 = Vector2(2600, 1600):
	set(value):
		size = value
		queue_redraw()
@export var decoration_seed: int = 7:
	set(value):
		decoration_seed = value
		queue_redraw()


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = decoration_seed
	# Fuori dall'arena: sottobosco scuro
	draw_rect(Rect2(-Vector2(800, 800), size + Vector2(1600, 1600)), Color(0.08, 0.14, 0.09))
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.24, 0.4, 0.22))
	for i in 40:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var r := rng.randf_range(40.0, 140.0)
		draw_set_transform(p, rng.randf() * TAU, Vector2(1.0, rng.randf_range(0.4, 0.8)))
		draw_circle(Vector2.ZERO, r, Color(0.36, 0.3, 0.18, 0.25) if i % 3 == 0 else Color(0.2, 0.35, 0.18, 0.5))
	draw_set_transform(Vector2.ZERO)
	for i in 260:
		var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
		var c := Color(0.3, 0.52, 0.26).darkened(rng.randf() * 0.3)
		for j in 3:
			draw_line(p, p + Vector2(-6 + j * 6, -10 - rng.randf() * 8), c, 2.0)
	# Bordi in vista 3/4: parete di terra e radici in fondo (alta), muretti ai lati, bordo basso davanti.
	var wall := Color(0.3, 0.22, 0.14)
	var top_wall := PackedVector2Array([Vector2(-60, -160), Vector2(size.x + 60, -160), Vector2(size.x + 60, 0), Vector2(-60, 0)])
	Oblique.draw_prism(self, top_wall, 0.0, 170.0, Color(0.2, 0.32, 0.17), Color(0.1, 0.08, 0.05), 3.0)
	for side: float in [0.0, 1.0]:
		var x := -60.0 if side == 0.0 else size.x
		Oblique.draw_prism(self, PackedVector2Array([Vector2(x, 0), Vector2(x + 60, 0), Vector2(x + 60, size.y + 60), Vector2(x, size.y + 60)]), 0.0, 60.0, wall.lightened(0.1), Color(0.1, 0.08, 0.05))
	Oblique.draw_prism(self, PackedVector2Array([Vector2(-60, size.y), Vector2(size.x + 60, size.y), Vector2(size.x + 60, size.y + 60), Vector2(-60, size.y + 60)]), 0.0, 22.0, wall, Color(0.1, 0.08, 0.05))
	# Radici sulla parete di fondo
	for i in 18:
		var x := rng.randf() * size.x
		draw_line(Oblique.lift(Vector2(x, 0), 150.0), Oblique.lift(Vector2(x + rng.randf_range(-40, 40), 0), rng.randf_range(10.0, 60.0)), Color(0.35, 0.24, 0.14), rng.randf_range(4.0, 9.0))
