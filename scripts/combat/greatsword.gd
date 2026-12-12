class_name Greatsword
extends WeaponController
## Spadone: arma pesante che "impegna" (GDD 6 e 7).
## - Attacco: fendente, e premendo ancora una spazzata (combo di 2 colpi).
## - Attacco pesante: tieni premuto per caricare (3 livelli), rilascia per colpire.
##   Il colpo al livello 3 è lentissimo ma devastante e ottimo per rompere le parti.
## Un colpo iniziato non si annulla: la schivata è possibile solo nella seconda metà del recupero.

enum State { IDLE, SWING, CHARGING }
enum Phase { STARTUP, ACTIVE, RECOVERY }

@export var slash: AttackData
@export var sweep: AttackData
## Una mossa per livello di carica (indice 0 = livello 1).
@export var charged: Array[AttackData] = []
## Secondi di pressione per raggiungere ogni livello.
@export var charge_thresholds: Array[float] = [0.0, 0.7, 1.4]
## Oltre questo tempo il colpo parte da solo (come in Monster Hunter).
@export var max_charge_time: float = 2.3
## Velocità di camminata mentre carichi.
@export_range(0.0, 1.0) var charge_move_multiplier: float = 0.2
## Frazione del recupero dopo la quale la schivata annulla il colpo.
@export_range(0.0, 1.0) var dodge_cancel_from: float = 0.5

var state: State = State.IDLE
var phase: Phase = Phase.STARTUP
var current_attack: AttackData
var phase_time: float = 0.0
var charge_time: float = 0.0

var _aim: Vector2 = Vector2.RIGHT
var _attack_dir: Vector2 = Vector2.RIGHT
var _combo_step: int = 0
var _attack_buffered: bool = false
var _heavy_held: bool = false
var _current_level: int = 0

@onready var _hitbox: Hitbox = $Hitbox


func _ready() -> void:
	_hitbox.hit_landed.connect(func(hit: HitData, hurtbox: Hurtbox) -> void: hit_landed.emit(hit, hurtbox))


func set_aim(direction: Vector2) -> void:
	if direction.length_squared() > 0.01:
		_aim = direction.normalized()


func press_attack() -> void:
	match state:
		State.IDLE:
			_combo_step = 0
			_start(slash)
		State.SWING:
			# Buffer: il secondo colpo parte appena finisce il primo.
			if _combo_step == 0:
				_attack_buffered = true


func press_heavy() -> void:
	_heavy_held = true
	if state == State.IDLE:
		_start_charge()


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
	_attack_buffered = false
	_current_level = 0
	queue_redraw()


func charge_level() -> int:
	return _current_level if state == State.CHARGING else 0


func _physics_process(delta: float) -> void:
	match state:
		State.CHARGING:
			_update_charge(delta)
		State.SWING:
			_update_swing(delta)
		State.IDLE:
			rotation = _aim.angle()
			# Se il tasto pesante è ancora premuto alla fine di un colpo, riparte la carica.
			if _heavy_held:
				_start_charge()
	queue_redraw()


func _start(attack: AttackData) -> void:
	current_attack = attack
	state = State.SWING
	phase = Phase.STARTUP
	phase_time = 0.0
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
				sound_requested.emit(&"swing_heavy" if current_attack.motion_value >= 2.0 else &"swing")
		Phase.ACTIVE:
			if phase_time >= current_attack.active:
				_hitbox.deactivate()
				phase = Phase.RECOVERY
				phase_time = 0.0
				if _attack_buffered and _combo_step == 0 and current_attack == slash:
					_attack_buffered = false
					_combo_step = 1
					_start(sweep)
		Phase.RECOVERY:
			if phase_time >= current_attack.recovery:
				state = State.IDLE
				_current_level = 0


func _start_charge() -> void:
	state = State.CHARGING
	charge_time = 0.0
	_current_level = 1
	sound_requested.emit(&"charge_1")


func _update_charge(delta: float) -> void:
	charge_time += delta
	rotation = _aim.angle()
	var level := 1
	for i in charge_thresholds.size():
		if charge_time >= charge_thresholds[i]:
			level = i + 1
	level = mini(level, charged.size())
	if level > _current_level:
		_current_level = level
		sound_requested.emit(StringName("charge_%d" % level))
	if charge_time >= max_charge_time:
		_release_charge()


func _release_charge() -> void:
	var level := clampi(_current_level, 1, charged.size())
	_combo_step = 1
	_start(charged[level - 1])
	_current_level = level


# --- Disegno placeholder (forme geometriche, GDD 14) ---------------------------

func _draw() -> void:
	var blade_color := Color(0.82, 0.85, 0.9)
	var length := 120.0
	match state:
		State.IDLE:
			# Spadone sulla schiena.
			_draw_blade(deg_to_rad(150.0), 70.0, Color(0.6, 0.62, 0.68))
		State.CHARGING:
			var colors: Array[Color] = [Color(1, 0.95, 0.6), Color(1, 0.65, 0.2), Color(1, 0.25, 0.15)]
			var glow := colors[clampi(_current_level - 1, 0, 2)]
			var pulse := 0.5 + 0.5 * sin(charge_time * 18.0)
			_draw_blade(deg_to_rad(-140.0), length, blade_color.lerp(glow, 0.5 + 0.5 * pulse))
			draw_arc(Vector2.ZERO, 40.0 + 10.0 * _current_level, 0.0, TAU, 32, Color(glow, 0.35 + 0.3 * pulse), 3.0)
		State.SWING:
			var half := deg_to_rad(current_attack.arc_degrees) * 0.5
			var reach := current_attack.reach
			match phase:
				Phase.STARTUP:
					var t := phase_time / maxf(current_attack.startup, 0.001)
					_draw_blade(-half - deg_to_rad(25.0) * t, reach * 0.85, blade_color)
				Phase.ACTIVE:
					var t := phase_time / maxf(current_attack.active, 0.001)
					var angle := lerpf(-half, half, t)
					_draw_trail(-half, angle, reach, Color(1, 1, 1, 0.45))
					_draw_blade(angle, reach * 0.95, Color.WHITE)
				Phase.RECOVERY:
					var t := phase_time / maxf(current_attack.recovery, 0.001)
					_draw_trail(-half, half, reach, Color(1, 1, 1, 0.3 * (1.0 - t)))
					_draw_blade(half, reach * 0.9, blade_color)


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
	if to_angle - from_angle < 0.01:
		return
	var pts := PackedVector2Array()
	var steps := 16
	for i in steps + 1:
		pts.append(Vector2.from_angle(lerpf(from_angle, to_angle, float(i) / steps)) * radius)
	for i in range(steps, -1, -1):
		pts.append(Vector2.from_angle(lerpf(from_angle, to_angle, float(i) / steps)) * radius * 0.45)
	draw_colored_polygon(pts, color)
