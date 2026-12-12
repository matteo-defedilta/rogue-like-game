class_name PlayerVisual
extends Node2D
## Disegno placeholder del cacciatore in vista 3/4: un cilindro con la testa sopra.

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
	# Vista 3/4: il cacciatore è un "cilindro" in piedi con la testa sopra.
	var color := BODY_COLOR
	if _dead:
		color = Color(0.35, 0.38, 0.45)
	elif _flash:
		color = Color(1, 0.45, 0.45)
	color.a = _alpha
	var crouch := 1.0 - _squash * 0.4
	Oblique.draw_shadow(self, Vector2.ZERO, 27.0, 14.0, 0.35 * _alpha)
	if _dead:
		# A terra: un cilindro basso e allungato.
		Oblique.draw_prism(self, Oblique.ellipse(Vector2.ZERO, 30.0, 16.0, _facing.angle()), 0.0, 14.0, color, Color(OUTLINE, _alpha))
		return
	var body_top := 44.0 * crouch
	Oblique.draw_prism(self, Oblique.ellipse(Vector2.ZERO, 21.0, 17.0), 0.0, body_top, color, Color(OUTLINE, _alpha))
	var head_h := body_top + 17.0
	var head := Oblique.lift(Vector2.ZERO, head_h)
	draw_circle(head, 17.0, Color(0.95, 0.8, 0.62, _alpha))
	draw_arc(head, 17.0, 0.0, TAU, 24, Color(OUTLINE, _alpha), 2.0)
	# Occhi: visibili quando guarda verso la camera o di lato.
	if _facing.y > -0.45:
		var side := _facing.orthogonal()
		var eye_center := head + Vector2(_facing.x * 7.0, 2.0 + _facing.y * 4.0)
		for k: float in [-1.0, 1.0]:
			draw_circle(eye_center + Vector2(side.x, side.y * 0.3) * 4.5 * k, 2.3, Color(OUTLINE, _alpha))
	else:
		# Di spalle: si vede la nuca.
		draw_circle(head + Vector2(0, -3), 10.0, Color(0.4, 0.28, 0.18, _alpha))
	if _drinking:
		draw_circle(Oblique.lift(_facing * 14.0, 30.0), 7.0, Color(0.3, 0.95, 0.45, 0.9))
