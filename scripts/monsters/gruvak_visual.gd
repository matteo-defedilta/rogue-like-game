class_name GruvakVisual
extends Node2D
## Disegno del Gruvak in vista 3/4: pixel art ricavata da render 3D con Codixel
## (vedi tools/art/gruvak_sprites.js e CREDITS.md).
## Tre strati sovrapposti, uno per parte: corpo, zanne, corazza dorsale.
## Quando una parte si rompe, il suo strato sparisce: si vede subito cosa hai rotto.
## Le Hurtbox restano sul pavimento (gruvak.tscn); il disegno le "copre" soltanto.

const FRAME := 152
## Stessa densità di pixel del cacciatore (scala 2).
const SCALE := 2.0
## Punto del fotogramma (pixel dello sheet) che sta sull'origine del mostro: il centro del corpo a terra.
const FOOT := Vector2(76, 115)
## Fotogrammi del ciclo di camminata.
const WALK_FRAMES := 8
## Spostamento in avanti (pixel dello schermo) nel fotogramma di massima estensione della zannata laterale.
const LUNGE := 24.0
## Le viste laterali sono più leggibili per un corpo lungo: le preferiamo fino a ~52° dall'orizzontale.
const SIDE_BIAS := 1.3

const SHEETS := {
	&"body": {
		&"stand": preload("res://assets/sprites/gruvak/gruvak_body_stand.png"),
		&"walk": preload("res://assets/sprites/gruvak/gruvak_body_walk.png"),
		&"attack": preload("res://assets/sprites/gruvak/gruvak_body_attack.png"),
		&"die": preload("res://assets/sprites/gruvak/gruvak_body_die.png"),
	},
	&"snout": {
		&"stand": preload("res://assets/sprites/gruvak/gruvak_snout_stand.png"),
		&"walk": preload("res://assets/sprites/gruvak/gruvak_snout_walk.png"),
		&"attack": preload("res://assets/sprites/gruvak/gruvak_snout_attack.png"),
		&"die": preload("res://assets/sprites/gruvak/gruvak_snout_die.png"),
	},
	&"back_plate": {
		&"stand": preload("res://assets/sprites/gruvak/gruvak_back_stand.png"),
		&"walk": preload("res://assets/sprites/gruvak/gruvak_back_walk.png"),
		&"attack": preload("res://assets/sprites/gruvak/gruvak_back_attack.png"),
		&"die": preload("res://assets/sprites/gruvak/gruvak_back_die.png"),
	},
}
## Ordine degli strati dal basso verso l'alto.
const LAYER_ORDER: Array[StringName] = [&"body", &"snout", &"back_plate"]

var _broken: Dictionary[StringName, bool] = {}
var _flash_left: float = 0.0
var _state: Gruvak.State = Gruvak.State.INTRO
var _enraged: bool = false
var _time: float = 0.0
var _state_time: float = 0.0
var _anim_time: float = 0.0
var _facing: Vector2 = Vector2.LEFT
var _layers: Dictionary[StringName, Sprite2D] = {}
var _overlay: Node2D


func _ready() -> void:
	for id in LAYER_ORDER:
		var sprite := LpcSheet.make_sprite(SCALE, FOOT)
		add_child(sprite)
		_layers[id] = sprite
	# Le stelline di stordimento vanno sopra gli sprite: le disegna un nodo figlio aggiunto per ultimo.
	_overlay = Node2D.new()
	add_child(_overlay)
	_overlay.draw.connect(_draw_overlay)


func flash() -> void:
	_flash_left = 0.08


func break_part(part_id: StringName) -> void:
	_broken[part_id] = true
	_flash_left = 0.2


func update_state(gruvak: Gruvak) -> void:
	var delta := get_physics_process_delta_time()
	_time += delta
	_flash_left = maxf(_flash_left - delta, 0.0)
	if gruvak.state != _state:
		_state = gruvak.state
		_state_time = 0.0
	_state_time += delta
	_enraged = gruvak.enraged
	_facing = gruvak.facing
	_update_sprites(delta)
	queue_redraw()
	_overlay.queue_redraw()


