class_name PlayerVisual
extends Node2D
## Disegno placeholder del cacciatore: un cerchio con un "naso" che indica la direzione.

const BODY_COLOR := Color(0.25, 0.55, 0.95)
const OUTLINE := Color(0.08, 0.1, 0.18)

var _facing := Vector2.RIGHT
var _flash: bool = false
var _alpha: float = 1.0
var _squash: float = 0.0
var _dead: bool = false
var _drinking: bool = false
var _time: float = 0.0


func update_state(player: Player) -> void:
	_time += get_physics_process_delta_time()
	_facing = player.facing
	_dead = player.state == Player.State.DEAD
	_drinking = player.state == Player.State.DRINK
	_squash = 1.0 if player.state == Player.State.DODGE else 0.0
	_flash = player.state == Player.State.HITSTUN
	# Lampeggia durante l'invulnerabilità dopo un colpo.
	var blinking := player.hurtbox.invulnerable and player.state != Player.State.DODGE and not _dead
	_alpha = 0.45 if blinking and fmod(_time, 0.12) < 0.06 else 1.0
	queue_redraw()


func _draw() -> void:
	# Ombra
	draw_set_transform(Vector2(0, 18), 0.0, Vector2(1.0, 0.45))
	draw_circle(Vector2.ZERO, 26.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, _facing.angle(), Vector2(1.0 + _squash * 0.35, 1.0 - _squash * 0.25))
	var color := BODY_COLOR
	if _dead:
		color = Color(0.35, 0.38, 0.45)
	elif _flash:
		color = Color(1, 0.45, 0.45)
	color.a = _alpha
	draw_circle(Vector2.ZERO, 24.0, color)
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 32, Color(OUTLINE, _alpha), 3.0)
	# Direzione
	var nose := PackedVector2Array([Vector2(16, -9), Vector2(32, 0), Vector2(16, 9)])
	draw_colored_polygon(nose, Color(0.95, 0.85, 0.55, _alpha))
	if _drinking:
		draw_circle(Vector2(10, 14), 8.0, Color(0.3, 0.95, 0.45, 0.9))
	draw_set_transform(Vector2.ZERO)
