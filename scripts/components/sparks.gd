class_name Sparks
extends Node2D
## Scintille di un colpo che rimbalza su una roccia: linee che si allargano e svaniscono.

const DURATION := 0.28

var _time: float = 0.0
var _angles: Array[float] = []


static func spawn(parent: Node, at: Vector2) -> void:
	var sparks := Sparks.new()
	sparks.global_position = at
	sparks.z_index = 40
	for i in 9:
		sparks._angles.append(randf() * TAU)
	parent.add_child(sparks)


func _process(delta: float) -> void:
	_time += delta
	if _time >= DURATION:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var t := _time / DURATION
	var color := Color(1.0, 0.92, 0.55, 1.0 - t)
	for angle in _angles:
		var dir := Vector2.from_angle(angle)
		draw_line(dir * (6.0 + 40.0 * t), dir * (16.0 + 60.0 * t), color, 3.0)
	draw_circle(Vector2.ZERO, 14.0 * (1.0 - t), Color(1, 1, 1, 0.8 * (1.0 - t)))
