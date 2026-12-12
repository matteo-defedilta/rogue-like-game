class_name Gruvak
extends Monster
## Gruvak: cinghiale corazzato (GDD 11). Il suo "puzzle":
## - CARICA: si prepara (linea rossa a terra) e parte dritto. Se sbatte contro un muro
##   o una roccia resta stordito: è la finestra migliore per colpire il muso.
## - ZANNATA: da vicino, un ventaglio davanti a sé. Stare ai fianchi o dietro è più sicuro.
## - TRINCEA: scava e fa eruttare il terreno in linea verso di te (cerchi rossi).
## - RABBIA: sotto metà salute ruggisce, diventa più veloce e concatena gli attacchi.
## - PARTI: rompere il muso accorcia la zannata; rompere la corazza dorsale scopre la schiena.

enum State { INTRO, CHASE, CHARGE_WINDUP, CHARGING, CRASHED, SKID, SWIPE_WINDUP, SWIPING, TRENCH_WINDUP, RECOVER, STAGGER, ROAR, DEAD }
enum Attack { CHARGE, SWIPE, TRENCH }

const TrenchEruptionScene := preload("res://scenes/monsters/trench_eruption.tscn")

@export_group("Attacchi")
@export var charge_attack: AttackData
@export var swipe_attack: AttackData
@export var trench_attack: AttackData

@export_group("Carica")
@export var charge_speed: float = 950.0
@export var charge_distance: float = 1150.0
@export var crash_stun: float = 2.0
## Frazione del caricamento in cui il Gruvak segue ancora il giocatore con lo sguardo.
@export_range(0.0, 1.0) var charge_tracking: float = 0.7

@export_group("Trincea")
@export var trench_count: int = 6
@export var trench_spacing: float = 115.0
@export var trench_delay: float = 0.09

@export_group("Comportamento")
@export var turn_speed: float = 4.0
@export var think_time_min: float = 0.5
@export var think_time_max: float = 1.1
@export var swipe_range: float = 300.0
@export var stagger_duration: float = 1.4
@export_range(0.0, 1.0) var rage_threshold: float = 0.5
@export var rage_speed_multiplier: float = 1.3
## I tempi di preparazione si accorciano di questo fattore in rabbia.
@export var rage_windup_multiplier: float = 0.75

var state: State = State.INTRO
var enraged: bool = false
var facing: Vector2 = Vector2.LEFT

var _state_time: float = 0.0
var _think_left: float = 1.0
var _charge_dir: Vector2 = Vector2.LEFT
var _charge_travelled: float = 0.0
var _charges_left: int = 0
var _recover_time: float = 0.5
var _last_attacks: Array[Attack] = []
var _swipe_reach_multiplier: float = 1.0
var _swipe_damage_multiplier: float = 1.0
var _plate_exposed: bool = false
## Aggiramento di un ostacolo: direzione e secondi rimanenti.
var _detour_dir: Vector2 = Vector2.ZERO
var _detour_left: float = 0.0

@onready var pivot: Node2D = $Pivot
@onready var visual: GruvakVisual = $Pivot/Visual
@onready var telegraph: GruvakTelegraph = $Telegraph
@onready var contact_hitbox: Hitbox = $Pivot/ContactHitbox
@onready var swipe_hitbox: Hitbox = $Pivot/SwipeHitbox
## Il corpo è lungo: tre cerchi di collisione che ruotano con lo sguardo (testa, centro, posteriore).
@onready var head_collision: CollisionShape2D = $HeadCollision
@onready var rear_collision: CollisionShape2D = $RearCollision
@onready var _head_offset: float = head_collision.position.x
@onready var _rear_offset: float = rear_collision.position.x


func setup(p_data: MonsterData, p_target: Node2D, p_rng: RandomNumberGenerator) -> void:
	super.setup(p_data, p_target, p_rng)
	_face(global_position.direction_to(target.global_position), 100.0)
	_set_state(State.INTRO)
	sound_requested.emit(&"roar")


func part_damage_multiplier(part: MonsterPartData) -> float:
	if part.id == &"back_plate" and _plate_exposed:
		return 1.25
	return part.damage_multiplier


