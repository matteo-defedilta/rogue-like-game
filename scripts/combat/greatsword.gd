class_name Greatsword
extends WeaponController
## Spadone: arma pesante che "impegna" (GDD 6 e 7).
## Combo (premi il tasto successivo durante il colpo o all'inizio del recupero):
##   L → L → L   Fendente, Spazzata, Colpo discendente (il finale più potente).
##   L → L → R   Fendente, Spazzata, Montante (ottimo per rompere le parti).
##   L → R       Fendente e poi carica che parte già dal livello II ("carica di slancio").
## Attacco pesante tenuto premuto: carica a 3 livelli, rilascia per colpire.
## Un colpo iniziato non si annulla: la schivata è possibile solo nella seconda metà del recupero.

enum State { IDLE, SWING, CHARGING }
enum Phase { STARTUP, ACTIVE, RECOVERY }
enum ComboInput { NONE, LIGHT, HEAVY }

## Posa di riposo della lama (gradi rispetto alla mira): sulla schiena.
const REST_ANGLE := 150.0
const CHARGE_ANGLE := -140.0
## Quota a cui si impugna la lama (vista 3/4).
const HAND_HEIGHT := 32.0

@export_group("Mosse")
@export var slash: AttackData
@export var sweep: AttackData
## Terzo colpo di L → L → L.
@export var finisher: AttackData
## Terzo colpo di L → L → R.
@export var rising: AttackData
## Una mossa per livello di carica (indice 0 = livello 1).
@export var charged: Array[AttackData] = []

@export_group("Carica")
## Secondi di pressione per raggiungere ogni livello.
@export var charge_thresholds: Array[float] = [0.0, 0.7, 1.4]
## Oltre questo tempo il colpo parte da solo (come in Monster Hunter).
@export var max_charge_time: float = 2.3
## Velocità di camminata mentre carichi.
@export_range(0.0, 1.0) var charge_move_multiplier: float = 0.2

@export_group("Ritmo")
## Frazione del recupero dopo la quale la schivata annulla il colpo.
@export_range(0.0, 1.0) var dodge_cancel_from: float = 0.5
## Frazione del recupero entro cui si può ancora continuare la combo.
@export_range(0.0, 1.0) var combo_window: float = 0.75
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
## Angolo della lama disegnata, relativo alla rotazione del nodo (radianti).
var _blade_angle: float = deg_to_rad(REST_ANGLE)
var _startup_from: float = 0.0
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
		_release_charge()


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


func charge_level() -> int:
	return _current_level if state == State.CHARGING else 0


## Mossa che segue `attack` nella combo, in base al tasto premuto (null = nessuna).
func next_in_combo(attack: AttackData, input: ComboInput) -> AttackData:
	if attack == slash:
		return sweep if input == ComboInput.LIGHT else null
	if attack == sweep:
		return finisher if input == ComboInput.LIGHT else rising
	return null


func _buffer(input: ComboInput) -> void:
	var chains := next_in_combo(current_attack, input) != null or (input == ComboInput.HEAVY and current_attack == slash)
	if not chains:
		return
	if phase == Phase.RECOVERY:
		if phase_time <= current_attack.recovery * combo_window:
			_continue_combo(input)
	else:
		_buffered = input


func _continue_combo(input: ComboInput) -> void:
	_buffered = ComboInput.NONE
	var next := next_in_combo(current_attack, input)
	if next != null:
		_start(next, -_swing_sign)
	elif input == ComboInput.HEAVY and current_attack == slash:
		# L → R: la carica parte già dal livello II.
		_start_charge(charge_thresholds[mini(1, charge_thresholds.size() - 1)])


func _physics_process(delta: float) -> void:
	var follow := 1.0 - exp(-blade_follow_speed * delta)
	match state:
		State.CHARGING:
			_update_charge(delta)
			rotation = lerp_angle(rotation, _aim.angle(), follow * 1.5)
			_blade_angle = lerp_angle(_blade_angle, deg_to_rad(CHARGE_ANGLE), follow * 1.5)
		State.SWING:
			_update_swing(delta)
		State.IDLE:
			# La lama torna in posa e segue la mira con un leggero ritardo: niente scatti.
			rotation = lerp_angle(rotation, _aim.angle(), follow * 1.4)
			_blade_angle = lerp_angle(_blade_angle, deg_to_rad(REST_ANGLE), follow)
			# Se il tasto pesante è ancora premuto alla fine di un colpo, riparte la carica.
			if _heavy_held:
				_start_charge(0.0)
	queue_redraw()


func _start(attack: AttackData, swing_sign: float) -> void:
	current_attack = attack
	state = State.SWING
	phase = Phase.STARTUP
	phase_time = 0.0
	_buffered = ComboInput.NONE
	_swing_sign = swing_sign
	_attack_dir = _aim
	# Il nodo ruota verso la nuova direzione: compensiamo l'angolo della lama
	# così visivamente parte da dove si trovava.
	var new_rotation := _attack_dir.angle()
	_blade_angle = wrapf(_blade_angle + rotation - new_rotation, -PI, PI)
	rotation = new_rotation
	_startup_from = _blade_angle
	_hitbox.set_sector(attack.reach, attack.arc_degrees)
	attack_started.emit(attack)


