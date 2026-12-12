class_name PlayerVisual
extends Node2D
## Disegno del cacciatore in vista 3/4 con uno sprite LPC placeholder (vedi assets/sprites/lpc).
## L'ombra è disegnata da codice; lo sprite è un figlio, quindi viene disegnato sopra.
## La lama dello spadone resta disegnata da `Greatsword`: mostra la portata reale del colpo.

const FRAME := 64
const SCALE := 2.0
## Punto del fotogramma (in pixel dello sheet) che tocca terra: i piedi.
const FOOT := Vector2(32, 61)

const TEX_IDLE: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_idle.png")
const TEX_WALK: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_walk.png")
const TEX_RUN: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_run.png")
const TEX_SLASH: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_slash.png")
const TEX_HURT: Texture2D = preload("res://assets/sprites/lpc/hunter/hunter_hurt.png")

## Fotogrammi al secondo della camminata (9 fotogrammi, il primo è "in piedi").
const WALK_FPS := 12.0
const RUN_FPS := 16.0
const DEATH_FPS := 10.0

var _facing := Vector2.RIGHT
var _dead: bool = false
var _drinking: bool = false
var _time: float = 0.0
var _walk_time: float = 0.0
var _death_time: float = 0.0
var _alpha: float = 1.0
var _sprite: Sprite2D


func _ready() -> void:
	_sprite = LpcSheet.make_sprite(SCALE, FOOT)
	add_child(_sprite)
	LpcSheet.show(_sprite, TEX_IDLE, FRAME, LpcSheet.ROW_DOWN, 0)


func update_state(player: Player) -> void:
	var delta := get_physics_process_delta_time()
	_time += delta
	_facing = player.facing
	_dead = player.state == Player.State.DEAD
	_drinking = player.state == Player.State.DRINK
	var row := LpcSheet.row_for(_facing)
	var moving := player.velocity.length() > 40.0

	if _dead:
		# Cade a terra: l'animazione "hurt" finisce col personaggio sdraiato.
		_death_time += delta
		LpcSheet.show(_sprite, TEX_HURT, FRAME, 0, int(_death_time * DEATH_FPS))
	elif player.state == Player.State.DODGE:
		_walk_time += delta
		LpcSheet.show(_sprite, TEX_RUN, FRAME, row, int(_walk_time * RUN_FPS * 1.5) % 8)
	elif player.weapon != null and player.weapon.pose() != WeaponController.Pose.FREE:
		# Lo sheet "slash" ha 6 fotogrammi: 0-2 braccia che salgono, 3-4 colpo, 5 chiusura.
		var progress := player.weapon.pose_progress()
		var frame := 5
		match player.weapon.pose():
			WeaponController.Pose.WINDUP:
				frame = mini(int(progress * 3.0), 2)
			WeaponController.Pose.STRIKE:
				frame = 3 if progress < 0.5 else 4
		LpcSheet.show(_sprite, TEX_SLASH, FRAME, row, frame)
	elif moving:
		_walk_time += delta
		LpcSheet.show(_sprite, TEX_WALK, FRAME, row, 1 + int(_walk_time * WALK_FPS) % 8)
	else:
		_walk_time = 0.0
		LpcSheet.show(_sprite, TEX_IDLE, FRAME, row, int(_time * 1.5) % 2)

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
	queue_redraw()


func _draw() -> void:
	Oblique.draw_shadow(self, Vector2(0, -2), 26.0, 11.0, 0.35 * _alpha)
	if _drinking:
		# Pozione in mano: un bagliore verde davanti al cacciatore.
		draw_circle(Oblique.lift(_facing * 14.0, 40.0), 7.0, Color(0.3, 0.95, 0.45, 0.9))