func _physics_process(delta: float) -> void:
	if data == null:
		return
	_state_time += delta
	var speed := data.move_speed * (rage_speed_multiplier if enraged else 1.0)
	velocity = Vector2.ZERO

	match state:
		State.INTRO:
			if _state_time >= 1.3:
				# Un attimo di respiro all'inizio per orientarsi.
				_think_left = 1.8
				_set_state(State.CHASE)
		State.CHASE:
			var to_target := target.global_position - global_position
			if _detour_left > 0.0:
				# Sta aggirando una roccia: cammina lungo il bordo invece di spingerci contro.
				_detour_left -= delta
				_face(_detour_dir, delta * 2.0)
				velocity = _detour_dir * speed
			else:
				_face(to_target, delta)
				if to_target.length() > swipe_range * 0.7:
					velocity = facing * speed
			_think_left -= delta
			if _think_left <= 0.0:
				_choose_attack(to_target.length())
		State.CHARGE_WINDUP:
			var windup := _windup(charge_attack)
			if _state_time < windup * charge_tracking:
				_face(global_position.direction_to(target.global_position), delta * 2.5)
			_charge_dir = facing
			telegraph.show_charge(_charge_dir, charge_distance, _state_time / windup)
			if _state_time >= windup:
				_start_charge()
		State.CHARGING:
			velocity = _charge_dir * charge_speed
			_charge_travelled += charge_speed * delta
			if _charge_travelled >= charge_distance:
				_end_charge(false)
		State.CRASHED:
			if _state_time >= crash_stun:
				_recover(0.3)
		State.SKID:
			velocity = _charge_dir * charge_speed * maxf(0.0, 1.0 - _state_time / 0.35) * 0.6
			if _state_time >= 0.35:
				if _charges_left > 0:
					_charges_left -= 1
					_set_state(State.CHARGE_WINDUP)
					sound_requested.emit(&"snort")
				else:
					_recover(charge_attack.recovery)
		State.SWIPE_WINDUP:
			var windup := _windup(swipe_attack)
			if _state_time < windup * 0.5:
				_face(global_position.direction_to(target.global_position), delta * 2.0)
			telegraph.show_sector(facing, swipe_attack.reach * _swipe_reach_multiplier, swipe_attack.arc_degrees, _state_time / windup)
			if _state_time >= windup:
				_start_swipe()
		State.SWIPING:
			if _state_time >= swipe_attack.active:
				swipe_hitbox.deactivate()
				_recover(swipe_attack.recovery)
		State.TRENCH_WINDUP:
			if _state_time < 0.2:
				_face(global_position.direction_to(target.global_position), delta * 3.0)
			if _state_time >= _windup(trench_attack):
				_spawn_trench()
				_recover(trench_attack.recovery)
		State.RECOVER:
			if _state_time >= _recover_time:
				_set_state(State.CHASE)
		State.STAGGER:
			if _state_time >= stagger_duration:
				_recover(0.2)
		State.ROAR:
			if _state_time >= 1.4:
				_recover(0.1)
		State.DEAD:
			pass

	move_and_slide()
	if state == State.CHARGING and get_slide_collision_count() > 0:
		_end_charge(true)
	elif state == State.CHASE and _detour_left <= 0.0 and get_slide_collision_count() > 0:
		_start_detour(get_slide_collision(0).get_normal())
	visual.update_state(self)


func _choose_attack(distance: float) -> void:
	var weights: Dictionary[Attack, float] = {}
	if distance < swipe_range:
		weights = {Attack.SWIPE: 60.0, Attack.TRENCH: 15.0, Attack.CHARGE: 25.0}
	elif distance < 650.0:
		weights = {Attack.CHARGE: 50.0, Attack.TRENCH: 50.0}
	else:
		weights = {Attack.CHARGE: 65.0, Attack.TRENCH: 35.0}
	# Mai lo stesso attacco tre volte di fila: il pattern resta leggibile ma vario.
	if _last_attacks.size() >= 2 and _last_attacks[-1] == _last_attacks[-2] and weights.size() > 1:
		weights.erase(_last_attacks[-1])
	var attack := _weighted_pick(weights)
	_last_attacks.append(attack)
	if _last_attacks.size() > 3:
		_last_attacks.pop_front()
	match attack:
		Attack.CHARGE:
			_charges_left = 1 if enraged else 0
			_set_state(State.CHARGE_WINDUP)
			sound_requested.emit(&"snort")
		Attack.SWIPE:
			_set_state(State.SWIPE_WINDUP)
			sound_requested.emit(&"snort")
		Attack.TRENCH:
			_set_state(State.TRENCH_WINDUP)
			sound_requested.emit(&"dig")


func _weighted_pick(weights: Dictionary[Attack, float]) -> Attack:
	var total := 0.0
	for w: float in weights.values():
		total += w
	var pick := rng.randf() * total
	for attack: Attack in weights:
		pick -= weights[attack]
		if pick < 0.0:
			return attack
	return Attack.CHARGE


