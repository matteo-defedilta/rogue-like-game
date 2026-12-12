class_name Player
extends CharacterBody2D
## Il cacciatore. Gestisce movimento, schivata, stamina, pozioni e reazione ai colpi.
## Gli attacchi li gestisce l'arma (un WeaponController figlio): il giocatore le passa
## gli input ("chiama verso il basso") e ne inoltra i segnali ("segnala verso l'alto").

signal attack_landed(hit: HitData, hurtbox: Hurtbox)
signal hurt(amount: int)
signal perfect_dodged
## L'arma è rimbalzata su un ostacolo.
signal attack_deflected(at: Vector2)
signal potions_changed(count: int)
signal died
signal sound_requested(sound: StringName)

enum State { NORMAL, DODGE, DRINK, HITSTUN, DEAD }

const WORLD_MASK := 1
const MONSTERS_MASK := 4
## Quota da cui parte la mira col mouse (vista 3/4).
const AIM_HEIGHT := 36.0

@export_group("Movimento")
@export var move_speed: float = 330.0
@export var acceleration: float = 3200.0

@export_group("Stamina")
@export var stamina_max: float = 100.0
## Punti recuperati al secondo.
@export var stamina_regen: float = 20.0
## Secondi di attesa dopo un consumo prima che la stamina ricominci a salire.
@export var stamina_regen_delay: float = 0.9

@export_group("Schivata")
@export var dodge_speed: float = 900.0
@export var dodge_duration: float = 0.28
## Secondi di invulnerabilità dall'inizio della schivata.
@export var dodge_iframes: float = 0.22
## Se un colpo ti sfiora entro questi secondi dall'inizio, è una schivata perfetta.
@export var perfect_dodge_window: float = 0.12
@export var dodge_stamina_cost: float = 25.0
@export var perfect_dodge_stamina_refund: float = 30.0

@export_group("Salute")
@export var max_health: int = 150
@export var hitstun_duration: float = 0.35
## Invulnerabilità dopo essere stati colpiti, per non subire colpi multipli.
@export var post_hit_iframes: float = 0.9

@export_group("Pozioni")
@export var potions: int = 3
@export var potion_heal: int = 60
@export var drink_duration: float = 0.9
@export_range(0.0, 1.0) var drink_move_multiplier: float = 0.35

var state: State = State.NORMAL
var stamina: Stamina
var weapon: WeaponController
var facing: Vector2 = Vector2.RIGHT

var _state_time: float = 0.0
var _dodge_dir: Vector2 = Vector2.RIGHT
var _iframes_left: float = 0.0
var _knockback: Vector2 = Vector2.ZERO
var _perfect_used: bool = false
var _using_mouse: bool = true
var _walk_velocity: Vector2 = Vector2.ZERO

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var visual: PlayerVisual = $Visual
@onready var weapon_mount: Node2D = $WeaponMount


func _ready() -> void:
	stamina = Stamina.new(stamina_max, stamina_regen, stamina_regen_delay)
	health.setup(max_health)
	health.died.connect(_on_died)
	hurtbox.hit_received.connect(_on_hit_received)
	hurtbox.hit_evaded.connect(_on_hit_evaded)


## Equipaggia un'arma istanziando la sua scena (WeaponData.scene).
func equip(data: WeaponData, rng: RandomNumberGenerator) -> void:
	if weapon != null:
		weapon.queue_free()
	weapon = data.scene.instantiate() as WeaponController
	weapon_mount.add_child(weapon)
	weapon.setup(data, rng)
	weapon.stamina = stamina
	weapon.hit_landed.connect(func(hit: HitData, hb: Hurtbox) -> void: attack_landed.emit(hit, hb))
	weapon.sound_requested.connect(func(sound: StringName) -> void: sound_requested.emit(sound))
	weapon.deflected.connect(_on_weapon_deflected)


func is_dead() -> bool:
	return state == State.DEAD


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_using_mouse = true
	elif event is InputEventJoypadMotion or event is InputEventJoypadButton:
		_using_mouse = false


