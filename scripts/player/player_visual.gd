class_name PlayerVisual
extends Node2D
## Disegno del cacciatore in vista 3/4 con uno sprite LPC placeholder (vedi assets/sprites/lpc).
## L'ombra è disegnata da codice; lo sprite è un figlio, quindi viene disegnato sopra.
## La spada è disegnata nei fotogrammi (spada lunga LPC): nelle mosse si usano fotogrammi
## "oversize" da 192 px, con il corpo al centro e la lama che esce dal riquadro da 64.

const FRAME := 64
const SCALE := 2.0
## Punto del fotogramma (in pixel dello sheet) che tocca terra: i piedi.
const FOOT := Vector2(32, 61)
const BIG_FRAME := 192
const BIG_FOOT := Vector2(96, 125)

const TEX_IDLE: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_idle.png")
const TEX_WALK: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_walk.png")
const TEX_SLASH: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_slash_big.png")
const TEX_BACKSLASH: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_backslash_big.png")
const TEX_THRUST: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_thrust_big.png")
const TEX_HURT: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_hurt.png")

## Fotogrammi al secondo della camminata (9 fotogrammi, il primo è "in piedi").
const WALK_FPS := 12.0
const DODGE_FPS := 24.0
## Fotogrammi delle mosse per fase: [primo, ultimo] di caricamento, colpo e recupero.
const MOVE_FRAMES := {
	&"slash": [[0, 2], [3, 4], [5, 5]],
	&"backslash": [[0, 0], [1, 2], [3, 5]],
	&"thrust": [[0, 3], [4, 5], [6, 7]],
}
const DEATH_FPS := 10.0

var _facing := Vector2.RIGHT
var _dead: bool = false
var _drinking: bool = false
var _time: float = 0.0
var _walk_time: float = 0.0
var _death_time: float = 0.0
var _alpha: float = 1.0
var _sprite: Sprite2D
var _big_sprite: Sprite2D


func _ready() -> void:
	_sprite = LpcSheet.make_sprite(SCALE, FOOT)
	add_child(_sprite)
	_big_sprite = LpcSheet.make_sprite(SCALE, BIG_FOOT)
	_big_sprite.visible = false
	add_child(_big_sprite)
	LpcSheet.show(_sprite, TEX_IDLE, FRAME, LpcSheet.ROW_DOWN, 0)


func update_state(player: Player) -> void:
	var delta := get_physics_process_delta_time()
	_time += delta
	_facing = player.facing
	_dead = player.state == Player.State.DEAD
	_drinking = player.state == Player.State.DRINK
	var row := LpcSheet.row_for(_facing)
	var moving := player.velocity.length() > 40.0
	var attacking := not _dead and player.state != Player.State.DODGE and player.weapon != null and player.weapon.pose() != WeaponController.Pose.FREE
	_sprite.visible = not attacking
	_big_sprite.visible = attacking

	if _dead:
		# Cade a terra: l'animazione "hurt" finisce col personaggio sdraiato.
		_death_time += delta
		LpcSheet.show(_sprite, TEX_HURT, FRAME, 0, int(_death_time * DEATH_FPS))
	elif player.state == Player.State.DODGE:
		_walk_time += delta
		LpcSheet.show(_sprite, TEX_WALK, FRAME, row, 1 + int(_walk_time * DODGE_FPS) % 8)
	elif attacking:
		var anim := player.weapon.body_animation()
		var texture := TEX_SLASH
		match anim:
			&"backslash":
				texture = TEX_BACKSLASH
			&"thrust":
				texture = TEX_THRUST
		var phases: Array = MOVE_FRAMES.get(anim, MOVE_FRAMES[&"slash"])
		var span: Array = phases[2]
		match player.weapon.pose():
			WeaponController.Pose.WINDUP:
				span = phases[0]
			WeaponController.Pose.STRIKE:
				span = phases[1]
		var first: int = span[0]
		var last: int = span[1]
		var frame := first + mini(int(player.weapon.pose_progress() * (last - first + 1)), last - first)
		LpcSheet.show(_big_sprite, texture, BIG_FRAME, row, frame)
	elif moving:
		_walk_time += delta
		LpcSheet.show(_sprite, TEX_WALK, FRAME, row, 1 + int(_walk_time * WALK_FPS) % 8)
	else:
		_walk_time = 0.0
		LpcSheet.show(_sprite, TEX_IDLE, FRAME, row, 0)

	# Colori: rosso quando colpito, lampeggia durante l'invulnerabilità, grigio da morto.
	var blinking := player.hurtbox.invulnerable and player.state != Player.State.DODGE and not _dead
	_alpha = 0.45 if blinking and fmod(_time, 0.12) < 0.06 else 1.0
	var tint := Color.WHITE
	if player.state == Player.State.HITSTUN:
		tint = Color(1.0, 0.45, 0.45)
	elif _dead:
		tint = Color(0.7, 0.7, 0.75)
	tint.a = _alpha
	_sprite.modulate = tint
	_big_sprite.modulate = tint
	queue_redraw()


func _draw() -> void:
	Oblique.draw_shadow(self, Vector2(0, -2), 26.0, 11.0, 0.35 * _alpha)
	if _drinking:
		# Pozione in mano: un bagliore verde davanti al cacciatore.
		draw_circle(Oblique.lift(_facing * 14.0, 40.0), 7.0, Color(0.3, 0.95, 0.45, 0.9))