func _start_charge() -> void:
	telegraph.clear()
	_charge_travelled = 0.0
	_face(_charge_dir, 100.0)
	_set_state(State.CHARGING)
	contact_hitbox.set_sector(charge_attack.reach, 360.0)
	contact_hitbox.activate(DamageCalc.flat_hit(data.contact_damage * charge_attack.motion_value, charge_attack))
	sound_requested.emit(&"charge_start")


func _end_charge(crashed: bool) -> void:
	contact_hitbox.deactivate()
	if crashed:
		_charges_left = 0
		_set_state(State.CRASHED)
		sound_requested.emit(&"crash")
		announced.emit("Stordito!")
	else:
		_set_state(State.SKID)


func _start_swipe() -> void:
	telegraph.clear()
	_set_state(State.SWIPING)
	swipe_hitbox.set_sector(swipe_attack.reach * _swipe_reach_multiplier, swipe_attack.arc_degrees)
	var damage := data.contact_damage * swipe_attack.motion_value * _swipe_damage_multiplier
	swipe_hitbox.activate(DamageCalc.flat_hit(damage, swipe_attack))
	sound_requested.emit(&"swipe")


func _spawn_trench() -> void:
	var angles: Array[float] = [0.0]
	if enraged:
		angles = [-0.35, 0.0, 0.35]
	var damage := data.contact_damage * trench_attack.motion_value
	for angle in angles:
		var dir := facing.rotated(angle)
		for i in trench_count:
			var eruption: TrenchEruption = TrenchEruptionScene.instantiate()
			eruption.position = global_position + dir * (130.0 + i * trench_spacing)
			eruption.setup(trench_attack, DamageCalc.flat_hit(damage, trench_attack), i * trench_delay)
			eruption.erupted.connect(func() -> void: sound_requested.emit(&"eruption"))
			eruption.hit_landed.connect(func(hit: HitData) -> void: attack_landed.emit(hit))
			effect_spawned.emit(eruption)


## Sceglie il verso lungo l'ostacolo che porta più vicino al giocatore.
func _start_detour(normal: Vector2) -> void:
	var tangent := normal.orthogonal()
	var to_target := global_position.direction_to(target.global_position)
	if tangent.dot(to_target) < 0.0:
		tangent = -tangent
	# Un po' di spinta verso l'esterno per staccarsi dalla roccia.
	_detour_dir = (tangent + normal * 0.35).normalized()
	_detour_left = 0.7


func _recover(duration: float) -> void:
	telegraph.clear()
	_recover_time = duration
	_set_state(State.RECOVER)
	_think_left = rng.randf_range(think_time_min, think_time_max) * (0.6 if enraged else 1.0)


func _windup(attack: AttackData) -> float:
	return attack.startup * (rage_windup_multiplier if enraged else 1.0)


func _face(direction: Vector2, delta: float) -> void:
	if direction.length_squared() < 0.01:
		return
	var current := facing.angle()
	var wanted := direction.angle()
	facing = Vector2.from_angle(rotate_toward(current, wanted, turn_speed * delta))
	pivot.rotation = facing.angle()
	head_collision.position = facing * _head_offset
	rear_collision.position = facing * _rear_offset


func _set_state(new_state: State) -> void:
	state = new_state
	_state_time = 0.0


func _interrupt() -> void:
	contact_hitbox.deactivate()
	swipe_hitbox.deactivate()
	telegraph.clear()


func _on_damaged(_amount: int, _hit: HitData) -> void:
	visual.flash()
	# Entra in rabbia la prima volta che scende sotto la soglia.
	if not enraged and health.current - _amount <= data.max_health * rage_threshold and health.current - _amount > 0:
		enraged = true
		_interrupt()
		_set_state(State.ROAR)
		sound_requested.emit(&"roar")
		announced.emit("Il Gruvak è infuriato!")


func _on_part_broken(part: MonsterPartData) -> void:
	match part.id:
		&"snout":
			_swipe_reach_multiplier = 0.8
			_swipe_damage_multiplier = 0.75
		&"back_plate":
			_plate_exposed = true
	visual.break_part(part.id)
	# Rompere una parte fa vacillare il mostro: un'apertura in più.
	if state != State.ROAR:
		_interrupt()
		_set_state(State.STAGGER)


func _on_died() -> void:
	_interrupt()
	_set_state(State.DEAD)
	collision_layer = 0
	collision_mask = 0
	for node in find_children("*", "Hurtbox"):
		(node as Hurtbox).set_deferred(&"monitorable", false)
	sound_requested.emit(&"death")
	super._on_died()