func _update_sprites(delta: float) -> void:
	var anim := &"stand"
	var frame := 0
	match _state:
		Gruvak.State.CHASE:
			_anim_time += delta * (22.0 if _enraged else 16.0)
			anim = &"walk"
			frame = int(_anim_time) % WALK_FRAMES
		Gruvak.State.CHARGING:
			_anim_time += delta * 32.0
			anim = &"walk"
			frame = int(_anim_time) % WALK_FRAMES
		Gruvak.State.SKID:
			anim = &"walk"
			frame = 2
		Gruvak.State.SWIPE_WINDUP, Gruvak.State.TRENCH_WINDUP:
			# Testa bassa: primi fotogrammi della zannata.
			anim = &"attack"
			frame = 1
		Gruvak.State.SWIPING:
			anim = &"attack"
			frame = 2 + mini(int(_state_time * 14.0), 3)
		Gruvak.State.ROAR:
			anim = &"attack"
			frame = 3
		Gruvak.State.DEAD:
			anim = &"die"
			frame = mini(int(_state_time * 8.0), 3)

	var row := LpcSheet.row_for(_facing, SIDE_BIAS)
	# Nella zannata laterale il corpo scatta in avanti quando la testa sale (fotogramma 3).
	var lunge := Vector2.ZERO
	if anim == &"attack" and frame == 3 and (row == LpcSheet.ROW_LEFT or row == LpcSheet.ROW_RIGHT):
		lunge.x = LUNGE * (1.0 if row == LpcSheet.ROW_RIGHT else -1.0)

	# Tremore prima degli attacchi (un altro "telegrafo") e durante il ruggito.
	var shake := Vector2.ZERO
	if _state in [Gruvak.State.CHARGE_WINDUP, Gruvak.State.SWIPE_WINDUP, Gruvak.State.TRENCH_WINDUP]:
		shake = Vector2(sin(_time * 70.0), cos(_time * 53.0)) * 3.0
	elif _state == Gruvak.State.ROAR:
		shake = Vector2(sin(_time * 90.0), cos(_time * 77.0)) * 6.0

	var tint := Color.WHITE
	if _enraged:
		tint = Color.WHITE.lerp(Color(1.0, 0.45, 0.4), 0.35 + 0.15 * sin(_time * 6.0))
	if _state == Gruvak.State.DEAD:
		tint = Color(0.65, 0.62, 0.6)
	if _flash_left > 0.0:
		tint = Color(2.5, 2.5, 2.5)

	# Lo sheet "stand" ha una sola riga: le quattro direzioni sono le colonne.
	var sheet_row := row
	if anim == &"stand":
		sheet_row = 0
		frame = row
	for id in LAYER_ORDER:
		var sprite := _layers[id]
		sprite.visible = not _broken.get(id, false)
		LpcSheet.show(sprite, SHEETS[id][anim], FRAME, sheet_row, frame)
		sprite.position = shake + lunge
		sprite.modulate = tint


func _draw() -> void:
	# Ombra a terra, allungata secondo lo sguardo.
	var side := LpcSheet.row_for(_facing, SIDE_BIAS) in [LpcSheet.ROW_LEFT, LpcSheet.ROW_RIGHT]
	var rx := 150.0 if side else 70.0
	var ry := 50.0 if side else 95.0
	Oblique.draw_shadow(self, Vector2(0, 10), rx, ry, 0.3 if _state != Gruvak.State.DEAD else 0.2)


func _draw_overlay() -> void:
	# Stelline di stordimento sopra la testa.
	if _state in [Gruvak.State.CRASHED, Gruvak.State.STAGGER]:
		var top := Vector2(_facing.x * 90.0, -170.0)
		for i in 3:
			var a := _time * 4.0 + i * TAU / 3.0
			_overlay.draw_circle(top + Vector2(cos(a) * 45.0, sin(a) * 14.0), 7.0, Color(1, 0.95, 0.4))
