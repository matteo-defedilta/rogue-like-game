class_name Greatsword
extends WeaponController
## Spadone: arma pesante che "impegna" (GDD 6 e 7).
## Combo (premi il tasto successivo durante il colpo o all'inizio del recupero):
##   L → L → L   Fendente, Spazzata, Colpo discendente (il finale più potente).
##   L → L → R   Fendente, Spazzata, Montante (ottimo per rompere le parti).
##   L → R       Fendente e poi carica che parte già dal livello II ("carica di slancio").
## Attacco pesante tenuto premuto: carica a 3 livelli, rilascia per colpire.
## Catena dei caricati (come in Monster Hunter):
##   caricato → R Spallata → tieni R Colpo caricato forte (più potente) → R Spallata → ...
## Un colpo iniziato non si annulla: la schivata è possibile solo nella seconda metà del recupero.

enum State { IDLE, SWING, CHARGING }
enum Phase { STARTUP, ACTIVE, RECOVERY }
enum ComboInput { NONE, LIGHT, HEAVY }

## Quota delle mani del cacciatore (vista 3/4): da qui parte l'alone della carica.
const HAND_HEIGHT := 30.0
## Distanza dal cacciatore a cui la punta tocca terra nel colpo dall'alto.
const IMPACT_DISTANCE := 120.0

@export_group("Mosse")
@export var slash: AttackData
@export var sweep: AttackData
## Terzo colpo di L → L → L.
@export var finisher: AttackData
## Terzo colpo di L → L → R.
@export var rising: AttackData
## Una mossa per livello di carica (indice 0 = livello 1).
@export var charged: Array[AttackData] = []
## Spallata: dopo un colpo caricato, collega al caricato forte.
@export var tackle: AttackData
## Caricati forti, uno per livello: si caricano solo dopo una Spallata.
@export var strong_charged: Array[AttackData] = []

@export_group("Carica")
## Secondi di pressione per raggiungere ogni livello.
@export var charge_thresholds: Array[float] = [0.0, 0.7, 1.4]
## Oltre questo tempo il colpo parte da solo (come in Monster Hunter).
@export var max_charge_time: float = 2.3
## Carica minima: anche premendo e rilasciando subito, la lama si alza almeno
## per questo tempo. Evita i caricati "istantanei" premendo R a ripetizione.
@export var min_charge_time: float = 0.35
## Velocità di camminata mentre carichi.
@export_range(0.0, 1.0) var charge_move_multiplier: float = 0.2

@export_group("Ritmo")
## Frazione del recupero dopo la quale la schivata annulla il colpo.
@export_range(0.0, 1.0) var dodge_cancel_from: float = 0.5
## Frazione del recupero entro cui si può ancora continuare la combo.
@export_range(0.0, 1.0) var combo_window: float = 0.75
## Frazione del recupero da aspettare prima che parta la mossa successiva nella
## catena dei caricati (caricato → Spallata → caricato forte): i colpi pesanti
## devono "pesare", non si concatenano all'istante.
@export_range(0.0, 1.0) var heavy_chain_from: float = 0.35
## Velocità con cui la lama torna in posa e segue la mira (più alto = più scattante).
@export var blade_follow_speed: float = 9.0

var state: State = State.IDLE
var phase: Phase = Phase.STARTUP
var current_attack: AttackData
var phase_time: float = 0.0
var charge_time: float = 0.0

var _aim: Vector2 = Vector2.RIGHT
var _attack_dir: Vector2 = Vector2.RIGHT
var _buffered: ComboInput = ComboInput.NONE
var _heavy_held: bool = false
var _current_level: int = 0
## True se la carica in corso è quella "forte" (dopo una Spallata).
var _strong_charge: bool = false
## Il tasto pesante è stato rilasciato prima della carica minima.
var _release_pending: bool = false
## Effetto d'impatto a terra del colpo discendente.
var _impact_left: float = 0.0
var _impact_at: Vector2 = Vector2.ZERO
var _impact_strength: float = 1.0
## +1 colpo da sinistra a destra, -1 al contrario (le combo alternano il verso).
var _swing_sign: float = 1.0