func _update_swing(delta: float) -> void:
	phase_time += delta
	var half := deg_to_rad(current_attack.arc_degrees) * 0.5
	var windup := (-half - deg_to_rad(25.0)) * _swing_sign
	match phase:
		Phase.STARTUP:
			var t := _ease_out(phase_time / maxf(current_attack.startup, 0.001))
			_blade_angle = lerp_angle(_startup_from, windup, t)
			if phase_time >= current_attack.startup:
				phase = Phase.ACTIVE
				phase_time = 0.0
				var hit := DamageCalc.weapon_hit(data, current_attack, rng)
				_hitbox.activate(hit)
				sound_requested.emit(&"swing_heavy" if current_attack.motion_value >= 1.5 else &"swing")
		Phase.ACTIVE:
			var t := _ease_in_out(phase_time / maxf(current_attack.active, 0.001))
			_blade_angle = lerpf(-half, half, t) * _swing_sign
			if phase_time >= current_attack.active:
				_hitbox.deactivate()
				phase = Phase.RECOVERY
				phase_time = 0.0
				if _buffered != ComboInput.NONE:
					_continue_combo(_buffered)
		Phase.RECOVERY:
			# Prima l'inerzia del colpo, poi la lama rientra dolcemente verso la posa.
			var t := phase_time / maxf(current_attack.recovery, 0.001)
			var settle := _ease_in_out(clampf((t - 0.35) / 0.65, 0.0, 1.0))
			var follow_through := half * _swing_sign * (1.0 + 0.12 * sin(clampf(t * 3.0, 0.0, 1.0) * PI))
			_blade_angle = lerp_angle(follow_through, deg_to_rad(REST_ANGLE), settle * 0.6)
			if phase_time >= current_attack.recovery:
				state = State.IDLE
				_current_level = 0


func _start_charge(initial_time: float) -> void:
	state = State.CHARGING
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
	if charge_time >= max_charge_time:
		_release_charge()


func _level_for(time: float) -> int:
	var level := 1
	for i in charge_thresholds.size():
		if time >= charge_thresholds[i]:
			level = i + 1
	return clampi(level, 1, charged.size())


func _release_charge() -> void:
	var level := clampi(_current_level, 1, charged.size())
	_start(charged[level - 1], 1.0)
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


static func _ease_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return 1.0 - (1.0 - t) * (1.0 - t)


static func _ease_in_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# --- Disegno placeholder (forme geometriche, GDD 14) ---------------------------

## Vista 3/4: la lama sta all'altezza delle mani; se punta "lontano" (verso l'alto dello
## schermo) va disegnata dietro al corpo.
func is_behind_user() -> bool:
	return sin(rotation + _blade_angle) < -0.25


func _draw() -> void:
	# Solleva il disegno all'altezza delle mani, in coordinate dello schermo (non ruotate).
	draw_set_transform(Oblique.lift(Vector2.ZERO, HAND_HEIGHT).rotated(-rotation))
	var blade_color := Color(0.82, 0.85, 0.9)
	var length := 120.0
	match state:
		State.IDLE:
			_draw_blade(_blade_angle, lerpf(length, 75.0, _rest_amount()), blade_color.lerp(Color(0.6, 0.62, 0.68), _rest_amount()))
		State.CHARGING:
			var colors: Array[Color] = [Color(1, 0.95, 0.6), Color(1, 0.65, 0.2), Color(1, 0.25, 0.15)]
			var glow := colors[clampi(_current_level - 1, 0, 2)]
			var pulse := 0.5 + 0.5 * sin(charge_time * 18.0)
			_draw_blade(_blade_angle, length, blade_color.lerp(glow, 0.5 + 0.5 * pulse))
			draw_arc(Vector2.ZERO, 40.0 + 10.0 * _current_level, 0.0, TAU, 32, Color(glow, 0.35 + 0.3 * pulse), 3.0)
		State.SWING:
			var half := deg_to_rad(current_attack.arc_degrees) * 0.5
			var reach := current_attack.reach
			match phase:
				Phase.STARTUP:
					_draw_blade(_blade_angle, reach * 0.85, blade_color)
				Phase.ACTIVE:
					_draw_trail(-half * _swing_sign, _blade_angle, reach, Color(1, 1, 1, 0.45))
					_draw_blade(_blade_angle, reach * 0.95, Color.WHITE)
				Phase.RECOVERY:
					var t := phase_time / maxf(current_attack.recovery, 0.001)
					_draw_trail(-half * _swing_sign, half * _swing_sign, reach, Color(1, 1, 1, 0.3 * (1.0 - minf(t * 2.0, 1.0))))
					_draw_blade(_blade_angle, lerpf(reach * 0.9, 75.0, clampf(t * 1.4 - 0.4, 0.0, 1.0)), blade_color)


## 0 = lama impugnata, 1 = lama in posa sulla schiena.
func _rest_amount() -> float:
	return 1.0 - clampf(absf(angle_difference(_blade_angle, deg_to_rad(REST_ANGLE))) / 1.5, 0.0, 1.0)


func _draw_blade(angle: float, length: float, color: Color) -> void:
	var dir := Vector2.from_angle(angle)
	var normal := dir.orthogonal()
	var base := dir * 18.0
	var tip := dir * length
	var pts := PackedVector2Array([base + normal * 7.0, tip + normal * 5.0, tip + dir * 14.0, tip - normal * 5.0, base - normal * 7.0])
	draw_colored_polygon(pts, color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color(0.15, 0.15, 0.2), 2.0)
	# Elsa
	draw_line(base + normal * 14.0, base - normal * 14.0, Color(0.45, 0.3, 0.15), 6.0)


func _draw_trail(from_angle: float, to_angle: float, radius: float, color: Color) -> void:
	var a := minf(from_angle, to_angle)
	var b := maxf(from_angle, to_angle)
	if b - a < 0.01 or color.a <= 0.0:
		return
	var pts := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		pts.append(Vector2.from_angle(lerpf(a, b, float(i) / steps)) * radius)
	for i in range(steps, -1, -1):
		pts.append(Vector2.from_angle(lerpf(a, b, float(i) / steps)) * radius * 0.45)
	draw_colored_polygon(pts, color)