func _physics_process(delta: float) -> void:
	_state_time += delta
	stamina.tick(delta)
	if _iframes_left > 0.0:
		_iframes_left -= delta
	hurtbox.invulnerable = _iframes_left > 0.0 or state == State.DEAD

	var move_input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	var aim := _aim_direction(move_input)
	if weapon != null:
		weapon.set_aim(aim)

	match state:
		State.NORMAL:
			_handle_combat_input(move_input)
			if state == State.NORMAL:
				var speed_mult := weapon.move_speed_multiplier() if weapon else 1.0
				_move(move_input * move_speed * speed_mult, delta)
				if weapon != null:
					velocity += weapon.lunge_velocity()
				if weapon == null or not weapon.is_busy():
					facing = aim
				else:
					facing = Vector2.from_angle(weapon.rotation)
		State.DODGE:
			var t := _state_time / dodge_duration
			# Partenza veloce e frenata finale: la schivata "scatta".
			velocity = _dodge_dir * dodge_speed * (1.0 - t * t * 0.7)
			if _state_time >= dodge_duration:
				_set_state(State.NORMAL)
				collision_mask = WORLD_MASK | MONSTERS_MASK
		State.DRINK:
			_move(move_input * move_speed * drink_move_multiplier, delta)
			if _state_time >= drink_duration:
				health.heal(potion_heal)
				sound_requested.emit(&"heal")
				_set_state(State.NORMAL)
		State.HITSTUN:
			_knockback = _knockback.move_toward(Vector2.ZERO, 2600.0 * delta)
			velocity = _knockback
			if _state_time >= hitstun_duration:
				_set_state(State.NORMAL)
		State.DEAD:
			velocity = velocity.move_toward(Vector2.ZERO, 2000.0 * delta)

	move_and_slide()
	visual.update_state(self)
	_sort_weapon()


## Vista 3/4: l'arma passa dietro o davanti al corpo a seconda di dove punta.
func _sort_weapon() -> void:
	if weapon == null:
		return
	var wanted := 0 if weapon.is_behind_user() else get_child_count() - 1
	if weapon_mount.get_index() != wanted:
		move_child(weapon_mount, wanted)


func _handle_combat_input(move_input: Vector2) -> void:
	if Input.is_action_just_pressed(&"dodge"):
		if (weapon == null or weapon.can_dodge_cancel()) and stamina.spend(dodge_stamina_cost):
			_start_dodge(move_input)
			return
	if weapon == null:
		return
	if Input.is_action_just_pressed(&"attack"):
		weapon.press_attack()
	if Input.is_action_just_pressed(&"heavy_attack"):
		weapon.press_heavy()
	if Input.is_action_just_released(&"heavy_attack"):
		weapon.release_heavy()
	if Input.is_action_just_pressed(&"use_item") and not weapon.is_busy():
		_drink_potion()


func _start_dodge(move_input: Vector2) -> void:
	if weapon != null:
		weapon.cancel()
	_dodge_dir = move_input.normalized() if move_input.length_squared() > 0.04 else facing
	facing = _dodge_dir
	_iframes_left = maxf(_iframes_left, dodge_iframes)
	_perfect_used = false
	# Durante la schivata si passa attraverso i mostri (come in Hades).
	collision_mask = WORLD_MASK
	_walk_velocity = _dodge_dir * move_speed
	_set_state(State.DODGE)
	sound_requested.emit(&"dodge")


func _drink_potion() -> void:
	if potions <= 0 or health.current >= health.max_health:
		sound_requested.emit(&"denied")
		return
	potions -= 1
	potions_changed.emit(potions)
	sound_requested.emit(&"drink")
	_set_state(State.DRINK)


func _move(target_velocity: Vector2, delta: float) -> void:
	# La camminata ha la sua velocità separata, così il passo in avanti dei colpi
	# (lunge) non si accumula frame dopo frame.
	_walk_velocity = _walk_velocity.move_toward(target_velocity, acceleration * delta)
	velocity = _walk_velocity


func _aim_direction(move_input: Vector2) -> Vector2:
	if _using_mouse:
		# Vista 3/4: si mira dal busto, non dai piedi, così il mouse sul mostro "sembra" giusto.
		var to_mouse := get_global_mouse_position() - Oblique.lift(global_position, AIM_HEIGHT)
		if to_mouse.length_squared() > 16.0:
			return to_mouse.normalized()
	if move_input.length_squared() > 0.04:
		return move_input.normalized()
	return facing


func _set_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


func _on_hit_received(hit: HitData, _hb: Hurtbox) -> void:
	if state == State.DEAD:
		return
	var amount := roundi(hit.damage)
	if weapon != null:
		weapon.cancel()
	collision_mask = WORLD_MASK | MONSTERS_MASK
	_knockback = hit.knockback_direction(global_position) * maxf(hit.knockback, 250.0)
	_iframes_left = post_hit_iframes
	_walk_velocity = Vector2.ZERO
	_set_state(State.HITSTUN)
	hurt.emit(amount)
	sound_requested.emit(&"player_hurt")
	health.take_damage(amount)


func _on_hit_evaded(_hit: HitData, _hb: Hurtbox) -> void:
	if state == State.DODGE and not _perfect_used and _state_time <= perfect_dodge_window:
		_perfect_used = true
		stamina.restore(perfect_dodge_stamina_refund)
		perfect_dodged.emit()
		sound_requested.emit(&"perfect_dodge")


func _on_weapon_deflected(at: Vector2) -> void:
	# Piccolo contraccolpo all'indietro, come in Monster Hunter quando la lama rimbalza.
	_walk_velocity = (global_position - at).normalized() * 260.0
	attack_deflected.emit(at)


func _on_died() -> void:
	if weapon != null:
		weapon.cancel()
	_set_state(State.DEAD)
	died.emit()