@onready var _hitbox: Hitbox = $Hitbox


func _ready() -> void:
	_hitbox.hit_landed.connect(func(hit: HitData, hurtbox: Hurtbox) -> void: hit_landed.emit(hit, hurtbox))
	_hitbox.hit_blocked.connect(_on_hit_blocked)


func set_aim(direction: Vector2) -> void:
	if direction.length_squared() > 0.01:
		_aim = direction.normalized()


func press_attack() -> void:
	match state:
		State.IDLE:
			_start(slash, 1.0)
		State.SWING:
			_buffer(ComboInput.LIGHT)


func press_heavy() -> void:
	_heavy_held = true
	match state:
		State.IDLE:
			_start_charge(0.0)
		State.SWING:
			_buffer(ComboInput.HEAVY)


func release_heavy() -> void:
	_heavy_held = false
	if state == State.CHARGING:
		if charge_time >= min_charge_time:
			_release_charge()
		else:
			_release_pending = true


func is_busy() -> bool:
	return state != State.IDLE


func can_dodge_cancel() -> bool:
	match state:
		State.IDLE, State.CHARGING:
			return true
		_:
			return phase == Phase.RECOVERY and phase_time >= current_attack.recovery * dodge_cancel_from


func move_speed_multiplier() -> float:
	match state:
		State.CHARGING:
			return charge_move_multiplier
		State.SWING:
			return 0.0
	return 1.0


func lunge_velocity() -> Vector2:
	if state == State.SWING and phase == Phase.ACTIVE and current_attack.active > 0.0:
		return _attack_dir * current_attack.lunge / current_attack.active
	return Vector2.ZERO


func cancel() -> void:
	state = State.IDLE
	_hitbox.deactivate()
	_buffered = ComboInput.NONE
	_current_level = 0


func pose() -> Pose:
	match state:
		State.CHARGING:
			return Pose.WINDUP
		State.SWING:
			match phase:
				Phase.STARTUP:
					return Pose.WINDUP
				Phase.ACTIVE:
					return Pose.STRIKE
				_:
					return Pose.RECOVER
	return Pose.FREE


func pose_progress() -> float:
	match state:
		State.CHARGING:
			return 1.0
		State.SWING:
			var length := current_attack.startup
			match phase:
				Phase.ACTIVE:
					length = current_attack.active
				Phase.RECOVERY:
					length = current_attack.recovery
			return clampf(phase_time / maxf(length, 0.001), 0.0, 1.0)
	return 0.0


func charge_level() -> int:
	return _current_level if state == State.CHARGING else 0


## Mossa che segue `attack` nella combo, in base al tasto premuto (null = nessuna).
func next_in_combo(attack: AttackData, input: ComboInput) -> AttackData:
	if attack == slash:
		return sweep if input == ComboInput.LIGHT else null
	if attack == sweep:
		return finisher if input == ComboInput.LIGHT else rising
	if input == ComboInput.HEAVY and tackle != null and (attack in charged or attack in strong_charged):
		return tackle
	return null


## True se dopo `attack` il tasto pesante fa partire una carica (invece di una mossa).
func _heavy_starts_charge(attack: AttackData) -> bool:
	return attack == slash or (attack == tackle and not strong_charged.is_empty())


func _buffer(input: ComboInput) -> void:
	var chains := next_in_combo(current_attack, input) != null or (input == ComboInput.HEAVY and _heavy_starts_charge(current_attack))
	if not chains:
		return
	if phase == Phase.RECOVERY:
		if phase_time > current_attack.recovery * combo_window:
			return
		if phase_time >= _chain_delay():
			_continue_combo(input)
		else:
			_buffered = input
	else:
		_buffered = input


## Secondi di recupero da aspettare prima di passare alla mossa successiva.
## La combo leggera (Fendente, Spazzata) scorre subito; la catena dei caricati no.
func _chain_delay() -> float:
	if current_attack == slash or current_attack == sweep:
		return 0.0
	return current_attack.recovery * heavy_chain_from


