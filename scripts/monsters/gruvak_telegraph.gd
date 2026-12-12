class_name GruvakTelegraph
extends Node2D
## Disegna a terra l'area che sta per essere colpita ("telegrafo"): il giocatore deve
## poterla leggere in tempo. Si riempie man mano che il colpo si avvicina.

const COLOR := Color(1.0, 0.2, 0.15)

enum Kind { NONE, LINE, SECTOR }

var _kind: Kind = Kind.NONE
var _dir: Vector2 = Vector2.RIGHT
var _length: float = 0.0
var _arc: float = 0.0
var _progress: float = 0.0
var _width: float = 180.0


func show_charge(dir: Vector2, length: float, progress: float) -> void:
	_kind = Kind.LINE
	_dir = dir
	_length = length
	_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func show_sector(dir: Vector2, radius: float, arc_degrees: float, progress: float) -> void:
	_kind = Kind.SECTOR
	_dir = dir
	_length = radius
	_arc = arc_degrees
	_progress = clampf(progress, 0.0, 1.0)
	queue_redraw()


func clear() -> void:
	_kind = Kind.NONE
	queue_redraw()


func _draw() -> void:
	match _kind:
		Kind.LINE:
			draw_set_transform(Vector2.ZERO, _dir.angle())
			var rect := Rect2(0, -_width * 0.5, _length, _width)
			draw_rect(rect, Color(COLOR, 0.18))
			draw_rect(Rect2(0, -_width * 0.5, _length * _progress, _width), Color(COLOR, 0.32))
			draw_rect(rect, Color(COLOR, 0.85), false, 4.0)
			# Frecce
			for i in 4:
				var x := 160.0 + i * 220.0
				if x > _length - 40.0:
					break
				draw_polyline(PackedVector2Array([Vector2(x, -35), Vector2(x + 40, 0), Vector2(x, 35)]), Color(COLOR, 0.7), 6.0)
		Kind.SECTOR:
			draw_set_transform(Vector2.ZERO, _dir.angle())
			var full := Hitbox.sector_points(_length, _arc)
			draw_colored_polygon(full, Color(COLOR, 0.18))
			draw_colored_polygon(Hitbox.sector_points(maxf(_length * _progress, 1.0), _arc), Color(COLOR, 0.35))
			draw_polyline(full + PackedVector2Array([full[0]]), Color(COLOR, 0.85), 4.0)
	draw_set_transform(Vector2.ZERO)