## Consuma la stamina della mossa. False se non basta (la mossa non parte).
func _pay(attack: AttackData) -> bool:
	return stamina == null or stamina.spend(attack.stamina_cost)


func _continue_combo(input: ComboInput) -> void:
	_buffered = ComboInput.NONE
	var next := next_in_combo(current_attack, input)
	if next != null:
		if _pay(next):
			_start(next, -_swing_sign)
	elif input == ComboInput.HEAVY and current_attack == tackle:
		# Spallata → carica forte, da tenere premuta.
		_start_charge(0.0, true)
	elif input == ComboInput.HEAVY and current_attack == slash:
		# L → R: la carica parte già dal livello II.
		_start_charge(charge_thresholds[mini(1, charge_thresholds.size() - 1)])


func _physics_process(delta: float) -> void:
	var follow := 1.0 - exp(-blade_follow_speed * delta)
	match state:
		State.CHARGING:
			_update_charge(delta)
			rotation = lerp_angle(rotation, _aim.angle(), follow * 1.5)
		State.SWING:
			_update_swing(delta)
		State.IDLE:
			# Il nodo segue la mira con un leggero ritardo: niente scatti.
			rotation = lerp_angle(rotation, _aim.angle(), follow * 1.4)
			# Se il tasto pesante è ancora premuto alla fine di un colpo, riparte la carica.
			if _heavy_held:
				_start_charge(0.0)
	_update_effects(delta)
	queue_redraw()


func _start(attack: AttackData, swing_sign: float) -> void:
	current_attack = attack
	state = State.SWING
	phase = Phase.STARTUP
	phase_time = 0.0
	_buffered = ComboInput.NONE
	_swing_sign = swing_sign
	_attack_dir = _aim
	rotation = _attack_dir.angle()
	_hitbox.set_sector(attack.reach, attack.arc_degrees)
	attack_started.emit(attack)


func _update_swing(delta: float) -> void:
	phase_time += delta
	match phase:
		Phase.STARTUP:
			if phase_time >= current_attack.startup:
				phase = Phase.ACTIVE
				phase_time = 0.0
				var hit := DamageCalc.weapon_hit(data, current_attack, rng)
				_hitbox.activate(hit)
				sound_requested.emit(&"swing_heavy" if current_attack.motion_value >= 1.5 else &"swing")
		Phase.ACTIVE:
			if phase_time >= current_attack.active:
				_hitbox.deactivate()
				phase = Phase.RECOVERY
				phase_time = 0.0
				if current_attack.swing_style == AttackData.SwingStyle.SLAM:
					_start_impact()
				if _buffered != ComboInput.NONE and _chain_delay() <= 0.0:
					_continue_combo(_buffered)
		Phase.RECOVERY:
			if _buffered != ComboInput.NONE and phase_time >= _chain_delay():
				_continue_combo(_buffered)
				if state != State.SWING or phase != Phase.RECOVERY:
					return
			if phase_time >= current_attack.recovery:
				state = State.IDLE
				_current_level = 0


func _start_charge(initial_time: float, strong: bool = false) -> void:
	state = State.CHARGING
	_strong_charge = strong
	_release_pending = false
	_buffered = ComboInput.NONE
	charge_time = initial_time
	_current_level = _level_for(initial_time)
	sound_requested.emit(StringName("charge_%d" % _current_level))


func _update_charge(delta: float) -> void:
	charge_time += delta
	var level := _level_for(charge_time)
	if level > _current_level:
		_current_level = level
		sound_requested.emit(StringName("charge_%d" % level))
	if charge_time >= max_charge_time or (_release_pending and charge_time >= min_charge_time):
		_release_charge()


func _level_for(time: float) -> int:
	var level := 1
	for i in charge_thresholds.size():
		if time >= charge_thresholds[i]:
			level = i + 1
	return clampi(level, 1, charged.size())


func _release_charge() -> void:
	var moves := strong_charged if _strong_charge and not strong_charged.is_empty() else charged
	var level := clampi(_current_level, 1, moves.size())
	_start(moves[level - 1], 1.0)
	_current_level = level


func _on_hit_blocked(at: Vector2) -> void:
	# Lama contro la roccia: il colpo rimbalza e il recupero inizia subito.
	if state == State.SWING and phase == Phase.ACTIVE:
		_hitbox.deactivate()
		phase = Phase.RECOVERY
		phase_time = 0.0
		_buffered = ComboInput.NONE
		sound_requested.emit(&"clang")
		deflected.emit(at)


# --- Disegno ---------------------------------------------------------------
# La spada è disegnata nei fotogrammi del cacciatore (sprite LPC, vedi PlayerVisual):
# qui disegniamo solo gli effetti, cioè l'alone della carica e l'onda d'urto a terra.

## Animazione del corpo da mostrare per la mossa in corso (vedi PlayerVisual).
func body_animation() -> StringName:
	if state != State.SWING or current_attack == null:
		return &"slash"
	match current_attack.swing_style:
		AttackData.SwingStyle.RISING:
			return &"backslash"
		AttackData.SwingStyle.TACKLE:
			return &"thrust"
		AttackData.SwingStyle.ARC:
			# Le combo alternano il verso: fendente e poi rovescio.
			return &"slash" if _swing_sign > 0.0 else &"backslash"
	return &"slash"


func _update_effects(delta: float) -> void:
	_impact_left = maxf(_impact_left - delta, 0.0)


func _start_impact() -> void:
	_impact_at = global_position + Vector2.from_angle(rotation) * IMPACT_DISTANCE
	_impact_left = 0.4
	_impact_strength = 1.0 + 0.35 * maxi(_current_level - 1, 0)
	sound_requested.emit(&"dig")


func _draw() -> void:
	# Disegniamo in coordinate dello schermo: annulliamo la rotazione del nodo.
	draw_set_transform_matrix(Transform2D(-rotation, Vector2.ZERO))
	_draw_impact()
	if state == State.CHARGING:
		var colors: Array[Color] = [Color(1, 0.95, 0.6), Color(1, 0.65, 0.2), Color(1, 0.3, 0.15)]
		if _strong_charge:
			# Carica forte: bagliore più acceso, tendente al bianco-azzurro.
			colors = [Color(0.85, 0.95, 1.0), Color(0.6, 0.85, 1.0), Color(1.0, 1.0, 1.0)]
		var glow := colors[clampi(_current_level - 1, 0, 2)]
		var pulse := 0.5 + 0.5 * sin(charge_time * 18.0)
		# Alone intorno al cacciatore che cresce con il livello di carica.
		var center := Oblique.lift(Vector2.ZERO, HAND_HEIGHT)
		draw_circle(center, 10.0 + 8.0 * _current_level, Color(glow, 0.12 + 0.12 * pulse))
		draw_arc(center, 26.0 + 10.0 * _current_level, 0.0, TAU, 32, Color(glow, 0.35 + 0.3 * pulse), 3.0)
	draw_set_transform_matrix(Transform2D.IDENTITY)


## Colpo discendente a terra: un'onda d'urto che si allarga e qualche sbuffo di polvere.
func _draw_impact() -> void:
	if _impact_left <= 0.0:
		return
	var t := 1.0 - _impact_left / 0.4
	var at := _impact_at - global_position
	var radius := lerpf(20.0, 95.0, 1.0 - (1.0 - t) * (1.0 - t)) * _impact_strength
	var ring := Oblique.ellipse(at, radius, radius * 0.5)
	ring.append(ring[0])
	draw_polyline(ring, Color(1.0, 0.95, 0.8, 0.8 * (1.0 - t)), 4.0 * (1.0 - t) + 1.0)
	Oblique.draw_shadow(self, at, radius * 0.6, radius * 0.3, 0.25 * (1.0 - t))
	for i in 7:
		var dir := Vector2.from_angle(TAU * i / 7.0 + 0.4)
		var puff := at + Vector2(dir.x, dir.y * 0.5) * radius * 0.8 + Vector2(0, -20.0 * t)
		draw_circle(puff, lerpf(10.0, 4.0, t) * _impact_strength, Color(0.75, 0.65, 0.5, 0.6 * (1.0 - t)))
